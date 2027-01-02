import 'package:shtong/common/app_localizations.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/quick_connect/scenario.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/models/models.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

CatalogNode _node(
  String name, {
  String region = '',
  List<String> tags = const [],
  int? delayMs,
  double? rate,
  bool? online = true,
  bool favorite = false,
  bool recent = false,
}) {
  return CatalogNode(
    name: name,
    groupName: 'BestHubs',
    groupType: GroupType.Selector,
    region: region,
    tags: tags,
    delayMs: delayMs,
    rate: rate,
    online: online,
    favorite: favorite,
    recent: recent,
  );
}

void main() {
  group('region code recognition', () {
    test('panel field, tags, names and flags', () {
      expect(regionCodeOf(region: '香港', name: 'Node'), 'HK');
      expect(regionCodeOf(tags: ['region:澳门'], name: 'Node'), 'MO');
      expect(regionCodeOf(name: '🇺🇸 Los Angeles 01'), 'US');
      expect(regionCodeOf(name: 'JP Tokyo'), 'JP');
      expect(regionCodeOf(name: '新加坡 SG 01'), 'SG');
      expect(regionCodeOf(name: '中国大陆 01'), 'CN');
      expect(regionCodeOf(name: '硅谷 01'), 'US');
      expect(regionCodeOf(name: '纽约 New York 01'), 'US');
      expect(regionCodeOf(name: 'BUSINESS Node'), isNull);
      expect(regionCodeOf(name: 'Node 1'), isNull);
    });
  });

  group('AI eligibility', () {
    final nodes = [
      _node('香港 01', delayMs: 10),
      _node('澳门 01', delayMs: 12),
      _node('大陆 01', region: 'CN', delayMs: 8),
      _node('Mystery 01', delayMs: 5),
      _node('日本 01', delayMs: 60),
      _node('美国 01', delayMs: 150),
    ];

    test('the AI scene never picks HK, MO, CN or unknown', () {
      expect(selectScenarioNode(nodes, OverseasScenario.ai)?.name, '日本 01');
    });

    test('general scene may use Hong Kong but not mainland', () {
      expect(
        selectScenarioNode(nodes, OverseasScenario.general)?.name,
        'Mystery 01',
      );
      expect(
        scenarioEligible(
          _node('大陆 01', region: 'CN'),
          OverseasScenario.general,
        ),
        isFalse,
      );
    });

    test('blocked exits never win; unknown region is last resort', () {
      // Hong Kong / Macao stay excluded for AI; when nothing known is
      // eligible the unknown-region node becomes a probe candidate
      // instead of the whole list being written off.
      expect(
        selectScenarioNode([
          _node('香港 01'),
          _node('澳门 01'),
          _node('Mystery 01'),
        ], OverseasScenario.ai)?.name,
        'Mystery 01',
      );
      expect(
        selectScenarioNode([
          _node('香港 01'),
          _node('澳门 01'),
        ], OverseasScenario.ai),
        isNull,
      );
    });

    test('offline and maintenance nodes are skipped', () {
      final pick = selectScenarioNode([
        _node('日本 01', delayMs: 30, online: false),
        _node('美国 01', delayMs: 200),
      ], OverseasScenario.ai);
      expect(pick?.name, '美国 01');
    });
  });

  group('scenario selection', () {
    test('favorites and delay decide among eligible nodes', () {
      final pick = selectScenarioNode([
        _node('日本 01', delayMs: 40),
        _node('美国 01', delayMs: 300, favorite: true),
      ], OverseasScenario.ai);
      expect(pick?.name, '美国 01');
    });

    test('a node that failed verification sinks below the rest', () {
      final ranked = rankScenarioNodes(
        [_node('日本 01', delayMs: 40), _node('美国 01', delayMs: 300)],
        OverseasScenario.ai,
        demoted: {'日本 01'},
      );
      expect([for (final node in ranked) node.name], ['美国 01', '日本 01']);
    });

    test('global mode on DIRECT warns, other modes do not', () {
      final groups = [
        Group(
          type: GroupType.Selector,
          name: 'GLOBAL',
          all: const [
            Proxy(name: 'DIRECT', type: 'direct'),
            Proxy(name: '日本 01', type: 'ss'),
          ],
        ),
      ];
      expect(
        globalModeDirect(
          mode: Mode.global,
          groups: groups,
          selectedMap: {'GLOBAL': 'DIRECT'},
        ),
        isTrue,
      );
      expect(
        globalModeDirect(
          mode: Mode.global,
          groups: groups,
          selectedMap: {'GLOBAL': '日本 01'},
        ),
        isFalse,
      );
      expect(
        globalModeDirect(
          mode: Mode.rule,
          groups: groups,
          selectedMap: {'GLOBAL': 'DIRECT'},
        ),
        isFalse,
      );
    });

    test('scene group wins, main selector is the fallback', () {
      Group group(String name, {bool? hidden}) => Group(
        type: GroupType.Selector,
        name: name,
        hidden: hidden,
        all: const [Proxy(name: '日本 01', type: 'ss')],
      );
      final withScene = [group('BestHubs'), group('ChatGPT', hidden: true)];
      expect(
        scenarioGroupFor(
          withScene,
          OverseasScenario.ai,
          app: AiApp.chatgpt,
        )?.name,
        'ChatGPT',
      );
      expect(
        scenarioGroupFor(
          [group('BestHubs')],
          OverseasScenario.ai,
          app: AiApp.chatgpt,
        )?.name,
        'BestHubs',
      );
      expect(
        scenarioGroupFor(withScene, OverseasScenario.general)?.name,
        'BestHubs',
      );
      expect(
        scenarioGroupFor([
          group('BestHubs'),
          group('AI应用', hidden: true),
        ], OverseasScenario.ai)?.name,
        'AI应用',
      );
    });

    test('subscription update revalidation catches a vanished node', () {
      final nodes = [_node('日本 01'), _node('香港 01')];
      expect(
        scenarioSelectionStillEligible(
          nodes: nodes,
          scenario: OverseasScenario.ai,
          selectedNodeName: '日本 01',
        ),
        isTrue,
      );
      expect(
        scenarioSelectionStillEligible(
          nodes: nodes,
          scenario: OverseasScenario.ai,
          selectedNodeName: '香港 01',
        ),
        isFalse,
      );
      expect(
        scenarioSelectionStillEligible(
          nodes: nodes,
          scenario: OverseasScenario.ai,
          selectedNodeName: '美国 01',
        ),
        isFalse,
      );
    });

    test('storage keys round-trip; legacy flat scenes migrate to AI 应用', () {
      expect(
        OverseasScenarioInfo.fromStorageKey('chatgpt'),
        OverseasScenario.ai,
      );
      expect(
        OverseasScenarioInfo.fromStorageKey('gemini'),
        OverseasScenario.ai,
      );
      // 完善方案3第5项：默认场景办公社交.
      expect(
        OverseasScenarioInfo.fromStorageKey('nope'),
        OverseasScenario.work,
      );
      expect(OverseasScenario.ai.storageKey, 'ai');
      expect(AiAppInfo.fromStorageKey('claude'), AiApp.claude);
      expect(AiAppInfo.fromStorageKey('nope'), AiApp.general);
      expect(AiApp.chatgpt.provider, 'openai');
      expect(AiApp.chatgpt.groupName, 'ChatGPT');
      expect(AiApp.general.provider, isNull);
      expect(AiTaskInfo.fromStorageKey('coding'), AiTask.coding);
      expect(AiTaskInfo.fromStorageKey('nope'), AiTask.none);
    });
  });

  group('bootstrap scenarios', () {
    test('parses scenario metadata without node credentials', () {
      final bootstrap = XboardBootstrap.fromJson({
        'scenarios': [
          {
            'key': 'chatgpt',
            'group': 'ChatGPT',
            'ai': true,
            'excluded_regions': ['HK', 'MO', 'CN'],
            'preferred_regions': ['US', 'JP'],
          },
          {'key': 'general', 'group': null, 'ai': false},
        ],
      });
      expect(bootstrap.scenarios.length, 2);
      expect(bootstrap.scenarios.first.group, 'ChatGPT');
      expect(bootstrap.scenarios.first.excludedRegions, ['HK', 'MO', 'CN']);
      expect(bootstrap.scenarios.last.group, isNull);
    });
  });

  group('zh-Hant display text', () {
    setUp(() {
      loadAppLocalizations(
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      );
    });
    tearDown(() => loadAppLocalizations(const Locale('zh')));

    test('breakdown and region label convert, matching keys stay', () {
      const breakdown = SceneEligibilityBreakdown(
        total: 3,
        eligible: 1,
        excludedRegion: 1,
        unknownRegion: 1,
        unusable: 0,
      );
      expect(
        breakdown.describe(),
        '共 3 個節點：合格 1 個、港澳/大陸排除 1 個、地區未知 1 個、不可用 0 個',
      );
      final node = _node('🇳🇿 Node 1', region: '新西兰');
      expect(node.region, '新西兰');
      expect(node.regionLabel, '新西蘭');
      expect(regionCodeOfNode(node), 'NZ');
      expect(filterCatalog([node], '新西蘭'), [node]);
      expect(filterCatalog([node], '新西兰'), [node]);
      expect(AiApp.general.groupName, 'AI应用');
      expect(OverseasScenario.work.groupNameFor(AiApp.general), '开发办公');
    });
  });
}
