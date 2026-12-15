import 'dart:convert';
import 'dart:io';

import 'package:shtong/common/common.dart';
import 'package:shtong/core/event.dart';
import 'package:shtong/core/ios.dart';
import 'package:shtong/core/method.dart';
import 'package:shtong/core/spill.dart';
import 'package:shtong/models/models.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';

import '../helpers/app_paths.dart';

class _Listener with CoreEventListener {
  final loaded = <String>[];
  final crashes = <String>[];

  @override
  void onLoaded(String providerName) {
    loaded.add(providerName);
  }

  @override
  void onCrash(String message) {
    crashes.add(message);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const coreChannel = MethodChannel('io.shtong.app/core');
  const serviceChannel = MethodChannel('io.shtong.app/service');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Directory sandbox;
  late Directory group;
  late CoreIOS core;
  late List<String> serviceCalls;
  late List<bool> captureCalls;
  late List<Map<String, Object?>> coreCalls;
  late Object? Function(Map<String, Object?> call) coreResponder;
  late Exception? startError;
  late String tunnelStatus;

  Uint8List encodeResponse(Map<String, Object?> call, Object? result) {
    return Uint8List.fromList(
      utf8.encode(json.encode({'id': call['id'], 'result': result})),
    );
  }

  setUp(() async {
    sandbox = await Directory.systemTemp.createTemp('shtong-ios-sandbox');
    group = await Directory.systemTemp.createTemp('shtong-ios-group');
    await useAppPaths(sandbox);
    serviceCalls = [];
    captureCalls = [];
    coreCalls = [];
    startError = null;
    coreResponder = (call) => encodeResponse(call, null);
    tunnelStatus = 'disconnected';
    messenger.setMockMethodCallHandler(serviceChannel, (call) async {
      serviceCalls.add(call.method);
      switch (call.method) {
        case 'status':
          return tunnelStatus;
        case 'appGroupPath':
          return group.path;
        case 'start':
          if (startError case final error?) {
            throw error;
          }
          return true;
        case 'stop':
          return true;
        case 'setCapture':
          captureCalls.add(call.arguments as bool);
          return true;
        default:
          throw MissingPluginException();
      }
    });
    messenger.setMockMethodCallHandler(coreChannel, (call) async {
      final decoded = Map<String, Object?>.from(
        json.decode(call.arguments as String) as Map,
      );
      coreCalls.add(decoded);
      return coreResponder(decoded);
    });
    core = CoreIOS.scoped();
  });

  tearDown(() async {
    await core.close();
    messenger.setMockMethodCallHandler(coreChannel, null);
    messenger.setMockMethodCallHandler(serviceChannel, null);
    clearCoreSpillHomes();
    await sandbox.delete(recursive: true);
    await group.delete(recursive: true);
  });

  test('invokeMethod before start answers core_unavailable', () async {
    await expectLater(
      core.invokeMethod(method: CoreMethod.proxyList),
      throwsA(
        isA<CoreMethodException>()
            .having((error) => error.code, 'code', 'core_unavailable')
            // No internal wire name in the user-facing message.
            .having(
              (error) => error.message,
              'message',
              isNot(contains('proxy.list')),
            ),
      ),
    );
    expect(coreCalls, isEmpty);
  });

  test('invokeMethod adopts a tunnel that is already running', () async {
    // App relaunched over a live VPN (or a missed stop event): the
    // Dart session never started, but the tunnel is up and traffic
    // flows, so calls must go through instead of reporting the core
    // as unstarted (方案七第8、9项).
    tunnelStatus = 'connected';
    coreResponder = (call) => encodeResponse(call, {'ok': true});
    final result = await core.invokeMethod(method: CoreMethod.configUpdate);
    expect(result, {'ok': true});
    expect(coreCalls.single['method'], 'config.update');
    expect(serviceCalls, contains('status'));
  });

  test('start failure shows plain language only', () async {
    startError = PlatformException(
      code: 'core_unavailable',
      message: 'Mobile framework is not linked',
    );
    await expectLater(
      core.start(),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'VPN连接失败，请重试',
        ),
      ),
    );
  });

  test('invokeMethod forwards the envelope and unwraps the result', () async {
    await core.start();
    coreResponder = (call) => encodeResponse(call, {'ok': true});
    final result = await core.invokeMethod(
      method: CoreMethod.proxyList,
      arguments: {'name': 'a'},
    );
    expect(result, {'ok': true});
    expect(coreCalls.single['method'], 'proxy.list');
    expect(coreCalls.single['arguments'], {'name': 'a'});
  });

  test('a core error envelope keeps its code', () async {
    await core.start();
    coreResponder = (call) => Uint8List.fromList(
      utf8.encode(
        json.encode({
          'id': call['id'],
          'error': {'code': 'config_rejected', 'message': 'bad profile'},
        }),
      ),
    );
    await expectLater(
      core.invokeMethod(method: CoreMethod.configSetup),
      throwsA(
        isA<CoreMethodException>().having(
          (error) => error.code,
          'code',
          'config_rejected',
        ),
      ),
    );
  });

  test('a native core_unavailable stays core_unavailable', () async {
    await core.start();
    messenger.setMockMethodCallHandler(coreChannel, (call) async {
      throw PlatformException(
        code: 'core_unavailable',
        message: 'tunnel is not running',
      );
    });
    await expectLater(
      core.invokeMethod(method: CoreMethod.proxyList),
      throwsA(
        isA<CoreMethodException>().having(
          (error) => error.code,
          'code',
          'core_unavailable',
        ),
      ),
    );
  });

  test('init rewrites home to the app group and syncs profile files', () async {
    final profile = File(join(sandbox.path, 'profiles', '1.yaml'));
    await profile.parent.create(recursive: true);
    await profile.writeAsString('proxies: []');
    await File(join(sandbox.path, MMDB)).writeAsString('geo');
    await core.start();
    await core.init(InitParams(homeDir: sandbox.path, version: 17));
    final arguments = coreCalls.single['arguments'] as Map;
    expect(arguments['home-dir'], group.path);
    expect(arguments['version'], 17);
    expect(
      await File(join(group.path, 'profiles', '1.yaml')).readAsString(),
      'proxies: []',
    );
    expect(await File(join(group.path, MMDB)).exists(), isTrue);
    final params =
        json.decode(
              await File(join(group.path, 'setup-params.json')).readAsString(),
            )
            as Map;
    expect((params['init'] as Map)['home-dir'], group.path);
  });

  test('setupConfig rewrites the profile path and persists params', () async {
    await core.start();
    await core.init(InitParams(homeDir: sandbox.path, version: 17));
    coreCalls.clear();
    await core.setupConfig(
      SetupParams(
        base: SetupBase(
          path: join(sandbox.path, 'profiles', '1.yaml'),
          overlay: '{}',
        ),
        selectedMap: const {},
        options: const CoreOptions(testUrl: defaultTestUrl),
      ),
    );
    final arguments = coreCalls.single['arguments'] as Map;
    expect(
      (arguments['base'] as Map)['path'],
      join(group.path, 'profiles', '1.yaml'),
    );
    final params =
        json.decode(
              await File(join(group.path, 'setup-params.json')).readAsString(),
            )
            as Map;
    expect(
      ((params['setup'] as Map)['base'] as Map)['path'],
      join(group.path, 'profiles', '1.yaml'),
    );
    expect((params['init'] as Map)['version'], 17);
  });

  test('setupConfig rewrites sandbox paths embedded in the overlay', () async {
    await core.start();
    await core.init(InitParams(homeDir: sandbox.path, version: 17));
    coreCalls.clear();
    final providerPath = join(
      sandbox.path,
      'profiles',
      'providers',
      '1',
      'rules',
      'abc',
    );
    await core.setupConfig(
      SetupParams(
        base: SetupBase(
          path: join(sandbox.path, 'profiles', '1.yaml'),
          overlay: 'rule-providers:\n  cn:\n    path: $providerPath\n',
        ),
        selectedMap: const {},
        options: const CoreOptions(testUrl: defaultTestUrl),
      ),
    );
    final arguments = coreCalls.single['arguments'] as Map;
    final overlay = (arguments['base'] as Map)['overlay'] as String;
    expect(overlay, contains(join(group.path, 'profiles', 'providers')));
    expect(overlay, isNot(contains(sandbox.path)));
    final params =
        json.decode(
              await File(join(group.path, 'setup-params.json')).readAsString(),
            )
            as Map;
    final persisted =
        ((params['setup'] as Map)['base'] as Map)['overlay'] as String;
    expect(persisted, isNot(contains(sandbox.path)));
  });

  test('built config and provider files sync into the app group', () async {
    final provider = File(
      join(sandbox.path, 'providers', 'rules', 'cached.mrs'),
    );
    await provider.parent.create(recursive: true);
    await provider.writeAsBytes([1, 2, 3]);
    await File(join(sandbox.path, 'config.yaml')).writeAsString(
      'rule-providers:\n  cn:\n    path: '
      '${join(sandbox.path, 'providers', 'rules', 'cached.mrs')}\n',
    );
    await core.init(InitParams(homeDir: sandbox.path, version: 17));
    await core.setupConfig(
      const SetupParams(
        selectedMap: {},
        options: CoreOptions(testUrl: defaultTestUrl),
      ),
    );
    final built = await File(join(group.path, 'config.yaml')).readAsString();
    expect(built, contains(join(group.path, 'providers', 'rules')));
    expect(built, isNot(contains(sandbox.path)));
    expect(
      await File(
        join(group.path, 'providers', 'rules', 'cached.mrs'),
      ).readAsBytes(),
      [1, 2, 3],
    );
  });

  test('setupConfig while stopped only persists for the next start', () async {
    await core.init(InitParams(homeDir: sandbox.path, version: 17));
    await core.setupConfig(
      const SetupParams(
        selectedMap: {},
        options: CoreOptions(testUrl: defaultTestUrl),
      ),
    );
    expect(coreCalls, isEmpty);
    final params =
        json.decode(
              await File(join(group.path, 'setup-params.json')).readAsString(),
            )
            as Map;
    expect(params['setup'], isNotNull);
  });

  test('listener start and stop flip tunnel capture', () async {
    await core.start();
    await core.startListener();
    await core.stopListener();
    expect(captureCalls, [true, false]);
    expect(coreCalls.map((call) => call['method']), [
      'listener.start',
      'listener.stop',
    ]);
  });

  test('stopListener disconnects the tunnel, not just capture', () async {
    await core.start();
    await core.startListener();
    serviceCalls.clear();
    await core.stopListener();
    expect(captureCalls, [true, false]);
    expect(serviceCalls, contains('stop'));
    await expectLater(
      core.invokeMethod(method: CoreMethod.proxyList),
      throwsA(
        isA<CoreMethodException>().having(
          (error) => error.code,
          'code',
          'core_unavailable',
        ),
      ),
    );
    // Connecting again rebuilds the session from scratch.
    await core.startListener();
    expect(captureCalls, [true, false, true]);
  });

  test('stopListener tolerates a tunnel stopped outside the app', () async {
    messenger.setMockMethodCallHandler(serviceChannel, (call) async {
      switch (call.method) {
        case 'appGroupPath':
          return group.path;
        case 'setCapture':
          throw PlatformException(
            code: 'core_unavailable',
            message: 'tunnel is not running',
          );
        default:
          return true;
      }
    });
    await core.stopListener();
  });

  test('events reach the core event manager', () async {
    final listener = _Listener();
    coreEventManager.addListener(listener);
    addTearDown(() => coreEventManager.removeListener(listener));
    await core.start();
    final payload = Uint8List.fromList(
      utf8.encode(
        json.encode({
          'method': 'message',
          'arguments': [
            {'type': 'loaded', 'data': 'provider-a'},
          ],
        }),
      ),
    );
    await messenger.handlePlatformMessage(
      'io.shtong.app/service',
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('event', payload),
      ),
      (_) {},
    );
    await Future<void>.delayed(Duration.zero);
    expect(listener.loaded, ['provider-a']);
  });

  test('an unexpected stop crashes the session and closes the core', () async {
    final listener = _Listener();
    coreEventManager.addListener(listener);
    addTearDown(() => coreEventManager.removeListener(listener));
    await core.start();
    await messenger.handlePlatformMessage(
      'io.shtong.app/service',
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('stopped', {'message': 'tunnel went away'}),
      ),
      (_) {},
    );
    await Future<void>.delayed(Duration.zero);
    expect(listener.crashes, ['tunnel went away']);
    await expectLater(
      core.invokeMethod(method: CoreMethod.proxyList),
      throwsA(
        isA<CoreMethodException>().having(
          (error) => error.code,
          'code',
          'core_unavailable',
        ),
      ),
    );
  });

  test('a caches path is staged into the app group for the core', () async {
    // A subscription download lands in Library/Caches, outside both
    // the sandbox home the sync covers and the app group the tunnel
    // reads: while connected, validate/decrypt/convert must receive
    // a copy inside the group, not the caches path the extension
    // cannot open (operation not permitted).
    await core.start();
    await core.init(InitParams(homeDir: sandbox.path, version: 17));
    final caches = await Directory.systemTemp.createTemp('shtong-ios-caches');
    addTearDown(() => caches.delete(recursive: true));
    final tempFile = File(join(caches.path, 'temp123'));
    await tempFile.writeAsString('proxies: []');
    final seen = <String, (String, bool, String)>{};
    coreResponder = (call) {
      final path = (call['arguments'] as Map)['path'] as String;
      seen[call['method'] as String] = (
        path,
        File(path).existsSync(),
        File(path).readAsStringSync(),
      );
      return encodeResponse(
        call,
        call['method'] == 'config.decrypt'
            ? 'proxies: []'
            : call['method'] == 'proxy.convert'
            ? const []
            : null,
      );
    };
    await core.validateConfig(tempFile.path);
    await core.decryptConfig(tempFile.path, 'key');
    await core.convertProxies(tempFile.path);
    expect(seen.keys, ['config.validate', 'config.decrypt', 'proxy.convert']);
    for (final (path, exists, content) in seen.values) {
      expect(path, startsWith(join(group.path, 'temp')));
      expect(exists, isTrue);
      expect(content, 'proxies: []');
      // The staged copy is cleaned up once the call answers.
      expect(await File(path).exists(), isFalse);
    }
    expect(await tempFile.exists(), isTrue);
  });

  test('a sandbox path outside the synced dirs is ensured in group', () async {
    await core.start();
    await core.init(InitParams(homeDir: sandbox.path, version: 17));
    final source = File(join(sandbox.path, 'other', 'x.yaml'));
    await source.parent.create(recursive: true);
    await source.writeAsString('proxies: []');
    String? seenPath;
    coreResponder = (call) {
      seenPath = (call['arguments'] as Map)['path'] as String;
      return encodeResponse(call, null);
    };
    await core.validateConfig(source.path);
    expect(seenPath, join(group.path, 'other', 'x.yaml'));
    expect(await File(seenPath!).readAsString(), 'proxies: []');
  });

  test('close is terminal and idempotent', () async {
    await core.start();
    await core.close();
    await core.close();
    expect(serviceCalls.where((call) => call == 'stop'), hasLength(1));
    await expectLater(core.start(), throwsStateError);
  });
}
