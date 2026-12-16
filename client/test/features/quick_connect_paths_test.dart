import 'package:shtong/features/quick_connect/feature_hub.dart';
import 'package:shtong/features/quick_connect/announcements_view.dart';
import 'package:shtong/features/quick_connect/help_view.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/l10n/l10n.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/state.dart';
import 'package:shtong/views/dashboard/widgets/outbound_mode.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/host_scaffold.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

class _FakeXboard extends Xboard {
  _FakeXboard(this.preset);

  final XboardState preset;

  @override
  XboardState build() => preset;

  @override
  Future<void> init() async {}
}

void main() {
  test('plain navigation labels reuse one-click wording', () {
    final l10n = lookupAppLocalizations(const Locale('zh'));
    expect(l10n.quickConnect, '一键连接');
    expect(l10n.xboardNodes, '节点');
    expect(l10n.featureHub, '功能');
    expect(l10n.xboard, '账号');
    expect(l10n.xboardAccount, '账号');
    expect(l10n.announcements, '公告');
  });

  Future<ProviderContainer> pump(
    WidgetTester tester,
    Widget child, {
    XboardState xboard = const XboardState(initialized: true),
  }) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [
        xboardProvider.overrideWith(() => _FakeXboard(xboard)),
        profilesProvider.overrideWith(TestProfiles.new),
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
        child: TestApp(locale: const Locale('en'), child: child),
      ),
    );
    await tester.pump();
    return container;
  }

  testWidgets('feature hub groups account services with connection tools', (
    tester,
  ) async {
    await pump(tester, const FeatureHubView());

    for (final label in [
      'Balance & recharge',
      'Devices',
      'Invite',
      'Billing',
      'Announcements',
      'Tickets',
      'Nodes',
      'Account',
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    expect(find.textContaining('127.0.0.1:7890'), findsWidgets);
  });

  testWidgets('help page shows manual and support, no announcements', (
    tester,
  ) async {
    await pump(
      tester,
      const HelpView(),
      xboard: const XboardState(
        initialized: true,
        authed: true,
        announcements: [
          XboardAnnouncement(id: 1, title: 'Maintenance', content: 'Sunday'),
        ],
      ),
    );

    expect(find.text('Maintenance'), findsNothing);
    expect(find.text('Sunday'), findsNothing);
    expect(find.text('客户端使用手册'), findsOneWidget);
    expect(find.text('Tickets'), findsOneWidget);
    expect(find.text('Diagnostics'), findsWidgets);
  });

  testWidgets('home card entries open announcements without duplicates', (
    tester,
  ) async {
    await pump(
      tester,
      const HostScaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: 360, child: OutboundModeCard()),
        ),
      ),
    );

    for (final label in ['Nodes', 'Account', 'Features', 'Announcements']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('Settings'), findsNothing);
    expect(find.text('Settings'), findsNothing);

    await tester.tap(find.text('Announcements'));
    await tester.pumpAndSettle();

    expect(find.byType(AnnouncementsView), findsOneWidget);
    expect(find.text('No announcements'), findsOneWidget);
  });
}
