import 'dart:io';

import 'package:shtong/features/token_gateway/connect_ai_view.dart';
import 'package:shtong/features/token_gateway/token_gateway_controller.dart';
import 'package:shtong/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/preferences.dart';
import '../../helpers/test_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('完善方案4 调用AI 12-14', () {
    test('上次开着重启自动启动，关后停止监听且状态持久化', () async {
      HttpOverrides.global = null;
      await mockPreferences({
        'tokenGateway.enabled': true,
        'tokenGateway.selectedModel': 'm1',
        'tokenGateway.selectedCategory': 'value',
      });
      final controller = TokenGatewayController.instance;
      await controller.load();
      for (var i = 0; i < 50 && !controller.running; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(controller.running, isTrue);
      final client = HttpClient();
      final request = await client.getUrl(
        Uri.parse('http://127.0.0.1:3011/health'),
      );
      final response = await request.close();
      await response.drain<void>();
      expect(response.statusCode, 200);
      client.close(force: true);

      await controller.stopGateway();
      expect(controller.running, isFalse);
      expect(controller.gatewayEnabled, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('tokenGateway.enabled'), isFalse);
      await expectLater(
        Socket.connect('127.0.0.1', 3011, timeout: const Duration(seconds: 2)),
        throwsA(isA<SocketException>()),
      );
    });

    test('未选模型手动开启被拦且开关意图回滚', () async {
      final controller = TokenGatewayController.instance;
      controller.selectedModelId = null;
      final ok = await controller.startGateway(userInitiated: true);
      expect(ok, isFalse);
      expect(controller.running, isFalse);
      expect(controller.gatewayEnabled, isFalse);
      expect(controller.gatewayError, contains('先选一个模型'));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('tokenGateway.enabled'), isFalse);
    });

    testWidgets('首行启动开关、标题+1号、限流与余额行已删', (tester) async {
      await mockPreferences();
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1200, 4800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        const TestApp(
          locale: Locale('zh'),
          wrapInProviderScope: true,
          child: ConnectAiView(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('启动token网关'), findsOneWidget);
      expect(find.text('余额'), findsNothing);
      expect(find.textContaining('免费模型限流时一键切'), findsNothing);
      final switchDy = tester.getTopLeft(find.text('启动token网关')).dy;
      final modelDy = tester.getTopLeft(find.text('已选模型')).dy;
      expect(switchDy, lessThan(modelDy));

      double scalerOf(String text) =>
          MediaQuery.of(tester.element(find.text(text))).textScaler.scale(17);
      expect(scalerOf('Token 网关'), closeTo(17, 0.01));
      expect(scalerOf('启动token网关'), closeTo(13, 0.01));

      await tester.tap(find.byType(Switch).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('先选一个模型，再启动'), findsWidgets);
      await tester.pump(const Duration(seconds: 60));
    });
  });
}
