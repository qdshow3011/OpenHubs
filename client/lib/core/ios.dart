import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/models/models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';

import 'desktop/model.dart';
import 'event.dart';
import 'interface.dart';
import 'method.dart';
import 'spill.dart';

final _utf8JsonDecoder = utf8.decoder.fuse(json.decoder);

Object? _decodeUtf8Json(Uint8List data) => _utf8JsonDecoder.convert(data);

Map<String, Object?> _decodeResponseOf((Uint8List, CoreResultModel?) request) {
  final (data, model) = request;
  final decoded = _decodeUtf8Json(data);
  return withResultModel(model, Map<String, Object?>.from(decoded as Map));
}

Future<Map<String, Object?>> _decodeResponse(
  Uint8List data,
  CoreResultModel? model,
) async {
  if (data.length < coreIsolateDecodeBytes) {
    return _decodeResponseOf((data, model));
  }
  return compute(_decodeResponseOf, (data, model));
}

/// The Core lives in the PacketTunnel extension, so it is reachable only
/// while the tunnel is up; the tunnel itself starts without capturing
/// traffic and [startListener] turns capture on.
class CoreIOS extends CoreHandlerInterface {
  static CoreIOS? _instance;

  static const _coreChannelName = '$packageName/core';
  static const _serviceChannelName = '$packageName/service';
  static const _paramsFileName = 'setup-params.json';
  static const _pathMethods = {
    CoreMethod.configSetup,
    CoreMethod.configValidate,
    CoreMethod.configDecrypt,
    CoreMethod.configRead,
    CoreMethod.profileBase,
    CoreMethod.profileOutbounds,
    CoreMethod.profileBuild,
    CoreMethod.proxyConvert,
    CoreMethod.ruleSetDump,
    CoreMethod.ruleSetCompile,
  };
  static const _unsyncedFiles = {
    'database.sqlite',
    'Shtong.lock',
    'shared_preferences.json',
    'config.yaml',
    _paramsFileName,
  };

  final MethodChannel _coreChannel;
  final MethodChannel _serviceChannel;

  Completer<bool> _connectedCompleter = Completer<bool>();
  Future<CoreLifecycleResult>? _closeOperation;
  Future<void> _lastOperation = Future<void>.value();
  int _lifecycleRevision = 0;
  int _methodCallId = 0;
  int _stagedPathId = 0;
  bool _wantsSession = false;
  bool _expectedStop = false;
  bool _initForwarded = false;
  bool _closed = false;
  String? _sandboxHome;
  String? _groupHome;

  CoreIOS._internal()
    : _coreChannel = const MethodChannel(_coreChannelName),
      _serviceChannel = const MethodChannel(_serviceChannelName) {
    _serviceChannel.setMethodCallHandler(_handleServiceCall);
  }

  @visibleForTesting
  CoreIOS.scoped({MethodChannel? coreChannel, MethodChannel? serviceChannel})
    : _coreChannel = coreChannel ?? const MethodChannel(_coreChannelName),
      _serviceChannel =
          serviceChannel ?? const MethodChannel(_serviceChannelName) {
    _serviceChannel.setMethodCallHandler(_handleServiceCall);
  }

  @visibleForTesting
  static void resetInstance() {
    _instance = null;
  }

  factory CoreIOS() {
    _instance ??= CoreIOS._internal();
    return _instance!;
  }

