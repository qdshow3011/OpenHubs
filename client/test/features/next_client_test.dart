import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/quick_connect/scenario.dart';
import 'package:shtong/features/quick_connect/scene_memory.dart';
import 'package:shtong/features/xboard/ai_common.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:flutter_test/flutter_test.dart';

CatalogNode _node(
  String name, {
  String region = '',
  bool? online,
  bool maintenance = false,
}) {
  return CatalogNode(
    name: name,
    groupName: 'BestHubs',
    groupType: GroupType.Selector,
    region: region,
    online: online,
    maintenance: maintenance,
  );
}

void main() {
  group('scenes', () {
    test('legacy scenes migrate onto their successor', () {
      expect(
        OverseasScenarioInfo.fromStorageKey('streaming'),
        OverseasScenario.general,
      );
      // Scheme 5 section 9: 办公社交 is back (work, with social folded
      // in); 智能分流 / 全局代理 moved to the routing rule, so a stored
      // smart/global scene lands on 普通跨境.
      expect(
        OverseasScenarioInfo.fromStorageKey('social'),
        OverseasScenario.work,
      );
      expect(
        OverseasScenarioInfo.fromStorageKey('work'),
        OverseasScenario.work,
      );
      expect(
        OverseasScenarioInfo.fromStorageKey('smart'),
        OverseasScenario.general,
      );
      expect(
        OverseasScenarioInfo.fromStorageKey('global'),
        OverseasScenario.general,
      );
      // 完善方案3第5项：办公社交首位、AI应用其次.
      expect(sceneChoices, [
        OverseasScenario.work,
        OverseasScenario.ai,
        OverseasScenario.general,
      ]);
    });
  });

  group('one-click eligibility', () {
    test('offline flag never makes a node ineligible', () {
      final node = _node('US 01', online: false);
      expect(node.usable, isTrue);
      expect(scenarioEligible(node, OverseasScenario.ai), isTrue);
    });

    test('flag-only names resolve their region', () {
      expect(regionCodeOf(name: '🇯🇵 节点 1'), 'JP');
      expect(regionCodeOf(name: '🇨🇭 节点 2'), 'CH');
      expect(regionOfNode(name: '🇯🇵 节点 1'), '日本');
      expect(
        scenarioEligible(_node('🇭🇰 节点', online: true), OverseasScenario.ai),
        isFalse,
      );
    });

    test('bare region code field counts', () {
      expect(regionCodeOf(region: 'JP'), 'JP');
      expect(regionCodeOf(region: 'HK'), 'HK');
    });

    test('unknown-region nodes are AI last-resort candidates', () {
      final nodes = [_node('神秘节点 A'), _node('神秘节点 B')];
      final ranked = rankScenarioNodes(nodes, OverseasScenario.ai);
      expect(ranked.length, 2);
      final breakdown = sceneEligibilityBreakdown(nodes, OverseasScenario.ai);
      expect(breakdown.unknownRegion, 2);
      expect(breakdown.describe(), contains('地区未知 2 个'));
    });

    test('known eligible nodes beat the unknown fallback', () {
      final nodes = [_node('神秘节点'), _node('US 01')];
      final ranked = rankScenarioNodes(nodes, OverseasScenario.ai);
      expect(ranked.map((node) => node.name), ['US 01']);
    });

    test('breakdown counts excluded and unusable', () {
      final nodes = [
        _node('HK 01'),
        _node('US 01'),
        _node('JP 01', maintenance: true),
      ];
      final breakdown = sceneEligibilityBreakdown(nodes, OverseasScenario.ai);
      expect(breakdown.total, 3);
      expect(breakdown.eligible, 1);
      expect(breakdown.excludedRegion, 1);
      expect(breakdown.unusable, 1);
    });
  });

  group('scene node memory', () {
    test('round-trips per scene with manual flag and verified time', () {
      final at = DateTime.fromMillisecondsSinceEpoch(1700000000000);
      final memories = const SceneNodeMemories()
          .withMemory(
            OverseasScenario.ai,
            SceneNodeMemory(nodeName: 'US 01', manual: true, verifiedAt: at),
          )
          .withMemory(
            OverseasScenario.work,
            const SceneNodeMemory(nodeName: 'JP 01'),
          );
      final decoded = SceneNodeMemories.decode(memories.encode());
      expect(decoded.of(OverseasScenario.ai)?.nodeName, 'US 01');
      expect(decoded.of(OverseasScenario.ai)?.manual, isTrue);
      expect(decoded.of(OverseasScenario.ai)?.verifiedAt, at);
      expect(decoded.of(OverseasScenario.work)?.nodeName, 'JP 01');
      expect(decoded.of(OverseasScenario.work)?.manual, isFalse);
      expect(decoded.of(OverseasScenario.general), isNull);
    });

    test('办公社交 keeps its own memory, social folds into it', () {
      final decoded = SceneNodeMemories.decode(
        '{"social":{"node":"SG 01","manual":true},'
        '"work":{"node":"JP 01","manual":true}}',
      );
      expect(decoded.of(OverseasScenario.work)?.nodeName, 'JP 01');
      final socialOnly = SceneNodeMemories.decode(
        '{"social":{"node":"SG 01","manual":true}}',
      );
      expect(socialOnly.of(OverseasScenario.work)?.nodeName, 'SG 01');
    });

    test('garbage decodes to empty', () {
      expect(SceneNodeMemories.decode('nope').byScene, isEmpty);
      expect(SceneNodeMemories.decode(null).byScene, isEmpty);
    });
  });

  group('trial and pricing parsing', () {
    test('bootstrap carries trial, balance and pricing', () {
      final bootstrap = XboardBootstrap.fromJson({
        'user': {'email': 'a@b.c', 'balance': 12345},
        'trial': {
          'active': true,
          'traffic_total': 10737418240,
          'traffic_used': 1073741824,
          'expires_at': 2000000000,
        },
        'pricing': {
          'traffic_cny_per_gb': 0.35,
          'token_multiplier': 1.8,
          'exchange_rate': 7.2,
          'min_recharge_cents': 10000,
        },
      });
      expect(bootstrap.trial?.active, isTrue);
      expect(bootstrap.trial?.remainingBytes, 10737418240 - 1073741824);
      expect(bootstrap.balanceCents, 12345);
      expect(bootstrap.pricing?.trafficCnyPerGb, 0.35);
      expect(bootstrap.pricing?.tokenMultiplier, 1.8);
    });

    test('no trial fields means no trial', () {
      final bootstrap = XboardBootstrap.fromJson({
        'user': {'email': 'a@b.c'},
      });
      expect(bootstrap.trial, isNull);
    });
  });

  group('trial board 16', () {
    XboardAiModel model(
      String name, {
      double? index,
      bool? open,
      String company = '',
    }) {
      return XboardAiModel(
        id: name.toLowerCase().replaceAll(' ', '-'),
        name: name,
        company: company,
        intelligenceIndex: index,
        openSource: open,
      );
    }

    test('synced board splits 10 closed / 6 open by index', () {
      final overview = XboardAiOverview(
        models: [
          for (var i = 0; i < 12; i++)
            model('Closed $i', index: 60.0 - i, open: false),
          for (var i = 0; i < 8; i++)
            model('Open $i', index: 47.0 - i, open: true),
          model('Unlisted', index: null, open: null),
        ],
      );
      final board = aiTrialBoardOf(overview);
      expect(board.closed.length, 10);
      expect(board.open.length, 6);
      expect(board.closed.first.model.name, 'Closed 0');
      expect(board.open.first.model.name, 'Open 0');
    });

    test('snapshot matching fills older panels', () {
      final overview = XboardAiOverview(
        models: [
          model('Claude Sonnet 5.5'),
          model('DeepSeek V4.1 Flash'),
          model('Claude Fable 5.2'),
          model('Some Other Model'),
        ],
      );
      final board = aiTrialBoardOf(overview);
      expect(board.closed.map((row) => row.model.name), [
        'Claude Fable 5.2',
        'Claude Sonnet 5.5',
      ]);
      expect(board.open.single.model.name, 'DeepSeek V4.1 Flash');
      expect(aiTrialDefaultModel(overview)?.name, 'Claude Sonnet 5.5');
    });
  });
}
