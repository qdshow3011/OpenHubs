import 'package:shtong/bootstrap.dart';
import 'package:shtong/common/common.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:riverpod/riverpod.dart';

final _packageInfo = PackageInfo(
  appName: 'Shtong',
  packageName: 'io.shtong.app',
  version: '1.2.3',
  buildNumber: '1',
);

class _FailingSystemAction extends SystemAction {
  @override
  Future<void> updateTray() => throw StateError('tray unavailable');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;

  setUpAll(() {
    globalState.packageInfo = _packageInfo;
  });

  setUp(() {
    container = ProviderContainer();
    globalState.container = container;
  });

  tearDown(() {
    container.dispose();
    globalState.isAttach = false;
    globalState.appEnv = 'pre';
  });

  void setGlobalUa(String value) {
    container
        .read(patchClashConfigProvider.notifier)
        .update((state) => state.copyWith(globalUa: value));
  }

  group('user agent', () {
    test('falls back to the package user agent when none is configured', () {
      setGlobalUa('');

      expect(globalState.ua, _packageInfo.ua);
      expect(globalState.ua, contains('Shtong/v1.2.3'));
    });

    test('prefers the configured global user agent', () {
      setGlobalUa('custom-agent/1.0');

      expect(globalState.ua, 'custom-agent/1.0');
    });

    test('treats a blank configured user agent as unset', () {
      setGlobalUa('   ');

      expect(globalState.ua, _packageInfo.ua);
    });
  });

  group('attach', () {
    test('an already attached app never re-runs startup', () async {
      globalState.isAttach = true;

      await bootstrap.attach();

      expect(globalState.isAttach, isTrue);
      expect(
        container.read(initProvider),
        isFalse,
        reason: 'startup must not have run a second time',
      );
    });

    test('a launch init failure still marks the app attached', () async {
      container.dispose();
      container = ProviderContainer(
        overrides: [
          systemActionProvider.overrideWith(_FailingSystemAction.new),
        ],
      );
      globalState.container = container;
      globalState.isAttach = false;

      await bootstrap.attach();

      expect(globalState.isAttach, isTrue);
      expect(container.read(initProvider), isTrue);
    });
  });

  group('app environment', () {
    test('only the stable channel is not a prerelease', () {
      globalState.appEnv = 'stable';
      expect(globalState.isPre, isFalse);

      globalState.appEnv = 'pre';
      expect(globalState.isPre, isTrue);

      globalState.appEnv = 'dev';
      expect(globalState.isPre, isTrue);
      expect(globalState.canCrashCore, isTrue);
    });
  });

  group('canCrashCoreFor', () {
    test('allows a forced Core crash in debug and on the dev channel', () {
      expect(
        GlobalState.canCrashCoreFor(isDebug: true, appEnv: 'stable'),
        isTrue,
      );
      expect(
        GlobalState.canCrashCoreFor(isDebug: false, appEnv: 'dev'),
        isTrue,
      );
    });

    test('never allows a forced Core crash in a release build', () {
      expect(
        GlobalState.canCrashCoreFor(isDebug: false, appEnv: 'stable'),
        isFalse,
      );
      expect(
        GlobalState.canCrashCoreFor(isDebug: false, appEnv: 'pre'),
        isFalse,
      );
    });
  });
}
