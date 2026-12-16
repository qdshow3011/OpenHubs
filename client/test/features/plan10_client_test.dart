import 'package:shtong/features/xboard/ai_common.dart';
import 'package:shtong/features/xboard/ai_internal_apps.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:flutter_test/flutter_test.dart';

XboardAiModel _model(
  String id, {
  String group = '',
  int groupRank = 0,
  String company = '',
  String provider = '',
}) => XboardAiModel(
  id: id,
  name: id,
  modelGroup: group,
  groupRank: groupRank,
  company: company,
  provider: provider,
);

void main() {
  group('pricing from server structure （方案十）', () {
    test('parses PricingService::all() fields', () {
      final pricing = XboardPricing.fromJson({
        'pricing': {
          'traffic_price_cents_per_gb': 40,
          'traffic_price_yuan_per_gb': 0.4,
          'traffic_price_hkd_per_gb': 0.43,
          'hkd_cny_rate': 0.92,
          'recharge_min_cents': 5000,
          'recharge_tiers_cents': [5000, 10000, 30000],
          'token_price_multiplier': 2.0,
          'usd_cny_rate': 7.0,
        },
      })!;
      expect(pricing.trafficCnyPerGb, 0.4);
      expect(pricing.trafficHkdPerGbOrNull, 0.43);
      expect(pricing.minRechargeCentsOrDefault, 5000);
      expect(pricing.rechargeTiersCentsOrDefault, [5000, 10000, 30000]);
      expect(pricing.tokenMultiplier, 2.0);
      expect(pricing.exchangeRate, 7.0);
      expect(xboardTrafficPriceLine(pricing), contains('¥0.40/GB'));
      expect(xboardTrafficPriceLine(pricing), contains('HK\$0.43/GB'));
      expect(pricing.hkdOfCents(10000), closeTo(108.7, 0.1));
    });

    test('missing pricing falls back to current rates only', () {
      expect(XboardPricing.fromJson(const {}), isNull);
      expect(xboardTrafficPriceLine(null), '流量 ¥0.35/GB');
      const empty = XboardPricing();
      expect(empty.trafficCnyPerGbOrDefault, 0.35);
      expect(empty.minRechargeCentsOrDefault, 10000);
      expect(empty.rechargeTiersCentsOrDefault, [10000, 20000, 50000, 100000]);
      // HKD converts from CNY at the synced rate when not sent.
      const rateOnly = XboardPricing(trafficCnyPerGb: 0.35, hkdCnyRate: 0.92);
      expect(rateOnly.trafficHkdPerGbOrNull, closeTo(0.38, 0.01));
    });

    test('token price converts at synced multiplier and rate', () {
      const pricing = XboardPricing(tokenMultiplier: 1.8, exchangeRate: 7.2);
      const model = XboardAiModel(
        id: 'a/b',
        promptPrice: 0.000001,
        completionPrice: 0.000002,
      );
      expect(aiModelCnyPrice(model, pricing), closeTo(38.88, 0.01));
      // Panel CNY price wins over conversion; free stays zero.
      const priced = XboardAiModel(
        id: 'a/c',
        promptPrice: 0.000001,
        promptPriceCnyPer1m: 5,
      );
      expect(aiModelCnyPrice(priced, pricing), 5);
      const free = XboardAiModel(id: 'a/d', promptPrice: 0, completionPrice: 0);
      expect(aiModelCnyPrice(free, pricing), 0);
      // No synced rate and no CNY price: unknown, not invented.
      expect(aiModelCnyPrice(model), isNull);
    });
  });

  group('three-category board （方案十）', () {
    test('category field carries top/open/free', () {
      for (final (raw, group) in [
        ('top', AiModelGroup.top),
        ('open', AiModelGroup.open),
        ('free', AiModelGroup.free),
        ('开源', AiModelGroup.open),
      ]) {
        final model = XboardAiModel.fromJson({'id': 'x/y', 'category': raw});
        expect(aiModelGroupOf(model), group, reason: raw);
      }
      // Non-category spellings stay a kind, not a group.
      final embed = XboardAiModel.fromJson({
        'id': 'x/e',
        'category': 'embedding',
      });
      expect(embed.isEmbedding, isTrue);
      expect(embed.modelGroup, isEmpty);
    });

    test('one company one model per category, highest rank kept', () {
      final overview = XboardAiOverview(
        models: [
          _model('a1', group: 'top', groupRank: 1, company: 'Acme'),
          _model('a2', group: 'top', groupRank: 2, company: 'Acme'),
          _model('b1', group: 'top', groupRank: 3, company: 'Beta'),
          _model('c1', group: 'top', groupRank: 4, company: 'Core'),
          _model('d1', group: 'top', groupRank: 5, company: 'Delta'),
          _model('e1', group: 'top', groupRank: 6, company: 'Echo'),
          _model('f1', group: 'top', groupRank: 7, company: 'Foxtrot'),
        ],
      );
      final board = aiCategorizedModels(overview);
      expect(board.top.map((m) => m.id), ['a1', 'b1', 'c1', 'd1', 'e1']);
      expect(aiModelGroupTitle('顶级模型', board.top.length), '顶级模型（5）');
      expect(aiModelGroupTitle('开源模型', board.open.length), '开源模型（0）');
    });

    test('default rotated out rolls to same-category highest', () {
      final overview = XboardAiOverview(
        models: [
          for (var i = 1; i <= 6; i++)
            _model('top$i', group: 'top', groupRank: i),
          _model('open1', group: 'open', groupRank: 1),
          _model('free1', group: 'free', groupRank: 1),
        ],
      );
      // top6 is in the catalog but beyond the cap of 5.
      final resolution = aiDefaultModelResolution(
        overview,
        storedDefaultId: 'top6',
        storedManual: true,
      );
      expect(resolution.model?.id, 'top1');
      expect(resolution.replacedFrom?.id, 'top6');
      // In-pool manual default is untouched, no notice.
      final kept = aiDefaultModelResolution(
        overview,
        storedDefaultId: 'open1',
        storedManual: true,
      );
      expect(kept.model?.id, 'open1');
      expect(kept.replacedFrom, isNull);
    });

    test('app default rotated out rolls to same-category allowed', () {
      const app = XboardAiInternalApp(
        key: 'search',
        name: '联网搜索',
        defaultModel: 'open-gone',
        models: [
          XboardAiAppModel(id: 'open-gone', category: 'open', allowed: true),
          XboardAiAppModel(id: 'top-1', category: 'top', allowed: true),
          XboardAiAppModel(id: 'open-1', category: 'open', allowed: true),
          XboardAiAppModel(id: 'open-2', category: 'open', allowed: true),
          XboardAiAppModel(id: 'open-3', category: 'open', allowed: true),
          XboardAiAppModel(id: 'free-1', category: 'free', allowed: true),
        ],
      );
      final pool = aiAppModelPool(app, const XboardAiOverview());
      // Pool caps open at 2: open-gone + open-1 (allowed first, synced
      // order); simulate rotation by resolving against a pool without
      // the default.
      final rotated = [
        for (final row in pool)
          if (row.id != 'open-gone') row,
      ];
      final resolution = aiAppDefaultResolution(app, rotated);
      expect(resolution.model?.id, 'open-1');
      expect(resolution.replacedFrom, 'open-gone');
    });
  });
}
