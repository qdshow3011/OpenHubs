<?php

namespace Tests\Feature\Billing;

use App\Models\AnnualFeeOrder;
use App\Models\BalanceLog;
use App\Models\InviteCommission;
use App\Models\StatUserServer;
use App\Models\TrafficBillingLog;
use App\Models\User;
use App\Services\Billing\AnnualFeeService;
use App\Services\Billing\PricingService;
use App\Services\Billing\TrafficBillingService;
use App\Services\Billing\WalletService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/** 方案四第17项：软件年费 + Token 用量费，连接流量只统计不扣费 */
class AnnualFeeBillingTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('app.key', 'base64:' . base64_encode(str_repeat('a', 32)));
        PricingService::update(['billing_mode' => 'balance']);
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

    public function test_pricing_defaults_annual_fee_and_traffic_switch(): void
    {
        // 一口价单一档位：¥599/年，不分个人/专业；设备上限维持 8 台
        $this->assertSame(59900, PricingService::get('annual_fee_cents'));
        $this->assertSame(8, PricingService::get('device_limit'));
        $this->assertArrayNotHasKey('annual_fee_personal_cents', PricingService::PARAMS);
        $this->assertArrayNotHasKey('annual_fee_pro_cents', PricingService::PARAMS);
        $this->assertSame(0, PricingService::get('traffic_billing_enabled'));
        $all = PricingService::all();
        $this->assertEquals(599, $all['annual_fee_yuan']);
        $this->assertArrayNotHasKey('annual_fee_personal_yuan', $all);
        $this->assertArrayNotHasKey('annual_fee_pro_yuan', $all);
        // 后台可调
        PricingService::update(['annual_fee_cents' => 69900]);
        $this->assertSame(69900, AnnualFeeService::priceCents());
        $this->assertSame('软件年费', WalletService::typeLabel(WalletService::TYPE_ANNUAL_FEE));
        $this->assertSame('Token 用量', WalletService::typeLabel(WalletService::TYPE_TOKEN));
    }

    public function test_purchase_with_balance_extends_expiry_and_bills_separately(): void
    {
        $user = $this->makeUser(['balance' => 150000]);
        $before = time();
        $result = AnnualFeeService::purchaseWithBalance($user->id, 1);
        $user->refresh();
        $this->assertSame(150000 - 59900, (int) $user->balance);
        $this->assertSame('standard', $user->annual_plan);
        $this->assertGreaterThan($before + 364 * 86400, (int) $user->annual_expires_at);
        $this->assertSame('active', $result['annual_fee']['status']);
        $this->assertFalse($result['annual_fee']['locked']);
        $this->assertSame(59900, $result['annual_fee']['price_cents_per_year']);
        $this->assertSame(8, $result['annual_fee']['device_limit']);
        $this->assertArrayNotHasKey('plans', $result['annual_fee']);
        // 账单来源标注「软件年费」，与 Token 用量分开
        $log = BalanceLog::where('user_id', $user->id)->first();
        $this->assertSame(WalletService::TYPE_ANNUAL_FEE, $log->type);
        $this->assertSame(-59900, (int) $log->amount);
        $bill = WalletService::bill($user->id, 'annual_fee');
        $this->assertSame('软件年费', $bill['logs'][0]['source_label']);
        $this->assertSame(0, WalletService::bill($user->id, 'token')['total']);
        $this->assertDatabaseHas('v2_annual_fee_order', [
            'user_id' => $user->id, 'plan' => 'standard', 'years' => 1,
            'amount_cents' => 59900, 'status' => 'paid', 'pay_method' => 'balance',
        ]);

        // 续费一年：自现到期日顺延，同一口价
        $expiry1 = (int) $user->annual_expires_at;
        AnnualFeeService::purchaseWithBalance($user->id, 1);
        $user->refresh();
        $this->assertSame('standard', $user->annual_plan);
        $this->assertSame(strtotime('+1 years', $expiry1), (int) $user->annual_expires_at);
        $this->assertSame(150000 - 59900 - 59900, (int) $user->balance);
    }

    public function test_purchase_insufficient_balance_rejected_no_overdraft(): void
    {
        $user = $this->makeUser(['balance' => 100]);
        try {
            AnnualFeeService::purchaseWithBalance($user->id, 1);
            $this->fail('insufficient balance should be rejected');
        } catch (\RuntimeException $e) {
            $this->assertStringContainsString('余额不足', $e->getMessage());
        }
        $user->refresh();
        $this->assertSame(100, (int) $user->balance);
        $this->assertNull($user->annual_expires_at);
        $this->assertSame(0, AnnualFeeOrder::count());
        $status = AnnualFeeService::statusArray($user);
        $this->assertSame('none', $status['status']);
        $this->assertTrue($status['locked']);
        $this->assertSame(59900, $status['price_cents_per_year']);
        $this->assertSame(8, $status['device_limit']);
    }

    public function test_expired_status_locked_but_data_kept(): void
    {
        $user = $this->makeUser(['balance' => 5000, 'annual_plan' => 'standard',
            'annual_started_at' => time() - 400 * 86400,
            'annual_expires_at' => time() - 86400]);
        $status = AnnualFeeService::statusArray($user);
        $this->assertSame('expired', $status['status']);
        $this->assertTrue($status['locked']);
        $this->assertFalse(AnnualFeeService::hasPaidAccess($user));
        $this->assertSame(5000, (int) $user->refresh()->balance);
    }

    public function test_annual_fee_purchase_triggers_invite_commission(): void
    {
        $inviter = $this->makeUser(['register_device_id' => 'dev-inviter']);
        $invitee = $this->makeUser(['balance' => 100000, 'invite_user_id' => $inviter->id,
            'register_device_id' => 'dev-invitee']);
        AnnualFeeService::purchaseWithBalance($invitee->id, 1);
        // ¥599 × 8% = ¥47.92
        $this->assertSame(4792, (int) $inviter->refresh()->balance);
        $record = InviteCommission::first();
        $this->assertSame('annual_fee', $record->source_type);
        $this->assertSame(59900, (int) $record->recharge_cents);
        $this->assertSame(InviteCommission::STATUS_PAID, $record->status);
    }

    public function test_traffic_stats_only_by_default_no_charge_no_bill(): void
    {
        $user = $this->makeUser(['balance' => 10000]);
        $date = date('Y-m-d', strtotime('-1 day'));
        // 方案八：入账源为客户端上报（用户×节点×日）
        StatUserServer::create(['user_id' => $user->id, 'server_id' => 1, 'u' => 0,
            'd' => 2 * 1073741824, 'record_at' => strtotime($date),
            'created_at' => time(), 'updated_at' => time()]);
        $summary = TrafficBillingService::settleDay($date);
        $this->assertSame('stats_only', $summary['mode']);
        $this->assertSame(0, $summary['charged_cents']);
        $this->assertSame(10000, (int) $user->refresh()->balance);
        $this->assertSame(0, BalanceLog::where('user_id', $user->id)->count());
        $log = TrafficBillingLog::where('user_id', $user->id)->first();
        $this->assertSame('stats_only', $log->status);
        $this->assertSame(2 * 1073741824, (int) $log->billable_bytes);
        $this->assertSame(0, (int) $log->amount_cents);
        // 幂等重跑
        $this->assertSame(1, TrafficBillingService::settleDay($date)['skipped']);
    }

    public function test_grant_existing_users_dry_run_then_execute_idempotent(): void
    {
        $a = $this->makeUser();
        $b = $this->makeUser(['annual_plan' => 'pro',
            'annual_expires_at' => time() + 30 * 86400]);
        $dry = AnnualFeeService::grantExistingUsersOneYear(true);
        $this->assertSame(2, $dry['eligible']);
        $this->assertSame(0, $dry['granted']);
        $this->assertNull($a->refresh()->annual_expires_at);

        $done = AnnualFeeService::grantExistingUsersOneYear(false);
        $this->assertSame(2, $done['granted']);
        $a->refresh();
        $this->assertSame('standard', $a->annual_plan);
        $this->assertGreaterThan(time() + 364 * 86400, (int) $a->annual_expires_at);
        // 存量旧版本统一为单一档位、到期日顺延一年
        $b->refresh();
        $this->assertSame('standard', $b->annual_plan);
        $this->assertGreaterThan(time() + 390 * 86400, (int) $b->annual_expires_at);
        // 赠送不扣费不进账单
        $this->assertSame(0, BalanceLog::count());
        $this->assertDatabaseHas('v2_annual_fee_order', [
            'user_id' => $a->id, 'amount_cents' => 0, 'source' => 'gift_migration', 'status' => 'paid',
        ]);
        // 同批次重跑幂等
        $again = AnnualFeeService::grantExistingUsersOneYear(false);
        $this->assertSame(0, $again['granted']);
        $this->assertSame(2, $again['skipped']);
    }

    public function test_annual_fee_api_status_and_purchase(): void
    {
        $user = $this->makeUser(['balance' => 150000]);
        $token = $user->createToken('fixture')->plainTextToken;
        $this->withToken($token)->getJson('/api/v1/user/annual-fee')->assertOk()
            ->assertJsonPath('data.annual_fee.status', 'none')
            ->assertJsonPath('data.annual_fee.locked', true)
            ->assertJsonPath('data.annual_fee.price_cents_per_year', 59900)
            ->assertJsonPath('data.annual_fee.device_limit', 8);
        // 无需选档即可购买
        $this->withToken($token)->postJson('/api/v1/user/annual-fee/purchase',
            ['years' => 1])->assertOk()
            ->assertJsonPath('data.amount_cents', 59900)
            ->assertJsonPath('data.balance_cents', 90100)
            ->assertJsonPath('data.annual_fee.status', 'active')
            ->assertJsonPath('data.annual_fee.plan', 'standard');
        // 旧 plan 参数兼容忽略，仍按一口价
        $this->withToken($token)->postJson('/api/v1/user/annual-fee/purchase',
            ['plan' => 'pro', 'years' => 1])->assertOk()
            ->assertJsonPath('data.amount_cents', 59900)
            ->assertJsonPath('data.balance_cents', 30200)
            ->assertJsonPath('data.annual_fee.plan', 'standard');
        // 账号接口返回年费状态
        $this->withToken($token)->getJson('/api/v1/user/info')->assertOk()
            ->assertJsonPath('data.annual_fee.plan', 'standard')
            ->assertJsonPath('data.annual_fee.status', 'active');
        $this->withToken($token)->getJson('/api/v1/user/balance/info')->assertOk()
            ->assertJsonPath('data.annual_fee.status', 'active');
    }
}