  Future<CoreLifecycleResult> _enqueue(
    Future<CoreLifecycleResult> Function(int revision) transition,
  ) {
    final revision = ++_lifecycleRevision;
    final result = _lastOperation.then((_) => transition(revision));
    _lastOperation = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  CoreLifecycleResult _superseded(int revision) => CoreLifecycleResult(
    revision: revision,
    outcome: CoreLifecycleOutcome.superseded,
  );

  @override
  Future<CoreLifecycleResult> start() {
    if (_closed) {
      return Future.error(StateError('Core lifecycle is closed'));
    }
    _wantsSession = true;
    _expectedStop = false;
    return _enqueue(_start);
  }

  Future<CoreLifecycleResult> _start(int revision) async {
    if (_connectedCompleter.isCompleted) {
      return CoreLifecycleResult(
        revision: revision,
        outcome: CoreLifecycleOutcome.coalesced,
      );
    }
    if (!_wantsSession) {
      return _superseded(revision);
    }
    await _prepareGroupHome();
    await _ensureRuleSets();
    await _syncHomeFiles();
    final bool started;
    try {
      // A failed start clears the session want below, so later calls
      // fall back locally at once instead of waiting out the timeout.
      started =
          await _serviceChannel
              .invokeMethod<bool>('start')
              .timeout(const Duration(seconds: 90)) ??
          false;
    } on PlatformException catch (error) {
      _wantsSession = false;
      _initForwarded = false;
      commonPrint.log('VPN start failed: ${error.message ?? error.code}');
      throw StateError(localizeZh('VPN连接失败，请重试'));
    } on MissingPluginException {
      _wantsSession = false;
      _initForwarded = false;
      throw StateError('iOS VPN tunnel is not available on this platform');
    } on TimeoutException {
      _wantsSession = false;
      _initForwarded = false;
      throw StateError('iOS VPN tunnel did not start in time');
    }
    if (!started) {
      _wantsSession = false;
      _initForwarded = false;
      throw StateError('iOS VPN tunnel did not start');
    }
    if (!_wantsSession) {
      _expectedStop = true;
      await _serviceChannel.invokeMethod<bool>('stop');
      return _superseded(revision);
    }
    _connectedCompleter.complete(true);
    return CoreLifecycleResult(
      revision: revision,
      outcome: CoreLifecycleOutcome.applied,
    );
  }

  @override
  Future<CoreLifecycleResult> restart() async {
    await stop();
    return start();
  }

  @override
  Future<CoreLifecycleResult> stop() {
    if (_closed) {
      return Future.error(StateError('Core lifecycle is closed'));
    }
    _wantsSession = false;
    return _enqueue(_stop);
  }

  Future<CoreLifecycleResult> _stop(int revision) async {
    if (!_connectedCompleter.isCompleted) {
      return CoreLifecycleResult(
        revision: revision,
        outcome: CoreLifecycleOutcome.coalesced,
      );
    }
    _connectedCompleter = Completer<bool>();
    _initForwarded = false;
    _expectedStop = true;
    final stopped = await _serviceChannel.invokeMethod<bool>('stop') ?? true;
    if (!stopped) {
      throw StateError('iOS VPN tunnel did not stop');
    }
    return CoreLifecycleResult(
      revision: revision,
      outcome: CoreLifecycleOutcome.applied,
    );
  }

  @override
  Future<CoreLifecycleResult> close() {
    return _closeOperation ??= _close();
  }

  Future<CoreLifecycleResult> _close() async {
    _closed = true;
    _wantsSession = false;
    final result = await _enqueue(_stop);
    _serviceChannel.setMethodCallHandler(null);
    return result;
  }

  @override
  Future<bool> get isInit async {
    if (!_initForwarded) {
      return false;
    }
    try {
      return await super.isInit;
    } catch (error) {
      if (isUnansweredCoreError(error)) {
        return false;
      }
      rethrow;
    }
  }

  @override
  Future<void> init(InitParams params) async {
    _sandboxHome = params.homeDir;
    final groupHome = await _prepareGroupHome();
    await _syncHomeFiles();
    final rewritten = InitParams(homeDir: groupHome, version: params.version);
    await _persistParams(init: rewritten.toJson());
    if (!_connectedCompleter.isCompleted) {
      return;
    }
    await super.init(rewritten);
    _initForwarded = true;
  }

  @override
  Future<void> setupConfig(SetupParams params) async {
    await _prepareGroupHome();
    await _syncHomeFiles();
    final arguments = _normalizeArguments(params.toJson());
    await _persistParams(setup: arguments);
    if (!_connectedCompleter.isCompleted) {
      if (params.base == null) {
        await _syncBuiltConfig();
      }
      return;
    }
    await invokeMethod(method: CoreMethod.configSetup, arguments: arguments);
  }

  @override
  Future<void> startListener() async {
    if (!_connectedCompleter.isCompleted) {
      final result = await start();
      if (result.outcome == CoreLifecycleOutcome.superseded) {
        return;
      }
    }
    await _setCapture(true);
    await _ignoreUnanswered(super.startListener);
  }

  /// Cancelling the connection disconnects the system VPN itself, not
  /// just capture: a tunnel left up with no routes still shows as a
  /// connected VPN and keeps DNS/route state the user asked to leave
  /// (方案八第3项). The next start rebuilds the session from the
  /// persisted params, as Android's service stop does.
  @override
  Future<void> stopListener() async {
    await _ignoreUnanswered(super.stopListener);
    await _ignoreUnanswered(() => _setCapture(false));
    if (_connectedCompleter.isCompleted || _wantsSession) {
      await stop();
    }
  }

  Future<void> _setCapture(bool enabled) async {
    final bool applied;
    try {
      applied =
          await _serviceChannel.invokeMethod<bool>('setCapture', enabled) ??
          false;
    } on PlatformException catch (error) {
      throw CoreMethodException(
        code: 'core_unavailable',
        message: error.message ?? 'iOS VPN tunnel is not running',
      );
    }
    if (!applied) {
      throw const CoreMethodException(
        code: 'core_unavailable',
        message: 'iOS VPN tunnel is not running',
      );
    }
  }

  Future<void> _ignoreUnanswered(Future<void> Function() command) async {
    try {
      await command();
    } catch (error) {
      if (!isUnansweredCoreError(error)) {
        rethrow;
      }
    }
  }

  @override
  Future<Object?> invokeMethod({
    required CoreMethod method,
    Object? arguments,
    Duration? timeout,
    CoreResultModel? model,
  }) {
    final call = _send(method: method, arguments: arguments, model: model);
    return call.withTimeout(
      timeout: timeout,
      onTimeout: () {
        unawaited(call.then(discardSpilledFile, onError: (_) {}));
        throw TimeoutException('Core method ${method.wireName} timed out');
      },
    );
  }

  /// Plain-language core-down message; the wire method name is an
  /// internal code and never reaches the user (方案七第8项).
  static String get _coreDownMessage => localizeZh('连接核心未启动，请先一键连接后再操作');

  /// Adopts a tunnel that is already up while this Dart session
  /// believes otherwise: the app relaunched over a live VPN, or a
  /// stop event was missed and the tunnel came back. Session belief
  /// alone must not declare the core unstarted while traffic flows;
  /// that desync was the false 「连接核心未启动」 banner and the
  /// all-candidates-fail scene probes (方案七第8、9项).
  Future<bool> _adoptRunningTunnel() async {
    final String? status;
    try {
      status = await _serviceChannel.invokeMethod<String>('status');
    } catch (_) {
      return false;
    }
    if (status != 'connected' || _closed) {
      return false;
    }
    _wantsSession = true;
    _expectedStop = false;
    if (!_connectedCompleter.isCompleted) {
      _connectedCompleter.complete(true);
    }
    return true;
  }

  Future<Object?> _send({
    required CoreMethod method,
    Object? arguments,
    CoreResultModel? model,
  }) async {
    if (_closed) {
      throw CoreMethodException(
        code: 'core_unavailable',
        message: _coreDownMessage,
      );
    }
    if (!_connectedCompleter.isCompleted &&
        !_wantsSession &&
        !await _adoptRunningTunnel()) {
      throw CoreMethodException(
        code: 'core_unavailable',
        message: _coreDownMessage,
      );
    }
    try {
      await _connectedCompleter.future.timeout(coreConnectionWaitDuration);
    } on TimeoutException {
      throw CoreMethodException(
        code: 'core_unavailable',
        message: _coreDownMessage,
      );
    }
    final staged = <File>[];
    try {
      var effectiveArguments = arguments;
      if (_pathMethods.contains(method)) {
        await _prepareGroupHome();
        await _syncHomeFiles();
        effectiveArguments = await _stagePathArguments(arguments, staged);
      }
      final id = '${++_methodCallId}';
      final call = CoreMethodCall(
        id: id,
        method: method,
        arguments: _normalizeArguments(effectiveArguments),
      );
      final Uint8List? data;
      try {
        data = await _coreChannel.invokeMethod<Uint8List>(
          'invokeMethod',
          json.encode(call),
        );
      } on PlatformException catch (error) {
        if (error.code == 'core_unavailable') {
          // The native side says the tunnel is down while this session
          // believed it up: drop the stale belief so the next call
          // re-checks the native status and adopts a revived tunnel.
          if (_connectedCompleter.isCompleted) {
            _connectedCompleter = Completer<bool>();
          }
          _wantsSession = false;
          _initForwarded = false;
        }
        throw CoreMethodException(
          code: error.code == 'core_unavailable'
              ? 'core_unavailable'
              : 'transport_error',
          message: error.message ?? _coreDownMessage,
        );
      } on MissingPluginException {
        throw CoreMethodException(
          code: 'core_unavailable',
          message: _coreDownMessage,
        );
      }
      if (data == null) {
        throw CoreMethodException(
          code: 'no_response',
          message: 'Core did not answer ${method.wireName}',
        );
      }
      final response = await resolveSpilledResponse(
        CoreMethodResponse.fromJson(
          await _decodeResponse(data, model ?? coreResultModelOf(method)),
        ),
        model: model ?? coreResultModelOf(method),
      );
      return response.unwrap<Object?>();
    } finally {
      for (final file in staged) {
        await file.safeDelete().then((_) {}, onError: (_) {});
      }
    }
  }

  /// The extension reads only the app group, so a `path` argument
  /// outside it (a download staged in Library/Caches, say) is copied
  /// into the group first and the argument rewritten to the copy;
  /// [_send] deletes the copies once the call answers. A sandbox-home
  /// path maps to its synced group counterpart, ensured present here
  /// in case the home sync does not cover its directory.
  Future<Object?> _stagePathArguments(Object? value, List<File> staged) async {
    return switch (value) {
      final Map map => {
        for (final entry in map.entries)
          entry.key: entry.key == 'path' && entry.value is String
              ? await _stagePath(entry.value as String, staged)
              : await _stagePathArguments(entry.value, staged),
      },
      final List list => [
        for (final item in list) await _stagePathArguments(item, staged),
      ],
      _ => value,
    };
  }

  Future<String> _stagePath(String path, List<File> staged) async {
    final groupHome = _groupHome;
    if (groupHome == null || !path.startsWith('/')) {
      return path;
    }
    if (_isWithin(path, groupHome)) {
      return path;
    }
    final sandboxHome = _sandboxHome;
    if (sandboxHome != null && _isWithin(path, sandboxHome)) {
      final relative = _canonicalPath(
        path,
      ).substring(_canonicalPath(sandboxHome).length);
      final target = File('$groupHome$relative');
      final source = File(path);
      if (await source.exists()) {
        await _syncFile(source, target);
      }
      return target.path;
    }
    final source = File(path);
    if (!await source.exists()) {
      return path;
    }
    final directory = Directory(join(groupHome, 'temp'));
    await directory.create(recursive: true);
    final target = File(
      join(directory.path, 'core-${++_stagedPathId}-${basename(path)}'),
    );
    try {
      final content = await source.readAsString();
      final rewritten = _rewritePathText(content);
      if (rewritten != content) {
        await target.safeWriteAsString(rewritten);
      } else {
        await source.copy(target.path);
      }
    } on FormatException {
      await source.copy(target.path);
    }
    staged.add(target);
    return target.path;
  }

  static String _canonicalPath(String path) =>
      path.startsWith('/private/') ? path.substring('/private'.length) : path;

  static bool _isWithin(String path, String home) {
    final canonicalPath = _canonicalPath(path);
    final canonicalHome = _canonicalPath(home);
    return canonicalPath == canonicalHome ||
        canonicalPath.startsWith('$canonicalHome/');
  }

  Future<Object?> _handleServiceCall(MethodCall call) async {
    switch (call.method) {
      case 'event':
        final arguments = call.arguments;
        final decoded = switch (arguments) {
          final Uint8List bytes => _decodeUtf8Json(bytes),
          final String text => json.decode(text),
          _ => null,
        };
        if (decoded is Map) {
          final methodCall = CoreMethodCall.fromJson(
            Map<String, Object?>.from(decoded),
          );
          for (final event in coreEventsFromData(methodCall.arguments)) {
            coreEventManager.sendEvent(event);
          }
        }
        return null;
      case 'stopped':
        if (_connectedCompleter.isCompleted && !_expectedStop) {
          _connectedCompleter = Completer<bool>();
          _wantsSession = false;
          _initForwarded = false;
          final arguments = call.arguments;
          final message = arguments is Map
              ? arguments['message'] as String?
              : null;
          coreEventManager.sendEvent(
            CoreEvent(
              type: CoreEventType.crash,
              data: message ?? 'iOS VPN tunnel stopped',
            ),
          );
        }
        return null;
      default:
        throw MissingPluginException();
    }
  }

  Future<String> _prepareGroupHome() async {
    _sandboxHome ??= await appPath.homeDirPath;
    final cached = _groupHome;
    if (cached != null) {
      return cached;
    }
    final String? path;
    try {
      path = await _serviceChannel.invokeMethod<String>('appGroupPath');
    } on MissingPluginException {
      throw StateError('iOS app group is not available on this platform');
    }
    if (path == null || path.isEmpty) {
      throw StateError(
        'iOS app group container is unavailable; '
        'check the group.com.getbesthubs.vpn entitlement',
      );
    }
    await Directory(path).create(recursive: true);
    registerCoreSpillHome(path);
    return _groupHome = path;
  }

  Object? _normalizeArguments(Object? arguments) {
    final sandboxHome = _sandboxHome;
    final groupHome = _groupHome;
    if (arguments == null ||
        sandboxHome == null ||
        groupHome == null ||
        sandboxHome == groupHome) {
      return arguments;
    }
    return _rewritePaths(json.decode(json.encode(arguments)));
  }

  Object? _rewritePaths(Object? value) {
    return switch (value) {
      final String text => _rewritePathText(text),
      final Map map => {
        for (final entry in map.entries) entry.key: _rewritePaths(entry.value),
      },
      final List list => [for (final item in list) _rewritePaths(item)],
      _ => value,
    };
  }

  /// The built config reaches the tunnel as YAML text (the setup overlay
  /// or config.yaml), with provider paths embedded mid-document, so a
  /// whole-string prefix match leaves sandbox paths behind and mihomo's
  /// SAFE_PATHS check rejects them in the extension, where only the app
  /// group home is allowed. Rewrite every occurrence, including the
  /// /private-prefixed spelling of the sandbox home.
  String _rewritePathText(String text) {
    final sandboxHome = _sandboxHome;
    final groupHome = _groupHome;
    if (sandboxHome == null || groupHome == null || sandboxHome == groupHome) {
      return text;
    }
    var result = text.replaceAll('$sandboxHome/', '$groupHome/');
    if (result == sandboxHome) {
      result = groupHome;
    }
    if (!sandboxHome.startsWith('/private/')) {
      result = result.replaceAll('/private$sandboxHome/', '$groupHome/');
      if (result == '/private$sandboxHome') {
        result = groupHome;
      }
    }
    return result;
  }

  Future<void> _persistParams({Object? init, Object? setup}) async {
    final groupHome = _groupHome;
    if (groupHome == null) {
      return;
    }
    final file = File(join(groupHome, _paramsFileName));
    var params = <String, Object?>{};
    try {
      final decoded = json.decode(await file.readAsString());
      if (decoded is Map) {
        params = Map<String, Object?>.from(decoded);
      }
    } on FileSystemException catch (_) {
    } on FormatException catch (_) {}
    if (init != null) {
      params['init'] = init;
    }
    if (setup != null) {
      params['setup'] = setup;
    }
    await file.safeWriteAsString(json.encode(params));
  }

  /// Geo rules run as per-category .mrs rule sets from the BestHubs
  /// mirror (the core converts GEOSITE/GEOIP before parsing), so the
  /// extension never builds a GEOSITE matcher. Prefetch the CN sets
  /// here, in the app process, straight into the app group home the
  /// extension reads, so the provider loads from cache instead of
  /// fetching during tunnel setup. The download must go direct: the
  /// system proxy settings can still point at a previous core's
  /// localhost mixed port, which refuses connections once that core
  /// is down. Best effort: a failed fetch leaves the .cn suffix
  /// fallback and the provider's own update loop.
  Future<void> _ensureRuleSets() async {
    if (!system.isIOS) {
      return;
    }
    final groupHome = _groupHome;
    if (groupHome == null) {
      return;
    }
    const ruleSets = ['geosite-cn', 'geoip-cn'];
    for (final name in ruleSets) {
      final kind = name.split('-').first;
      final file = File(join(groupHome, 'ruleset', '$name.mrs'));
      try {
        final stat = await file.stat();
        final fresh =
            stat.type != FileSystemEntityType.notFound &&
            stat.size > 0 &&
            DateTime.now().difference(stat.modified) < const Duration(days: 2);
        if (fresh) {
          continue;
        }
        final client = HttpClient()
          ..connectionTimeout = const Duration(seconds: 8)
          ..findProxy = (_) => 'DIRECT';
        try {
          final request = await client.getUrl(
            Uri.parse('https://aaa.getbesthubs.com/ruleset/geo/$kind/cn.mrs'),
          );
          final response = await request.close().timeout(
            const Duration(seconds: 15),
          );
          if (response.statusCode != HttpStatus.ok) {
            continue;
          }
          final bytes = await response.fold<List<int>>(
            [],
            (all, chunk) => all..addAll(chunk),
          );
          if (bytes.length < 4) {
            continue;
          }
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes, flush: true);
        } finally {
          client.close(force: true);
        }
      } catch (error) {
        commonPrint.log(
          'Unable to prefetch rule set $name: $error',
          logLevel: LogLevel.warning,
        );
      }
    }
  }

