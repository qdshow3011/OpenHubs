<?php

namespace Tests\Feature\Auth;

use App\Models\Server;
use App\Models\ServerGroup;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/**
 * v0.2.2 阶段A：登录错误可区分（reason 字段）、取消套餐/商店、
 * 登录即全部节点、余额不足明确提示、密钥清单接口。
 */
class LoginAndBalanceNodesTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('app.key', 'base64:' . base64_encode(str_repeat('a', 32)));
        config()->set('cache.default', 'array');
    }

    protected function tearDown(): void
    {
        // admin_setting 走 Redis 缓存跨测试保留，恢复默认防污染其他用例
        admin_setting(['password_limit_count' => 5, 'pricing_billing_mode' => 'plan']);
        parent::tearDown();
    }

    private function makeUser(array $overrides = []): User
    {
        return User::create(array_merge([
            'email' => 'login-' . uniqid() . '@example.com',
            'password' => password_hash('correct-password', PASSWORD_DEFAULT),
            'uuid' => '44444444-4444-4444-8444-' . str_pad((string) random_int(0, 999999999999), 12, '0', STR_PAD_LEFT),
            'token' => str_repeat('t', 32),
            'balance' => 0,
        ], $overrides));
    }

    public function test_login_success(): void
    {
        $user = $this->makeUser();
        $this->postJson('/api/v1/passport/auth/login', [
            'email' => $user->email, 'password' => 'correct-password',
        ])->assertOk()->assertJsonPath('status', 'success')
            ->assertJsonStructure(['data' => ['token', 'auth_data']]);
    }

    public function test_login_wrong_password_is_401_with_reason(): void
    {
        $user = $this->makeUser();
        $this->postJson('/api/v1/passport/auth/login', [
            'email' => $user->email, 'password' => 'wrong-password',
        ])->assertStatus(401)
            ->assertJsonPath('reason', 'invalid_credentials')
            ->assertJsonPath('message', '邮箱或密码错误');
    }

    public function test_login_unknown_email_same_as_wrong_password(): void
    {
        $this->postJson('/api/v1/passport/auth/login', [
            'email' => 'nobody@example.com', 'password' => 'whatever-password',
        ])->assertStatus(401)->assertJsonPath('reason', 'invalid_credentials');
    }

    public function test_login_validation_failed_reason(): void
    {
        $this->postJson('/api/v1/passport/auth/login', [
            'email' => 'not-an-email', 'password' => 'short',
        ])->assertStatus(422)->assertJsonPath('reason', 'validation_failed');
    }

    public function test_login_rate_limited_reason_and_success_clears_count(): void
    {
        admin_setting(['password_limit_enable' => 1, 'password_limit_count' => 2, 'password_limit_expire' => 60]);
        $user = $this->makeUser();
        foreach (range(1, 2) as $i) {
            $this->postJson('/api/v1/passport/auth/login', [
                'email' => $user->email, 'password' => 'wrong-password',
            ])->assertStatus(401);
        }
        // 达到上限后即使密码正确也限流，并明确 reason
        $this->postJson('/api/v1/passport/auth/login', [
            'email' => $user->email, 'password' => 'correct-password',
        ])->assertStatus(429)->assertJsonPath('reason', 'rate_limited');
    }

    public function test_login_banned_reason(): void
    {
        $user = $this->makeUser(['banned' => true]);
        $this->postJson('/api/v1/passport/auth/login', [
            'email' => $user->email, 'password' => 'correct-password',
        ])->assertStatus(403)->assertJsonPath('reason', 'account_banned');
    }

    public function test_register_duplicate_email_reason(): void
    {
        $user = $this->makeUser();
        $this->postJson('/api/v1/passport/auth/register', [
            'email' => $user->email, 'password' => 'another-password',
        ])->assertStatus(409)->assertJsonPath('reason', 'email_exists');
    }

    public function test_server_fetch_gives_all_nodes_and_balance_hint(): void
    {
        $g1 = ServerGroup::forceCreate(['name' => 'g1']);
        $g2 = ServerGroup::forceCreate(['name' => 'g2']);
        foreach ([['Node A', $g1->id], ['Node B', $g2->id]] as [$name, $gid]) {
            Server::create([
                'type' => 'vless', 'name' => $name, 'rate' => 1,
                'host' => '127.0.0.1', 'port' => '443', 'server_port' => 443,
                'group_ids' => [(string) $gid], 'route_ids' => [], 'tags' => [],
                'show' => true, 'enabled' => true, 'sort' => 10, 'protocol_settings' => [],
            ]);
        }
        // 无套餐、无权限组、余额为零：节点全量下发 + 明确充值提示
        $user = $this->makeUser(['group_id' => null, 'plan_id' => null, 'balance' => 0]);
        $token = $user->createToken('fixture')->plainTextToken;
        $resp = $this->withToken($token)->getJson('/api/v1/user/server/fetch')->assertOk();
        $this->assertCount(2, $resp->json('data'));
        $resp->assertJsonPath('account.status', 'insufficient_balance')
            ->assertJsonPath('account.recharge_min_cents', 10000);
        $this->assertStringContainsString('充值', (string) $resp->json('account.message'));
    }

    public function test_plan_and_shop_endpoints_are_410(): void
    {
        $user = $this->makeUser(['balance' => 10000]);
        $token = $user->createToken('fixture')->plainTextToken;
        $this->getJson('/api/v1/guest/plan/fetch')
            ->assertStatus(410)->assertJsonPath('reason', 'plan_discontinued');
        $this->withToken($token)->getJson('/api/v1/user/plan/fetch')
            ->assertStatus(410)->assertJsonPath('reason', 'plan_discontinued');
        $this->withToken($token)->postJson('/api/v1/user/order/save', ['plan_id' => 1])
            ->assertStatus(410)->assertJsonPath('reason', 'plan_discontinued');
        $this->withToken($token)->postJson('/api/v1/user/coupon/check', ['code' => 'x'])
            ->assertStatus(410)->assertJsonPath('reason', 'plan_discontinued');
        // 支付方式迁到余额口径，旧路径别名可用
        $this->withToken($token)->getJson('/api/v1/user/balance/payment-methods')->assertOk();
        $this->withToken($token)->getJson('/api/v1/user/order/getPaymentMethod')->assertOk();
    }

    public function test_ai_keys_list_create_disable_delete(): void
    {
        \App\Services\Billing\PricingService::update(['billing_mode' => 'balance']);
        $user = $this->makeUser(['balance' => 10000]);
        $token = $user->createToken('fixture')->plainTextToken;
        $created = $this->withToken($token)->postJson('/api/v1/user/ai/keys', [
            'name' => 'my-app', 'allowed_models' => ['openai/gpt-6.2-astra'],
            'expires_at' => time() + 86400,
        ])->assertOk();
        $id = $created->json('data.id');
        $this->assertNotEmpty($created->json('data.api_key'));

        $list = $this->withToken($token)->getJson('/api/v1/user/ai/keys')->assertOk();
        $this->assertCount(1, $list->json('data.keys'));
        $this->assertSame('my-app', $list->json('data.keys.0.name'));

        $this->withToken($token)->postJson("/api/v1/user/ai/keys/{$id}/disable")->assertOk();
        $this->withToken($token)->postJson("/api/v1/user/ai/keys/{$id}/delete")->assertOk();
        $list = $this->withToken($token)->getJson('/api/v1/user/ai/keys')->assertOk();
        $this->assertCount(0, $list->json('data.keys'));
    }
}
