import 'package:shtong/features/xboard/ai_chat_store.dart';
import 'package:shtong/features/xboard/ai_common.dart';
import 'package:shtong/features/xboard/ai_markdown.dart';
import 'package:shtong/features/xboard/ai_usage_view.dart';
import 'package:shtong/features/xboard/api_client.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

Map<String, Object?> _overviewV0120() => {
  'entitlement': {
    'plan_name': 'AI标准版',
    'quota_cny_cents': 8000,
    'used_cny_cents': 1234,
    'remaining_cny_cents': 8666,
    'concurrency': 3,
    'rpm': 60,
  },
  'models': [
    {
      'id': 'deepseek/deepseek-chat',
      'provider': 'deepseek',
      'company': 'DeepSeek（深度求索）',
      'name': 'DeepSeek Chat',
      'kind': 'chat',
      'tagline': '均衡全能',
      'is_featured': true,
      'featured_sort': 1,
      'context_length': 128000,
      'max_output_tokens': 8192,
      'capabilities': ['tools', 'streaming'],
      'capability_labels': ['工具调用', '流式'],
      'price_tier': 'economy',
      'prompt_price': '0.00000014',
      'completion_price': '0.00000028',
      'prompt_price_cny_per_1m': 1.064,
      'completion_price_cny_per_1m': 2.128,
      'default_params': {
        'temperature': 0.7,
        'top_p': 0.95,
        'max_output_tokens': 8192,
      },
      'endpoints': ['chat/completions', 'responses', 'messages'],
    },
  ],
  'featured_models': [
    {'provider': 'openai', 'company': 'OpenAI', 'models': <Object?>[]},
    {
      'provider': 'deepseek',
      'company': 'DeepSeek（深度求索）',
      'models': [
        {
          'id': 'deepseek/deepseek-chat',
          'provider': 'deepseek',
          'company': 'DeepSeek（深度求索）',
          'name': 'DeepSeek Chat',
          'is_featured': true,
          'price_tier': 'economy',
          'capabilities': ['image'],
        },
      ],
    },
  ],
  'app_recommendations': [
    {
      'slug': 'chatgpt',
      'name': 'ChatGPT',
      'company': 'OpenAI',
      'tagline': '通用对话',
      'downloads': {'ios': 'https://example.com/ios', 'web': null},
      'ios_url': 'https://example.com/ios',
      'web_url': 'https://chatgpt.com',
      'region_note': 'iOS 需境外 Apple ID',
      'scene_key': 'ai.chatgpt',
      'sort': 10,
    },
  ],
  'chat_settings': {
    'image_input_enabled': false,
    'default_model': 'besthubs/balanced',
  },
  'ai_base_url': 'https://ai.example.com/v1',
};

Map<String, Object?> _usageDetail() => {
  'days': 30,
  'from': '2026-11-13',
  'to': '2026-12-12',
  'quota': {
    'active': true,
    'plan_name': 'AI标准版',
    'quota_cents': 8000,
    'used_cents': 6800,
    'reserved_cents': 100,
    'total_cents': 10000,
    'total_used_cents': 8200,
    'remaining_cents': 1700,
    'used_percent': 82.0,
    'alert_level': 'warning',
    'period_end': 1893456000,
    'addon': {
      'total_cents': 2000,
      'used_cents': 1400,
      'remaining_cents': 600,
      'expires_at': 1893456000,
    },
  },
  'totals': {
    'cost_cents': 3000,
    'requests': 42,
    'prompt_tokens': 100000,
    'completion_tokens': 50000,
  },
  'daily': [
    {
      'date': '2026-12-11',
      'cost_cents': 100,
      'requests': 3,
      'prompt_tokens': 1000,
      'completion_tokens': 500,
    },
    {
      'date': '2026-12-12',
      'cost_cents': 200,
      'requests': 5,
      'prompt_tokens': 2000,
      'completion_tokens': 900,
    },
  ],
  'by_model': [
    {
      'model_id': 'openai/gpt-x',
      'name': 'GPT X',
      'cost_cents': 2400,
      'requests': 30,
      'total_tokens': 120000,
      'share_percent': 80.0,
    },
  ],
  'by_source': [
    {
      'source': 'chat',
      'label': '客户端对话',
      'cost_cents': 900,
      'requests': 12,
      'total_tokens': 40000,
      'share_percent': 30.0,
    },
    {
      'source': 'api_key',
      'label': '虚拟密钥',
      'cost_cents': 2100,
      'requests': 30,
      'total_tokens': 110000,
      'share_percent': 70.0,
    },
  ],
  'forecast': {
    'last7_cost_cents': 700,
    'avg_daily_cost_cents': 100,
    'remaining_cents': 1700,
    'estimated_days': 17,
    'estimated_exhaust_date': '2026-12-29',
  },
  'month_compare': {
    'this_month': {'month': '2026-12', 'cost_cents': 3000},
    'last_month_same_period': {'month': '2026-11', 'cost_cents': 2000},
    'last_month_total': {'month': '2026-11', 'cost_cents': 5000},
    'change_percent': 50.0,
  },
};

