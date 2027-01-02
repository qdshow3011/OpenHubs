import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ios_gateway_probe.dart';
import 'token_gateway_models.dart';
import 'token_gateway_server.dart';

class ConfiguredSoftware {
  const ConfiguredSoftware({
    required this.softwareId,
    required this.modelId,
    this.backupPath = '',
    this.configuredAt = '',
  });

  factory ConfiguredSoftware.fromJson(Map<String, Object?> json) =>
      ConfiguredSoftware(
        softwareId: '${json['software_id'] ?? ''}',
        modelId: '${json['model_id'] ?? ''}',
        backupPath: '${json['backup_path'] ?? ''}',
        configuredAt: '${json['configured_at'] ?? ''}',
      );

  final String softwareId;
  final String modelId;
  final String backupPath;
  final String configuredAt;

  Map<String, Object?> toJson() => {
    'software_id': softwareId,
    'model_id': modelId,
    'backup_path': backupPath,
    'configured_at': configuredAt,
  };
}

class TokenGatewayController extends ChangeNotifier {
  TokenGatewayController._();

  static final TokenGatewayController instance = TokenGatewayController._();

  static const _channel = MethodChannel('io.shtong.app/token_gateway');
  static const _prefix = 'tokenGateway.';

  TokenGatewayServer? _server;
  var _iosGatewayRunning = false;
  var _loaded = false;
  var _fetching = false;
  Future<bool>? _starting;
  var _startGeneration = 0;

  ModelCategories? categories;
  String? categoriesError;
  bool categoriesFromCache = false;
  String? selectedModelId;
  String selectedCategory = '';
  bool gatewayEnabled = false;
  bool lanSharing = false;
  bool forceSelectedModel = false;
  String? gatewayError;
  String cloudKey = '';
  Map<String, String> localKeys = {};
  Map<String, ConfiguredSoftware> configured = {};
  var todayRequests = 0;
  double? iosPeakFootprintMb;
  double? iosAvailableMb;
  var _todayKey = '';

