import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/quick_connect/feature_hub.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/quick_connect/state.dart';
import 'package:shtong/features/xboard/api_client.dart';
import 'package:shtong/features/xboard/devices_view.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/nodes_view.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/preferences.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

class _FakeXboard extends Xboard {
  _FakeXboard(this.preset);

  final XboardState preset;
  var refreshDevicesCalls = 0;
  final removedDevices = <String>[];

  @override
  XboardState build() => preset;

  @override
  Future<void> init() async {}

  @override
  Future<void> syncAccount({bool importProfile = true}) async {}

  @override
  Future<void> refreshDevices() async {
    refreshDevicesCalls++;
  }

  @override
  Future<void> removeDevice(String id) async {
    removedDevices.add(id);
  }
}

class _FakeProxyMarks extends ProxyMarksNotifier {
  _FakeProxyMarks(this.preset);

  final ProxyMarks preset;

  @override
  ProxyMarks build() => preset;
}

void main() {
  group('XboardState copyWith', () {
    test('replaces every field and keeps the rest', () {
      const initial = XboardState(syncError: 'boom');
      final next = initial.copyWith(
        baseUrl: 'https://panel.example.com',
        email: 'a@example.com',
        authed: true,
        subscribe: const XboardSubscribe(token: 'tok'),
        userInfo: const XboardUserInfo(email: 'a@example.com'),
        aiKeys: const [XboardAiKey(id: 1, name: 'app')],
        servers: const [XboardNode(id: 1, name: 'Tokyo 01')],
        serversEtag: '"v1"',
        paymentMethods: const [XboardPaymentMethod(id: 1)],
        tickets: const [XboardTicket(id: 4)],
        invite: const XboardInviteInfo(invitedCount: 3),
        vpnUsage: const XboardVpnUsage(today: 3000, cycleUsed: 3000),
        vpnUsageError: 'boom',
        appConfig: const XboardAppConfig(appName: 'Panel'),
        bootstrap: const XboardBootstrap(planName: 'Pro'),
        announcements: const [XboardAnnouncement(id: 7)],
        devices: const [XboardDevice(id: 'dev-1')],
        devicesUnavailable: true,
        lastSyncAt: DateTime(2026),
        busy: true,
        initialized: true,
      );
      expect(next.baseUrl, 'https://panel.example.com');
      expect(next.email, 'a@example.com');
      expect(next.authed, isTrue);
      expect(next.subscribe?.token, 'tok');
      expect(next.userInfo?.email, 'a@example.com');
      expect(next.aiKeys.single.name, 'app');
      expect(next.servers.single.name, 'Tokyo 01');
      expect(next.serversEtag, '"v1"');
      expect(next.paymentMethods.single.id, 1);
      expect(next.tickets.single.id, 4);
      expect(next.invite?.invitedCount, 3);
      expect(next.vpnUsage?.today, 3000);
      expect(next.vpnUsageError, 'boom');
      expect(next.copyWith(clearVpnUsageError: true).vpnUsageError, isNull);
      expect(next.copyWith(vpnUsageError: 'again').vpnUsageError, 'again');
      expect(next.appConfig?.appName, 'Panel');
      expect(next.bootstrap?.planName, 'Pro');
      expect(next.announcements.single.id, 7);
      expect(next.devices.single.id, 'dev-1');
      expect(next.devicesUnavailable, isTrue);
      expect(next.syncError, 'boom');
      expect(next.lastSyncAt, DateTime(2026));
      expect(next.busy, isTrue);
      expect(next.initialized, isTrue);
      expect(next.copyWith(clearSyncError: true).syncError, isNull);
      expect(next.copyWith(syncError: 'again').syncError, 'again');
    });
  });

  group('Xboard notifier without a session', () {
    setUp(() async {
      await mockPreferences({'xboardEmail': 'a@example.com'});
    });

    test('init loads the saved email and preset panel once', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(xboardProvider).baseUrl, defaultPanelBaseUrl);
      await container.read(xboardProvider.notifier).init();
      final state = container.read(xboardProvider);
      expect(state.initialized, isTrue);
      expect(state.email, 'a@example.com');
      expect(state.authed, isFalse);
      await container.read(xboardProvider.notifier).init();
      expect(container.read(xboardProvider).email, 'a@example.com');
    });

    test('setBaseUrl normalizes, resets state and ignores no-ops', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(xboardProvider.notifier);
      await notifier.init();
      await notifier.setBaseUrl(defaultPanelBaseUrl);
      expect(container.read(xboardProvider).email, 'a@example.com');
      await notifier.setBaseUrl('panel.example.com/');
      var state = container.read(xboardProvider);
      expect(state.baseUrl, 'https://panel.example.com');
      expect(state.email, '');
      expect(state.initialized, isTrue);
      await notifier.setBaseUrl('');
      state = container.read(xboardProvider);
      expect(state.baseUrl, defaultPanelBaseUrl);
    });

    test('logout keeps the panel address and clears the session', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(xboardProvider.notifier);
      await notifier.init();
      await notifier.logout();
      final state = container.read(xboardProvider);
      expect(state.baseUrl, defaultPanelBaseUrl);
      expect(state.authed, isFalse);
      expect(state.initialized, isTrue);
    });

    test('sync and import without a session do not reach the panel', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(xboardProvider.notifier);
      await notifier.syncAccount();
      expect(container.read(xboardProvider).syncError, isNull);
      await expectLater(
        notifier.importSubscription(),
        throwsA(isA<XboardException>()),
      );
    });
  });

  group('devices view', () {
    Future<_FakeXboard> pumpDevices(
      WidgetTester tester,
      XboardState state,
    ) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fake = _FakeXboard(state);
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
            child: XboardDevicesView(),
          ),
        ),
      );
      await tester.pump();
      return fake;
    }

    testWidgets('lists devices with limit, platform and current mark', (
      tester,
    ) async {
      final fake = await pumpDevices(
        tester,
        const XboardState(
          authed: true,
          initialized: true,
          bootstrap: XboardBootstrap(deviceLimit: 3),
          devices: [
            XboardDevice(
              id: 'dev-1',
              name: 'Phone',
              platform: 'android',
              current: true,
            ),
            XboardDevice(id: 'dev-2', name: 'Laptop', platform: 'macos'),
          ],
        ),
      );
      expect(fake.refreshDevicesCalls, 1);
      expect(find.text('Devices'), findsWidgets);
      expect(find.text('Device limit: 3'), findsOneWidget);
      expect(find.text('Phone'), findsOneWidget);
      expect(find.textContaining('This device'), findsOneWidget);
      expect(find.text('Laptop'), findsOneWidget);
      expect(find.text('Remove device'), findsOneWidget);
    });

    testWidgets('empty and unavailable states explain themselves', (
      tester,
    ) async {
      await pumpDevices(
        tester,
        const XboardState(authed: true, initialized: true),
      );
      expect(find.text('No device records'), findsOneWidget);
      await pumpDevices(
        tester,
        const XboardState(
          authed: true,
          initialized: true,
          devicesUnavailable: true,
        ),
      );
      expect(
        find.textContaining('does not provide a device list'),
        findsOneWidget,
      );
    });
  });

  group('nodes view', () {
    Future<void> pumpNodes(
      WidgetTester tester, {
      required XboardState state,
      List<Group> groups = const [],
      Map<String, String> selectedMap = const {},
      DelayMap delays = const {},
    }) async {
      tester.view.physicalSize = const Size(1200, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(
        overrides: [
          xboardProvider.overrideWith(() => _FakeXboard(state)),
          groupsProvider.overrideWithValue(groups),
          selectedMapProvider.overrideWithValue(selectedMap),
          delayDataSourceProvider.overrideWithValue(delays),
          profilesProvider.overrideWith(() => TestProfiles()),
          proxyMarksProvider.overrideWith(
            () => _FakeProxyMarks(ProxyMarks.fromLists(favorites: ['HK 01'])),
          ),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(locale: Locale('en'), child: XboardNodesView()),
        ),
      );
      await tester.pump();
    }

    testWidgets('merged catalog shows region, rate, delay and favorite', (
      tester,
    ) async {
      await pumpNodes(
        tester,
        state: const XboardState(
          authed: true,
          initialized: true,
          subscribe: XboardSubscribe(plan: XboardPlan(id: 2, name: 'Pro')),
          servers: [
            XboardNode(
              id: 1,
              name: 'Tokyo 01',
              type: 'ss',
              rate: 1.5,
              isOnline: true,
              region: '日本',
            ),
            XboardNode(id: 2, name: 'HK 01', type: 'ss', isOnline: false),
          ],
        ),
        groups: const [
          Group(
            type: GroupType.Selector,
            name: 'Proxy',
            now: 'Tokyo 01',
            all: [
              Proxy(name: 'Tokyo 01', type: 'ss'),
              Proxy(name: 'HK 01', type: 'ss'),
            ],
          ),
        ],
        selectedMap: const {'Proxy': 'Tokyo 01'},
        delays: const {
          'Proxy': {'Tokyo 01': 80, 'HK 01': -1},
        },
      );
      expect(find.text('Nodes'), findsWidgets);
      expect(find.text('Tokyo 01'), findsWidgets);
      expect(find.text('HK 01'), findsOneWidget);
      expect(find.text('日本'), findsOneWidget);
      expect(find.text('香港'), findsOneWidget);
      expect(find.text('80 ms'), findsOneWidget);
      expect(find.textContaining('1.5'), findsWidgets);
    });

    testWidgets('signed-out empty state points at sign-in', (tester) async {
      await pumpNodes(tester, state: const XboardState(initialized: true));
      expect(find.textContaining('Not signed in'), findsWidgets);
      expect(find.text('Register / Sign in'), findsOneWidget);
    });
  });

  group('feature hub', () {
    testWidgets('shows exit status and local ports without a node', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(
        overrides: [
          patchClashConfigProvider.overrideWithValue(
            const PatchClashConfig(mixedPort: 7890),
          ),
          isStartProvider.overrideWithValue(false),
          groupsProvider.overrideWithValue(const []),
          selectedMapProvider.overrideWithValue(const {}),
          appSettingProvider.overrideWithValue(const AppSettingProps()),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(locale: Locale('en'), child: FeatureHubView()),
        ),
      );
      await tester.pump();
      expect(find.text('Features'), findsWidgets);
      expect(find.text('No current node yet'), findsOneWidget);
      expect(find.text('127.0.0.1:7890'), findsNWidgets(2));
      expect(find.text('Nodes'), findsWidgets);
    });
  });
}
