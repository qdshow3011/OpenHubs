import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/xboard/alipay_pay.dart';
import 'package:shtong/features/xboard/balance_view.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/reward_subscription_view.dart';
import 'package:shtong/features/xboard/state.dart';

import '../helpers/test_app.dart';

class _FakeXboard extends Xboard {
  Map<String, Object?> reward = {};
  Map<String, Object?> subscription = {};
  Object? rewardError;
  Object? subscriptionError;
  var activateCalls = 0;
  var openCalls = 0;
  var cancelChangeCalls = 0;
  var autoRenewCalls = 0;

  @override
  XboardState build() => const XboardState(authed: true, initialized: true);

  @override
  Future<void> init() async {}

  @override
  Future<Map<String, Object?>> rewardOverview() async {
    if (rewardError != null) throw rewardError!;
    return reward;
  }

  @override
  Future<Map<String, Object?>> rewardActivateDays(int? days) async {
    activateCalls++;
    return {'message': '已激活'};
  }

  @override
  Future<Map<String, Object?>> subscriptionOverview() async {
    if (subscriptionError != null) throw subscriptionError!;
    return subscription;
  }

  @override
  Future<Map<String, Object?>> subscriptionOpen(
    String planCode, {
    required bool confirmed,
  }) async {
    openCalls++;
    return {'message': '已开通'};
  }

  @override
  Future<Map<String, Object?>> subscriptionCancelChangePlan() async {
    cancelChangeCalls++;
    return {'message': '已撤销'};
  }

  @override
  Future<Map<String, Object?>> subscriptionAutoRenew(bool enabled) async {
    autoRenewCalls++;
    return {'message': '已更新'};
  }

  @override
  Future<void> refreshBillingState() async {}
}

Map<String, Object?> _plans() => {
  'entry_open': true,
  'balance_cents': 100000,
  'plans': [
    {
      'code': 'basic',
      'name': '基础',
      'monthly_cents': 2000,
      'annual_cents': 24000,
      'quota_gb': 50,
      'overage_cents_per_gb': 80,
    },
    {
      'code': 'standard',
      'name': '标准',
      'monthly_cents': 3800,
      'annual_cents': 45600,
      'quota_gb': 100,
      'overage_cents_per_gb': 80,
    },
    {
      'code': 'heavy',
      'name': '重度',
      'monthly_cents': 7000,
      'annual_cents': 84000,
      'quota_gb': 200,
    },
  ],
  'charges': [
    {
      'kind': 'annual',
      'status': 'paid',
      'amount_cents': 45600,
      'created_at': 1798826611,
      'failure_reason': '',
    },
  ],
};