  bool get isIos => !kIsWeb && Platform.isIOS;
  bool get isAndroid => !kIsWeb && Platform.isAndroid;
  bool get running => (_server?.running ?? false) || _iosGatewayRunning;
  bool get iosLocalUsable =>
      isIos &&
      _iosGatewayRunning &&
      (iosPeakFootprintMb == null || iosPeakFootprintMb! <= 45);
  GatewayModel? get selectedModel => categories?.byId(selectedModelId);
  String get selectedModelName => selectedModel?.name ?? selectedModelId ?? '';
  bool get selectedIsFree =>
      selectedModelId != null &&
      categories?.categoryOf(selectedModelId!) == 'free';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await _prefs;
      selectedModelId = prefs.getString('${_prefix}selectedModel');
      selectedCategory = prefs.getString('${_prefix}selectedCategory') ?? '';
      gatewayEnabled = prefs.getBool('${_prefix}enabled') ?? false;
      lanSharing = prefs.getBool('${_prefix}lan') ?? false;
      forceSelectedModel = prefs.getBool('${_prefix}forceModel') ?? false;
      cloudKey = prefs.getString('${_prefix}cloudKey') ?? '';
      localKeys = _decodeStringMap(prefs.getString('${_prefix}localKeys'));
      configured = _decodeConfigured(prefs.getString('${_prefix}configured'));
      final cached = prefs.getString('${_prefix}categoriesCache');
      if (cached != null && cached.isNotEmpty) {
        final decoded = jsonDecode(cached);
        if (decoded is Map) {
          categories = ModelCategories.fromJson(
            Map<String, Object?>.from(decoded),
          );
          categoriesFromCache = true;
        }
      }
      _todayKey = _dayKey(DateTime.now());
      todayRequests = prefs.getInt('${_prefix}requests.$_todayKey') ?? 0;
    } catch (_) {}
    notifyListeners();
    // 完善方案4第13项：上次开着则重启后自动启动，不等进调用AI页.
    if (gatewayEnabled && !running) {
      unawaited(restoreGatewayIfEnabled());
    }
  }

  String _dayKey(DateTime time) =>
      '${time.year}-${time.month.toString().padLeft(2, '0')}-'
      '${time.day.toString().padLeft(2, '0')}';

  Map<String, String> _decodeStringMap(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return {
          for (final entry in decoded.entries) '${entry.key}': '${entry.value}',
        };
      }
    } catch (_) {}
    return {};
  }

  Map<String, ConfiguredSoftware> _decodeConfigured(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return {
          for (final entry in decoded.entries)
            if (entry.value is Map)
              '${entry.key}': ConfiguredSoftware.fromJson(
                Map<String, Object?>.from(entry.value as Map),
              ),
        };
      }
    } catch (_) {}
    return {};
  }

  Future<void> _save(String key, Object? value) async {
    final prefs = await _prefs;
    if (value == null) {
      await prefs.remove('$_prefix$key');
    } else if (value is bool) {
      await prefs.setBool('$_prefix$key', value);
    } else if (value is int) {
      await prefs.setInt('$_prefix$key', value);
    } else {
      await prefs.setString('$_prefix$key', '$value');
    }
  }

  /// Keeps the PacketTunnel extension's gateway config in step with
  /// the app (selected model, cloud key, local keys, catalog). The
  /// listener itself only binds while the tunnel process is alive;
  /// software keeps the cloud address until the device memory
  /// verdict passes (ios/PacketTunnel/GATEWAY_PROBE.md).
  void _syncIosGatewayConfig({bool? enabled}) {
    if (!isIos) return;
    final on =
        enabled ?? ((selectedModelId ?? '').isNotEmpty && cloudKey.isNotEmpty);
    unawaited(
      IosGatewayProbe.writeConfig(
        IosGatewayProbe.configJson(
          enabled: on,
          cloudKey: cloudKey,
          selectedModelId: selectedModelId,
          forceSelected: forceSelectedModel,
          localKeys: localKeys,
          catalog: categories?.all ?? const [],
        ),
      ),
    );
  }

  Future<void> selectModel(GatewayModel model, String category) async {
    selectedModelId = model.id;
    selectedCategory = category;
    await _save('selectedModel', model.id);
    await _save('selectedCategory', category);
    _syncIosGatewayConfig();
    notifyListeners();
  }

  Future<void> setCloudKey(String key) async {
    if (key.trim().isEmpty || key.trim() == cloudKey) return;
    cloudKey = key.trim();
    await _save('cloudKey', cloudKey);
    _syncIosGatewayConfig();
    notifyListeners();
  }

  String ensureLocalKey(String softwareId) {
    final existing = localKeys[softwareId];
    if (existing != null && existing.isNotEmpty) return existing;
    final random = Random.secure();
    final bytes = List<int>.generate(24, (_) => random.nextInt(256));
    final key = 'oh-local-${base64UrlEncode(bytes).replaceAll('=', '')}';
    localKeys = {...localKeys, softwareId: key};
    unawaited(_save('localKeys', jsonEncode(localKeys)));
    _syncIosGatewayConfig();
    notifyListeners();
    return key;
  }

  Future<void> revokeLocalKey(String softwareId) async {
    localKeys = {...localKeys}..remove(softwareId);
    await _save('localKeys', jsonEncode(localKeys));
    _syncIosGatewayConfig();
    notifyListeners();
  }

  Future<void> markConfigured(ConfiguredSoftware record) async {
    configured = {...configured, record.softwareId: record};
    await _save(
      'configured',
      jsonEncode({
        for (final entry in configured.entries) entry.key: entry.value.toJson(),
      }),
    );
    notifyListeners();
  }

  Future<void> unmarkConfigured(String softwareId) async {
    configured = {...configured}..remove(softwareId);
    await _save(
      'configured',
      jsonEncode({
        for (final entry in configured.entries) entry.key: entry.value.toJson(),
      }),
    );
    notifyListeners();
  }

  Future<void> fetchCategories({String? panelBaseUrl}) async {
    if (_fetching) return;
    _fetching = true;
    await load();
    final bases = <String>[
      if (panelBaseUrl != null && panelBaseUrl.isNotEmpty) panelBaseUrl,
      'https://www.getopenhubs.com',
      'https://api2.getopenhubs.com',
    ];
    Object? lastError;
    try {
      for (final base in bases.toSet()) {
        try {
          final fetched = await _fetchFrom(base);
          final cached = categories;
          if (cached != null &&
              fetched.version < cached.version &&
              !cached.isEmpty) {
            categoriesFromCache = true;
            categoriesError = null;
            return;
          }
          categories = fetched.withFetchedAt(DateTime.now());
          categoriesFromCache = false;
          categoriesError = null;
          await _save('categoriesCache', jsonEncode(categories!.toJson()));
          return;
        } catch (error) {
          lastError = error;
        }
      }
      categoriesError = '$lastError';
      categoriesFromCache = categories != null;
    } finally {
      _fetching = false;
      _syncIosGatewayConfig();
      notifyListeners();
    }
  }

  Future<ModelCategories> _fetchFrom(String base) async {
    final root = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(
        Uri.parse('$root/api/v1/user/ai/access-model-categories'),
      );
      request.headers.set('accept', 'application/json');
      final prefs = await _prefs;
      final authData = prefs.getString('xboardAuthData')?.trim() ?? '';
      if (authData.isNotEmpty) {
        request.headers.set(
          'authorization',
          authData.toLowerCase().startsWith('bearer ')
              ? authData
              : 'Bearer $authData',
        );
      }
      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );
      final text = await utf8.decoder.bind(response).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('HTTP ${response.statusCode}', uri: request.uri);
      }
      final decoded = jsonDecode(text);
      if (decoded is! Map) {
        throw const FormatException('分类接口返回不是 JSON 对象');
      }
      final parsed = ModelCategories.fromJson(
        Map<String, Object?>.from(decoded),
      );
      if (parsed.isEmpty) {
        throw const FormatException('分类接口返回空名单');
      }
      return parsed;
    } finally {
      client.close(force: true);
    }
  }

  TokenGatewayServer _ensureServer() {
    return _server ??= TokenGatewayServer(
      resolveCloudKey: () async => cloudKey,
      selectedModel: () => selectedModelId,
      forceSelected: () => forceSelectedModel,
      localKeys: () => localKeys,
      knownModelIds: () =>
          categories?.all.map((model) => model.id).toSet() ?? const {},
      catalogModels: () => categories?.all ?? const [],
      onRequest: (softwareId, model, statusCode) {
        final today = _dayKey(DateTime.now());
        if (today != _todayKey) {
          _todayKey = today;
          todayRequests = 0;
        }
        todayRequests++;
        unawaited(_save('requests.$_todayKey', todayRequests));
        notifyListeners();
      },
    );
  }

  Future<bool> startGateway({bool userInitiated = false}) {
    final pending = _starting;
    if (pending != null) {
      if (!userInitiated) return pending;
      return pending.then(
        (ok) => ok ? true : startGateway(userInitiated: true),
      );
    }
    final future = _startGateway(userInitiated: userInitiated);
    _starting = future;
    unawaited(
      future.whenComplete(() {
        if (identical(_starting, future)) _starting = null;
      }),
    );
    return future;
  }

  Future<bool> _startFailed(String error, {required bool userInitiated}) async {
    gatewayError = error;
    if (userInitiated) {
      gatewayEnabled = false;
      await _save('enabled', false);
    }
    notifyListeners();
    return false;
  }

  Future<bool> _startGateway({required bool userInitiated}) async {
    final generation = _startGeneration;
    await load();
    if (userInitiated && !gatewayEnabled) {
      gatewayEnabled = true;
      notifyListeners();
    }
    if (isIos) {
      _syncIosGatewayConfig(enabled: true);
      final status = await IosGatewayProbe.status(reload: true);
      if (generation != _startGeneration) return false;
      _iosGatewayRunning = status?['running'] == true;
      iosPeakFootprintMb = (status?['peak_footprint_mb'] as num?)?.toDouble();
      iosAvailableMb = (status?['available_mb'] as num?)?.toDouble();
      if (_iosGatewayRunning &&
          iosPeakFootprintMb != null &&
          iosPeakFootprintMb! > 45) {
        gatewayError =
            'iOS 本地网关内存峰值 ${iosPeakFootprintMb!.toStringAsFixed(1)}MB 超过 45MB，已降级云端地址';
      }
      if (_iosGatewayRunning) {
        gatewayEnabled = true;
        gatewayError = null;
        await _save('enabled', true);
        notifyListeners();
        return true;
      }
      final startError = '${status?['last_start_error'] ?? ''}';
      return _startFailed(
        status == null
            ? 'iOS 本地网关在 VPN 扩展内运行：先开联网/VPN，再回本页开启；当前软件暂用云端地址'
            : 'iOS 本地网关未启动${startError.isEmpty ? '' : '：$startError'}'
                  '，已降级云端地址',
        userInitiated: userInitiated,
      );
    }
    if ((selectedModelId ?? '').isEmpty) {
      return _startFailed('先选一个模型，再启动 token 网关', userInitiated: userInitiated);
    }
    try {
      await _ensureServer().start(lan: lanSharing);
      if (generation != _startGeneration) {
        await _server?.stop();
        return false;
      }
      gatewayEnabled = true;
      gatewayError = null;
      await _save('enabled', true);
      if (isAndroid && generation == _startGeneration) {
        try {
          await _channel.invokeMethod<void>('start');
        } catch (_) {}
      }
      notifyListeners();
      return true;
    } on SocketException catch (error) {
      return _startFailed(
        '本地端口 $tokenGatewayPort 被占用，token 网关启动失败：${error.message}',
        userInitiated: userInitiated,
      );
    }
  }

  Future<void> stopGateway() async {
    _startGeneration++;
    await _server?.stop();
    if (isIos) {
      _iosGatewayRunning = false;
      _syncIosGatewayConfig(enabled: false);
    }
    gatewayEnabled = false;
    gatewayError = null;
    await _save('enabled', false);
    if (isAndroid) {
      try {
        await _channel.invokeMethod<void>('stop');
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> restoreGatewayIfEnabled() async {
    await load();
    if (gatewayEnabled && !running) {
      await startGateway();
    }
  }

  Future<void> setLanSharing(bool value) async {
    lanSharing = value;
    await _save('lan', value);
    if (running) {
      await _server?.stop();
      await startGateway();
    }
    notifyListeners();
  }

  Future<void> setForceSelectedModel(bool value) async {
    forceSelectedModel = value;
    await _save('forceModel', value);
    _syncIosGatewayConfig();
    notifyListeners();
  }

  Future<({bool ok, String message})> verifyLocalGateway(
    String softwareId,
  ) async {
    if (isIos) {
      if (!running) {
        final started = await startGateway();
        if (!started) {
          return (ok: false, message: gatewayError ?? 'iOS 本地网关未启动');
        }
      }
      final check = await IosGatewayProbe.verifyStream(
        ensureLocalKey(softwareId),
      );
      return (ok: check.ok, message: check.message);
    }
    if (!running) {
      final started = await startGateway();
      if (!started) {
        return (ok: false, message: gatewayError ?? '网关未启动');
      }
    }
    final key = ensureLocalKey(softwareId);
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.postUrl(
        Uri.parse('$tokenGatewayLocalBaseUrl/chat/completions'),
      );
      request.headers.contentType = ContentType.json;
      request.headers.set('authorization', 'Bearer $key');
      request.write(
        jsonEncode({
          'model': tokenGatewayVirtualModel,
          'messages': [
            {'role': 'user', 'content': 'ping'},
          ],
          'max_tokens': 1,
        }),
      );
      final response = await request.close().timeout(
        const Duration(seconds: 60),
      );
      final text = await utf8.decoder.bind(response).join();
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return (ok: true, message: '验证成功，选定模型已响应');
      }
      final snippet = text.length > 180 ? text.substring(0, 180) : text;
      return (ok: false, message: '验证失败 HTTP ${response.statusCode}：$snippet');
    } catch (error) {
      return (ok: false, message: '验证失败：$error');
    } finally {
      client.close(force: true);
    }
  }
}
