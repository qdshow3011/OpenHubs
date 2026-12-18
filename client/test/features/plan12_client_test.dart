import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/quick_connect/auto_connect.dart';
import 'package:shtong/features/xboard/ai_app_usage.dart';
import 'package:shtong/features/xboard/ai_chat_store.dart';
import 'package:shtong/features/xboard/ai_internal_apps.dart';
import 'package:shtong/features/xboard/ai_recommended.dart';
import 'package:shtong/features/xboard/ai_web_chat.dart';
import 'package:shtong/features/xboard/api_client.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/ui/icons/app_glyphs.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shtong/providers/providers.dart';

void main() {
  group('plan12 apps: seven, no 联网搜索', () {
    test('built-ins and server search rows never surface search', () {
      final apps = aiMergeInternalApps(const [
        XboardAiInternalApp(key: 'search', name: '联网搜索', sort: 2),
      ]);
      expect(apps.map((app) => app.key), aiInternalAppKeys);
      expect(apps.length, 7);
      expect(apps.any((app) => app.name == '联网搜索'), isFalse);
    });

    test('slogans match plan12 wording', () {
      final byKey = {
        for (final app in aiBuiltInInternalApps()) app.key: app.slogan,
      };
      expect(byKey['image'], '一句话，生成你想要的图');
      expect(byKey['translate'], '说中文，通天下');
      expect(byKey['learn'], '拍下题目，讲清每一步');
      expect(byKey['ppt'], '给个主题，还你一份 PPT');
      expect(byKey['data'], '上传表格，结论自己说话');
      expect(byKey['skydive'], '开口吩咐，电脑自己干活');
      expect(byKey['words'], '每日十分钟，单词记得牢');
    });
  });

  group('plan12 ordering: newest first, then usage', () {
    final apps = aiMergeInternalApps(const []);

    test('initial order is newest first in both lists', () {
      final sorted = aiSortAppsByUsage(apps, const {});
      expect(sorted.first.key, 'words');
      expect(sorted.last.key, 'image');
      final recommended = aiRecommendedApps(apps);
      expect(recommended.map((app) => app.key), sorted.map((app) => app.key));
    });

    test('usage count wins, ties by recent use, unused last', () {
      final usage = {
        'image': const AiAppUsage(count: 2, lastUsedAt: 100),
        'ppt': const AiAppUsage(count: 2, lastUsedAt: 200),
        'data': const AiAppUsage(count: 5, lastUsedAt: 50),
      };
      final sorted = aiSortAppsByUsage(apps, usage);
      expect(sorted.take(3).map((app) => app.key), ['data', 'ppt', 'image']);
      expect(sorted[3].key, 'words');
      final recommended = aiRecommendedApps(apps, usage: usage);
      expect(recommended.map((app) => app.key), sorted.map((app) => app.key));
    });

    test('released_at from panel drives initial order', () {
      final merged = aiMergeInternalApps(const [
        XboardAiInternalApp(key: 'image', releasedAt: 9999999999999),
      ]);
      expect(aiSortAppsByUsage(merged, const {}).first.key, 'image');
    });

    test('usage merge keeps the higher count and freshest time', () {
      final merged = aiMergeAppUsage(
        {'image': const AiAppUsage(count: 3, lastUsedAt: 10)},
        {'image': const AiAppUsage(count: 1, lastUsedAt: 99)},
      );
      expect(merged['image']!.count, 3);
      expect(merged['image']!.lastUsedAt, 99);
    });

    test('panel usage payload shapes parse', () {
      final fromList = XboardAiAppsResult.fromJson(const {
        'apps': [],
        'usage': [
          {'key': 'image', 'count': 4, 'last_used_at': 1700000000},
        ],
      });
      expect(fromList.usage['image']!.count, 4);
      expect(fromList.usage['image']!.lastUsedAt, 1700000000000);
      final fromMap = XboardAiAppsResult.fromJson(const {
        'apps': [],
        'app_usage': {
          'ppt': {'usage_count': 2, 'last_used_at': '2026-12-16T10:00:00Z'},
        },
      });
      expect(fromMap.usage['ppt']!.count, 2);
      expect(fromMap.usage['ppt']!.lastUsedAt, greaterThan(0));
    });
  });

  group('plan12 app search', () {
    final apps = aiMergeInternalApps(const []);

    test('name, slogan fragment and keyword all hit', () {
      expect(
        aiFilterApps(apps, '翻译').map((app) => app.key),
        contains('translate'),
      );
      expect(aiFilterApps(apps, '单词记得牢').map((app) => app.key), ['words']);
      expect(aiFilterApps(apps, '做PPT').map((app) => app.key), ['ppt']);
      expect(aiFilterApps(apps, '背单词').map((app) => app.key), ['words']);
      expect(aiFilterApps(apps, '查资料'), isEmpty);
      expect(aiFilterApps(apps, ''), apps);
    });

    test('filter keeps the usage order', () {
      final sorted = aiSortAppsByUsage(apps, {
        'image': const AiAppUsage(count: 9, lastUsedAt: 1),
      });
      final hits = aiFilterApps(sorted, '图');
      expect(hits.first.key, 'image');
    });
  });

  group('plan12 web chat mode', () {
    test('switch default auto, explicit phrases override once', () {
      expect(
        aiWebSearchModeFor('今天有什么新闻', switchOn: true),
        AiWebSearchMode.auto,
      );
      expect(aiWebSearchModeFor('写一首诗', switchOn: false), AiWebSearchMode.off);
      expect(
        aiWebSearchModeFor('联网查一下最新价格', switchOn: false),
        AiWebSearchMode.force,
      );
      expect(
        aiWebSearchModeFor('不要联网，凭记忆答', switchOn: true),
        AiWebSearchMode.off,
      );
    });

    test('payload boolean is the server contract: force/off/auto', () {
      const messages = [XboardAiChatMessage(role: 'user', content: 'hi')];
      final auto = aiChatPayload(
        messages: messages,
        webMode: AiWebSearchMode.auto,
      );
      expect(auto['web_search_mode'], 'auto');
      expect(auto.containsKey('web_search'), isFalse);
      final force = aiChatPayload(
        messages: messages,
        webMode: AiWebSearchMode.force,
      );
      expect(force['web_search_mode'], 'force');
      expect(force['web_search'], isTrue);
      final off = aiChatPayload(
        messages: messages,
        webMode: AiWebSearchMode.off,
      );
      expect(off['web_search_mode'], 'off');
      // 服务端只认布尔：off 必须传 false，否则开关关仍会检索扣费
      expect(off['web_search'], isFalse);
    });

    test('stream web event parses status, sources and split costs', () {
      final event = aiChatStreamWebEvent(
        'data: {"type":"web_search","status":"done","sources":'
        '[{"title":"t","site":"s","url":"https://x.example",'
        '"published_at":"2026-12-16"}],"web_cost_cents":16,'
        '"model_cost_cents":3}',
      );
      expect(event, isNotNull);
      expect(event!.webStatus, 'done');
      expect(event.sources.single.title, 't');
      expect(event.webSearchUsed, isTrue);
      expect(event.webCostCents, 16);
      expect(event.modelCostCents, 3);
      expect(
        aiChatStreamWebEvent('data: {"choices":[{"delta":{"content":"hi"}}]}'),
        isNull,
      );
    });

    test('cost note splits model and web fees', () {
      expect(
        aiChatCostNote(
          webSearchUsed: true,
          modelCostCents: 0,
          webCostCents: 16,
          webPriceCents: 16,
          modelFree: true,
        ),
        contains('联网费'),
      );
      expect(
        aiChatCostNote(
          webSearchUsed: false,
          webPriceCents: 16,
          modelFree: true,
        ),
        contains('无联网费'),
      );
    });

    test('session round-trips sources and origin', () {
      const session = AiChatSession(
        id: 'search-history-1',
        updatedAt: 1,
        title: '问题',
        origin: '原联网搜索',
        messages: [
          XboardAiChatMessage(
            role: 'assistant',
            content: '答案 [1]',
            sources: [XboardAiAppSource(title: 't', url: 'https://x.example')],
            webSearchUsed: true,
            webCostCents: 16,
          ),
        ],
      );
      final restored = AiChatSession.fromJson(session.toJson());
      expect(restored.origin, '原联网搜索');
      expect(restored.messages.single.sources.single.title, 't');
      expect(restored.messages.single.webCostCents, 16);
    });
  });

  group('plan12 menu', () {
    test('old pages land on the new menu', () {
      NavigationItem item(PageLabel label) => NavigationItem(
        glyph: AppGlyphs.home,
        label: label,
        builder: (_) => const SizedBox.shrink(),
      );
      final items = [
        item(PageLabel.ai),
        item(PageLabel.dashboard),
        item(PageLabel.apps),
        item(PageLabel.mine),
      ];
      expect(shownPageLabelOf(PageLabel.config, items), PageLabel.mine);
      expect(shownPageLabelOf(PageLabel.proxies, items), PageLabel.mine);
      expect(shownPageLabelOf(PageLabel.ai, items), PageLabel.ai);
      expect(shownPageLabelOf(PageLabel.apps, items), PageLabel.apps);
    });
  });

  group('plan12 auto-connect decision', () {
    AutoConnectDecision decide({
      bool? requiresVpn = true,
      bool enabled = true,
      String? manualNode,
      bool manualDisconnected = false,
      bool running = false,
      String? focusedNode,
      bool focusedKnownInvalid = false,
      bool directMode = false,
    }) => autoConnectDecision(
      requiresVpn: requiresVpn,
      enabled: enabled,
      manualNode: manualNode,
      manualDisconnected: manualDisconnected,
      running: running,
      focusedNode: focusedNode,
      focusedKnownInvalid: focusedKnownInvalid,
      directMode: directMode,
    );

    test('not needed never connects', () {
      expect(decide(requiresVpn: false), AutoConnectDecision.notNeeded);
      expect(decide(requiresVpn: null), AutoConnectDecision.notNeeded);
    });

    test('auto pick when disconnected, reuse when connected', () {
      expect(decide(), AutoConnectDecision.autoPick);
      expect(
        decide(running: true, focusedNode: 'node-a'),
        AutoConnectDecision.alreadyConnected,
      );
    });

    test('manual node rules; invalid manual blocks with prompt', () {
      expect(
        decide(manualNode: 'node-a', focusedNode: 'node-a'),
        AutoConnectDecision.connectManual,
      );
      expect(
        decide(
          manualNode: 'node-a',
          running: true,
          focusedNode: 'node-a',
          focusedKnownInvalid: true,
        ),
        AutoConnectDecision.manualBlocked,
      );
    });

    test('manual disconnect and disabled switch only prompt', () {
      expect(
        decide(manualDisconnected: true),
        AutoConnectDecision.promptConfirm,
      );
      expect(decide(enabled: false), AutoConnectDecision.promptConfirm);
    });

    test('direct routing prompts instead of switching silently', () {
      expect(decide(directMode: true), AutoConnectDecision.directModePrompt);
    });
  });

  group('plan12 server contract alignment', () {
    test('apps payload: launched_at/use_count/vpn_scenes/usage_stats', () {
      final result = XboardAiAppsResult.fromJson({
        'apps': [
          {
            'key': 'words',
            'name': '英语背单词',
            'slogan': '每日十分钟，单词记得牢',
            'launched_at': '2026-12-16T00:00:00+08:00',
            'use_count': 3,
            'last_used_at': '2026-12-16T10:00:00+08:00',
            'search_keywords': ['背单词'],
            'requires_vpn': false,
            'vpn_scenes': ['ai'],
            'vpn_node_scope': ['group:2'],
          },
        ],
        'usage_stats': {
          'words': {
            'use_count': 3,
            'last_used_at': '2026-12-16T10:00:00+08:00',
          },
        },
        'recommendations': [
          {
            'key': 'words',
            'name': '英语背单词',
            'line': '英语背单词：每日十分钟，单词记得牢',
            'launched_at': '2026-12-16T00:00:00+08:00',
            'use_count': 3,
            'last_used_at': '2026-12-16T10:00:00+08:00',
            'search_keywords': ['背单词'],
          },
        ],
      });
      final app = result.apps.single;
      expect(app.releasedAt, greaterThan(0));
      expect(app.usageCount, 3);
      expect(app.keywords, ['背单词']);
      expect(app.vpnScene, 'ai');
      expect(app.vpnNodeScope, ['group:2']);
      expect(result.usage['words']?.count, 3);
      final rec = result.recommendations!.single;
      expect(rec.line, '英语背单词：每日十分钟，单词记得牢');
      expect(rec.slogan, '每日十分钟，单词记得牢');
      expect(rec.usageCount, 3);
      expect(rec.releasedAt, greaterThan(0));
    });

    test('chat setting/tools server field names', () {
      final setting = XboardAiChatSetting.fromJson({
        'web_search_enabled': false,
        'auto_vpn_enabled': false,
      });
      expect(setting.webSearchEnabled, isFalse);
      expect(setting.autoConnectEnabled, isFalse);
      final tools = XboardAiTools.fromJson({
        'web_search_price_cents': 16,
        'web_search_default_enabled': true,
        'web_search_max_results': 5,
        'auto_vpn_max_attempts': 3,
      });
      expect(tools.webSearchPriceCents, 16);
      expect(tools.webSearchMaxSources, 5);
      expect(tools.autoConnectMaxAttempts, 3);
    });

    test('besthubs meta: sources and split billing, stream frame', () {
      final meta = aiChatWebMetaFromJson({
        'besthubs': {
          'web_searched': true,
          'sources': [
            {'title': 't', 'site': 's', 'url': 'https://x.example'},
          ],
          'billing': {'model_fee_cents': 0, 'web_fee_cents': 16},
        },
      });
      expect(meta.used, isTrue);
      expect(meta.sources.single.title, 't');
      expect(meta.modelCost, 0);
      expect(meta.webCost, 16);
      // event: besthubs 帧无来源也要结算（web_fee 0）
      final event = aiChatStreamWebEvent(
        'data: {"web_searched":true,"sources":[],"billing":'
        '{"model_fee_cents":2,"web_fee_cents":0}}',
        besthubsFrame: true,
      );
      expect(event, isNotNull);
      expect(event!.webSearchUsed, isTrue);
      expect(event.modelCostCents, 2);
      expect(event.webCostCents, 0);
    });

    test('402 body carries code as reason', () {
      final e = xboardExceptionFromBody(
        '{"error":{"message":"余额不足以支付本次联网费用（16 分）",'
        '"code":"web_search_insufficient_balance"}}',
        statusCode: 402,
      );
      expect(e.statusCode, 402);
      expect(e.reason, 'web_search_insufficient_balance');
      expect(e.message, contains('余额不足'));
    });
  });

  group('plan12 usage store merge delta', () {
    test('pending merge is local minus merged snapshot', () async {
      SharedPreferences.setMockInitialValues({});
      final store = AiAppUsageStore();
      await store.recordUse('words', atMs: 1765900000000);
      await store.recordUse('words', atMs: 1765900001000);
      await store.recordUse('ppt', atMs: 1765900002000);
      var pending = await store.pendingMergeItems();
      expect(pending.length, 2);
      expect(pending.firstWhere((e) => e.key == 'words').count, 2);
      // 单次上报成功只推进 1，剩余增量仍待 merge
      await store.markMerged('words');
      pending = await store.pendingMergeItems();
      expect(pending.firstWhere((e) => e.key == 'words').count, 1);
      await store.markAllMerged();
      expect(await store.pendingMergeItems(), isEmpty);
      final merged = await store.loadMerged();
      expect(merged['words'], 2);
      expect(merged['ppt'], 1);
      final loaded = await store.load();
      expect(loaded['words']?.count, 2);
      expect(loaded['words']?.lastUsedAt, 1765900001000);
    });

    test('recommended ordering uses server rec counts', () {
      const apps = [
        XboardAiInternalApp(
          key: 'words',
          name: '英语背单词',
          slogan: '每日十分钟，单词记得牢',
          releasedAt: 300,
        ),
        XboardAiInternalApp(
          key: 'ppt',
          name: 'PPT助手',
          slogan: '给个主题，还你一份 PPT',
          releasedAt: 200,
        ),
        XboardAiInternalApp(
          key: 'data',
          name: '数据分析助手',
          slogan: '上传表格，结论自己说话',
          releasedAt: 100,
        ),
      ];
      final shown = aiRecommendedApps(
        apps,
        server: const [
          XboardAiRecommendation(
            key: 'words',
            name: '英语背单词',
            line: '英语背单词：每日十分钟，单词记得牢',
            usageCount: 1,
            lastUsedAt: 10,
          ),
          XboardAiRecommendation(
            key: 'ppt',
            name: 'PPT助手',
            line: 'PPT助手：给个主题，还你一份 PPT',
            usageCount: 5,
            lastUsedAt: 20,
          ),
          XboardAiRecommendation(
            key: 'data',
            name: '数据分析助手',
            line: '数据分析助手：上传表格，结论自己说话',
          ),
        ],
      );
      expect(shown.map((a) => a.key).toList(), ['ppt', 'words', 'data']);
    });

    test('usage helpers: merge, sort, filter, from result', () {
      final merged = aiMergeAppUsage(
        {'words': const AiAppUsage(count: 1, lastUsedAt: 5)},
        {
          'words': const AiAppUsage(count: 3, lastUsedAt: 4),
          'ppt': const AiAppUsage(count: 2, lastUsedAt: 9),
        },
      );
      expect(merged['words']?.count, 3);
      expect(merged['words']?.lastUsedAt, 5);
      const apps = [
        XboardAiInternalApp(key: 'words', name: '英语背单词', releasedAt: 1),
        XboardAiInternalApp(key: 'ppt', name: 'PPT助手', releasedAt: 2),
      ];
      expect(aiSortAppsByUsage(apps, merged).first.key, 'words');
      expect(aiFilterApps(apps, 'ppt').single.key, 'ppt');
      expect(aiFilterApps(apps, '不存在'), isEmpty);
      expect(aiAppMatchesSearch(apps.first, '背单词'), isTrue);
      final fromResult = aiUsageFromAppsResult(
        const XboardAiAppsResult(
          apps: [
            XboardAiInternalApp(
              key: 'words',
              name: '英语背单词',
              usageCount: 4,
              lastUsedAt: 7,
            ),
          ],
          usage: {'ppt': (count: 2, lastUsedAt: 8)},
        ),
      );
      expect(fromResult['words']?.count, 4);
      expect(fromResult['ppt']?.count, 2);
      expect(aiUsageFromAppsResult(null), isEmpty);
    });

    test('web meta legacy shapes and status text', () {
      final legacy = aiChatWebMetaFromJson({
        'web_search': {
          'used': true,
          'sources': [
            {'title': 'a', 'url': 'https://a.example'},
          ],
          'web_cost_cents': 16,
          'model_cost_cents': 1,
        },
      });
      expect(legacy.used, isTrue);
      expect(legacy.webCost, 16);
      final none = aiChatWebMetaFromJson(const {});
      expect(none.used, isFalse);
      expect(none.sources, isEmpty);
      expect(aiWebStatusText('searching'), contains('联网检索'));
      expect(aiWebStatusText('done'), contains('已联网'));
      expect(aiWebStatusText('failed'), contains('失败'));
      expect(aiWebStatusText(null), isNull);
      expect(aiQuestionNeedsLatest('今天汇率多少'), isTrue);
      expect(aiQuestionNeedsLatest('写一首诗'), isFalse);
      expect(aiSourcesFromJson('junk'), isEmpty);
    });

    test('overview parses chat_setting and tools server names', () {
      final overview = XboardAiOverview.fromJson({
        'chat_setting': {
          'memory_enabled': true,
          'web_search_enabled': false,
          'auto_vpn_enabled': false,
        },
        'tools': {
          'web_search_enabled': true,
          'web_search_price_cents': 16,
          'web_search_default_enabled': true,
          'web_search_max_results': 5,
          'auto_vpn_max_attempts': 3,
        },
        'recommendations': [
          {
            'key': 'words',
            'name': '英语背单词',
            'line': '英语背单词：每日十分钟，单词记得牢',
            'use_count': 2,
          },
        ],
      });
      expect(overview.chatSetting.webSearchEnabled, isFalse);
      expect(overview.chatSetting.autoConnectEnabled, isFalse);
      expect(overview.tools.webSearchMaxSources, 5);
      expect(overview.recommendations?.single.usageCount, 2);
    });

    test('model parsing variants and copyWith', () {
      final app = XboardAiInternalApp.fromJson({
        'key': 'image',
        'name': '图像生成',
        'launched_at': '2026-12-15T00:00:00+08:00',
        'use_count': 2,
        'requires_vpn': true,
        'vpn_scenes': ['ai', 'office'],
        'vpn_node_scope': ['group:2'],
        'search_keywords': ['生图'],
      });
      expect(app.vpnScene, 'ai');
      expect(app.vpnScenes, ['ai', 'office']);
      final copy = app.copyWith(usageCount: 9, vpnScene: 'office');
      expect(copy.usageCount, 9);
      expect(copy.vpnScene, 'office');
      expect(copy.key, 'image');
      final legacy = XboardAiChatSetting.fromJson({
        'auto_connect_enabled': false,
      });
      expect(legacy.autoConnectEnabled, isFalse);
      final legacyTools = XboardAiTools.fromJson({
        'web_search_max_sources': 7,
        'auto_connect_max_attempts': 4,
      });
      expect(legacyTools.webSearchMaxSources, 7);
      expect(legacyTools.autoConnectMaxAttempts, 4);
      final result = XboardAiAppsResult.fromJson({
        'apps': const [],
        'usage_stats': {
          'words': {'use_count': 0, 'last_used_at': null},
          'ppt': {'use_count': 3, 'last_used_at': '2026-12-16T10:00:00+08:00'},
        },
      });
      expect(aiUsageFromAppsResult(result).containsKey('words'), isFalse);
      expect(aiUsageFromAppsResult(result)['ppt']?.count, 3);
      final rec = XboardAiRecommendation.fromJson({
        'key': 'ppt',
        'name': 'PPT助手',
        'line': 'PPT助手：给个主题，还你一份 PPT',
      });
      expect(rec.slogan, '给个主题，还你一份 PPT');
    });

    test('chat payload variants', () {
      const messages = [XboardAiChatMessage(role: 'user', content: 'hi')];
      final auto = aiChatPayload(
        model: 'm',
        messages: messages,
        stream: true,
        webMode: AiWebSearchMode.auto,
        temporary: true,
        assistantId: 'preset:x',
      );
      expect(auto['stream'], isTrue);
      expect(auto['temporary'], isTrue);
      expect(auto['assistant_id'], 'preset:x');
      expect(auto.containsKey('web_search'), isFalse);
      final force = aiChatPayload(messages: messages, webSearch: true);
      expect(force['web_search'], isTrue);
      expect(force['web_search_mode'], 'force');
    });

    test('chat store helpers', () {
      expect(
        aiChatTitleFor(const [
          XboardAiChatMessage(role: 'assistant', content: 'x'),
          XboardAiChatMessage(role: 'user', content: '  你好   世界  '),
        ]),
        '你好 世界',
      );
      expect(aiChatTitleFor(const []), '');
      final now = DateTime(2026, 12, 16, 12);
      expect(aiChatDayGroup(now.millisecondsSinceEpoch, now: now), 0);
      expect(
        aiChatDayGroup(
          now.subtract(const Duration(days: 1)).millisecondsSinceEpoch,
          now: now,
        ),
        1,
      );
      expect(
        aiChatDayGroup(
          now.subtract(const Duration(days: 5)).millisecondsSinceEpoch,
          now: now,
        ),
        2,
      );
      const session = AiChatSession(
        id: 's1',
        updatedAt: 1765900000000,
        title: 't',
        origin: '原联网搜索',
        messages: [
          XboardAiChatMessage(role: 'user', content: 'q'),
          XboardAiChatMessage(
            role: 'assistant',
            content: 'a',
            webSearchUsed: true,
            webCostCents: 16,
            sources: [XboardAiAppSource(title: 't', url: 'https://x.example')],
          ),
        ],
      );
      final exported = aiChatExportJson([session]);
      final imported = aiChatImportJson(exported);
      expect(imported?.single.id, 's1');
      expect(imported?.single.origin, '原联网搜索');
      expect(aiChatImportJson('not json'), isNull);
      final merged = aiChatMergeSessions([session], [session]);
      expect(merged.length, 1);
    });

    test('internal apps helpers', () {
      final builtIns = aiBuiltInInternalApps();
      expect(builtIns.length, 7);
      expect(builtIns.any((a) => a.key == 'search'), isFalse);
      final merged = aiMergeInternalApps(const [
        XboardAiInternalApp(key: 'search', name: '联网搜索'),
        XboardAiInternalApp(key: 'words', name: '英语背单词（服务端）'),
      ]);
      expect(merged.any((a) => a.key == 'search'), isFalse);
      expect(merged.length, 7);
      expect(aiAppCategoryLabel('top'), isNotEmpty);
      expect(aiPriceHintCents('¥0.16'), 16);
      expect(aiParseNumber('1,234.5'), 1234.5);
      expect(aiParseNumber('abc'), isNull);
      expect(aiLooksLikeDate('2026-12-16'), isTrue);
      final table = aiParseDelimited('a,b\n1,2\n3,4');
      expect(table.rows.length, greaterThan(0));
    });

    test('auto-connect decision branches', () {
      AutoConnectDecision decide({
        bool? requiresVpn = true,
        bool enabled = true,
        String? manualNode,
        bool manualDisconnected = false,
        bool running = false,
        String? focusedNode,
        bool focusedKnownInvalid = false,
        bool directMode = false,
      }) => autoConnectDecision(
        requiresVpn: requiresVpn,
        enabled: enabled,
        manualNode: manualNode,
        manualDisconnected: manualDisconnected,
        running: running,
        focusedNode: focusedNode,
        focusedKnownInvalid: focusedKnownInvalid,
        directMode: directMode,
      );
      expect(decide(requiresVpn: false), AutoConnectDecision.notNeeded);
      expect(decide(requiresVpn: null), AutoConnectDecision.notNeeded);
      expect(decide(directMode: true), AutoConnectDecision.directModePrompt);
      expect(
        decide(running: true, focusedNode: 'n1'),
        AutoConnectDecision.alreadyConnected,
      );
      expect(
        decide(
          running: true,
          focusedNode: 'n1',
          manualNode: 'n1',
          focusedKnownInvalid: true,
        ),
        AutoConnectDecision.manualBlocked,
      );
      expect(
        decide(manualDisconnected: true),
        AutoConnectDecision.promptConfirm,
      );
      expect(decide(manualNode: 'n2'), AutoConnectDecision.connectManual);
      expect(decide(enabled: false), AutoConnectDecision.promptConfirm);
      expect(decide(), AutoConnectDecision.autoPick);
    });

    test('cost note and mode phrases', () {
      expect(
        aiChatCostNote(
          webSearchUsed: true,
          modelCostCents: 3,
          webCostCents: null,
          webPriceCents: 16,
        ),
        contains('联网费'),
      );
      expect(
        aiChatCostNote(
          webSearchUsed: false,
          modelCostCents: null,
          webCostCents: null,
          webPriceCents: 16,
          modelFree: true,
        ),
        contains('免费模型'),
      );
      expect(
        aiWebSearchModeFor('search the web for prices', switchOn: false),
        AiWebSearchMode.force,
      );
      expect(
        aiWebSearchModeFor('offline please', switchOn: true),
        AiWebSearchMode.off,
      );
      expect(aiWebStatusText('reading'), contains('来源'));
      expect(aiWebStatusText('no_result'), contains('未检索'));
      expect(aiWebStatusText('skipped'), contains('无需联网'));
    });

    test('chat store persistence and migration', () async {
      SharedPreferences.setMockInitialValues({});
      final store = AiChatStore();
      const session = AiChatSession(
        id: 's9',
        updatedAt: 1765900000000,
        title: 'hello',
        messages: [XboardAiChatMessage(role: 'user', content: 'hi')],
      );
      await store.saveSessions([session]);
      final loaded = await store.loadSessions();
      expect(loaded.single.id, 's9');
      final migrated = aiChatMigrateAutoSessions(loaded, 'model-x');
      expect(migrated.single.modelId, 'model-x');
      expect(aiChatMigrateAutoSessions(loaded, null).single.modelId, isNull);
      const models = [
        XboardAiModel(id: 'a', provider: 'p', priceTier: 'premium'),
        XboardAiModel(id: 'b', provider: 'p', priceTier: 'standard'),
        XboardAiModel(id: 'c', provider: 'q', priceTier: 'free'),
      ];
      expect(aiChatDowngradeModel(models, models.first)?.id, 'b');
      expect(aiChatDowngradeModel(models, models.last), isNull);
    });

    test('data table helpers', () {
      final table = aiParseDelimited(
        '日期,金额,手机号\n2026-12-01,100,13800000000\n2026-12-02,,13800000001\n2026-12-02,,13800000001',
      );
      expect(aiColumnType(table, 0), '日期');
      expect(aiColumnType(table, 1), '数值');
      final quality = aiDataQuality(table);
      expect(quality.emptyCells, greaterThan(0));
      expect(quality.duplicateRows, 1);
      expect(quality.notes, isNotEmpty);
      expect(aiSensitiveColumns(table), contains('手机号'));
      expect(aiParseNumber('¥1,200元'), 1200);
      expect(aiLooksLikeDate('hello'), isFalse);
    });

    test('usage store corrupt payloads degrade empty', () async {
      SharedPreferences.setMockInitialValues({
        'besthubs.ai.appUsage.v1': 'not-json',
        'besthubs.ai.appUsage.merged.v1': '[1,2]',
      });
      final store = AiAppUsageStore();
      expect(await store.load(), isEmpty);
      expect(await store.loadMerged(), isEmpty);
      expect(await store.pendingMergeItems(), isEmpty);
    });

    test('merged snapshot mark-all and web meta variants', () async {
      SharedPreferences.setMockInitialValues({});
      final store = AiAppUsageStore();
      await store.recordUse('words', atMs: 1765900000000);
      await store.recordUse('words', atMs: 1765903600000);
      var pending = await store.pendingMergeItems();
      expect(pending.single.count, 2);
      await store.markAllMerged();
      pending = await store.pendingMergeItems();
      expect(pending, isEmpty);
      await store.recordUse('ppt', atMs: 1765907200000);
      pending = await store.pendingMergeItems();
      expect(pending.single.key, 'ppt');
      final meta = aiChatWebMetaFromJson({
        'citations': [
          {'title': 'A', 'url': 'https://a.example/x'},
        ],
        'web_search': {'used': true, 'cost_cents': 16},
      });
      expect(meta.used, isTrue);
      expect(meta.webCost, 16);
      expect(meta.sources.single.url, 'https://a.example/x');
      final empty = aiChatWebMetaFromJson({});
      expect(empty.used, isFalse);
      expect(empty.sources, isEmpty);
    });

    test('model pool, human error, merge usage', () {
      const overview = XboardAiOverview();
      const app = XboardAiInternalApp(
        key: 'words',
        name: '英语背单词',
        models: [
          XboardAiAppModel(id: 'm1', name: 'M1', category: 'top'),
          XboardAiAppModel(
            id: 'm2',
            name: 'M2',
            category: 'free',
            allowed: false,
          ),
          XboardAiAppModel(id: 'm1', name: 'dup', category: 'top'),
          XboardAiAppModel(id: 'm3', name: 'M3', category: 'open'),
        ],
      );
      final pool = aiAppModelPool(app, overview);
      expect(pool.map((m) => m.id), ['m1', 'm3', 'm2']);
      expect(aiAppCategoryLabel('free'), '免费模型');
      expect(aiAppCategoryLabel('open'), '开源模型');
      expect(aiAppCategoryLabel('top'), '顶级模型');
      expect(aiAppHumanError(Exception('余额不足')), contains('余额'));
      expect(aiAppHumanError(Exception('timeout')), isNotEmpty);
      final merged = aiMergeAppUsage(
        {'words': const AiAppUsage(count: 5, lastUsedAt: 10)},
        {'words': const AiAppUsage(count: 3, lastUsedAt: 20)},
      );
      expect(merged['words']?.count, 5);
      expect(merged['words']?.lastUsedAt, 20);
      final fromNull = aiUsageFromAppsResult(null);
      expect(fromNull, isEmpty);
    });

    test('recommended questions fallback', () async {
      final questions = aiRecommendedQuestions(
        3,
        remote: const ['  q1  ', '', 'q2'],
        count: 2,
      );
      expect(questions.length, 2);
      final builtin = aiRecommendedQuestions(1, count: 3);
      expect(builtin.length, 3);
      final loaded = await aiLoadRecommendedQuestions(
        seed: 1,
        fetcher: () async => ['s1', 's2'],
        count: 2,
      );
      expect(loaded, ['s1', 's2']);
      final failed = await aiLoadRecommendedQuestions(
        seed: 1,
        fetcher: () async => throw Exception('down'),
        count: 2,
      );
      expect(failed.length, 2);
      final noFetcher = await aiLoadRecommendedQuestions(seed: 2, count: 2);
      expect(noFetcher.length, 2);
    });

    test('default model resolution branches', () {
      const pool = [
        XboardAiAppModel(
          id: 'paid',
          name: 'P',
          category: 'top',
          allowed: true,
          priceHint: '¥0.50',
        ),
        XboardAiAppModel(
          id: 'free1',
          name: 'F',
          category: 'free',
          allowed: true,
        ),
        XboardAiAppModel(
          id: 'img',
          name: 'I',
          category: 'top',
          allowed: true,
          supportsImage: true,
          priceHint: '¥0.20',
        ),
      ];
      const app = XboardAiInternalApp(key: 'words', name: '英语背单词');
      expect(aiAppDefaultModel(app, pool, storedId: 'paid')?.id, 'paid');
      expect(aiAppDefaultModel(app, pool)?.id, 'free1');
      final replaced = aiAppDefaultResolution(app, pool, storedId: 'gone');
      expect(replaced.model?.id, 'free1');
      expect(replaced.replacedFrom, 'gone');
      expect(replaced.noFree, isFalse);
      final imageOnly = aiAppDefaultResolution(app, pool, requireImage: true);
      expect(imageOnly.model?.id, 'img');
      expect(imageOnly.noFree, isTrue);
      const panelApp = XboardAiInternalApp(
        key: 'ppt',
        name: 'PPT助手',
        defaultModel: 'paid',
        defaultMode: 'specified',
      );
      expect(aiAppDefaultModel(panelApp, pool)?.id, 'paid');
      expect(aiAppDefaultModel(app, const []), isNull);
    });

    test('chat store prefs roundtrip', () async {
      SharedPreferences.setMockInitialValues({});
      final store = AiChatStore();
      expect(await store.loadDefaultModel(), isNull);
      await store.saveDefaultModel('model-a');
      expect(await store.loadDefaultModel(), 'model-a');
      expect(await store.loadDefaultModelManual(), isTrue);
      await store.saveDefaultModel(null, manual: false);
      expect(await store.loadDefaultModel(), isNull);
      expect(await store.loadDefaultParams(), isNull);
      await store.savePrefs({'web_search': true, 'n': 3});
      final prefs = await store.loadPrefs();
      expect(prefs['web_search'], isTrue);
      expect(prefs['n'], 3);
    });

    test('chat params and sources parsing', () async {
      SharedPreferences.setMockInitialValues({});
      final store = AiChatStore();
      const params = AiChatParams(temperature: 0.3, topP: 0.9, maxTokens: 512);
      await store.saveDefaultParams(params);
      final loaded = await store.loadDefaultParams();
      expect(loaded?.temperature, 0.3);
      expect(loaded?.maxTokens, 512);
      final fromJson = AiChatParams.fromJson({
        'preset': 'unknown-preset',
        'temperature': '0.5',
      });
      expect(fromJson.temperature, 0.5);
      final sources = aiSourcesFromJson([
        {'title': 'A', 'url': 'https://a.example'},
        {'url': 'https://b.example'},
        'https://c.example',
        {'title': 'no url'},
        42,
      ]);
      expect(sources.length, greaterThanOrEqualTo(2));
      expect(sources.first.url, 'https://a.example');
      expect(aiSourcesFromJson(null), isEmpty);
      expect(aiSourcesFromJson('x'), isEmpty);
    });
  });
}
