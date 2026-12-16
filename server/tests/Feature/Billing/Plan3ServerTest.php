<?php

namespace Tests\Feature\Billing;

use App\Models\AiKey;
use App\Models\InviteCommission;
use App\Models\Notice;
use App\Models\RechargeOrder;
use App\Models\User;
use App\Services\BalanceService;
use App\Services\Billing\InviteRewardService;
use App\Services\Billing\PricingService;
use App\Services\Billing\WalletService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/** 方案3服务端：第12项返佣 / 第9项密钥永久呈现 / 第13项公告详情 / 账单来源 */
class Plan3ServerTest extends TestCase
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
            'email' => 'p3-' . uniqid() . '@example.com',
            'password' => 'fixture-password-hash',
            'uuid' => '44444444-4444-4444-8444-' . str_pad((string) random_int(0, 999999999999), 12, '0', STR_PAD_LEFT),
            'token' => str_repeat('t', 32),
            'balance' => 0,
        ], $overrides));
    }

    private function recharge(User $user, int $cents): RechargeOrder
    {
        $order = RechargeOrder::create(['user_id' => $user->id, 'trade_no' => 'T' . uniqid(),
            'amount' => $cents, 'status' => RechargeOrder::STATUS_PENDING]);
        BalanceService::creditRecharge($order->trade_no);
        return $order;
    }

    public function test_rate_change_announces_and_only_affects_new_recharges(): void
    {
        $this->assertSame(8.0, InviteRewardService::ratePercent());
        $inviter = $this->makeUser();
        $invitee = $this->makeUser(['invite_user_id' => $inviter->id]);
        $this->recharge($invitee, 10000); // 8% => 800
        PricingService::update(['invite_commission_rate_percent' => 10]);
        // 调比例走调价公告
        $this->assertTrue(Notice::where('kind', 'price_change')
            ->where('content', 'like', '%邀请返佣比例%')->exists());
        $this->recharge($invitee, 10000); // 10% => 1000
        $this->assertSame(1800, (int) $inviter->refresh()->balance);
        $rates = InviteCommission::orderBy('id')->pluck('rate_percent')->map(fn ($r) => (float) $r)->all();
        $this->assertSame([8.0, 10.0], $rates);
    }

    public function test_self_invite_same_device_and_frozen_do_not_pay(): void
    {
        $inviter = $this->makeUser(['register_device_id' => 'dev-same']);
        $invitee = $this->makeUser(['invite_user_id' => $inviter->id, 'register_device_id' => 'dev-same']);
        $this->recharge($invitee, 10000);
        $this->assertSame(0, (int) $inviter->refresh()->balance);
        $this->assertSame(InviteCommission::STATUS_REJECTED, InviteCommission::first()->status);

        $inviter2 = $this->makeUser(['invite_reward_frozen' => true]);
        $invitee2 = $this->makeUser(['invite_user_id' => $inviter2->id]);
        $this->recharge($invitee2, 10000);
        $this->assertSame(0, (int) $inviter2->refresh()->balance);
        $this->assertSame(InviteCommission::STATUS_FROZEN,
            InviteCommission::where('inviter_id', $inviter2->id)->value('status'));
    }

    public function test_partial_refund_claws_back_proportionally_and_bill_label(): void
    {
        $inviter = $this->makeUser();
        $invitee = $this->makeUser(['invite_user_id' => $inviter->id]);
        $order = $this->recharge($invitee, 10000); // 返 800
        BalanceService::markRefunded($order->trade_no, 5000); // 退一半扣 400
        $this->assertSame(400, (int) $inviter->refresh()->balance);
        $bill = WalletService::bill($inviter->id, 'invite');
        $labels = array_column($bill['logs'], 'type_label');
        $this->assertContains('邀请返佣', $labels);
        $this->assertContains('邀请返佣扣回', $labels);
    }

    public function test_invite_fetch_shows_rate_total_and_records(): void
    {
        $inviter = $this->makeUser();
        $invitee = $this->makeUser(['invite_user_id' => $inviter->id]);
        $this->recharge($invitee, 20000);
        $token = $inviter->createToken('fixture')->plainTextToken;
        $this->withToken($token)->getJson('/api/v1/user/invite/fetch')->assertOk()
            ->assertJsonPath('data.commission_rate_percent', 8)
            ->assertJsonPath('data.total_commission_cents', 1600)
            ->assertJsonPath('data.commission_records.0.recharge_cents', 20000)
            ->assertJsonPath('data.commission_records.0.commission_cents', 1600);
    }

    public function test_key_reveal_owner_only_and_legacy_unrecoverable(): void
    {
        $user = $this->makeUser(['balance' => 10000]);
        $token = $user->createToken('fixture')->plainTextToken;
        $plain = $this->withToken($token)->postJson('/api/v1/user/ai/keys', ['name' => 'BH-001'])
            ->assertOk()->json('data.api_key');
        $this->assertStringStartsWith('bh-sk-', $plain);
        // 本人清单永久呈现完整密钥；DB 只存加密文
        $this->withToken($token)->getJson('/api/v1/user/ai/keys')->assertOk()
            ->assertJsonPath('data.keys.0.api_key', $plain)
            ->assertJsonPath('data.keys.0.key_recoverable', true);
        $key = AiKey::firstOrFail();
        $this->assertStringNotContainsString($plain, (string) $key->key_encrypted);
        $this->assertStringNotContainsString($plain, json_encode($key->toPublicArray()));
        // 他人看不到
        $other = $this->makeUser(['balance' => 10000]);
        $otherToken = $other->createToken('fixture')->plainTextToken;
        $this->withToken($otherToken)->getJson('/api/v1/user/ai/keys')->assertOk()
            ->assertJsonCount(0, 'data.keys');
        $this->withToken($otherToken)->postJson("/api/v1/user/ai/keys/{$key->id}/update", ['name' => 'x'])
            ->assertStatus(404);
        // 编辑本人密钥
        $this->withToken($token)->postJson("/api/v1/user/ai/keys/{$key->id}/update",
            ['name' => 'BH-002', 'allowed_models' => ['m1']])->assertOk()
            ->assertJsonPath('data.name', 'BH-002')
            ->assertJsonPath('data.api_key', $plain);
        // 存量旧密钥（只有哈希）不可还原、明示标记
        $legacy = AiKey::create(['user_id' => $user->id, 'name' => 'old',
            'key_hash' => AiKey::hashKey('bh-sk-legacy'), 'key_prefix' => 'bh-sk-legacy',
            'enabled' => true, 'used_period' => date('Y-m')]);
        $this->assertNull($legacy->plainKey());
        $this->assertFalse($legacy->toOwnerArray()['key_recoverable']);
    }

    public function test_notice_detail_marks_read(): void
    {
        $user = $this->makeUser();
        $notice = Notice::create(['title' => '标题一', 'content' => '全文内容', 'show' => true]);
        $token = $user->createToken('fixture')->plainTextToken;
        $this->withToken($token)->getJson('/api/v1/user/notice/fetch')->assertOk()
            ->assertJsonPath('data.0.is_read', false)
            ->assertJsonPath('unread_count', 1);
        $this->withToken($token)->getJson('/api/v1/user/notice/detail?id=' . $notice->id)->assertOk()
            ->assertJsonPath('data.content', '全文内容')
            ->assertJsonPath('data.unread_count', 0);
    }
}
