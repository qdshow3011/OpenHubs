import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shtong/features/quick_connect/auto_connect.dart';
import 'package:shtong/features/xboard/openhubs_home_page.dart';
import 'package:shtong/features/xboard/api_client.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/state.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/preferences.dart';
import '../helpers/test_app.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.routes);

  final Map<String, Object?> routes;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final body = routes[options.uri.path];
    return ResponseBody.fromString(
      jsonEncode(body ?? {'status': 'fail', 'message': 'no route'}),
      body == null ? 404 : 200,
      headers: {
        'content-type': ['application/json; charset=utf-8'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> _ok(Object? data) => {'status': 'success', 'data': data};

Map<String, Object?> _overviewJson({bool entitlement = true}) {
  return {
    'entitlement': entitlement
        ? {
            'plan_name': 'AI标准版',
            'quota_cny_cents': 8000,
            'used_cny_cents': 1234,
            'reserved_cny_cents': 100,
            'extra_quota_cny_cents': 2000,
            'remaining_cny_cents': 8666,
            'key_limit': 5,
            'concurrency': 3,
            'rpm': 60,
            'expires_at': 1893456000,
          }
        : null,
    'models': [
      {
        'id': 'openai/gpt-x',
        'provider': 'OpenAI',
        'name': 'GPT X',
        'category': 'chat',
        'context_length': 128000,
        'capabilities': ['tools', 'vision'],
        'price_tier': 'standard',
        'aliases': ['besthubs/balanced'],
        'prompt_price': '0.00000015',
        'completion_price': '0.0000006',
      },
      {
        'id': 'openai/embed-x',
        'provider': 'OpenAI',
        'name': 'Embed X',
        'category': 'embedding',
        'capabilities': ['embeddings'],
      },
    ],
    'keys': [
      {
        'id': 7,
        'name': 'Cursor',
        'key_prefix': 'bh-sk-abcd',
        'monthly_subquota_cny_cents': 5000,
        'used_cny_cents': 321,
        'remaining_cny_cents': 4679,
        'allowed_models': ['openai/gpt-x'],
        'enabled': true,
        'last_used_at': 1893456000,
      },
    ],
    'usage_summary': {
      'month_cost_cny_cents': 1234,
      'request_count': 42,
      'by_model': [
        {'model': 'openai/gpt-x', 'cost_cny_cents': 1234, 'request_count': 42},
      ],
      'by_key': {
        'Cursor': {'cost_cny_cents': 321, 'request_count': 9},
      },
    },
    'ai_base_url': 'https://ai.example.com/v1',
  };
}

class _FakeXboard extends Xboard {
  _FakeXboard(this.preset);

  final XboardState preset;
  var syncCalls = 0;

  @override
  XboardState build() => preset;

  @override
  Future<void> init() async {}

  @override
  Future<void> refreshAiOverview() async {}

  @override
  Future<void> syncAccount({bool importProfile = true}) async {
    syncCalls++;
  }
}

/// Startup auto-connect polls for node groups on a 500ms timer;
/// these view tests inject a no-op so no timer outlives the test.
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
  group('ai models', () {
    test('overview parses entitlement, models, keys and usage', () {
      final overview = XboardAiOverview.fromJson(_overviewJson());
      expect(overview.hasEntitlement, isTrue);
      expect(overview.entitlement?.planName, 'AI标准版');
      expect(overview.entitlement?.totalCents, 10000);
      expect(overview.entitlement?.remainingCents, 8666);
      expect(overview.chatModels.single.id, 'openai/gpt-x');
      expect(overview.chatModels.single.matches('balanced'), isTrue);
      expect(overview.chatModels.single.promptPrice, 0.00000015);
      expect(overview.chatModels.single.completionPrice, 0.0000006);
      final embedding = overview.models.singleWhere(
        (model) => model.id == 'openai/embed-x',
      );
      expect(embedding.promptPrice, isNull);
      expect(embedding.completionPrice, isNull);
      expect(overview.keys.single.keyPrefix, 'bh-sk-abcd');
      expect(overview.usageSummary.monthCostCents, 1234);
      expect(overview.usageSummary.byModel.single.label, 'openai/gpt-x');
      expect(overview.usageSummary.byKey.single.label, 'Cursor');
      expect(overview.aiBaseUrl, 'https://ai.example.com/v1');
    });

    test('missing entitlement and remaining are derived safely', () {
      final overview = XboardAiOverview.fromJson(
        _overviewJson(entitlement: false),
      );
      expect(overview.hasEntitlement, isFalse);
      final entitlement = XboardAiEntitlement.fromJson({
        'quota_cny_cents': 3000,
        'used_cny_cents': 500,
      });
      expect(entitlement.remainingCents, 2500);
      expect(entitlement.usedFraction, closeTo(500 / 3000, 0.0001));
    });

    test('created key accepts nested and flat shapes', () {
      final nested = XboardAiCreatedKey.fromJson({
        'key': {'id': 1, 'name': 'A', 'key_prefix': 'bh-sk-a'},
        'secret': 'bh-sk-secret-a',
      });
      expect(nested.key.id, 1);
      expect(nested.secret, 'bh-sk-secret-a');
      final flat = XboardAiCreatedKey.fromJson({
        'id': 2,
        'key_prefix': 'bh-sk-b',
        'secret': 'bh-sk-secret-b',
      });
      expect(flat.key.keyPrefix, 'bh-sk-b');
      expect(flat.secret, 'bh-sk-secret-b');
    });

    test('chat content reads OpenAI and plain shapes', () {
      expect(
        xboardAiChatContent({
          'choices': [
            {
              'message': {'content': 'hello'},
            },
          ],
        }),
        'hello',
      );
      expect(xboardAiChatContent({'content': 'plain'}), 'plain');
      expect(xboardAiChatContent(const {}), '');
    });

    test('amounts format as CNY yuan from cents', () {
      expect(formatCnyCents(0), '¥0.00');
      expect(formatCnyCents(8666), '¥86.66');
      expect(formatCnyCents(25000), '¥250.00');
    });

    test('plan product types classify vpn, ai and combo', () {
      final vpn = XboardPlan.fromJson({
        'id': 1,
        'name': 'VPN',
        'product_type': 'vpn',
        'transfer_enable': 100,
      });
      final ai = XboardPlan.fromJson({
        'id': 2,
        'name': 'AI',
        'product_type': 'ai',
        'ai_quota_cents': 3000,
        'ai_key_limit': 2,
      });
      final combo = XboardPlan.fromJson({
        'id': 3,
        'name': 'Combo',
        'ai_quota_cny_cents': 8000,
        'transfer_enable': 100,
      });
      expect(vpn.hasVpn, isTrue);
      expect(vpn.hasAi, isFalse);
      expect(ai.isAiOnly, isTrue);
      expect(ai.aiQuotaCents, 3000);
      expect(ai.aiKeyLimit, 2);
      expect(combo.isCombo, isTrue);
    });
  });

  group('ai api', () {
    test('overview, keys, usage and chat hit the panel paths', () async {
      final adapter = _Adapter({
        '/api/v1/user/ai/overview': _ok(_overviewJson()),
        '/api/v1/user/ai/keys': _ok({
          'key': {'id': 9, 'name': 'Cursor', 'key_prefix': 'bh-sk-new'},
          'secret': 'bh-sk-new-secret',
        }),
        '/api/v1/user/ai/keys/9/disable': _ok(true),
        '/api/v1/user/ai/keys/9/enable': _ok(true),
        '/api/v1/user/ai/keys/9/delete': _ok(true),
        '/api/v1/user/ai/usage': _ok({
          'month_cost_cny_cents': 100,
          'request_count': 2,
        }),
        '/api/v1/user/ai/chat': _ok({
          'choices': [
            {
              'message': {'content': 'pong'},
            },
          ],
        }),
      });
      final client = XboardApiClient(
        baseUrl: 'panel.example.com',
        dio: Dio()..httpClientAdapter = adapter,
        authData: 'Bearer token',
      );
      expect((await client.aiOverview()).hasEntitlement, isTrue);
      final created = await client.aiCreateKey(
        name: 'Cursor',
        monthlySubquotaCents: 5000,
      );
      expect(created.secret, 'bh-sk-new-secret');
      expect(adapter.requests.last.data, {
        'name': 'Cursor',
        'monthly_subquota_cny_cents': 5000,
      });
      await client.aiDisableKey(9);
      await client.aiEnableKey(9);
      await client.aiDeleteKey(9);
      expect((await client.aiUsage()).requestCount, 2);
      final reply = await client.aiChat(
        model: 'openai/gpt-x',
        messages: const [XboardAiChatMessage(role: 'user', content: 'ping')],
      );
      expect(reply.content, 'pong');
      expect(adapter.requests.last.data, {
        'model': 'openai/gpt-x',
        'messages': [
          {'role': 'user', 'content': 'ping'},
        ],
        'web_search_mode': 'auto',
        'max_tokens': 8192,
        'reasoning': {'effort': 'low', 'exclude': true},
      });
      expect(
        adapter.requests.map((request) => request.uri.path),
        containsAll([
          '/api/v1/user/ai/overview',
          '/api/v1/user/ai/keys/9/disable',
          '/api/v1/user/ai/keys/9/enable',
          '/api/v1/user/ai/keys/9/delete',
          '/api/v1/user/ai/usage',
          '/api/v1/user/ai/chat',
        ]),
      );
    });

    test('chat accepts a bare OpenAI body without the envelope', () async {
      final adapter = _Adapter({
        '/api/v1/user/ai/chat': {
          'choices': [
            {
              'message': {'content': 'bare'},
            },
          ],
        },
      });
      final client = XboardApiClient(
        baseUrl: 'panel.example.com',
        dio: Dio()..httpClientAdapter = adapter,
      );
      expect(
        (await client.aiChat(model: 'm', messages: const [])).content,
        'bare',
      );
    });
  });

  group('ai view', () {
    Future<void> pumpAi(WidgetTester tester, XboardState state) async {
      await mockPreferences();
      tester.view.physicalSize = const Size(1200, 4800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(
        overrides: [
          xboardProvider.overrideWith(() => _FakeXboard(state)),
          autoConnectProvider.overrideWith(_FakeAutoConnect.new),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(locale: Locale('zh'), child: OpenHubsHomePage()),
        ),
      );
      await tester.pump();
      // Home defaults to the AI store shelf; these tests exercise chat.
      final chatTab = find.text('AI对话');
      if (chatTab.evaluate().isNotEmpty) {
        await tester.tap(chatTab);
        await tester.pump();
      }
    }

    testWidgets('signed out prompts to sign in first', (tester) async {
      await pumpAi(tester, const XboardState(initialized: true));
      expect(find.text('请先登录 OpenHubs账号'), findsOneWidget);
      // 完善方案3第8/9项：无前往账号页，宣传话语照定稿.
      expect(find.text('前往账号页'), findsNothing);
      expect(find.text('OpenHubs — AI 应用加速器'), findsOneWidget);
      expect(find.textContaining('一键连接，畅通全球'), findsOneWidget);
    });

    testWidgets('insufficient balance shows recharge entry, chat stays', (
      tester,
    ) async {
      await pumpAi(
        tester,
        XboardState(
          authed: true,
          initialized: true,
          bootstrap: const XboardBootstrap(
            accountStatus: 'insufficient_balance',
          ),
          aiOverview: XboardAiOverview.fromJson(
            _overviewJson(entitlement: false),
          ),
        ),
      );
      expect(find.textContaining('余额不足'), findsWidgets);
      expect(find.text('尚未开通AI套餐'), findsNothing);
      expect(find.text('查看AI与组合套餐'), findsNothing);
    });

    testWidgets(
      'chat with drawer, app store and settings split, model go-chat',
      (tester) async {
        await pumpAi(
          tester,
          XboardState(
            authed: true,
            initialized: true,
            aiOverview: XboardAiOverview.fromJson(_overviewJson()),
          ),
        );
        // No quota strip, no tabs: opens straight into chat.
        expect(find.textContaining('¥86.66'), findsNothing);
        expect(find.text('模型配置'), findsNothing);
        expect(find.text('应用推荐'), findsNothing);
        expect(find.textContaining('已自动配置'), findsNothing);
        expect(find.textContaining('已选择并自动配置'), findsNothing);
        expect(find.text('有问题，随便问'), findsOneWidget);
        // Drawer: 首页/图像/应用 + 聊天 history + bottom search/new.
        await tester.tap(find.bySemanticsLabel('会话'));
        await tester.pump();
        expect(find.text('首页'), findsWidgets);
        expect(find.text('图像'), findsOneWidget);
        expect(find.text('应用'), findsOneWidget);
        expect(find.text('更多'), findsNothing);
        expect(find.text('应用仓库'), findsNothing);
        expect(find.text('聊天'), findsOneWidget);
        expect(find.bySemanticsLabel('新建'), findsOneWidget);
        expect(find.text('新建'), findsOneWidget);
        // Search is an icon in the bottom-right capsule; tapping it
        // opens the independent search page （方案第7项）.
        expect(find.bySemanticsLabel('搜索'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('搜索'));
        await tester.pump();
        expect(find.byType(EditableText), findsWidgets);
        await tester.tap(find.bySemanticsLabel('关闭').last);
        await tester.pump();
        // 设置 only carries 记忆/数据/接入/外观.
        await tester.tap(find.bySemanticsLabel('设置'));
        await tester.pump();
        for (final group in ['记忆', '数据', '接入', '外观']) {
          expect(find.text(group), findsWidgets, reason: group);
        }
        expect(find.text('模型试用'), findsNothing);
        await tester.tap(find.text('关闭'));
        await tester.pump();
        // 应用 goes to the apps tab; 图像直达图像生成页.
        await tester.tap(find.bySemanticsLabel('会话'));
        await tester.pump();
        await tester.tap(find.text('应用'));
        await tester.pump();
        expect(
          globalState.container.read(currentPageLabelProvider),
          PageLabel.ai,
        );
        expect(find.text('联网搜索'), findsNothing);
        await tester.tap(find.bySemanticsLabel('会话'));
        await tester.pump();
        await tester.tap(find.text('图像'));
        await tester.pump();
        // 方案2第11项： app composer carries its own placeholder,
        // same capsule style as the home chat.
        expect(find.text('输入图像描述'), findsOneWidget);
        expect(find.byType(EditableText), findsWidgets);
        // 方案十一: top right history icon only, no text, no home
        // icon; bottom four-icon menu carries the way back.
        expect(find.text('历史记录'), findsNothing);
        expect(find.bySemanticsLabel('历史记录'), findsOneWidget);
        expect(find.bySemanticsLabel('回到AI应用'), findsNothing);
        for (final tab in ['首页', '调用AI', '联网', '我的']) {
          expect(find.bySemanticsLabel(tab), findsWidgets, reason: tab);
        }
        await tester.tap(find.bySemanticsLabel('首页').last);
        await tester.pump();
        expect(find.text('有问题，随便问'), findsOneWidget);
      },
    );

    testWidgets('entitlement opens single chat, drawer 应用 goes to home store', (
      tester,
    ) async {
      await pumpAi(
        tester,
        XboardState(
          authed: true,
          initialized: true,
          subscribe: const XboardSubscribe(
            upload: 10,
            download: 20,
            transferEnable: 1000,
          ),
          aiOverview: XboardAiOverview.fromJson(_overviewJson()),
        ),
      );
      // No quota strip in the merged chat header.
      expect(find.textContaining('¥86.66'), findsNothing);
      // 三页签已取消：无模型配置/应用推荐页签，打开即对话。
      expect(find.text('模型配置'), findsNothing);
      expect(find.text('应用推荐'), findsNothing);
      expect(find.textContaining('已自动配置'), findsNothing);
      expect(find.textContaining('已选择并自动配置'), findsNothing);
      expect(find.text('GPT X'), findsWidgets);
      // 左上抽屉：聊天历史 + 应用/设置分开承载。
      await tester.tap(find.bySemanticsLabel('会话'));
      await tester.pump();
      expect(find.text('聊天'), findsOneWidget);
      expect(find.text('应用'), findsOneWidget);
      expect(find.text('更多'), findsNothing);
      expect(find.bySemanticsLabel('搜索'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('设置'));
      await tester.pump();
      for (final group in ['记忆', '数据', '接入', '外观']) {
        expect(find.text(group), findsWidgets, reason: group);
      }
      await tester.tap(find.text('关闭'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('会话'));
      await tester.pump();
      await tester.tap(find.text('应用'));
      await tester.pump();
      expect(
        globalState.container.read(currentPageLabelProvider),
        PageLabel.ai,
      );
      // 联网搜索应用已取消，入口无残留。
      expect(find.text('联网搜索'), findsNothing);
    });

    testWidgets('tapping a model sets it as default, no detail dialog', (
      tester,
    ) async {
      await pumpAi(
        tester,
        XboardState(
          authed: true,
          initialized: true,
          aiOverview: XboardAiOverview.fromJson(_overviewJson()),
        ),
      );
      await tester.tap(find.bySemanticsLabel('会话'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('设置'));
      await tester.pump();
      await tester.tap(find.text('接入').first);
      await tester.pump();
      await tester.ensureVisible(find.text('默认模型'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('默认模型'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('GPT X').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining(RegExp(r'已设为.*默认.*GPT X')), findsOneWidget);
      expect(find.text('复制备注'), findsNothing);
      expect(find.textContaining('目录排名'), findsNothing);
    });

    testWidgets('home empty state keeps greeting, no recommendations', (
      tester,
    ) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpAi(
        tester,
        XboardState(
          authed: true,
          initialized: true,
          aiOverview: XboardAiOverview.fromJson(_overviewJson()),
        ),
      );
      expect(find.text('今天想聊点什么？'), findsOneWidget);
      expect(find.text('为你推荐'), findsNothing);
      expect(find.textContaining('翻译助手：'), findsNothing);
      expect(copied, isEmpty);
    });
  });

  group('subscribe sync', () {
    test('same subscribe url ignores query, slash and domain', () {
      const base = 'https://aaa.getopenhubs.com/s/token123';
      expect(sameSubscribeUrl(base, base), isTrue);
      expect(
        sameSubscribeUrl(
          base,
          'https://aaa.getopenhubs.com/s/token123?flag=meta',
        ),
        isTrue,
      );
      expect(
        sameSubscribeUrl(base, 'https://aaa.getopenhubs.com/s/token123/'),
        isTrue,
      );
      expect(
        sameSubscribeUrl(base, 'https://panel.example.com/s/token123'),
        isTrue,
      );
      expect(
        sameSubscribeUrl(base, 'https://aaa.getopenhubs.com/s/other'),
        isFalse,
      );
      expect(
        sameSubscribeUrl(base, 'https://aaa.getopenhubs.com/s/token123/extra'),
        isFalse,
      );
      expect(sameSubscribeUrl(base, 'not a url'), isFalse);
      // A different token is a different subscription, same path or not.
      expect(
        sameSubscribeUrl(
          'https://aaa.getopenhubs.com/api/v1/client/subscribe?token=aaa',
          'https://aaa.getopenhubs.com/api/v1/client/subscribe?token=bbb',
        ),
        isFalse,
      );
      expect(
        sameSubscribeUrl(
          'https://aaa.getopenhubs.com/api/v1/client/subscribe?token=token123',
          base,
        ),
        isTrue,
      );
    });

    test('syncAccountIfStale skips a recent sync', () async {
      final container = ProviderContainer(
        overrides: [
          xboardProvider.overrideWith(
            () => _FakeXboard(
              XboardState(
                authed: true,
                initialized: true,
                lastSyncAt: DateTime.now(),
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      final fake = container.read(xboardProvider.notifier) as _FakeXboard;
      expect(
        await fake.syncAccountIfStale(maxAge: const Duration(minutes: 15)),
        isFalse,
      );
      expect(fake.syncCalls, 0);
    });

    test('syncAccountIfStale syncs when stale or never synced', () async {
      final staleContainer = ProviderContainer(
        overrides: [
          xboardProvider.overrideWith(
            () => _FakeXboard(
              XboardState(
                authed: true,
                initialized: true,
                lastSyncAt: DateTime.now().subtract(const Duration(hours: 1)),
              ),
            ),
          ),
        ],
      );
      addTearDown(staleContainer.dispose);
      final stale = staleContainer.read(xboardProvider.notifier) as _FakeXboard;
      expect(
        await stale.syncAccountIfStale(maxAge: const Duration(minutes: 15)),
        isTrue,
      );
      expect(stale.syncCalls, 1);

      final freshContainer = ProviderContainer(
        overrides: [
          xboardProvider.overrideWith(
            () =>
                _FakeXboard(const XboardState(authed: true, initialized: true)),
          ),
        ],
      );
      addTearDown(freshContainer.dispose);
      final fresh = freshContainer.read(xboardProvider.notifier) as _FakeXboard;
      expect(
        await fresh.syncAccountIfStale(maxAge: const Duration(minutes: 15)),
        isTrue,
      );
      expect(fresh.syncCalls, 1);
    });
  });

  test('key subquota and expiry inputs validate strictly', () {
    expect(parseAiKeySubquota('').invalid, isFalse);
    expect(parseAiKeySubquota('').cents, isNull);
    expect(parseAiKeySubquota('12.5').cents, 1250);
    expect(parseAiKeySubquota('abc').invalid, isTrue);
    expect(parseAiKeySubquota('0').invalid, isTrue);
    expect(parseAiKeySubquota('-3').invalid, isTrue);
    expect(parseAiKeyExpiryDays('').days, isNull);
    expect(parseAiKeyExpiryDays('30').days, 30);
    expect(parseAiKeyExpiryDays('0').invalid, isTrue);
    expect(parseAiKeyExpiryDays('99999').invalid, isTrue);
    expect(parseAiKeyExpiryDays('1.5').invalid, isTrue);
  });

  test('one-click templates carry base url, key and model', () {
    expect(
      aiOneClickTemplates,
      containsAll([
        'Cherry Studio',
        'Cursor',
        'Cline',
        'Continue',
        'Dify',
        'OpenWebUI',
      ]),
    );
    for (final template in aiOneClickTemplates) {
      final config = aiOneClickConfig(
        template,
        baseUrl: 'https://aaa.getopenhubs.com/v1',
        apiKey: 'bh-sk-test',
        model: 'openai/gpt-x',
      );
      expect(
        config,
        contains('https://aaa.getopenhubs.com/v1'),
        reason: template,
      );
      expect(config, contains('bh-sk-test'), reason: template);
      expect(config, contains('openai/gpt-x'), reason: template);
    }
  });
}
