import 'package:shtong/features/quick_connect/auto_connect.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/features/xboard/view.dart';
import 'package:shtong/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

import '../helpers/test_app.dart';

class _FakeXboard extends Xboard {
  String? loggedInEmail;
  String? registeredEmail;
  String? savedBaseUrl;

  @override
  XboardState build() => const XboardState(
    initialized: true,
    baseUrl: 'https://panel.example.com',
  );

  @override
  Future<void> init() async {}

  @override
  Future<void> setBaseUrl(String raw) async {
    savedBaseUrl = raw;
  }

  @override
  Future<void> login(String email, String password) async {
    loggedInEmail = email;
  }

  @override
  Future<bool> register(
    String email,
    String password, {
    String? inviteCode,
  }) async {
    registeredEmail = email;
    return false;
  }
}

/// Login fires startup auto-connect, which polls on a 500ms
/// timer; inject a no-op so no timer outlives the test.
class _FakeAutoConnect extends AutoConnectNotifier {
  @override
  AutoConnectState build() => const AutoConnectState();

  @override
  Future<void> startupAutoConnect() async {}

  @override
  Future<bool> ensure({
    required bool? requiresVpn,
    required String targetLabel,
    int maxAttempts = 3,
    bool confirmed = false,
  }) async => true;
}

void main() {
  late _FakeXboard xboard;

  Future<void> pumpAuth(
    WidgetTester tester, {
    Size size = const Size(412, 1200),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    xboard = _FakeXboard();
    final container = ProviderContainer(
      overrides: [
        xboardProvider.overrideWith(() => xboard),
        autoConnectProvider.overrideWith(_FakeAutoConnect.new),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(locale: Locale('zh'), child: XboardView()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('brand head, segmented modes, advanced settings folded', (
    tester,
  ) async {
    await pumpAuth(tester);

    expect(find.text('OpenHubs'), findsOneWidget);
    expect(find.text('AI应用加速器'), findsNothing);
    expect(find.text('账号'), findsWidgets);
    expect(find.text('忘记密码'), findsOneWidget);
    expect(find.text('高级设置'), findsOneWidget);
    expect(find.text('https://panel.example.com'), findsNothing);

    await tester.tap(find.text('高级设置'));
    await tester.pump();
    expect(find.text('https://panel.example.com'), findsOneWidget);
  });

  testWidgets('register shows confirm password and optional invite', (
    tester,
  ) async {
    await pumpAuth(tester);

    await tester.tap(find.text('注册').first);
    await tester.pump();

    expect(find.text('确认密码'), findsOneWidget);
    expect(find.text('邀请码（可选）'), findsOneWidget);
    expect(find.text('已有账号？去登录'), findsOneWidget);
  });

  testWidgets('forget mode shows code fields and returns to login', (
    tester,
  ) async {
    await pumpAuth(tester);

    await tester.tap(find.text('忘记密码'));
    await tester.pump();

    expect(find.text('邮箱验证码'), findsOneWidget);
    expect(find.text('发送验证码'), findsOneWidget);
    expect(find.text('重置密码'), findsOneWidget);

    await tester.tap(find.byTooltip('返回'));
    await tester.pump();
    expect(find.text('还没有账号？去注册'), findsOneWidget);
  });

  testWidgets('invalid email is flagged in place, valid login submits', (
    tester,
  ) async {
    await pumpAuth(tester);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'not-an-email');
    await tester.tap(find.widgetWithText(FilledButton, '登录'));
    await tester.pump();
    expect(find.text('请输入有效的邮箱地址'), findsOneWidget);
    expect(xboard.loggedInEmail, isNull);

    await tester.enterText(fields.at(0), 'a@example.com');
    await tester.enterText(fields.at(1), 'password123');
    await tester.tap(find.widgetWithText(FilledButton, '登录'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(xboard.savedBaseUrl, 'https://panel.example.com');
    expect(xboard.loggedInEmail, 'a@example.com');
  });
}
