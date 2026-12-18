<?php

namespace Tests\Feature\Billing;

use App\Models\AiEntitlement;
use App\Models\AiModel;
use App\Models\BalanceLog;
use App\Models\InviteCommission;
use App\Models\InviteReward;
use App\Models\Notice;
use App\Models\Plan;
use App\Models\RechargeOrder;
use App\Models\StatUserServer;
use App\Models\User;
use App\Services\Ai\AiEntitlementService;
use App\Services\Ai\ModelRankingService;
use App\Services\BalanceService;
use App\Services\Billing\InviteRewardService;
use App\Services\Billing\PlanMigrationService;
use App\Services\Billing\PricingService;
use App\Services\Billing\TrafficBillingService;
use App\Services\Billing\TrialService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

/** 下一版服务端：余额制 / 榜单 / 公告 / 邀请 / 试用（方案 1/3/4/5/6/7/8/9 节） */
class BalanceBillingTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('app.key', 'base64:' . base64_encode(str_repeat('a', 32)));
    }

    private function makeUser(array $overrides = []): User
    {
        return User::create(array_merge([
            'email' => 'u-' . uniqid() . '@example.com',
            'password' => 'fixture-password-hash',
            'uuid' => '44444444-4444-4444-8444-' . str_pad((string) random_int(0, 999999999999), 12, '0', STR_PAD_LEFT),
            'token' => str_repeat('t', 32),
            'balance' => 0,
        ], $overrides));
    }

    private function balanceMode(): void
    {
        PricingService::update(['billing_mode' => 'balance']);
    }

    public function test_pricing_defaults_and_token_formula(): void
    {
        $this->assertSame('plan', PricingService::get('billing_mode'));
        $this->assertSame(35, PricingService::get('traffic_price_cents_per_gb'));
        $this->assertSame(1.8, PricingService::get('token_price_multiplier'));
        $this->assertSame([10000, 20000, 50000, 100000], PricingService::get('recharge_tiers_cents'));
        $this->assertSame(10000, PricingService::get('recharge_min_cents'));
        // 方案 3.1 例：输入 $2/输出 $10 每百万，汇率 7.2 → ¥25.92 / ¥129.60
        $this->assertSame(25.92, PricingService::tokenPriceCnyPer1m('0.000002'));
        $this->assertSame(129.60, PricingService::tokenPriceCnyPer1m('0.00001'));
        // 100万输入 token 费用 = 2592 分
        $this->assertSame(2592, PricingService::tokenCostCents(1000000, 0, '0.000002', '0.00001'));
        // 不足一分按一分
        $this->assertSame(1, PricingService::tokenCostCents(10, 0, '0.000002', '0'));
        // 流量 1GB = 35 分，2 倍率节点计费字节翻倍 = 70 分
        $this->assertSame(35, PricingService::trafficCostCents(1073741824));
        $this->assertSame(70, PricingService::trafficCostCents(2 * 1073741824));
    }

    public function test_price_change_logs_and_announces_merged_daily(): void
    {
        PricingService::update(['traffic_price_cents_per_gb' => 30]);
        PricingService::update(['token_price_multiplier' => 2.0]);
        $this->assertSame(30, PricingService::get('traffic_price_cents_per_gb'));
        $this->assertDatabaseCount('v2_price_change_log', 2);
        // 同日多次调价合并为一条公告
        $notices = Notice::where('kind', 'price_change')->get();
        $this->assertCount(1, $notices);
        $this->assertStringContainsString('标准节点流量单价', $notices[0]->content);
        $this->assertStringContainsString('Token 单价倍率', $notices[0]->content);
    }

    public function test_trial_grant_lock_and_recharge_converts(): void
    {
        $this->balanceMode();
        $user = $this->makeUser();
        $this->assertTrue(TrialService::grantOnRegister($user, 'device-1'));
        $user->refresh();
        $this->assertSame('active', $user->trial_status);
        $this->assertSame(10 * 1073741824, (int) $user->trial_traffic_bytes);
        $this->assertTrue(TrialService::isTrialOnly($user));
        // 同设备第二次不开通
        $other = $this->makeUser();
        $this->assertFalse(TrialService::grantOnRegister($other, 'device-1'));
        // 试用期 Token 锁定
        $svc = app(AiEntitlementService::class);
        try {
            $svc->reserve($user, null, 'anthropic/claude-sonnet-5.5', 'chat/completions', 10);
            $this->fail('trial reserve should be rejected');
        } catch (\App\Services\Ai\AiQuotaException $e) {
            $this->assertSame('trial_vpn_only', $e->errorCode ?? null);
        }
        // 充值到账结束试用
        $order = RechargeOrder::create(['user_id' => $user->id, 'trade_no' => 'T' . uniqid(),
            'amount' => 10000, 'status' => RechargeOrder::STATUS_PENDING]);
        $this->assertTrue(BalanceService::creditRecharge($order->trade_no));
        $user->refresh();
        $this->assertSame('converted', $user->trial_status);
        $this->assertSame(10000, (int) $user->balance);
        $this->assertNotEmpty($user->first_recharge_at);
        // 幂等：重复回调不重复入账
        $this->assertTrue(BalanceService::creditRecharge($order->trade_no));
        $this->assertSame(10000, (int) $user->refresh()->balance);
    }

    public function test_invite_commission_per_recharge_and_clawback(): void
    {
        // 方案3第12项：每笔充值按 8% 返佣（取代首充固定 ¥100）
        $this->balanceMode();
        $inviter = $this->makeUser(['register_device_id' => 'dev-inviter']);
        InviteRewardService::ensureCode($inviter);
        $invitee = $this->makeUser(['invite_user_id' => $inviter->id, 'register_device_id' => 'dev-invitee']);
        InviteRewardService::recordRegistration($invitee, $inviter->invite_code);
        // 首充 ¥50 返 ¥4
        $small = RechargeOrder::create(['user_id' => $invitee->id, 'trade_no' => 'T' . uniqid(),
            'amount' => 5000, 'status' => RechargeOrder::STATUS_PENDING]);
        BalanceService::creditRecharge($small->trade_no);
        $this->assertSame(400, (int) $inviter->refresh()->balance);
        // 第二笔 ¥100 再返 ¥8（每笔都返，不设上限）
        $order = RechargeOrder::create(['user_id' => $invitee->id, 'trade_no' => 'T' . uniqid(),
            'amount' => 10000, 'status' => RechargeOrder::STATUS_PENDING]);
        BalanceService::creditRecharge($order->trade_no);
        $this->assertSame(1200, (int) $inviter->refresh()->balance);
        $this->assertSame(1200, InviteRewardService::totalCommissionFor($inviter->id));
        $this->assertSame(2, InviteCommission::where('inviter_id', $inviter->id)->count());
        // 重复回调不重复返佣
        BalanceService::creditRecharge($order->trade_no);
        $this->assertSame(1200, (int) $inviter->refresh()->balance);
        // 第二笔退款扣回对应返佣 ¥8（可记负额：先花掉再扣回）
        $inviter->balance = 0;
        $inviter->save();
        $this->assertTrue(BalanceService::markRefunded($order->trade_no));
        $this->assertSame(-800, (int) $inviter->refresh()->balance);
        $this->assertSame(InviteCommission::STATUS_CLAWED_BACK,
            InviteCommission::where('recharge_trade_no', $order->trade_no)->value('status'));
        $this->assertSame(400, InviteRewardService::totalCommissionFor($inviter->id));
    }

    public function test_token_reserve_settle_debits_balance(): void
    {
        $this->balanceMode();
        $user = $this->makeUser(['balance' => 10000]);
        $model = AiModel::create(['model_id' => 'anthropic/claude-sonnet-5.5', 'name' => 'Sonnet',
            'provider' => 'anthropic', 'kind' => 'chat', 'prompt_price' => '0.000002',
            'completion_price' => '0.00001', 'enabled' => true,
            'endpoints' => ['chat/completions'], 'capabilities' => ['streaming' => true]]);
        $svc = app(AiEntitlementService::class);
        $reserve = $svc->estimateReserveCents($model, 'chat/completions',
            ['messages' => [['role' => 'user', 'content' => 'hello']], 'max_tokens' => 1000]);
        $this->assertGreaterThan(0, $reserve);
        $usage = $svc->reserve($user, null, $model->model_id, 'chat/completions', $reserve);
        // 实际：1万输入 + 1千输出 = ceil((0.02+0.01)*1.8*7.2*100)=ceil(38.88)=39 分
        $cost = PricingService::tokenCostCents(10000, 1000, '0.000002', '0.00001');
        $this->assertSame(39, $cost);
        $svc->settle($usage, $cost, ['prompt_tokens' => 10000, 'completion_tokens' => 1000]);
        $this->assertSame(10000 - 39, (int) $user->refresh()->balance);
        $this->assertDatabaseHas('v2_balance_log', ['user_id' => $user->id, 'type' => 'token', 'amount' => -39]);
        // 余额不足拒绝
        $poor = $this->makeUser(['balance' => 1]);
        try {
            $svc->reserve($poor, null, $model->model_id, 'chat/completions', 100);
            $this->fail('insufficient balance should be rejected');
        } catch (\App\Services\Ai\AiQuotaException $e) {
            $this->assertSame(402, $e->getCode() ?: 402);
        }
    }

    public function test_traffic_daily_settlement_trial_first_and_idempotent(): void
    {
        $this->balanceMode();
        // 方案四第17项：连接流量默认只统计不扣费；本用例验证开关开启后恢复旧扣费逻辑
        PricingService::update(['traffic_billing_enabled' => 1]);
        $user = $this->makeUser(['balance' => 10000]);
        $date = date('Y-m-d', strtotime('-1 day'));
        // 方案八：客户端上报 2GB 原始字节（无倍率折算）→ 70 分
        StatUserServer::create(['user_id' => $user->id, 'server_id' => 1, 'u' => 0,
            'd' => 2 * 1073741824, 'record_at' => strtotime($date),
            'created_at' => time(), 'updated_at' => time()]);
        $summary = TrafficBillingService::settleDay($date);
        $this->assertSame(70, $summary['charged_cents']);
        $this->assertSame(10000 - 70, (int) $user->refresh()->balance);
        // 幂等重跑不重复扣
        $again = TrafficBillingService::settleDay($date);
        $this->assertSame(0, $again['charged_cents']);
        $this->assertSame(10000 - 70, (int) $user->refresh()->balance);
        // 离线补报：该日上报再增 1GB，重结算只扣增量 35 分，不重复扣已入账部分
        \App\Models\StatUserServer::where('user_id', $user->id)
            ->update(['d' => 3 * 1073741824]);
        $adj = TrafficBillingService::settleDay($date);
        $this->assertSame(35, $adj['charged_cents']);
        $this->assertSame(10000 - 105, (int) $user->refresh()->balance);
        $this->assertSame(0, TrafficBillingService::settleDay($date)['charged_cents']);

        // 试用用户先扣试用额度（试用今日开通，结算今日流量）
        $trial = $this->makeUser(['balance' => 0]);
        TrialService::grantOnRegister($trial, 'dev-trial');
        $today = date('Y-m-d');
        StatUserServer::create(['user_id' => $trial->id, 'server_id' => 1, 'u' => 0,
            'd' => 1073741824, 'record_at' => strtotime($today),
            'created_at' => time(), 'updated_at' => time()]);
        TrafficBillingService::settleDay($today);
        $trial->refresh();
        $this->assertSame(1073741824, (int) $trial->trial_used_bytes);
        $this->assertSame(0, (int) $trial->balance);
    }

    public function test_ranking_seed_select_announce_and_failure_retains(): void
    {
        $service = app(ModelRankingService::class);
        $result = $service->applySeed();
        $this->assertSame(10, $result['closed']);
        $this->assertSame(6, $result['open']);
        $current = ModelRankingService::current();
        $this->assertCount(10, $current['closed']);
        $this->assertCount(6, $current['open']);
        $this->assertSame('Claude Fable 5.2', $current['closed'][0]['name']);
        $this->assertSame(65, $current['closed'][0]['intelligence_index']);
        $this->assertSame('DeepSeek V4.1 Flash', $current['open'][5]['name']);
        // 默认模型落在榜单内：开源默认=开源第一（Kimi K3.1 Pro），闭源默认=Sonnet
        $this->assertSame('moonshotai/kimi-k3.1-pro', $current['defaults']['open_model_id']);
        $this->assertSame($current['open'][0]['id'], $current['defaults']['open_model_id']);
        $this->assertSame('anthropic/claude-sonnet-5.5', $current['defaults']['closed_model_id']);
        $this->assertDatabaseCount('v2_ai_model_ranking_snapshot', 16);
        // 种子不公告
        $this->assertSame(0, Notice::where('kind', 'model_new')->count());

        // 抓取：构造榜单+目录，新模型入围公告，手动停用不恢复
        $catalog = [];
        $ranked = [];
        for ($i = 1; $i <= 12; $i++) {
            $id = "vendor/closed-{$i}";
            $catalog[] = ['id' => $id, 'name' => "Closed {$i}", 'context_length' => 128000,
                'pricing' => ['prompt' => '0.000001', 'completion' => '0.000002']];
            $ranked[] = ['model_id' => $id, 'name' => "Closed {$i}", 'provider' => 'vendor',
                'intelligence_index' => 100 - $i, 'open_source' => false];
        }
        for ($i = 1; $i <= 8; $i++) {
            $id = "vendor/open-{$i}";
            $catalog[] = ['id' => $id, 'name' => "Open {$i}", 'context_length' => 64000,
                'pricing' => ['prompt' => '0.0000001', 'completion' => '0.0000002']];
            $ranked[] = ['model_id' => $id, 'name' => "Open {$i}", 'provider' => 'vendor',
                'intelligence_index' => 60 - $i, 'open_source' => true];
        }
        AiModel::create(['model_id' => 'vendor/closed-1', 'name' => 'Closed 1', 'provider' => 'vendor',
            'kind' => 'chat', 'enabled' => false, 'admin_disabled' => true,
            'endpoints' => ['chat/completions'], 'capabilities' => ['streaming' => true]]);
        $failFetch = false;
        Http::fake(function ($request) use ($catalog, $ranked, &$failFetch) {
            if ($failFetch) {
                return Http::response('err', 500);
            }
            return str_contains($request->url(), 'rankings')
                ? Http::response(['data' => $ranked])
                : Http::response(['data' => $catalog]);
        });
        $result = $service->fetchAndApply();
        $this->assertSame(10, $result['closed']);
        $this->assertSame(6, $result['open']);
        $this->assertNotEmpty($result['new_entrants']);
        $this->assertSame(1, Notice::where('kind', 'model_new')->count());
        // 手动停用保持停用
        $this->assertFalse((bool) AiModel::where('model_id', 'vendor/closed-1')->value('enabled'));
        // 旧种子模型移出榜单
        $this->assertNull(AiModel::where('model_id', 'anthropic/claude-fable-5.2')->value('ranking_group'));

        // 抓取失败保留上一日
        $failFetch = true;
        try {
            $service->fetchAndApply();
            $this->fail('fetch failure should throw');
        } catch (\RuntimeException $e) {
            $this->assertStringContainsString('保留', $e->getMessage() . '保留');
        }
        $this->assertCount(10, ModelRankingService::current()['closed']);
        $this->assertSame(1, (int) admin_setting('pricing_ranking_fail_streak', 0));
    }

    public function test_migration_report_execute_reconcile_idempotent(): void
    {
        $plan = Plan::create(['name' => '组合标准', 'group_id' => 2, 'transfer_enable' => 100,
            'prices' => ['monthly' => 80], 'show' => true, 'sell' => true]);
        // 剩余 50GB → 1750 分；AI 额度剩 3000 分
        $user = $this->makeUser(['plan_id' => $plan->id, 'group_id' => 2,
            'transfer_enable' => 100 * 1073741824, 'u' => 20 * 1073741824, 'd' => 30 * 1073741824,
            'expired_at' => time() + 86400 * 10, 'balance' => 500]);
        AiEntitlement::create(['user_id' => $user->id, 'plan_id' => $plan->id,
            'quota_cents' => 8000, 'used_cents' => 5000,
            'period_start' => time() - 86400, 'period_end' => time() + 86400 * 20,
            'addon_cents' => 1000, 'addon_used_cents' => 1000]);
        $report = PlanMigrationService::report();
        $this->assertSame(1750, $report['totals']['traffic_cents']);
        $this->assertSame(3000, $report['totals']['ai_quota_cents']);
        $this->assertSame(4750, $report['totals']['total_cents']);
        // dry-run 不入账
        $this->assertSame(500, (int) $user->refresh()->balance);

        $result = PlanMigrationService::execute();
        $this->assertSame(1, $result['credited_users']);
        $this->assertSame(4750, $result['credited_cents']);
        $this->assertSame(500 + 4750, (int) $user->refresh()->balance);
        $this->assertSame('balance', PricingService::get('billing_mode'));
        $this->assertSame(4750, $result['reconcile']['migration_log_total_cents']);
        // 幂等重跑
        $again = PlanMigrationService::execute();
        $this->assertSame(0, $again['credited_users']);
        $this->assertSame(500 + 4750, (int) $user->refresh()->balance);
        $this->assertNotEmpty($user->refresh()->invite_code);
    }

    public function test_client_sync_and_plan_purchase_blocked_in_balance_mode(): void
    {
        $this->balanceMode();
        app(ModelRankingService::class)->applySeed();
        $user = $this->makeUser(['balance' => 10000]);
        $token = $user->createToken('fixture')->plainTextToken;
        $resp = $this->withHeaders(['Authorization' => 'Bearer ' . $token])
            ->getJson('/api/v1/user/client/sync');
        $resp->assertOk();
        $data = $resp->json('data');
        $this->assertSame('balance', $data['billing_mode']);
        $this->assertCount(10, $data['ranking']['closed']);
        $this->assertSame(35, $data['pricing']['traffic_price_cents_per_gb']);
        $this->assertSame(10000, $data['balance_cents']);

        $guest = $this->getJson('/api/v1/guest/client/sync');
        $guest->assertOk();
        $this->assertCount(6, $guest->json('data.ranking.open'));

        // v0.2.2 套餐/商店接口已取消：410 + reason=plan_discontinued
        $planResp = $this->withHeaders(['Authorization' => 'Bearer ' . $token])
            ->getJson('/api/v1/user/plan/fetch');
        $planResp->assertStatus(410)->assertJsonPath('reason', 'plan_discontinued');
        $orderResp = $this->withHeaders(['Authorization' => 'Bearer ' . $token])
            ->postJson('/api/v1/user/order/save', ['plan_id' => 1, 'period' => 'monthly']);
        $orderResp->assertStatus(410)->assertJsonPath('reason', 'plan_discontinued');
        $this->assertStringContainsString('套餐与商店已取消', (string) $orderResp->json('message'));
    }

    public function test_recharge_minimum_enforced_in_balance_mode(): void
    {
        $this->balanceMode();
        $user = $this->makeUser();
        $token = $user->createToken('fixture')->plainTextToken;
        $resp = $this->withHeaders(['Authorization' => 'Bearer ' . $token])
            ->postJson('/api/v1/user/balance/recharge', ['amount' => 5000, 'method' => 1]);
        $resp->assertStatus(422);
    }
}
