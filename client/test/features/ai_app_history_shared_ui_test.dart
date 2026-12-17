import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/xboard/ai_chat_store.dart';
import 'package:shtong/features/xboard/ai_shared_ui.dart';
import 'package:shtong/features/xboard/models.dart';

import '../helpers/test_app.dart';

void main() {
  group('app run history messages （方案一第9项）', () {
    test('text, slides, images and media links all land', () {
      final messages = aiAppRunHistoryMessages(
        '做一份介绍',
        const XboardAiAppRunResult(
          text: '好的',
          costCents: 12,
          slides: [
            XboardAiAppSlide(title: '封面', points: ['要点一']),
          ],
          images: ['https://example.com/a.png'],
          extra: {
            'file_url': 'https://example.com/deck.pptx',
            'audio': ['https://example.com/voice.mp3'],
            'other': 'https://example.com/page',
          },
        ),
      );
      expect(messages.first.role, 'user');
      expect(messages.map((m) => m.content), contains('好的'));
      expect(messages.map((m) => m.content).join('\n'), contains('1. 封面'));
      expect(
        messages.map((m) => m.content).join('\n'),
        contains('https://example.com/deck.pptx'),
      );
      expect(
        messages.map((m) => m.content).join('\n'),
        contains('https://example.com/voice.mp3'),
      );
      expect(
        messages.map((m) => m.content).join('\n'),
        isNot(contains('https://example.com/page')),
      );
    });

    test('same entry appends, home merge dedupes and sorts', () {
      AiChatSession session(String id, int at, String text) => AiChatSession(
        id: id,
        updatedAt: at,
        title: text,
        origin: '翻译助手',
        messages: [XboardAiChatMessage(role: 'user', content: text)],
      );
      var app = aiMergeAppHistorySession(
        [],
        session('app:translate:e1', 10, '你好'),
      );
      app = aiMergeAppHistorySession(
        app,
        session('app:translate:e1', 20, '谢谢'),
      );
      expect(app, hasLength(1));
      expect(app.single.messages, hasLength(2));
      expect(app.single.updatedAt, 20);

      final home = aiMergeHomeHistorySessions([
        session('chat-1', 15, '普通会话'),
        session('app:translate:e1', 5, '旧'),
      ], app);
      expect(home.map((s) => s.id), ['app:translate:e1', 'chat-1']);
      expect(home.first.messages, hasLength(2));
    });
  });

  testWidgets('model picker has close button and picks （第15项）', (tester) async {
    String? picked;
    var closed = false;
    await tester.pumpWidget(
      TestApp(
        locale: const Locale('zh'),
        child: AiModelPickerPanel(
          groups: const [
            AiModelPickerGroup(
              title: '免费模型（1）',
              items: [AiModelPickerItem(id: 'free-1', name: 'Free One')],
            ),
          ],
          selectedId: null,
          onPick: (id) => picked = id,
          onClose: () => closed = true,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('选择模型'), findsOneWidget);
    await tester.tap(find.text('Free One'));
    expect(picked, 'free-1');
    await tester.tap(find.bySemanticsLabel('关闭'));
    expect(closed, isTrue);
  });

  testWidgets('history row renders title and subtitle （第14项）', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      TestApp(
        locale: const Locale('zh'),
        child: AiHistoryRow(
          title: '翻译助手 · 你好',
          subtitle: 'free-1 · 2026-12-17',
          onTap: () => tapped = true,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('翻译助手 · 你好'), findsOneWidget);
    await tester.tap(find.text('翻译助手 · 你好'));
    expect(tapped, isTrue);
  });
}
