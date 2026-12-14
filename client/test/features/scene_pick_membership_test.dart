import 'package:shtong/common/common.dart';
import 'package:shtong/core/controller.dart';
import 'package:shtong/core/interface.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/quick_connect/scenario.dart';
import 'package:shtong/features/quick_connect/scene_pick.dart';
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

/// The panel's AI group only carries nodes whose region it recognises;
/// a Swiss node the client ranks eligible is absent from it, and the
/// Core refuses to select a non-member ("proxy not exist").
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
    name: 'AI应用',
    hidden: true,
    now: 'US 01',
    all: [Proxy(name: 'US 01', type: 'ss')],
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
        name: (invocation.positionalArguments[0] as TestDelayParams).proxyName,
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
        delayDataSourceProvider.overrideWithValue(const {
          'https://example.com': {'CH 01': 10, 'US 01': 100},
        }),
        profilesProvider.overrideWith(
          () => TestProfiles([
            const Profile(id: 1, autoUpdateDuration: Duration.zero),
          ]),
        ),
        currentProfileIdProvider.overrideWithBuild((_, _) => 1),
      ],
    );
    addTearDown(() {
      debouncer.cancel((FunctionTag.changeProxy, 'AI应用'));
      container.dispose();
    });
    container.read(runTimeProvider.notifier).value = 1;
    container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
    return container;
  }

  test('auto pick only considers members of the scene group', () async {
    final container = buildContainer();

    final result = await container
        .read(scenePickProvider.notifier)
        .apply(OverseasScenario.ai);

    expect(result.phase, ScenePickPhase.done);
    expect(result.nodeName, 'US 01');
    // The faster Swiss node was never probed for this scene.
    verify(
      () => core.testDelay(
        any(
          that: isA<TestDelayParams>().having(
            (params) => params.proxyName,
            'proxyName',
            'US 01',
          ),
        ),
      ),
    ).called(1);
    verifyNever(
      () => core.testDelay(
        any(
          that: isA<TestDelayParams>().having(
            (params) => params.proxyName,
            'proxyName',
            'CH 01',
          ),
        ),
      ),
    );
  });

  test(
    'manual pick outside the scene group explains instead of switching',
    () async {
      final container = buildContainer();

      final result = await container
          .read(scenePickProvider.notifier)
          .applyManual(OverseasScenario.ai, 'CH 01');

      expect(result.phase, ScenePickPhase.failed);
      expect(result.detail, contains('不在「AI应用」组内'));
      verifyNever(() => core.testDelay(any()));
      verifyNever(() => core.changeProxy(any()));
    },
  );

  test('manual pick commits at once even when its probe fails', () async {
    final container = buildContainer();
    when(() => core.testDelay(any())).thenAnswer(
      (invocation) async => Delay(
        name: (invocation.positionalArguments[0] as TestDelayParams).proxyName,
        url: 'https://example.com',
      ),
    );

    final result = await container
        .read(scenePickProvider.notifier)
        .applyManual(OverseasScenario.ai, 'US 01');

    // 方案七第11项: verification is a background hint, never a gate;
    // no 仍要使用 confirmation parks the pick.
    expect(result.phase, ScenePickPhase.done);
    expect(result.nodeName, 'US 01');
    expect(result.manual, isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(scenePickProvider).phase, ScenePickPhase.done);
    expect(container.read(scenePickProvider).nodeName, 'US 01');
  });
}