  /// Without a base overlay the built config is the sandbox config.yaml;
  /// the tunnel reads it from the app group, so copy it over while the
  /// Core is not running to write it there itself.
  Future<void> _syncBuiltConfig() async {
    final sandboxHome = _sandboxHome;
    final groupHome = _groupHome;
    if (sandboxHome == null || groupHome == null) {
      return;
    }
    final source = File(join(sandboxHome, 'config.yaml'));
    if (await source.exists()) {
      final content = _rewritePathText(await source.readAsString());
      await File(join(groupHome, 'config.yaml')).safeWriteAsString(content);
    }
  }

  Future<void> _syncHomeFiles() async {
    final sandboxHome = _sandboxHome;
    final groupHome = _groupHome;
    if (sandboxHome == null || groupHome == null || sandboxHome == groupHome) {
      return;
    }
    try {
      final source = Directory(sandboxHome);
      if (!await source.exists()) {
        return;
      }
      await for (final entity in source.list()) {
        final name = basename(entity.path);
        if (entity is File && !_unsyncedFiles.contains(name)) {
          await _syncFile(entity, File(join(groupHome, name)));
        } else if (entity is Directory &&
            (name == profilesDirectoryName ||
                name == providersDirectoryName ||
                name == mitmDirectoryName ||
                name == 'scripts' ||
                name == 'ruleset')) {
          await _syncDirectory(entity, Directory(join(groupHome, name)));
        }
      }
    } catch (error) {
      commonPrint.log(
        'Unable to sync Core home files to the app group: $error',
        logLevel: LogLevel.warning,
      );
    }
  }

