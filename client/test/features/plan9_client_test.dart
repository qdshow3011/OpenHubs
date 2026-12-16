import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/xboard/ai_internal_apps.dart';
import 'package:shtong/features/xboard/ai_common.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:flutter_test/flutter_test.dart';

CatalogNode _node(String name, int? delay) =>
    CatalogNode(name: name, groupName: 'g', delayMs: delay);

XboardAiModel _model(
  String id, {
  String group = '',
  int groupRank = 0,
  int? firstTokenMs,
  bool? open,
  String tier = '',
  double? prompt,
  double? completion,
}) => XboardAiModel(
  id: id,
  name: id,
  modelGroup: group,
  groupRank: groupRank,
  firstTokenMs: firstTokenMs,
  openSource: open,
  priceTier: tier,
  promptPrice: prompt,
  completionPrice: completion,
);

void main() {
  group('pinSelectedHomeNode （方案九第1项）', () {
    test('selected node keeps its position after a delay re-sort', () {
      final before = sortHomeNodes([
        _node('a', 100),
        _node('b', 200),
        _node('picked', 300),
        _node('c', 400),
      ]);
      expect(before.map((n) => n.name), ['a', 'b', 'picked', 'c']);
      // Connectivity test: picked is now fastest, others reshuffle.
      final after = pinSelectedHomeNode(
        sortHomeNodes([
          _node('a', 500),
          _node('b', 50),
          _node('picked', 10),
          _node('c', 60),
        ]),
        selectedName: 'picked',
        pinnedIndex: 2,
      );
      expect(after.map((n) => n.name), ['b', 'c', 'picked', 'a']);
      expect(after.indexWhere((n) => n.name == 'picked'), 2);
    });

    test('clamps the pinned index and no-ops without a selection', () {
      final nodes = [_node('a', 1), _node('b', 2)];
      expect(
        pinSelectedHomeNode(
          nodes,
          selectedName: 'a',
          pinnedIndex: 99,
        ).map((n) => n.name),
        ['b', 'a'],
      );
      expect(
        pinSelectedHomeNode(nodes, selectedName: null, pinnedIndex: 0),
        nodes,
      );
      expect(
        pinSelectedHomeNode(nodes, selectedName: 'gone', pinnedIndex: 0),
        nodes,
      );
    });
  });

  group('aiCategorizedModels （方案十：三分类 5/2/3)', () {
    test('top 5 / open 2 / free 3 from synced categories, by group rank', () {
      final overview = XboardAiOverview(
        models: [
          for (var i = 1; i <= 8; i++)
            _model('top$i', group: 'top', groupRank: 9 - i),
          for (var i = 1; i <= 6; i++)
            _model('free$i', group: 'free', groupRank: i),
        ],
        modelCategories: {
          'top': [
            for (var i = 1; i <= 8; i++) _model('top$i', groupRank: 9 - i),
          ],
          'open': [for (var i = 1; i <= 4; i++) _model('open$i', groupRank: i)],
          'free': [for (var i = 1; i <= 6; i++) _model('free$i', groupRank: i)],
        },
      );
      final board = aiCategorizedModels(overview);
      expect(board.top.map((m) => m.id), [
        'top8',
        'top7',
        'top6',
        'top5',
        'top4',
      ]);
      expect(board.open.map((m) => m.id), ['open1', 'open2']);
      expect(board.free.map((m) => m.id), ['free1', 'free2', 'free3']);
    });

    test('short category stays short, no backfill from another', () {
      final overview = XboardAiOverview(
        models: [
          for (var i = 1; i <= 5; i++)
            _model('top$i', group: 'top', groupRank: 6 - i),
          for (var i = 1; i <= 4; i++)
            _model('open$i', group: 'open', groupRank: i),
          _model('free1', group: 'free', groupRank: 1),
          _model('free2', group: 'free', groupRank: 2),
        ],
        modelCategories: {
          'top': [
            for (var i = 1; i <= 5; i++) _model('top$i', groupRank: 6 - i),
          ],
          'open': [for (var i = 1; i <= 4; i++) _model('open$i', groupRank: i)],
          'free': [
            _model('free1', groupRank: 1),
            _model('free2', groupRank: 2),
          ],
        },
      );
      final board = aiCategorizedModels(overview);
      // Caps are 5/2/3; 开源 keeps its own two, 免费 stays at two.
      expect(board.top.map((m) => m.id), [
        'top5',
        'top4',
        'top3',
        'top2',
        'top1',
      ]);
      expect(board.open.map((m) => m.id), ['open1', 'open2']);
      expect(board.free.map((m) => m.id), ['free1', 'free2']);
    });

    test('classifies locally when the panel sends no group', () {
      expect(aiModelGroupOf(_model('a', open: true)), AiModelGroup.open);
      expect(
        aiModelGroupOf(_model('b', prompt: 0, completion: 0)),
        AiModelGroup.free,
      );
      expect(aiModelGroupOf(_model('c', tier: 'free')), AiModelGroup.free);
      expect(aiModelGroupOf(_model('d', open: false)), AiModelGroup.top);
      expect(aiModelGroupOf(_model('e', group: '开源模型组')), AiModelGroup.open);
      // Synced category wins even when the model is free-priced.
      expect(
        aiModelGroupOf(_model('f', group: 'open', prompt: 0, completion: 0)),
        AiModelGroup.open,
      );
    });

    test('a probed-slow model sinks behind its category', () {
      final overview = XboardAiOverview(
        models: [
          _model('slow', group: 'top', groupRank: 1, firstTokenMs: 20000),
          _model('fast', group: 'top', groupRank: 2, firstTokenMs: 900),
          _model('mid', group: 'top', groupRank: 3, firstTokenMs: 3000),
        ],
      );
      final board = aiCategorizedModels(overview);
      expect(board.top.map((m) => m.id), ['fast', 'mid', 'slow']);
      expect(aiModelIsSlow(board.top.last), isTrue);
      expect(aiModelIsSlow(board.top.first), isFalse);
    });
  });

  group('model category fields', () {
    test('parses group, group rank and first-token latency spellings', () {
      final model = XboardAiModel.fromJson({
        'id': 'x/y',
        'name': 'Y',
        'model_group': 'open',
        'group_rank': 2,
        'first_token_ms': 1234.6,
      });
      expect(model.modelGroup, 'open');
      expect(model.groupRank, 2);
      expect(model.firstTokenMs, 1235);
      final alt = XboardAiModel.fromJson({
        'id': 'x/z',
        'group': 'free',
        'ttft_ms': 500,
      });
      expect(alt.modelGroup, 'free');
      expect(alt.firstTokenMs, 500);
    });
  });

  group('internal apps merge (AI应用修改方案）', () {
    test('server rename wins, external keys dropped, disabled hidden', () {
      final merged = aiMergeInternalApps(const [
        XboardAiInternalApp(key: 'image', name: '画图', sort: 1),
        XboardAiInternalApp(key: 'external', name: '外部应用', sort: 2),
        XboardAiInternalApp(key: 'ppt', enabled: false),
      ]);
      expect(merged.first.name, '画图');
      expect(merged.map((a) => a.key), isNot(contains('external')));
      expect(merged.map((a) => a.key), isNot(contains('ppt')));
    });

    test('empty sync keeps the built-in eight', () {
      expect(
        aiMergeInternalApps(const []).map((a) => a.key),
        aiInternalAppKeys,
      );
    });

    test('internal app json parses the contract shape', () {
      final app = XboardAiInternalApp.fromJson({
        'key': 'image',
        'name': '图像生成',
        'description': '生图',
        'sort': 1,
        'desktop_only': false,
        'placeholder': '把你想生成的图像描述内容写入',
        'default_model': 'm1',
        'models': [
          {'id': 'm1', 'name': 'M1', 'category': 'top', 'allowed': true},
        ],
      });
      expect(app.defaultModel, 'm1');
      expect(app.models.single.allowed, isTrue);
    });
  });
}
