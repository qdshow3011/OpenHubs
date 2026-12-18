import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/xboard/ai_common.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('plan3 home nodes', () {
    CatalogNode node(
      String name, {
      int? delay,
      bool favorite = false,
      bool recent = false,
      bool selected = false,
    }) => CatalogNode(
      name: name,
      groupName: 'g',
      delayMs: delay,
      favorite: favorite,
      recent: recent,
      selected: selected,
    );

    test('flat order: pure delay ascending, timeout and unmeasured sink', () {
      final sorted = sortHomeNodes([
        node('slow', delay: 300),
        node('fast', delay: 50),
        node('unknown'),
        node('recent', delay: 900, recent: true),
        node('favorite', delay: 800, favorite: true),
        node('failed', delay: -1),
      ]);
      expect(sorted.map((n) => n.name), [
        'fast',
        'slow',
        'favorite',
        'recent',
        'failed',
        'unknown',
      ]);
    });

    test('exactly one checked node, preferred wins over catalog flags', () {
      final nodes = [
        node('a', selected: true),
        node('b', selected: true),
        node('c'),
      ];
      expect(effectiveSelectedNodeName(nodes, preferred: 'c'), 'c');
      expect(effectiveSelectedNodeName(nodes, preferred: 'missing'), 'a');
      expect(effectiveSelectedNodeName([node('x')]), isNull);
    });
  });

  group('plan3 trial and balance', () {
    XboardState state({required int balance}) => XboardState(
      userInfo: XboardUserInfo(
        balance: balance,
        trial: const XboardTrialInfo(active: true),
      ),
    );

    test('trial locks AI only while balance is zero', () {
      expect(state(balance: 0).aiLocked, isTrue);
      expect(state(balance: 100).aiLocked, isFalse);
    });
  });

  group('plan3 cheapest default model', () {
    XboardAiModel model(
      String id, {
      double? input,
      double? output,
      bool open = false,
    }) => XboardAiModel(
      id: id,
      name: id,
      intelligenceIndex: 50,
      openSource: open,
      promptPriceCnyPer1m: input,
      completionPriceCnyPer1m: output,
    );

    test('lowest combined CNY price across closed and open board', () {
      final overview = XboardAiOverview(
        models: [
          model('pricey', input: 10, output: 30),
          model('cheap-closed', input: 1, output: 2),
          model('cheap-open', input: 0.5, output: 1, open: true),
          model('unpriced'),
        ],
      );
      expect(aiCheapestBoardModel(overview)?.id, 'cheap-open');
    });
  });

  group('plan3 keys', () {
    test('BH names continue after the highest existing number', () {
      expect(nextBhKeyName(const []), 'BH-001');
      expect(nextBhKeyName(const ['BH-001', 'other', 'BH-009']), 'BH-010');
      expect(nextBhKeyName(const ['bh-002']), 'BH-003');
    });

    test('full secret and creation time parse from the overview', () {
      final key = XboardAiKey.fromJson(const {
        'id': 7,
        'name': 'BH-001',
        'key_prefix': 'sk-bh-abc',
        'secret': 'sk-bh-abcdef',
        'allowed_models': ['m1'],
        'created_at': 1765584000,
      });
      expect(key.secret, 'sk-bh-abcdef');
      expect(key.createdAt, 1765584000);
      final legacy = XboardAiKey.fromJson(const {
        'id': 8,
        'api_key': 'sk-bh-xyz',
      });
      expect(legacy.secret, 'sk-bh-xyz');
    });
  });
}
