import 'dart:convert';

import 'package:shtong/features/xboard/ai_chat_view.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/widgets/widgets.dart' show SelectableText;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('plan6 item1: AI replies shrink, gain actions, tap focuses', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final clipboard = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async => 1,
    );
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      messenger.setMockMethodCallHandler(
        const MethodChannel('flutter_tts'),
        null,
      );
    });

    SharedPreferences.setMockInitialValues({
      'besthubs.ai.chat.sessions.v1': jsonEncode([
        {
          'id': 'plan6',
          'updated_at': 1,
          'title': '测试',
          'messages': [
            {'role': 'user', 'content': '第一个问题'},
            {'role': 'assistant', 'content': '第一段回答'},
            {'role': 'user', 'content': '第二个问题'},
            {'role': 'assistant', 'content': '第二段回答'},
          ],
        },
      ]),
    });

    await tester.pumpWidget(
      ProviderScope(
        child: TestApp(
          locale: const Locale('zh'),
          child: AiChatTab(
            overview: const XboardAiOverview(
              models: [
                XboardAiModel(
                  id: 'test/model',
                  provider: 'test',
                  name: 'Test Model',
                ),
              ],
            ),
            onRefresh: () async {},
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // AI 正文 17.5pt，用户气泡保持 17pt。
    final reply = tester.widget<Text>(find.textContaining('第一段回答'));
    expect(reply.style?.fontSize, 17.5);
    final userText = tester
        .widgetList<SelectableText>(find.byType(SelectableText))
        .firstWhere((widget) => widget.data == '第一个问题');
    expect(userText.style?.fontSize, 17);

    // 每段 AI 回答下都有复制/朗读/分享，用户消息不加。
    expect(find.bySemanticsLabel('复制'), findsNWidgets(2));
    expect(find.bySemanticsLabel('朗读'), findsNWidgets(2));
    expect(find.bySemanticsLabel('分享'), findsNWidgets(2));

    // 点击第二段回答：焦点高亮落到该段。
    await tester.tap(find.textContaining('第二段回答'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final highlighted = tester
        .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
        .where((container) {
          final decoration = container.decoration;
          return decoration is ShapeDecoration &&
              decoration.shape is RoundedSuperellipseBorder &&
              (decoration.shape as RoundedSuperellipseBorder).side.width == 1.5;
        });
    expect(highlighted, hasLength(1));

    // 复制图标复制该段全文。
    await tester.tap(find.bySemanticsLabel('复制').last);
    await tester.pump();
    expect(clipboard, ['第二段回答']);
  });
}