class _FakeUsageXboard extends Xboard {
  @override
  XboardState build() => const XboardState(authed: true, initialized: true);

  @override
  Future<void> init() async {}

  @override
  Future<XboardAiUsageDetail> aiUsageSummary({int days = 30}) async {
    return XboardAiUsageDetail.fromJson(_usageDetail());
  }
}

void main() {
  group('v0.1.20 overview parsing', () {
    test('featured groups, apps and chat settings parse', () {
      final overview = XboardAiOverview.fromJson(_overviewV0120());
      expect(overview.featuredGroups, hasLength(2));
      expect(overview.featuredGroups.first.models, isEmpty);
      final featured = overview.featuredGroups.last.models.single;
      expect(featured.company, 'DeepSeek（深度求索）');
      expect(featured.isFeatured, isTrue);
      expect(featured.supportsVision, isTrue);
      final model = overview.chatModels.single;
      expect(model.tagline, '均衡全能');
      expect(model.maxOutputTokens, 8192);
      expect(model.promptPriceCnyPer1m, 1.064);
      expect(model.defaultParams.topP, 0.95);
      expect(model.endpoints, contains('responses'));
      final app = overview.appRecommendations.single;
      expect(app.downloads['ios'], 'https://example.com/ios');
      // Flat web_url fills the null nested download.
      expect(app.downloads['web'], 'https://chatgpt.com');
      expect(app.sceneKey, 'ai.chatgpt');
      expect(overview.chatSettings.imageInputEnabled, isFalse);
      expect(overview.chatSettings.defaultModel, 'besthubs/balanced');
    });

    test('old overview without new fields still parses', () {
      final overview = XboardAiOverview.fromJson({
        'models': [
          {'id': 'openai/gpt-x', 'provider': 'openai', 'name': 'GPT X'},
        ],
      });
      expect(overview.featuredGroups, isEmpty);
      expect(overview.appRecommendations, isEmpty);
      expect(overview.chatSettings.imageInputEnabled, isTrue);
      expect(aiFeaturedGroupsOf(overview).single.company, 'openai');
    });

    test('usage summary detail parses quota, slices and forecast', () {
      final detail = XboardAiUsageDetail.fromJson(_usageDetail());
      expect(detail.quota.alertLevel, 'warning');
      expect(detail.quota.usedFraction, closeTo(0.82, 0.001));
      expect(detail.quota.addonRemainingCents, 600);
      expect(detail.daily.last.totalTokens, 2900);
      expect(detail.byModel.single.sharePercent, 80.0);
      expect(detail.bySource.map((s) => s.key), ['chat', 'api_key']);
      expect(detail.forecastDays, 17);
      expect(detail.monthChangePercent, 50.0);
    });
  });

  group('chat payload', () {
    test('params ride only when set, empty model omitted', () {
      final payload = aiChatPayload(
        messages: const [XboardAiChatMessage(role: 'user', content: 'hi')],
        temperature: 0.2,
        topP: 0.9,
        maxTokens: 4096,
      );
      expect(payload.containsKey('model'), isFalse);
      expect(payload['temperature'], 0.2);
      expect(payload['top_p'], 0.9);
      expect(payload['max_tokens'], 8192);
      final plain = aiChatPayload(
        model: 'm',
        messages: const [XboardAiChatMessage(role: 'user', content: 'hi')],
      );
      expect(plain, {
        'model': 'm',
        'messages': [
          {'role': 'user', 'content': 'hi'},
        ],
        'web_search_mode': 'off',
        // 方案12服务端只认布尔：off 明确传 false 不检索
        'web_search': false,
        'max_tokens': 8192,
        'reasoning': {'effort': 'low', 'exclude': true},
      });
    });

    test('image message becomes OpenAI content parts', () {
      const message = XboardAiChatMessage(
        role: 'user',
        content: '这是什么',
        imageDataUri: 'data:image/png;base64,AAA=',
      );
      expect(message.toJson(), {
        'role': 'user',
        'content': [
          {'type': 'text', 'text': '这是什么'},
          {
            'type': 'image_url',
            'image_url': {'url': 'data:image/png;base64,AAA='},
          },
        ],
      });
    });
  });

  group('chat store logic', () {
    test('session round-trips through json', () {
      const session = AiChatSession(
        id: '1',
        updatedAt: 1000,
        title: '你好',
        modelId: 'openai/gpt-x',
        params: AiChatParams(
          preset: AiChatPreset.strict,
          temperature: 0.2,
          topP: 0.9,
          maxTokens: 1024,
        ),
        messages: [
          XboardAiChatMessage(role: 'user', content: '你好世界'),
          XboardAiChatMessage(role: 'assistant', content: '你好！'),
        ],
      );
      final restored = AiChatSession.fromJson(session.toJson());
      expect(restored.title, '你好');
      expect(restored.modelId, 'openai/gpt-x');
      expect(restored.params.preset, AiChatPreset.strict);
      expect(restored.messages, hasLength(2));
    });

    test('title, day groups, presets and downgrade', () {
      expect(
        aiChatTitleFor(const [
          XboardAiChatMessage(role: 'assistant', content: 'x'),
          XboardAiChatMessage(role: 'user', content: '  帮我  写诗 '),
        ]),
        '帮我 写诗',
      );
      final now = DateTime(2026, 12, 12, 12);
      expect(
        aiChatDayGroup(
          DateTime(2026, 12, 12, 1).millisecondsSinceEpoch,
          now: now,
        ),
        0,
      );
      expect(
        aiChatDayGroup(
          DateTime(2026, 12, 11, 23).millisecondsSinceEpoch,
          now: now,
        ),
        1,
      );
      expect(
        aiChatDayGroup(DateTime(2026, 12, 1).millisecondsSinceEpoch, now: now),
        2,
      );
      const defaults = XboardAiDefaultParams(
        temperature: 0.7,
        topP: 1,
        maxOutputTokens: 4096,
      );
      expect(
        AiChatParams.forPreset(AiChatPreset.strict, defaults).temperature,
        0.2,
      );
      expect(
        AiChatParams.forPreset(AiChatPreset.balanced, defaults).maxTokens,
        4096,
      );
      const flagship = XboardAiModel(
        id: 'openai/flag',
        provider: 'openai',
        priceTier: 'flagship',
      );
      const balanced = XboardAiModel(
        id: 'openai/bal',
        provider: 'openai',
        priceTier: 'standard',
      );
      const other = XboardAiModel(
        id: 'google/bal',
        provider: 'google',
        priceTier: 'standard',
      );
      expect(
        aiChatDowngradeModel([flagship, other, balanced], flagship)?.id,
        'openai/bal',
      );
      expect(aiFormatTokens(128000), '128K');
      expect(aiFormatTokens(1048576), '1M');
    });
  });

  group('widgets', () {
    testWidgets('markdown renders heading, list, table and code', (
      tester,
    ) async {
      await tester.pumpWidget(
        const TestApp(
          locale: Locale('zh'),
          child: SingleChildScrollView(
            child: AiMarkdown(
              text:
                  '# 标题\n\n- 第一项\n- **第二项**\n\n'
                  '| 列 | 值 |\n|---|---|\n| 甲 | 1 |\n\n'
                  '```dart\nvoid main() {}\n```',
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('标题'), findsOneWidget);
      expect(find.textContaining('第一项'), findsOneWidget);
      expect(find.textContaining('第二项'), findsOneWidget);
      expect(find.textContaining('甲'), findsOneWidget);
      expect(find.textContaining('void main()'), findsOneWidget);
    });

    testWidgets('usage page shows daily, shares and month compare', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 4800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(
        overrides: [xboardProvider.overrideWith(_FakeUsageXboard.new)],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(locale: Locale('zh'), child: AiUsageView()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // No quota overview or days-left forecast (scheme 3).
      expect(find.textContaining('额度已用'), findsNothing);
      expect(find.textContaining('预计可用'), findsNothing);
      expect(find.text('每日消费'), findsOneWidget);
      expect(find.textContaining('区间消费 ¥30.00'), findsOneWidget);
      expect(find.text('按模型占比'), findsOneWidget);
      expect(find.text('GPT X'), findsOneWidget);
      expect(find.text('来源拆分'), findsOneWidget);
      expect(find.text('客户端对话'), findsOneWidget);
      expect(find.text('Token 趋势'), findsOneWidget);
      expect(find.text('本月 vs 上月'), findsOneWidget);
    });
  });
  group('v0.2.0 stage2', () {
    test('overview parses assistants, memories, settings and tools', () {
      final overview = XboardAiOverview.fromJson({
        'assistants': [
          {
            'id': 'preset:coding',
            'name': '编程助手',
            'description': '写代码',
            'system_prompt': '你是工程师',
            'is_preset': true,
          },
          {
            'id': 'user:3',
            'name': '我的助手',
            'system_prompt': '只说要点',
            'model_id': 'openai/gpt-x',
            'temperature': 0.3,
            'is_preset': false,
          },
        ],
        'memories': [
          {'id': 1, 'content': '住在青岛', 'source': 'manual'},
        ],
        'chat_setting': {'memory_enabled': false, 'custom_instruction': '先给结论'},
        'tools': {
          'web_search_enabled': true,
          'web_search_price_cents': 16,
          'image_generation_enabled': true,
          'image_model': 'google/gemini-2.5-flash-image',
          'image_price_cents': 35,
        },
      });
      expect(overview.assistants, hasLength(2));
      expect(overview.assistantById('user:3')?.userId, 3);
      expect(overview.assistantById('preset:coding')?.isPreset, isTrue);
      expect(overview.memories.single.content, '住在青岛');
      expect(overview.chatSetting.memoryEnabled, isFalse);
      expect(overview.chatSetting.customInstruction, '先给结论');
      expect(overview.tools.webSearchPriceCents, 16);
      expect(overview.tools.imagePriceCents, 35);
    });

    test('chat payload carries tool flags only when set', () {
      final plain = aiChatPayload(
        messages: const [XboardAiChatMessage(role: 'user', content: 'hi')],
      );
      // 默认 off：布尔 false 明示不联网（方案12契约）
      expect(plain['web_search'], isFalse);
      expect(plain.containsKey('assistant_id'), isFalse);
      final tooled = aiChatPayload(
        messages: const [XboardAiChatMessage(role: 'user', content: 'hi')],
        webSearch: true,
        temporary: true,
        assistantId: 'preset:coding',
      );
      expect(tooled['web_search'], isTrue);
      expect(tooled['temporary'], isTrue);
      expect(tooled['assistant_id'], 'preset:coding');
    });

    test('history export/import round-trips and merges by id', () {
      const session = AiChatSession(
        id: '1',
        updatedAt: 100,
        title: '你好',
        assistantId: 'preset:coding',
        messages: [
          XboardAiChatMessage(role: 'user', content: '你好'),
          XboardAiChatMessage(
            role: 'assistant',
            content: '好',
            toolNote: '联网搜索',
          ),
        ],
      );
      final exported = aiChatExportJson([session]);
      final imported = aiChatImportJson(exported);
      expect(imported, hasLength(1));
      expect(imported!.single.assistantId, 'preset:coding');
      expect(imported.single.messages.last.toolNote, '联网搜索');
      expect(aiChatImportJson('not json'), isNull);
      final merged = aiChatMergeSessions([session], imported);
      expect(merged, hasLength(1));
    });

    test('generated images parse from envelope data', () {
      final result = aiGeneratedImagesFromJson({
        'images': ['data:image/png;base64,AAAA'],
        'text': '画好了',
        'cost_cents': 35,
      });
      expect(result.images, ['data:image/png;base64,AAAA']);
      expect(result.costCents, 35);
    });
  });
}
