import 'dart:async';
import 'dart:io';

import 'package:shtong/common/common.dart';
import 'package:shtong/core/core.dart';
import 'package:shtong/core/interface.dart';
import 'package:shtong/core/spill.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/plugins/app.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:path/path.dart';

/// Every [CoreHandlerInterface] method passes through unless redeclared here.
extension type CoreController._(CoreHandlerInterface _interface)
    implements CoreHandlerInterface {
  static CoreController? _instance;

  factory CoreController() {
    return _instance ??= CoreController._(
      system.isAndroid
          ? coreLib!
          : system.isIOS
          ? coreIOS!
          : coreService!,
    );
  }

  @visibleForTesting
  factory CoreController.test(CoreHandlerInterface interface) {
    return _instance = CoreController._(interface);
  }

  @visibleForTesting
  CoreController.scoped(this._interface);

  @visibleForTesting
  static void resetInstance() {
    _instance = null;
  }

  static Future<void> ensureHomeDir() async {
    final homePath = await appPath.homeDirPath;
    final homeDir = Directory(homePath);
    final isExists = await homeDir.exists();
    if (!isExists) {
      await homeDir.create(recursive: true);
    }
    await system.grantHomeDirAccess(homePath);
  }

  static Future<void> initGeo() async {
    final homePath = await appPath.homeDirPath;
    const geoFileNameList = [MMDB, GEOIP, GEOSITE, ASN];
    try {
      for (final geoFileName in geoFileNameList) {
        final geoFile = File(join(homePath, geoFileName));
        final isExists = await geoFile.exists();
        if (isExists) {
          continue;
        }
        final asset = 'assets/data/$geoFileName';
        // rootBundle inflates the asset on the platform thread, which Android
        // shares with the UI: the four files stall frames for over 100 ms.
        if (app case final app?) {
          await app.extractAsset(asset, geoFile.path);
          continue;
        }
        final data = await rootBundle.load(asset);
        final List<int> bytes = data.buffer.asUint8List();
        await geoFile.writeAsBytes(bytes, flush: true);
      }
    } catch (e) {
      commonPrint.log(
        'Failed to initialize geo data: $e',
        logLevel: LogLevel.error,
      );
      rethrow;
    }
  }

  Future<void> init(int version) async {
    await ensureHomeDir();
    await initGeo();
    final homeDirPath = await appPath.homeDirPath;
    await _interface.init(InitParams(homeDir: homeDirPath, version: version));
  }

  /// An age-encrypted config is rewritten in place into its plaintext, and a
  /// share-link list into a config of its proxies.
  Future<String?> validateProfile(
    String path, [
    String ageSecretKey = '',
  ]) async {
    final file = File(path);
    if (await file.isAgeEncrypted) {
      if (ageSecretKey.isEmpty) {
        throw const AgeSecretKeyRequiredException();
      }
      try {
        await file.safeWriteAsString(
          await _interface.decryptConfig(path, ageSecretKey),
        );
      } catch (error) {
        if (!isUnansweredCoreError(error)) {
          rethrow;
        }
        return localizeZh('订阅配置已加密，连接核心未启动时无法解密，请先连接后再同步');
      }
    }
    final String? issue;
    try {
      issue = await _interface.validateConfig(path);
    } catch (error) {
      if (!isUnansweredCoreError(error)) {
        rethrow;
      }
      return _validateConfigLocally(path);
    }
    if (issue == null) {
      return null;
    }
    final List<Map<String, dynamic>> proxies;
    try {
      proxies = await _interface.convertProxies(path);
    } on Exception {
      return issue;
    }
    if (proxies.isEmpty) {
      return issue;
    }
    await file.safeWriteAsString(await encodeYamlTask({'proxies': proxies}));
    return _interface.validateConfig(path);
  }

  /// On iOS the Core lives in the tunnel extension, so before the first
  /// connection there is no Core to validate with; a structural check is
  /// enough to accept the download, and the Core validates for real when
  /// the tunnel starts.
  Future<String?> _validateConfigLocally(String path) async {
    commonPrint.log(
      'Core unavailable, validating config locally: $path',
      logLevel: LogLevel.info,
    );
    final Object? decoded;
    try {
      decoded = loadPlainYaml(await File(path).readAsString());
    } catch (_) {
      return localizeZh('订阅配置无法解析，请检查订阅链接后重试');
    }
    if (decoded is! Map) {
      return localizeZh('订阅配置格式不正确，请检查订阅链接后重试');
    }
    final config = decoded;
    final hasContent =
        [
          'proxies',
          'proxy-groups',
          'proxy-providers',
          'rules',
          'rule-providers',
        ].any((key) {
          final value = config[key];
          return value is List && value.isNotEmpty ||
              value is Map && value.isNotEmpty;
        });
    return hasContent ? null : localizeZh('订阅配置为空，没有可用的节点或规则');
  }

  Future<Map<int, String>> validateProxies(List<Map<String, dynamic>> proxies) {
    if (proxies.isEmpty) {
      return Future.value(const {});
    }
    return _interface.validateProxies(proxies);
  }

  Future<Map<int, String>> validateFilters(List<String> filters) {
    if (filters.isEmpty) {
      return Future.value(const {});
    }
    return _interface.validateFilters(filters);
  }

  Future<List<String>> encodeShareLinks(List<Map<String, dynamic>> proxies) {
    if (proxies.isEmpty) {
      return Future.value(const []);
    }
    return _interface.encodeShareLinks(proxies);
  }

  Future<List<List<Map<String, dynamic>>>> decodeShareLinks(
    List<String> lines,
  ) {
    if (lines.isEmpty) {
      return Future.value(const []);
    }
    return _interface.decodeShareLinks(lines);
  }

  Future<String?> validateConfigWithData(List<int> data) async {
    final path = await appPath.tempFilePath;
    final file = File(path);
    await file.safeWriteAsBytes(data);
    try {
      return await _interface.validateConfig(path);
    } catch (error) {
      if (!isUnansweredCoreError(error)) {
        rethrow;
      }
      return _validateConfigLocally(path);
    } finally {
      await file.safeDelete();
    }
  }

  Future<void> setupConfig({
    required SetupParams params,
    Future<void> Function()? preloadInvoke,
  }) async {
    if (preloadInvoke == null) {
      return _interface.setupConfig(params);
    }
    await (_interface.setupConfig(params), preloadInvoke()).wait;
  }

  /// The disconnected startup apply has no Core to list providers from
  /// (on iOS the tunnel is the Core); none are known until it starts.
  Future<List<ExternalProvider>> getExternalProviders() async {
    try {
      return await _interface.getExternalProviders();
    } catch (error) {
      if (!isUnansweredCoreError(error)) {
        rethrow;
      }
      return const [];
    }
  }

  Future<List<Group>> getProxiesGroups({
    required ProxiesSortType sortType,
    required DelayMap delayMap,
    required Map<String, String> selectedMap,
    required String defaultTestUrl,
    int? profileId,
  }) async {
    late final ProxiesData proxiesData;
    try {
      proxiesData = await _interface.getProxies();
    } catch (error) {
      if (!isUnansweredCoreError(error) || profileId == null) {
        rethrow;
      }
      proxiesData = await _proxiesDataLocally(profileId);
    }
    return toGroupsTask(
      ComputeGroupsState(
        proxiesData: proxiesData,
        sortType: sortType,
        delayMap: delayMap,
        selectedMap: selectedMap,
        defaultTestUrl: defaultTestUrl,
      ),
    );
  }

  /// Before the tunnel first starts there is no Core to list proxies, so
  /// the groups are derived from the synced profile file; without this
  /// every panel node reads as not in the subscription and nothing can
  /// be picked to connect with.
  Future<ProxiesData> _proxiesDataLocally(int profileId) async {
    final path = await appPath.getProfilePath(profileId.toString());
    commonPrint.log(
      'Core unavailable, reading proxies locally: $path',
      logLevel: LogLevel.info,
    );
    final decoded = loadPlainYaml(await File(path).readAsString());
    if (decoded is! Map) {
      return const ProxiesData(proxies: {}, all: []);
    }
    final config = _dynamicMap(decoded);
    final proxies = <String, dynamic>{};
    void addProxy(String name, String type) {
      proxies.putIfAbsent(name, () => {'name': name, 'type': type});
    }

    if (config['proxies'] case final List<dynamic> items) {
      for (final item in items) {
        if (item case {'name': final String name, 'type': final String type}) {
          addProxy(name, type);
        }
      }
    }
    for (final name in const ['DIRECT', 'REJECT']) {
      addProxy(name, name);
    }
    final all = <String>[];
    if (config['proxy-groups'] case final List<dynamic> groups) {
      for (final item in groups) {
        if (item case {
          'name': final String name,
          'type': final String type,
          'proxies': final List<dynamic> members,
        }) {
          final memberNames = [
            for (final member in members)
              if (member is String) member,
          ];
          for (final member in memberNames) {
            addProxy(member, 'Selector');
          }
          proxies[name] = {
            'name': name,
            'type': _groupTypeName(type),
            'all': memberNames,
            'now': memberNames.firstOrNull,
            if (item['hidden'] == true) 'hidden': true,
          };
          all.add(name);
        }
      }
    }
    return ProxiesData(proxies: proxies, all: all);
  }

  String _groupTypeName(String type) => switch (type.toLowerCase()) {
    'url-test' || 'urltest' => 'URLTest',
    'fallback' => 'Fallback',
    'load-balance' || 'loadbalance' => 'LoadBalance',
    'relay' => 'Relay',
    _ => 'Selector',
  };

  /// Picking a node before the tunnel starts only persists the choice;
  /// the Core applies it from the selected map when it starts. A Core
  /// that never answers (extension still starting) gets one retry first,
  /// so a switch issued during start-up lands instead of only persisting.
  Future<ChangeProxyResult> changeProxy(ChangeProxyParams params) async {
    try {
      return await _interface.changeProxy(params);
    } catch (error) {
      if (!isUnansweredCoreError(error)) {
        rethrow;
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 800));
    try {
      return await _interface.changeProxy(params);
    } catch (error) {
      if (!isUnansweredCoreError(error)) {
        rethrow;
      }
      return const ChangeProxyResult(changed: true);
    }
  }

  Future<Map<String, dynamic>> readConfig(int id) async {
    final path = await appPath.getProfilePath(id.toString());
    final Map<String, dynamic> data;
    try {
      data = await _interface.readConfig(path);
    } catch (error) {
      if (!isUnansweredCoreError(error)) {
        rethrow;
      }
      return _readConfigLocally(path);
    }
    data['rules'] = data['rule'];
    data.remove('rule');
    return data;
  }

  Future<Map<String, dynamic>> _readConfigLocally(String path) async {
    final decoded = loadPlainYaml(await File(path).readAsString());
    if (decoded is! Map) {
      return {};
    }
    return _dynamicMap(decoded);
  }

  Map<String, dynamic> _dynamicMap(Map<Object?, Object?> map) {
    return {
      for (final MapEntry(:key, :value) in map.entries)
        key.toString(): _dynamicValue(value),
    };
  }

  Object? _dynamicValue(Object? value) {
    return switch (value) {
      final Map<Object?, Object?> map => _dynamicMap(map),
      final List<Object?> list => [
        for (final item in list) _dynamicValue(item),
      ],
      _ => value,
    };
  }

  Future<Map<String, dynamic>> getProfileOutbounds(int id) async {
    return _interface.getProfileOutbounds(
      await appPath.getProfilePath(id.toString()),
    );
  }

  Future<String> buildProfile(SetupBase base) async {
    return readSpilledText(await _interface.buildProfile(base));
  }

  Future<String?> getProfileMatchTarget(int id) async {
    final path = await appPath.getProfilePath(id.toString());
    return lastMatchTarget((await _interface.getProfileBase(path)).matchRules);
  }

  Future<({ProfileBase base, String path})> getProfileBase(int id) async {
    final path = await appPath.getProfilePath(id.toString());
    final ProfileBase base;
    try {
      base = await _interface.getProfileBase(path);
    } catch (error) {
      if (!isUnansweredCoreError(error)) {
        rethrow;
      }
      return (base: await _profileBaseLocally(path), path: path);
    }
    final config = Map<String, dynamic>.from(base.config)..remove('rule');
    return (base: base.copyWith(config: config), path: path);
  }

  /// Before the tunnel first starts there is no Core to read the profile;
  /// the same base shape is derived from the file so setup can persist it
  /// for the tunnel, which applies the overlay when it starts.
  Future<ProfileBase> _profileBaseLocally(String path) async {
    commonPrint.log(
      'Core unavailable, reading profile base locally: $path',
      logLevel: LogLevel.info,
    );
    final content = await File(path).readAsString();
    final decoded = loadPlainYaml(content);
    final config = decoded is Map ? _dynamicMap(decoded) : <String, dynamic>{};
    final rules = config['rules'];
    final counts = configCountsOf(config);
    return ProfileBase(
      config: config..remove('rule'),
      digest: content.toMd5(),
      matchRules: [
        if (rules is List)
          for (final rule in rules)
            if (rule is String) rule,
      ],
      proxies: counts.proxies,
      proxyGroups: counts.groups,
      rules: counts.rules,
    );
  }
}

final coreController = CoreController();