void main() {
  Future<_FakeXboard> pump(
    WidgetTester tester,
    Widget child,
    _FakeXboard fake,
  ) async {
    tester.view.physicalSize = const Size(1000, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      TestApp(
        overrides: [xboardProvider.overrideWith(() => fake)],
        child: child,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    return fake;
  }

  test('reward and subscription pure helpers', () {
    expect(
      rewardLedgerLine({'kind': 'gb', 'delta': 10, 'remark': '邀请'}),
      '流量账 +10GB · 邀请',
    );
    expect(
      rewardLedgerLine({'kind': 'days', 'delta': -7, 'remark': '激活'}),
      '天数账 -7天 · 激活',
    );
    expect(
      subscriptionPlanLine({
        'name': '标准',
        'annual_cents': 45600,
        'quota_gb': 100,
      }),
      '标准套餐 年费 ¥456 · 每月 100GB',
    );
    expect(
      subscriptionPlanLine({
        'name': '基础',
        'monthly_cents': 2000,
        'quota_gb': 50,
      }),
      contains('¥240'),
    );
    final now = DateTime(2027, 7, 2);
    expect(
      subscriptionUpgradeDiffCents(
        oldAnnualCents: 45600,
        newAnnualCents: 84000,
        expiresAtEpochSeconds:
            now.add(const Duration(days: 182)).millisecondsSinceEpoch ~/ 1000,
        now: now,
      ),
      19147,
    );
    expect(
      subscriptionUpgradeDiffCents(
        oldAnnualCents: 84000,
        newAnnualCents: 45600,
        expiresAtEpochSeconds: 9999999999,
        now: now,
      ),
      0,
    );
    expect(
      subscriptionMainButtonLabel(
        hasSubscription: false,
        selectedPlan: null,
        currentAnnualCents: 0,
        upgradeDiffCents: 0,
      ),
      '选择套餐',
    );
    expect(
      subscriptionMainButtonLabel(
        hasSubscription: true,
        selectedPlan: null,
        currentAnnualCents: 45600,
        upgradeDiffCents: 0,
      ),
      '选择要变更的套餐',
    );
    expect(
      subscriptionMainButtonLabel(
        hasSubscription: false,
        selectedPlan: {'name': '标准', 'annual_cents': 45600},
        currentAnnualCents: 0,
        upgradeDiffCents: 0,
      ),
      '开通标准套餐 · 年费 ¥456',
    );
    expect(
      subscriptionMainButtonLabel(
        hasSubscription: true,
        selectedPlan: {'name': '重度', 'annual_cents': 84000},
        currentAnnualCents: 45600,
        upgradeDiffCents: 19147,
      ),
      contains('补差价'),
    );
    expect(
      subscriptionMainButtonLabel(
        hasSubscription: true,
        selectedPlan: {'name': '基础', 'annual_cents': 24000},
        currentAnnualCents: 45600,
        upgradeDiffCents: 0,
      ),
      '续订时降为基础套餐',
    );
    expect(formatCentsTrim(45600), '¥456');
    expect(formatCentsTrim(19147), '¥191.47');
  });

  test('payment prompt helpers and alipay results', () {
    expect(payStatusPromptText(1, timedOut: false), contains('支付成功'));
    expect(payStatusPromptText(2, timedOut: false), contains('已取消'));
    expect(payStatusPromptText(0, timedOut: true), contains('过期'));
    expect(payStatusPromptText(0, timedOut: false), contains('扫码'));
    expect(wxAppPayStatusPromptText(0, timedOut: false), contains('微信'));
    expect(wxAppPayStatusPromptText(1, timedOut: false), contains('成功'));
    expect(alipayPayStatusPromptText(0, timedOut: false), contains('收银台'));
    expect(alipayAppPayStatusPromptText(0, timedOut: false), contains('支付宝完成'));
    expect(paymentPlatformTag, isNotEmpty);
    expect(isPhonePlatform, isFalse);
    expect(alipayAppIdOf('app_id=1234567890123456&sign=x'), '1234567890123456');
    expect(alipayAppIdOf('sign=x'), isNull);
    expect(alipayAppIdOf('app_id=&sign=x'), isNull);
    expect(alipayResultMessage('9000'), isNull);
    expect(alipayResultMessage('8000'), contains('查单'));
    expect(alipayResultMessage('6004'), contains('勿重复下单'));
    expect(alipayResultMessage('6001'), contains('已取消'));
    expect(alipayResultMessage('6002'), contains('网络'));
    expect(alipayResultMessage('4000', memo: '参数异常'), contains('参数异常'));
    expect(alipayResultMessage('9999'), contains('未完成'));
    expect(alipayResultNeedsOrderQuery('8000'), isTrue);
    expect(alipayResultNeedsOrderQuery('4000'), isFalse);
  });

  test('pricing and billing state models', () {
    final pricing = XboardPricing.fromJson({
      'pricing': {
        'traffic_price_cents_per_gb': 95,
        'recharge_tiers_cents': [24000, 45600, 84000],
        'recharge_min_cents': 100,
        'hkd_cny_rate': 0.92,
      },
    })!;
    expect(pricing.trafficCnyPerGbOrDefault, 0.95);
    expect(pricing.rechargeTiersCentsOrDefault, [24000, 45600, 84000]);
    expect(pricing.minRechargeCentsOrDefault, 100);
    expect(pricing.trafficHkdPerGbOrNull, closeTo(1.03, 0.01));
    expect(pricing.hkdOfCents(45600), closeTo(495.65, 0.01));
    expect(xboardTrafficPriceLine(pricing), contains('¥0.95/GB'));
    expect(xboardTrafficPriceLine(null), '流量 ¥0.95/GB');
    expect(XboardPricing.fromJson({}), isNull);
    final yuan = XboardPricing.fromJson({
      'pricing': {
        'recharge_tiers_yuan': [240, 456],
        'traffic_price_yuan_per_gb': 0.95,
      },
    })!;
    expect(yuan.rechargeTiersCents, [24000, 45600]);
    const empty = XboardPricing();
    expect(empty.rechargeTiersCentsOrDefault, rechargeAnnualTiersCents);
    expect(empty.hkdOfCents(100), isNull);
    expect(rechargeAnnualTierLabel(24000), contains('基础'));
    expect(rechargeAnnualTierLabel(45600), contains('标准'));
    expect(rechargeAnnualTierLabel(84000), contains('重度'));
    expect(rechargeAnnualTierLabel(100), isEmpty);

    final billing = XboardBillingState.fromJson({
      'mode': 'subscription',
      'plan_name': '标准',
      'plan_code': 'standard',
      'quota_gb': 100,
      'quota_used_gb': 100,
      'quota_remaining_gb': 0,
      'annual_cents': 45600,
      'lines': {'account_subtitle': '标准套餐'},
    })!;
    expect(billing.isSubscribed, isTrue);
    expect(billing.quotaExhausted, isTrue);
    expect(billing.line('account_subtitle'), '标准套餐');
    expect(billing.line('missing'), '');
    expect(XboardBillingState.fromJson(null), isNull);
    expect(XboardBillingState.fromJson({}), isNull);
  });

  testWidgets('reward centre renders overview and activates', (tester) async {
    final fake = _FakeXboard()
      ..reward = {
        'remaining_days': 7,
        'remaining_gb': 10,
        'granted_days': 7,
        'granted_gb': 10,
        'gb_nearest_expiry': '2028-01-01',
        'days_nearest_expiry': '2028-01-01',
        'stock_gift_balance_cents': 500,
        'invite_progress': '邀请激活 1/20 人',
        'invite_link': 'https://www.getopenhubs.com/register?code=ABC',
        'invite_code': 'ABC',
        'notices': [
          {'title': '通知', 'body': '内容'},
        ],
        'ledger': [
          {
            'kind': 'days',
            'delta': 7,
            'remark': '邀请',
            'created_at': 1798826611,
          },
          {'kind': 'gb', 'delta': 10, 'remark': '邀请', 'created_at': 0},
        ],
      };
    await pump(tester, const RewardCenterView(), fake);
    expect(find.textContaining('剩余 7天'), findsWidgets);
    expect(find.textContaining('邀请激活 1/20'), findsWidgets);
    expect(find.textContaining('流量账 +10GB'), findsWidgets);
    await tester.tap(find.textContaining('手动激活赠送天数'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(fake.activateCalls, 1);
  });

  testWidgets('reward centre error state', (tester) async {
    final fake = _FakeXboard()..rewardError = Exception('boom');
    await pump(tester, const RewardCenterView(), fake);
    expect(find.textContaining('点按重试'), findsWidgets);
  });

  testWidgets('subscription open flow renders plans', (tester) async {
    final fake = _FakeXboard()..subscription = _plans();
    await pump(tester, const SubscriptionView(), fake);
    expect(find.textContaining('标准套餐'), findsWidgets);
    expect(find.textContaining('年费 ¥456'), findsWidgets);
    expect(find.textContaining('先选择套餐'), findsWidgets);
    await tester.tap(find.textContaining('标准套餐 · 主推').first);
    await tester.pump();
    expect(find.textContaining('开通标准套餐'), findsWidgets);
  });

  testWidgets('subscription current plan renders pending and charges', (
    tester,
  ) async {
    final fake = _FakeXboard()
      ..subscription = {
        ..._plans(),
        'billing_state': {
          'mode': 'subscription',
          'expiry_banner': '即将到期',
          'lines': {'subscription_subtitle': '标准套餐 · 本期剩 62GB'},
        },
        'subscription': {
          'plan_name': '标准',
          'plan_code': 'standard',
          'annual_cents': 45600,
          'locked_quota_gb': 100,
          'quota_used_gb': 38,
          'quota_remaining_gb': 62,
          'expires_at': 1830297600,
          'days_to_expiry': 20,
          'auto_renew': false,
          'pending_plan': {
            'name': '基础',
            'annual_cents': 24000,
            'quota_gb': 50,
            'effective_at': 1830297600,
          },
        },
      };
    await pump(tester, const SubscriptionView(), fake);
    expect(find.textContaining('当前订阅'), findsWidgets);
    expect(find.textContaining('已预约降为基础套餐'), findsWidgets);
    expect(find.textContaining('扣费记录'), findsWidgets);
    expect(find.textContaining('自动续订'), findsWidgets);
  });

  testWidgets('subscription error state', (tester) async {
    final fake = _FakeXboard()..subscriptionError = Exception('down');
    await pump(tester, const SubscriptionView(), fake);
    expect(find.textContaining('点按重试'), findsWidgets);
  });
}
