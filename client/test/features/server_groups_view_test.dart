import 'package:shtong/common/common.dart';
import 'package:shtong/features/xboard/ai_common.dart';
import 'package:shtong/features/xboard/openhubs_home_page.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/server_groups_view.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/state.dart';
import 'package:shtong/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/preferences.dart';
import '../helpers/test_app.dart';

const _payload = XboardServerGroups(
  groups: [
    XboardServerGroup(
      id: 2,
      name: 'kaisheng',
      nodeCount: 2,
      selected: true,
      nodes: [
        XboardServerGroupNode(id: 11, name: 'Tokyo 01', selected: true),
        XboardServerGroupNode(id: 12, name: 'HK 01', selected: true),
      ],
    ),
    XboardServerGroup(
      id: 4,
      name: 'Family',
      nodeCount: 1,
      nodes: [XboardServerGroupNode(id: 21, name: 'Osaka 01')],
    ),
  ],
  selected: [2],
  selectedNodeIds: [11, 12],
);

class _FakeXboard extends Xboard {
  _FakeXboard(this.preset);

  final XboardState preset;
  final calls = <String>[];
  List<int>? savedGroupIds;
  List<int>? savedNodeIds;
  var savedNodeIdsSet = false;
  var failFetch = false;
  var failSync = false;

  @override
  XboardState build() => preset;

  @override
  Future<void> init() async {}

  @override
  void prewarmAiConnection() {}

  @override
  Future<void> refreshAiOverview() async {}

  @override
  Future<XboardServerGroups> fetchServerGroups({bool force = false}) async {
    calls.add('groups');
    if (failFetch) throw Exception('offline');
    state = state.copyWith(serverGroups: _payload);
    return _payload;
  }

  @override
  Future<void> syncAccount({bool importProfile = true}) async {
    calls.add('sync');
    if (failSync) throw Exception('offline');
  }

  @override
  Future<({List<int> selected, List<int> selectedNodeIds, bool refreshed})>
  saveServerGroups(List<int> groupIds, {List<int>? nodeIds}) async {
    savedGroupIds = groupIds;
    savedNodeIds = nodeIds;
    savedNodeIdsSet = true;
    return (
      selected: groupIds,
      selectedNodeIds: nodeIds ?? const [11, 12, 21],
      refreshed: true,
    );
  }
}

void main() {
  group('server groups view', () {
    Future<_FakeXboard> pump(WidgetTester tester) async {
      await mockPreferences();
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fake = _FakeXboard(
        const XboardState(authed: true, initialized: true),
      );
      final container = ProviderContainer(
        overrides: [xboardProvider.overrideWith(() => fake)],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(
            locale: Locale('en'),
            child: XboardServerGroupsView(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      return fake;
    }

    testWidgets('expands picked group nodes, select all, partial save', (
      tester,
    ) async {
      final fake = await pump(tester);
      expect(find.text('kaisheng'), findsOneWidget);
      expect(find.text('Tokyo 01'), findsOneWidget);
      expect(find.text('HK 01'), findsOneWidget);
      expect(find.text('Osaka 01'), findsNothing);
      expect(find.byType(Checkbox), findsNWidgets(4));
      expect(find.text('Select all'), findsOneWidget);

      await tester.tap(find.text('Family'));
      await tester.pump();
      expect(find.text('Osaka 01'), findsOneWidget);

      await tester.tap(find.text('Select all'));
      await tester.pump();
      expect(find.text('Deselect all'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(fake.savedGroupIds, [2, 4]);
      expect(fake.savedNodeIdsSet, isTrue);
      expect(fake.savedNodeIds, isNull);

      await tester.tap(find.text('HK 01'));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(fake.savedGroupIds, [2, 4]);
      expect(fake.savedNodeIds, [11, 21]);
    });
  });

  group('login node sync', () {
    _FakeXboard fakeWithOldNodes() => _FakeXboard(
      const XboardState(
        authed: true,
        initialized: true,
        servers: [XboardNode(id: 1, name: 'Old 01')],
      ),
    );

    test('pulls groups then refreshes the subscription', () async {
      loadAppLocalizations(const Locale('en'));
      final fake = fakeWithOldNodes();
      final container = ProviderContainer(
        overrides: [xboardProvider.overrideWith(() => fake)],
      );
      addTearDown(container.dispose);
      await container
          .read(xboardProvider.notifier)
          .syncSelectedNodesAfterLogin();
      expect(fake.calls, ['groups', 'sync']);
      expect(container.read(xboardProvider).syncError, isNull);
    });

    test('failed refresh keeps old nodes with a plain message', () async {
      loadAppLocalizations(const Locale('en'));
      final fake = fakeWithOldNodes()..failSync = true;
      final container = ProviderContainer(
        overrides: [xboardProvider.overrideWith(() => fake)],
      );
      addTearDown(container.dispose);
      await container
          .read(xboardProvider.notifier)
          .syncSelectedNodesAfterLogin();
      final state = container.read(xboardProvider);
      expect(state.servers.single.name, 'Old 01');
      expect(state.syncError, contains('已保留上次数据'));
    });

    test('failed groups pull alone stays quiet when refresh lands', () async {
      loadAppLocalizations(const Locale('en'));
      final fake = fakeWithOldNodes()..failFetch = true;
      final container = ProviderContainer(
        overrides: [xboardProvider.overrideWith(() => fake)],
      );
      addTearDown(container.dispose);
      await container
          .read(xboardProvider.notifier)
          .syncSelectedNodesAfterLogin();
      expect(fake.calls, ['groups', 'sync']);
      expect(container.read(xboardProvider).syncError, isNull);
    });
  });

  group('ai text size', () {
    test('one size smaller: 17pt body lands on 16pt', () {
      expect(aiTextScaleFactor, 16 / 17);
      expect(17 * aiTextScaleFactor, 16);
      expect(16.5 * aiTextScaleFactor, closeTo(15.53, 0.01));
    });

    testWidgets('AI page text scaler is 16/17 of the system one', (
      tester,
    ) async {
      await mockPreferences();
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fake = _FakeXboard(const XboardState(initialized: true));
      final container = ProviderContainer(
        overrides: [xboardProvider.overrideWith(() => fake)],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(locale: Locale('en'), child: OpenHubsHomePage()),
        ),
      );
      await tester.pump();
      final element = tester.element(find.textContaining('Sign in'));
      final scaler = MediaQuery.textScalerOf(element);
      expect(scaler.scale(17), closeTo(16, 0.001));
      expect(scaler.scale(16.5), closeTo(15.53, 0.01));
    });
  });
}
