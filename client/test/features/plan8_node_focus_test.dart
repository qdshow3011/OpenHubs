import 'package:shtong/common/common.dart';
import 'package:shtong/core/controller.dart';
import 'package:shtong/core/interface.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/quick_connect/node_override.dart';
import 'package:shtong/features/quick_connect/scenario.dart';
import 'package:shtong/features/quick_connect/scene_pick.dart';
import 'package:shtong/features/quick_connect/state.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/providers/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:riverpod/riverpod.dart';

import '../helpers/preferences.dart';
import '../helpers/test_profiles.dart';

class _MockCore extends Mock implements CoreHandlerInterface {}

class _FakeXboard extends Xboard {
  @override
  XboardState build() => const XboardState(initialized: true);

  @override
  Future<void> init() async {}
}

const _groups = [
  Group(
    type: GroupType.Selector,
    name: 'Proxy',
    now: 'US 01',
    all: [
      Proxy(name: 'CH 01', type: 'ss'),
      Proxy(name: 'US 01', type: 'ss'),
    ],
  ),
  Group(
    type: GroupType.Selector,
    name: 'GLOBAL',
    now: 'Proxy',
    all: [
      Proxy(name: 'Proxy', type: 'Selector'),
      Proxy(name: 'CH 01', type: 'ss'),
      Proxy(name: 'US 01', type: 'ss'),
    ],
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('node overrides （方案八第7项）', () {
    test('encode/decode round-trips and junk decodes empty', () {
      final overrides = {
        'US 01': {'server': 'example.com', 'port': 8443, 'tls': true},
      };
      expect(decodeNodeOverrides(encodeNodeOverrides(overrides)), overrides);
      expect(decodeNodeOverrides(null), isEmpty);
      expect(decodeNodeOverrides('not json'), isEmpty);
      expect(decodeNodeOverrides('[]'), isEmpty);
    });

    test('overlay strips the remark and empty nodes', () {
      expect(
        nodeOverridesForOverlay({
          'US 01': {'server': 'example.com', nodeRemarkKey: 'note'},
          'CH 01': {nodeRemarkKey: 'only a remark'},
        }),
        {
          'US 01': {'server': 'example.com'},
        },
      );
      expect(nodeOverridesForOverlay(const {}), isNull);
    });

    test('apply merges nested options and null removes a field', () {
      final proxies = <dynamic>[
        {
          'name': 'US 01',
          'type': 'vless',
          'server': 'old.example.com',
          'network': 'ws',
          'smux': {'enabled': false, 'max-connections': 4},
        },
        {'name': 'CH 01', 'type': 'ss', 'server': 'ch.example.com'},
      ];
      applyNodeOverridesToProxies(proxies, {
        'US 01': {
          'server': 'new.example.com',
          'network': null,
          'smux': {'enabled': true},
          nodeRemarkKey: 'note',
        },
      });
      final us = proxies[0] as Map;
      expect(us['server'], 'new.example.com');
      expect(us.containsKey('network'), isFalse);
      expect(us['smux'], {'enabled': true, 'max-connections': 4});
      expect(us.containsKey(nodeRemarkKey), isFalse);
      expect((proxies[1] as Map)['server'], 'ch.example.com');
    });

    test('edit fields read uuid as password and save it back as uuid', () {
      final fields = NodeEditFields.fromDefinition({
        'type': 'vless',
        'server': 'example.com',
        'port': 443,
        'uuid': 'abc',
        'network': 'tcp',
        'flow': 'xtls-rprx-vision',
        'tls': true,
        'udp': true,
      });
      expect(fields.password, 'abc');
      expect(fields.passwordKey, 'uuid');
      final override = fields.toOverride();
      expect(override['uuid'], 'abc');
      expect(override.containsKey('password'), isFalse);
      expect(override['port'], 443);
      expect(nodeEditIssue(fields), isNull);
    });

    test('validation names the first bad field', () {
      expect(nodeEditIssue(const NodeEditFields()), 'type');
      expect(nodeEditIssue(const NodeEditFields(type: 'ss')), 'server');
      expect(
        nodeEditIssue(
          const NodeEditFields(type: 'ss', server: 'h', port: '70000'),
        ),
        'port',
      );
      expect(
        nodeEditIssue(
          const NodeEditFields(type: 'ss', server: 'h', port: '8388'),
        ),
        'password',
      );
    });
  });

  group('unique focus （方案八第4–6项）', () {
    late _MockCore core;

    setUpAll(() {
      registerFallbackValue(
        const TestDelayParams(proxyName: 'P', testUrl: 'U', timeout: 0),
      );
      registerFallbackValue(
        const ChangeProxyParams(groupName: 'G', proxyName: 'P'),
      );
    });

    setUp(() async {
      core = _MockCore();
      await mockPreferences();
      when(() => core.testDelay(any())).thenAnswer(
        (invocation) async => Delay(
          name:
              (invocation.positionalArguments[0] as TestDelayParams).proxyName,
          url: 'https://example.com',
          value: 42,
        ),
      );
      when(
        () => core.changeProxy(any()),
      ).thenAnswer((_) async => const ChangeProxyResult(changed: true));
      when(core.resetConnections).thenAnswer((_) async => true);
      when(core.closeConnections).thenAnswer((_) async => true);
    });

    ProviderContainer buildContainer() {
      final container = ProviderContainer(
        overrides: [
          coreHandlerProvider.overrideWithValue(CoreController.scoped(core)),
          xboardProvider.overrideWith(_FakeXboard.new),
          groupsProvider.overrideWithValue(_groups),
          selectedMapProvider.overrideWithValue(const {}),
          delayDataSourceProvider.overrideWithValue(const {}),
          profilesProvider.overrideWith(
            () => TestProfiles([
              const Profile(id: 1, autoUpdateDuration: Duration.zero),
            ]),
          ),
          currentProfileIdProvider.overrideWithBuild((_, _) => 1),
        ],
      );
      addTearDown(() {
        debouncer.cancel((FunctionTag.changeProxy, 'Proxy'));
        debouncer.cancel((FunctionTag.changeProxy, 'GLOBAL'));
        container.dispose();
      });
      return container;
    }

    test(
      'manual pick while disconnected only moves the focus, silently',
      () async {
        final container = buildContainer();
        expect(container.read(isStartProvider), isFalse);

        final result = await container
            .read(scenePickProvider.notifier)
            .applyManual(OverseasScenario.general, 'CH 01');
        await Future<void>.delayed(Duration.zero);

        expect(result.phase, ScenePickPhase.done);
        expect(result.nodeName, 'CH 01');
        // The one focus moved; the tunnel was not started for it and
        // no probe ran against a dead channel （方案八第5项）.
        expect(container.read(focusedNodeProvider), 'CH 01');
        expect(container.read(isStartProvider), isFalse);
        verifyNever(() => core.testDelay(any()));
      },
    );

    test('focus persists across containers', () async {
      final first = buildContainer();
      first.read(focusedNodeProvider.notifier).focus('US 01');
      await Future<void>.delayed(Duration.zero);

      final second = buildContainer();
      expect(
        await second.read(focusedNodeProvider.notifier).ensureLoaded(),
        'US 01',
      );
    });
  });
}
