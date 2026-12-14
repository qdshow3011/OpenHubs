<?php

namespace Tests\Feature\Stat;

use App\Models\Plan;
use App\Models\Server;
use App\Models\ServerGroup;
use App\Models\StatServer;
use App\Models\StatUserServer;
use App\Models\StatUserServerDevice;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class UserServerTrafficTest extends TestCase
{
    use RefreshDatabase;

    private ServerGroup $group;

    protected function setUp(): void
    {
        parent::setUp();
        // 与 VpnUsageTest 同一原因：RefreshDatabase 的 migrate:fresh 在此
        // 环境下会静默失败，缺表时直接补跑一次 migrate:fresh。
        if (!\Illuminate\Support\Facades\Schema::hasTable('v2_stat_user_server')) {
            \Illuminate\Support\Facades\Artisan::call('migrate:fresh', ['--force' => true]);
        }
        config()->set('app.key', 'base64:' . base64_encode(str_repeat('a', 32)));
        config()->set('cache.default', 'array');
        $this->group = ServerGroup::forceCreate(['name' => 'fixture-group']);
    }

    private function makeUser(array $overrides = []): User
    {
        return User::create(array_merge([
            'email' => 'traffic-' . uniqid() . '@example.com',
            'password' => 'fixture-password-hash',
            'uuid' => '44444444-4444-4444-8444-' . str_pad((string) random_int(0, 999999999999), 12, '0', STR_PAD_LEFT),
            'token' => str_repeat('t', 32),
            'group_id' => $this->group->id,
            'transfer_enable' => 107374182400,
            'u' => 0,
            'd' => 0,
            'expired_at' => time() + 86400,
            'balance' => 0,
        ], $overrides));
    }

    private function tokenFor(User $user): string
    {
        return $user->createToken('fixture')->plainTextToken;
    }

    private function makeServer(string $name, ?ServerGroup $group = null): Server
    {
        return Server::create([
            'type' => 'trojan', 'name' => $name, 'rate' => 1,
            'host' => '127.0.0.1', 'port' => '443', 'server_port' => 443,
            'group_ids' => [(string) ($group ?? $this->group)->id], 'route_ids' => [],
            'tags' => [], 'show' => true, 'enabled' => true, 'sort' => 10,
            'protocol_settings' => [], 'u' => 0, 'd' => 0,
        ]);
    }

    private function report(User $user, string $device, array $reports)
    {
        // 同一测试方法内多次请求共用 app 实例，sanctum guard 会缓存已解析
        // 的用户；换身份前必须清掉，否则后一次请求仍是前一个用户。
        app('auth')->forgetGuards();
        return $this->withToken($this->tokenFor($user))
            ->postJson('/api/v1/user/servers/report-traffic', [
                'device_key' => $device,
                'reports' => $reports,
            ]);
    }

    private function today(): string
    {
        return date('Y-m-d');
    }

    public function test_report_requires_auth(): void
    {
        $this->postJson('/api/v1/user/servers/report-traffic', [
            'device_key' => 'dev-1',
            'reports' => [],
        ])->assertStatus(403);
    }

    public function test_report_accepts_visible_server_and_replay_does_not_double_count(): void
    {
        $user = $this->makeUser();
        $server = $this->makeServer('Upstream Node A');
        $body = [['server_id' => $server->id, 'date' => $this->today(), 'u_cum' => 1000, 'd_cum' => 3000]];

        $res = $this->report($user, 'dev-1', $body);
        $res->assertOk();
        $this->assertEquals(1, $res->json('data.accepted'));
        $this->assertEquals(0, $res->json('data.skipped'));
        $row = StatUserServer::first();
        $this->assertNotNull($row);
        $this->assertEquals(4000, $row->u + $row->d);

        // 同一累计值重发：接受但汇总不变（高水位语义，去重）
        $res = $this->report($user, 'dev-1', $body);
        $res->assertOk();
        $this->assertEquals(4000, (int) StatUserServer::first()->u + (int) StatUserServer::first()->d);
        $this->assertEquals(1, StatUserServerDevice::count());
    }

    public function test_report_keeps_max_not_sum_on_growth(): void
    {
        $user = $this->makeUser();
        $server = $this->makeServer('Upstream Node A');
        $this->report($user, 'dev-1', [['server_id' => $server->id, 'date' => $this->today(), 'u_cum' => 1000, 'd_cum' => 3000]])->assertOk();
        // 客户端累计值涨到 1500/4500：汇总取新高水位 6000，不是两次之和
        $this->report($user, 'dev-1', [['server_id' => $server->id, 'date' => $this->today(), 'u_cum' => 1500, 'd_cum' => 4500]])->assertOk();
        $this->assertEquals(6000, (int) StatUserServer::first()->u + (int) StatUserServer::first()->d);
        // 回落的累计值（客户端重启后旧值重发）不得把高水位拉下来
        $this->report($user, 'dev-1', [['server_id' => $server->id, 'date' => $this->today(), 'u_cum' => 100, 'd_cum' => 100]])->assertOk();
        $this->assertEquals(6000, (int) StatUserServer::first()->u + (int) StatUserServer::first()->d);
    }

    public function test_second_device_sums_instead_of_overwriting(): void
    {
        $user = $this->makeUser();
        $server = $this->makeServer('Upstream Node A');
        $this->report($user, 'dev-1', [['server_id' => $server->id, 'date' => $this->today(), 'u_cum' => 1000, 'd_cum' => 3000]])->assertOk();
        $this->report($user, 'dev-2', [['server_id' => $server->id, 'date' => $this->today(), 'u_cum' => 500, 'd_cum' => 500]])->assertOk();
        $this->assertEquals(5000, (int) StatUserServer::first()->u + (int) StatUserServer::first()->d);
        $this->assertEquals(2, StatUserServerDevice::count());
    }

    public function test_invisible_server_is_skipped_and_never_stored(): void
    {
        $user = $this->makeUser();
        $otherGroup = ServerGroup::forceCreate(['name' => 'other-group']);
        // v0.2.2 全部节点可见，不可见只剩 show=false
        $hidden = $this->makeServer('Hidden Node', $otherGroup);
        $hidden->forceFill(['show' => false])->save();
        $res = $this->report($user, 'dev-1', [['server_id' => $hidden->id, 'date' => $this->today(), 'u_cum' => 1000, 'd_cum' => 1000]]);
        $res->assertOk();
        $this->assertEquals(0, $res->json('data.accepted'));
        $this->assertEquals(1, $res->json('data.skipped'));
        $this->assertEquals(0, StatUserServer::count());
    }

    public function test_future_and_stale_dates_are_skipped(): void
    {
        $user = $this->makeUser();
        $server = $this->makeServer('Upstream Node A');
        $future = date('Y-m-d', strtotime('+1 day'));
        $stale = date('Y-m-d', strtotime('-8 days'));
        $res = $this->report($user, 'dev-1', [
            ['server_id' => $server->id, 'date' => $future, 'u_cum' => 100, 'd_cum' => 100],
            ['server_id' => $server->id, 'date' => $stale, 'u_cum' => 100, 'd_cum' => 100],
        ]);
        $res->assertOk();
        $this->assertEquals(0, $res->json('data.accepted'));
        $this->assertEquals(2, $res->json('data.skipped'));
        $this->assertEquals(0, StatUserServer::count());

        // 7 天内补报接受（昨天）
        $yesterday = date('Y-m-d', strtotime('-1 day'));
        $res = $this->report($user, 'dev-1', [['server_id' => $server->id, 'date' => $yesterday, 'u_cum' => 100, 'd_cum' => 100]]);
        $res->assertOk();
        $this->assertEquals(1, $res->json('data.accepted'));
    }

    public function test_over_cap_value_is_rejected_by_validation(): void
    {
        $user = $this->makeUser();
        $server = $this->makeServer('Upstream Node A');
        $this->report($user, 'dev-1', [['server_id' => $server->id, 'date' => $this->today(), 'u_cum' => 1099511627777, 'd_cum' => 0]])
            ->assertStatus(422);
        $this->assertEquals(0, StatUserServer::count());
    }

    public function test_by_node_endpoint_returns_only_own_data_and_marks_unreported(): void
    {
        // 未登录检查必须在任何 withToken 调用之前（token 头会留在后续请求上）
        $this->getJson('/api/v1/user/stat/vpnUsageByNode?range=7d')->assertStatus(403);

        $userA = $this->makeUser();
        $userB = $this->makeUser();
        $reported = $this->makeServer('Reported Node');
        $silent = $this->makeServer('Silent Node');
        $this->report($userA, 'dev-1', [['server_id' => $reported->id, 'date' => $this->today(), 'u_cum' => 1000, 'd_cum' => 3000]])->assertOk();

        app('auth')->forgetGuards();
        $res = $this->withToken($this->tokenFor($userA))->getJson('/api/v1/user/stat/vpnUsageByNode?range=7d');
        $res->assertOk();
        $nodes = collect($res->json('data.nodes'))->keyBy('id');
        $this->assertEquals(4000, $nodes[$reported->id]['total']);
        $this->assertTrue($nodes[$reported->id]['has_data']);
        // 未上报节点：total 为 0 且 has_data=false，前端据此显示“暂无上报数据”
        $this->assertEquals(0, $nodes[$silent->id]['total']);
        $this->assertFalse($nodes[$silent->id]['has_data']);
        $this->assertEquals(1, $res->json('data.reported_nodes'));

        // 用户 B 看不到 A 的数据
        app('auth')->forgetGuards();
        $resB = $this->withToken($this->tokenFor($userB))->getJson('/api/v1/user/stat/vpnUsageByNode?range=7d');
        $resB->assertOk();
        $nodesB = collect($resB->json('data.nodes'))->keyBy('id');
        $this->assertEquals(0, $nodesB[$reported->id]['total']);
        $this->assertFalse($nodesB[$reported->id]['has_data']);
    }

    public function test_admin_nodes_merges_client_totals_and_source(): void
    {
        $admin = $this->makeUser(['email' => 'admin-' . uniqid() . '@example.com', 'is_admin' => true]);
        $user = $this->makeUser();
        $nodeOnly = $this->makeServer('Node Only');
        $clientOnly = $this->makeServer('Client Only');
        $both = $this->makeServer('Both Sources');
        $neither = $this->makeServer('Neither');
        $today = strtotime('today');
        // 节点侧上报：Node Only 与 Both 各 500
        foreach ([$nodeOnly, $both] as $s) {
            StatServer::create(['server_id' => $s->id, 'server_type' => 'trojan', 'record_type' => 'd', 'record_at' => $today, 'u' => 100, 'd' => 400, 'created_at' => time(), 'updated_at' => time()]);
        }
        $this->report($user, 'dev-1', [
            ['server_id' => $clientOnly->id, 'date' => $this->today(), 'u_cum' => 1000, 'd_cum' => 3000],
            ['server_id' => $both->id, 'date' => $this->today(), 'u_cum' => 10, 'd_cum' => 20],
        ])->assertOk();

        app('auth')->forgetGuards();
        $res = $this->withToken($this->tokenFor($admin))->getJson('/api/v2/00000000/stat/vpnUsageNodes?range=7d');
        $res->assertOk();
        $rows = collect($res->json('data'))->keyBy('id');
        // 方案八：主口径=客户端上报；节点侧只作审计对照，不计入合计
        $this->assertEquals(0, $rows[$nodeOnly->id]['range_total']);
        $this->assertEquals(0, $rows[$nodeOnly->id]['client_range_total']);
        $this->assertEquals(500, $rows[$nodeOnly->id]['node_report_range_total']);
        $this->assertEquals('node_only_legacy', $rows[$nodeOnly->id]['source']);
        $this->assertEquals(4000, $rows[$clientOnly->id]['range_total']);
        $this->assertEquals(4000, $rows[$clientOnly->id]['client_range_total']);
        $this->assertEquals('client', $rows[$clientOnly->id]['source']);
        $this->assertEquals(30, $rows[$both->id]['range_total']);
        $this->assertEquals(30, $rows[$both->id]['client_range_total']);
        $this->assertEquals(500, $rows[$both->id]['node_report_range_total']);
        $this->assertEquals('client', $rows[$both->id]['source']);
        $this->assertEquals('none', $rows[$neither->id]['source']);
        // 排序按客户端上报区间流量：Client Only（4000）排第一
        $this->assertEquals($clientOnly->id, $res->json('data.0.id'));
    }

    public function test_headline_totals_use_client_reports_single_source(): void
    {
        // 方案八：总览以客户端上报为单一事实源（节点侧不再入合计）
        $admin = $this->makeUser(['email' => 'admin-' . uniqid() . '@example.com', 'is_admin' => true]);
        $user = $this->makeUser();
        $server = $this->makeServer('Upstream Node A');
        $this->report($user, 'dev-1', [['server_id' => $server->id, 'date' => $this->today(), 'u_cum' => 1000, 'd_cum' => 3000]])->assertOk();
        app('auth')->forgetGuards();
        $res = $this->withToken($this->tokenFor($admin))->getJson('/api/v2/00000000/stat/vpnUsageOverview');
        $res->assertOk();
        $this->assertEquals('client_report', $res->json('data.source'));
        $this->assertEquals(4000, $res->json('data.today.total'));
        $this->assertEquals(4000, $res->json('data.total.total'));
    }
}
