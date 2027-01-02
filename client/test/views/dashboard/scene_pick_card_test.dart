import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/quick_connect/scenario.dart';
import 'package:shtong/features/quick_connect/scene_pick.dart';
import 'package:shtong/features/quick_connect/state.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/state.dart';
import 'package:shtong/views/dashboard/widgets/scene_pick.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/preferences.dart';
import '../../helpers/test_app.dart';
import '../../helpers/test_profiles.dart';

class _FakeXboard extends Xboard {
  _FakeXboard(this.preset);

  final XboardState preset;

  @override
  XboardState build() => preset;

  @override
  Future<void> init() async {}
}

class _FakeScenePick extends ScenePickNotifier {
  final calls = <(OverseasScenario, AiApp?)>[];

  @override
  ScenePickState build() => const ScenePickState();

  @override
  Future<ScenePickState> apply(
    OverseasScenario scenario, {
    AiApp? app,
    bool forceAuto = false,
    int? maxCandidates,
  }) async {
    calls.add((scenario, app));
    ref.read(overseasScenarioProvider.notifier).select(scenario.canonical);
    if (app != null) ref.read(aiAppProvider.notifier).select(app);
    return state;
  }
}

void main() {
  late _FakeScenePick scenePick;

  Future<void> pumpCard(
    WidgetTester tester, {
    required XboardState state,
    List<Group> groups = const [],
  }) async {
    scenePick = _FakeScenePick();
    final container = ProviderContainer(
      overrides: [
        xboardProvider.overrideWith(() => _FakeXboard(state)),
        groupsProvider.overrideWithValue(groups),
        selectedMapProvider.overrideWithValue(const {}),
        delayDataSourceProvider.overrideWithValue(const {}),
        profilesProvider.overrideWith(TestProfiles.new),
        scenePickProvider.overrideWith(() => scenePick),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(
          locale: Locale('zh'),
          child: SingleChildScrollView(
            child: SizedBox(width: 400, child: ScenePickCard()),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('signed out shows the login guide and inert chips', (
    tester,
  ) async {
    await mockPreferences({'overseasScenario': 'general'});
    await pumpCard(tester, state: const XboardState(initialized: true));

    expect(find.text('场景一键优选'), findsOneWidget);
    expect(find.text('登录后使用场景优选'), findsOneWidget);
    expect(find.text('注册 / 登录'), findsOneWidget);
    expect(find.text('普通跨境'), findsOneWidget);
    expect(find.text('办公社交'), findsOneWidget);
    expect(find.text('智能分流'), findsNothing);
    expect(find.text('全局代理'), findsNothing);
    expect(find.text('AI 应用'), findsOneWidget);

    await tester.tap(find.text('办公社交'));
    await tester.pump();
    expect(scenePick.calls, isEmpty);
  });

  testWidgets('logged in without nodes guides to sync, not a shop', (
    tester,
  ) async {
    await mockPreferences({'overseasScenario': 'general'});
    await pumpCard(
      tester,
      state: const XboardState(initialized: true, authed: true),
    );

    expect(find.text('去购买套餐'), findsNothing);
    expect(find.text('立即同步'), findsWidgets);
  });

  testWidgets('scene and AI app taps run the shared pick', (tester) async {
    await mockPreferences({'overseasScenario': 'ai', 'aiApp': 'general'});
    await pumpCard(
      tester,
      state: const XboardState(
        initialized: true,
        authed: true,
        subscribe: XboardSubscribe(plan: XboardPlan(id: 1, name: 'Pro')),
        servers: [XboardNode(id: 1, name: 'US 01', isOnline: true)],
      ),
      groups: const [
        Group(
          type: GroupType.Selector,
          name: 'AI应用',
          now: 'US 01',
          all: [Proxy(name: 'US 01', type: 'ss')],
        ),
      ],
    );

    // 完善方案3第5项：默认办公社交，先点 AI应用 才出 AI 子项.
    await tester.tap(find.text('AI 应用'));
    await tester.pump();
    expect(find.text('通用 AI'), findsOneWidget);
    expect(find.text('ChatGPT'), findsOneWidget);
    // Plan6 item 4: no idle 一键优选 button; the scene chips are the pick.
    expect(find.text('一键优选'), findsNothing);

    await tester.tap(find.text('ChatGPT'));
    await tester.pump();
    expect(scenePick.calls.last, (OverseasScenario.ai, AiApp.chatgpt));

    await tester.tap(find.text('办公社交'));
    await tester.pump();
    expect(scenePick.calls.last, (OverseasScenario.work, null));
    expect(find.text('流媒体'), findsNothing);
    expect(find.text('社交通讯'), findsNothing);
  });
}
