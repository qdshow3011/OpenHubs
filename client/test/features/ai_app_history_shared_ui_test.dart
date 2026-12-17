import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/xboard/ai_chat_store.dart';
import 'package:shtong/features/xboard/ai_shared_ui.dart';
import 'package:shtong/features/xboard/ai_internal_apps_view.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  group('clear history （方案一第9项补齐）', () {
    test('clearAllHistory removes chat and app records alike', () async {
      SharedPreferences.setMockInitialValues({});
      final store = AiChatStore();
      await store.saveSessions([
        const AiChatSession(id: 'chat-1', updatedAt: 1, title: '普通'),
      ]);
      await store.recordAppRun(
        sessionId: 'app:translate:e1',
        appName: '翻译助手',
        modelId: 'free-1',
        input: '你好',
        result: const XboardAiAppRunResult(text: 'Hello'),
      );
      expect(await store.loadHomeHistorySessions(), hasLength(2));
      await store.clearAllHistory();
      expect(await store.loadSessions(), isEmpty);
      expect(await store.loadAppHistorySessions(), isEmpty);
      expect(await store.loadHomeHistorySessions(), isEmpty);
    });
  });

  group('translate auto trigger （方案一第11项）', () {
    test('empty or unchanged text skips, busy retries later', () {
      expect(
        aiTranslateAutoAction(text: ' ', lastAutoText: '', busy: false),
        AiTranslateAutoAction.skip,
      );
      expect(
        aiTranslateAutoAction(text: '你好', lastAutoText: '你好', busy: false),
        AiTranslateAutoAction.skip,
      );
      expect(
        aiTranslateAutoAction(text: '谢谢', lastAutoText: '你好', busy: true),
        AiTranslateAutoAction.retryLater,
      );
      expect(
        aiTranslateAutoAction(text: '谢谢', lastAutoText: '你好', busy: false),
        AiTranslateAutoAction.schedule,
      );
    });
  });

  test('translate options carry the server contract keys （方案2第9项）', () {
    final options = aiTranslateOptions(source: '自动检测', target: '英语');
    expect(options['source_lang'], 'auto');
    expect(options['target_lang'], '英语');
    final named = aiTranslateOptions(source: '中文（简体）', target: '日语');
    expect(named['source_lang'], '中文（简体）');
    expect(named['target_lang'], '日语');
  });

  testWidgets('model picker multi-select and footer （第15项）', (tester) async {
    final picked = <String>[];
    var confirmed = false;
    await tester.pumpWidget(
      TestApp(
        locale: const Locale('zh'),
        child: AiModelPickerPanel(
          title: '可用模型',
          groups: const [
            AiModelPickerGroup(
              title: '',
              items: [AiModelPickerItem(id: '', name: '全部模型')],
            ),
            AiModelPickerGroup(
              title: '模型（1）',
              items: [AiModelPickerItem(id: 'free-1', name: 'Free One')],
            ),
          ],
          selectedId: null,
          selectedIds: const {'free-1'},
          onPick: picked.add,
          onClose: () {},
          footer: GestureDetector(
            onTap: () => confirmed = true,
            child: const Text('确定'),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('可用模型'), findsOneWidget);
    await tester.tap(find.text('Free One'));
    await tester.tap(find.text('确定'));
    expect(picked, ['free-1']);
    expect(confirmed, isTrue);
  });

  group('model picker sync + frame （方案2第4/10项）', () {
    AiModelPickerPanel panel({
      Future<void> Function()? onSync,
      void Function(String)? onPick,
      VoidCallback? onClose,
      List<AiModelPickerGroup> groups = const [
        AiModelPickerGroup(
          title: '免费模型（1）',
          items: [AiModelPickerItem(id: 'free-1', name: 'Free One')],
        ),
      ],
    }) {
      return AiModelPickerPanel(
        groups: groups,
        selectedId: null,
        searchable: true,
        onSync: onSync,
        onPick: onPick ?? (_) {},
        onClose: onClose ?? () {},
      );
    }

    testWidgets('sync button syncs once and reports success', (tester) async {
      var calls = 0;
      final gate = Completer<void>();
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('zh'),
          child: panel(
            onSync: () {
              calls++;
              return gate.future;
            },
          ),
        ),
      );
      await tester.pump();
      expect(find.text('同步'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('同步'));
      await tester.pump();
      expect(find.text('同步中'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('同步'));
      await tester.pump();
      expect(calls, 1);
      gate.complete();
      await tester.pump();
      await tester.pump();
      expect(find.text('已同步最新模型'), findsOneWidget);
      expect(find.text('同步'), findsOneWidget);
    });

    testWidgets('sync failure is reported, picker stays usable', (
      tester,
    ) async {
      String? picked;
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('zh'),
          child: panel(
            onSync: () async => throw Exception('offline'),
            onPick: (id) => picked = id,
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('同步'));
      await tester.pump();
      await tester.pump();
      expect(find.text('同步失败，请检查网络后重试'), findsOneWidget);
      await tester.tap(find.text('Free One'));
      expect(picked, 'free-1');
    });

    testWidgets('frame is a bounded top dropdown, not full screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      String? picked;
      var closed = false;
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('zh'),
          child: AiModelPickerFrame(
            child: panel(
              onSync: () async {},
              onPick: (id) => picked = id,
              onClose: () => closed = true,
            ),
          ),
        ),
      );
      await tester.pump();
      final frame = tester.getSize(find.byType(AiModelPickerFrame));
      final panelSize = tester.getSize(find.byType(AiModelPickerPanel));
      expect(panelSize.width, lessThan(390));
      expect(panelSize.height, lessThan(844 * 0.72 + 1));
      expect(frame.height, 844);
      final syncCenter = tester.getCenter(find.bySemanticsLabel('同步'));
      expect((syncCenter.dx - 195).abs(), lessThan(40));
      await tester.tap(find.text('Free One'));
      expect(picked, 'free-1');
      await tester.tap(find.bySemanticsLabel('关闭'));
      expect(closed, isTrue);
    });

    testWidgets('empty pool explains itself instead of a blank page', (
      tester,
    ) async {
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('zh'),
          child: panel(onSync: () async {}, groups: const []),
        ),
      );
      await tester.pump();
      expect(find.text('暂无可用模型，点上方「同步」刷新'), findsOneWidget);
    });
  });
}