  Future<void> _syncDirectory(Directory source, Directory target) async {
    await target.create(recursive: true);
    await for (final entity in source.list(recursive: true)) {
      if (entity is! File) {
        continue;
      }
      final relativePath = relative(entity.path, from: source.path);
      await _syncFile(entity, File(join(target.path, relativePath)));
    }
  }

  /// Text configs can embed sandbox-absolute provider paths; the copies
  /// in the app group must name group paths or the extension's
  /// SAFE_PATHS check rejects them. Binary payloads copy verbatim.
  Future<void> _syncFile(File source, File target) async {
    const textExtensions = {'.yaml', '.yml', '.json', '.txt', '.js'};
    if (!textExtensions.contains(extension(source.path).toLowerCase())) {
      await _copyIfChanged(source, target);
      return;
    }
    final String content;
    try {
      content = _rewritePathText(await source.readAsString());
    } on FormatException {
      await _copyIfChanged(source, target);
      return;
    }
    if (await target.exists() && await target.readAsString() == content) {
      return;
    }
    await target.parent.create(recursive: true);
    await target.safeWriteAsString(content);
  }

  Future<void> _copyIfChanged(File source, File target) async {
    final sourceStat = await source.stat();
    final targetStat = await target.stat();
    if (targetStat.type != FileSystemEntityType.notFound &&
        targetStat.size == sourceStat.size &&
        !targetStat.modified.isBefore(sourceStat.modified)) {
      return;
    }
    await target.parent.create(recursive: true);
    await source.copy(target.path);
  }
}

CoreIOS? get coreIOS => system.isIOS ? CoreIOS() : null;
