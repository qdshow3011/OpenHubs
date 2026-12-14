<?php

namespace Tests\Feature\Stat;

use App\Models\Plan;
use App\Models\Server;
use App\Models\ServerGroup;
use App\Models\StatServer;
use App\Models\StatUser;
use App\Models\StatUserServer;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class VpnUsageTest extends TestCase
{
    use RefreshDatabase;

    private ServerGroup $group;

    protected function setUp(): void
    {
        parent::setUp();
        // 注意：本仓库 Laravel 版本下 RefreshDatabase 的 migrate:fresh 调用会因
        // 向 Kernel 传 '--seed' => false 等 VALUE_NONE 选项而静默失败，导致
        // sqlite 测试库里一张表都没有；此处检测到缺表时直接用 Artisan::call
        // 补跑一次 migrate:fresh（--force），用例本身不依赖该行为。
        if (!\Illuminate\Support\Facades\Schema::hasTable('v2_stat_server')) {
            \Illuminate\Support\Facades\Artisan::call('migrate:fresh', ['--force' => true]);
        }
        config()->set('app.key', 'base64:' . base64_encode(str_repeat('a', 32)));
        config()->set('cache.default', 'array');
        $this->group = ServerGroup::forceCreate(['name' => 'fixture-group']);
    }

    private function makeUser(array $overrides = []): User
    {
        return User::create(array_merge([
            'email' => 'vpn-' . uniqid() . '@example.com',
            'password' => 'fixture-password-hash',
            'uuid' => '44444444-4444-4444-8444-' . str_pad((string) random_int(0, 999999999999), 12, '0', STR_PAD_LEFT),
            'token' => str_repeat('t', 32),
            'group_id' => $this->group->id,
            'transfer_enable' => 107374182400,
            'u' => 1000,
            'd' => 2000,
            'expired_at' => time() + 86400,
            'balance' => 0,
        ], $overrides));
    }

    private function tokenFor(User $user): string
    {
        return $user->createToken('fixture')->plainTextToken;
    }

    private function makeServer(string $name): Server
    {
        return Server::create([
            'type' => 'trojan', 'name' => $name, 'rate' => 1,
            'host' => '127.0.0.1', 'port' => '443', 'server_port' => 443,
            'group_ids' => [(string) $this->group->id], 'route_ids' => [],
            'tags' => [], 'show' => true, 'enabled' => true, 'sort' => 10,
            'protocol_settings' => [], 'u' => 500, 'd' => 1500,
        ]);
    }

    private function seedStats(Server $server, User $user): void
    {
        $today = strtotime('today');
        StatServer::create(['server_id' => $server->id, 'server_type' => 'trojan', 'record_type' => 'd', 'record_at' => $today, 'u' => 100, 'd' => 300, 'created_at' => time(), 'updated_at' => time()]);
        StatServer::create(['server_id' => $server->id, 'server_type' => 'trojan', 'record_type' => 'd', 'record_at' => $today - 86400, 'u' => 50, 'd' => 50, 'created_at' => time(), 'updated_at' => time()]);
        StatUser::create(['user_id' => $user->id, 'record_at' => $today, 'record_type' => 'd', 'server_rate' => 1, 'u' => 100, 'd' => 300, 'created_at' => time(), 'updated_at' => time()]);
        StatUser::create(['user_id' => $user->id, 'record_at' => $today - 86400, 'record_type' => 'd', 'server_rate' => 1, 'u' => 10, 'd' => 20, 'created_at' => time(), 'updated_at' => time()]);
        // 方案八单一事实源：客户端上报（用户×节点×日）。节点侧行保留作审计对照，
        // 不得进入任何合计（否则下方断言会翻倍）。
        StatUserServer::create(['user_id' => $user->id, 'server_id' => $server->id, 'record_at' => $today, 'u' => 100, 'd' => 300, 'created_at' => time(), 'updated_at' => time()]);
        StatUserServer::create(['user_id' => $user->id, 'server_id' => $server->id, 'record_at' => $today - 86400, 'u' => 50, 'd' => 50, 'created_at' => time(), 'updated_at' => time()]);
    }

    private function admin(): User
    {
        return $this->makeUser(['email' => 'admin-' . uniqid() . '@example.com', 'is_admin' => true]);
    }

    public function test_admin_nodes_requires_admin(): void
    {
        $this->getJson('/api/v2/00000000/stat/vpnUsageNodes')->assertStatus(403);
        $plain = $this->makeUser();
        $this->withToken($this->tokenFor($plain))->getJson('/api/v2/00000000/stat/vpnUsageNodes')->assertStatus(403);
    }

    public function test_admin_nodes_returns_range_totals_and_search(): void
    {
        $admin = $this->admin();
        $user = $this->makeUser();
        $server = $this->makeServer('Fixture Node A');
        $other = $this->makeServer('Other Node');
        $this->seedStats($server, $user);
        $res = $this->withToken($this->tokenFor($admin))
            ->getJson('/api/v2/00000000/stat/vpnUsageNodes?range=7d');
        $res->assertOk();
        $rows = collect($res->json('data'))->keyBy('id');
        $this->assertEquals(500, $rows[$server->id]['range_total']);
        $this->assertEquals(400, $rows[$server->id]['today']);
        $this->assertEquals(500, $rows[$server->id]['last7d']);
        $this->assertEquals(500, $rows[$server->id]['cumulative']); // 客户端上报累计
        $this->assertEquals(2000, $rows[$server->id]['node_cumulative']); // 节点侧审计对照
        $this->assertEquals(500, $rows[$server->id]['node_report_range_total']);
        $this->assertEquals('client', $rows[$server->id]['source']);
        $this->assertEquals(0, $rows[$other->id]['range_total']);

        $res = $this->withToken($this->tokenFor($admin))
            ->getJson('/api/v2/00000000/stat/vpnUsageNodes?range=7d&search=Other');
        $this->assertEquals(1, $res->json('total'));
        $this->assertEquals('Other Node', $res->json('data.0.name'));
    }

    public function test_admin_nodes_ranked_by_range_total_and_export_works(): void
    {
        $admin = $this->admin();
        $user = $this->makeUser();
        $busy = $this->makeServer('Busy Node');
        $idle = $this->makeServer('Idle Node');
        $this->seedStats($busy, $user);
        $res = $this->withToken($this->tokenFor($admin))
            ->getJson('/api/v2/00000000/stat/vpnUsageNodes?range=7d');
        $res->assertOk();
        $this->assertEquals($busy->id, $res->json('data.0.id')); // 流量大的排第一
        $this->assertEquals($idle->id, $res->json('data.1.id'));

        $csv = $this->withToken($this->tokenFor($admin))
            ->get('/api/v2/00000000/stat/vpnUsageExport?type=node&range=7d');
        $csv->assertOk();
        $body = method_exists($csv, 'streamedContent') ? $csv->streamedContent() : $csv->getContent();
        $this->assertStringContainsString('Busy Node', $body);
        $this->assertStringContainsString('500', $body);
        $this->withToken($this->tokenFor($admin))
            ->get('/api/v2/00000000/stat/vpnUsageExport?type=user&range=7d')->assertOk();
    }

    public function test_admin_users_returns_quota_and_remaining(): void
    {
        $admin = $this->admin();
        $plan = Plan::forceCreate(['name' => 'Fixture Plan', 'group_id' => $this->group->id, 'transfer_enable' => 107374182400, 'device_limit' => 3, 'speed_limit' => 0, 'show' => 1, 'renew' => 1, 'sort' => 1]);
        $user = $this->makeUser(['plan_id' => $plan->id]);
        $server = $this->makeServer('Fixture Node A');
        $this->seedStats($server, $user);
        $res = $this->withToken($this->tokenFor($admin))
            ->getJson('/api/v2/00000000/stat/vpnUsageUsers?range=7d');
        $res->assertOk();
        $row = collect($res->json('data'))->firstWhere('id', $user->id);
        $this->assertEquals(500, $row['range_total']);
        $this->assertEquals(500, $row['cycle_used']); // 客户端上报累计，与个人中心同源
        $this->assertEquals(107374182400, $row['quota']);
        $this->assertEquals(107374182400 - 500, $row['remaining']);
        $this->assertEquals('Fixture Plan', $row['plan']);
    }

    public function test_admin_daily_fills_missing_days_with_zero(): void
    {
        $admin = $this->admin();
        $user = $this->makeUser();
        $server = $this->makeServer('Fixture Node A');
        $this->seedStats($server, $user);
        $res = $this->withToken($this->tokenFor($admin))
            ->getJson('/api/v2/00000000/stat/vpnUsageDaily?days=3');
        $res->assertOk();
        $this->assertCount(3, $res->json('data'));
        $today = collect($res->json('data'))->firstWhere('date', date('Y-m-d'));
        $this->assertEquals(400, $today['total']);
    }

    public function test_admin_overview_totals(): void
    {
        $admin = $this->admin();
        $user = $this->makeUser();
        $server = $this->makeServer('Fixture Node A');
        $this->seedStats($server, $user);
        $res = $this->withToken($this->tokenFor($admin))
            ->getJson('/api/v2/00000000/stat/vpnUsageOverview');
        $res->assertOk();
        $this->assertEquals(400, $res->json('data.today.total'));
        $this->assertEquals(500, $res->json('data.last7d.total'));
    }

    public function test_user_endpoint_returns_only_own_data(): void
    {
        $userA = $this->makeUser();
        $userB = $this->makeUser();
        $server = $this->makeServer('Fixture Node A');
        $this->seedStats($server, $userA);
        StatUserServer::create(['user_id' => $userB->id, 'server_id' => $server->id, 'record_at' => strtotime('today'), 'u' => 700, 'd' => 700, 'created_at' => time(), 'updated_at' => time()]);

        $this->getJson('/api/v1/user/stat/vpnUsage')->assertStatus(403); // 用户端中间件未登录返回 403
        $res = $this->withToken($this->tokenFor($userA))->getJson('/api/v1/user/stat/vpnUsage');
        $res->assertOk();
        $data = $res->json('data');
        $this->assertEquals('client_report', $data['source']);
        $this->assertEquals(400, $data['today']);
        // month 在月初 1 日时不含昨日行，按当月实际天数断言
        $this->assertEquals(date('j') === '1' ? 400 : 500, $data['month']);
        $this->assertEquals(500, $data['last7d']);
        $this->assertEquals(500, $data['cycle_used']);
        $this->assertEquals(107374182400 - 500, $data['remaining']);
        // 节点侧审计对照：StatUser 两行 400+30，不进入合计
        $this->assertEquals(430, $data['legacy_node_side']['last30d']);
        $this->assertCount(30, $data['daily']);
        $todayRow = collect($data['daily'])->firstWhere('date', date('Y-m-d'));
        $this->assertEquals(400, $todayRow['total']);
    }

    /** 方案八验收：近 5 天日期合计 = 节点合计 = 后台合计（同一账号）。 */
    public function test_date_node_admin_reconcile_last5days(): void
    {
        $admin = $this->admin();
        $user = $this->makeUser();
        $a = $this->makeServer('Recon Node A');
        $b = $this->makeServer('Recon Node B');
        $today = strtotime('today');
        $expected = 0;
        for ($i = 0; $i < 5; $i++) {
            foreach ([[$a, 1000 + $i], [$b, 2000 + $i]] as [$srv, $bytes]) {
                StatUserServer::create(['user_id' => $user->id, 'server_id' => $srv->id,
                    'record_at' => $today - $i * 86400, 'u' => $bytes, 'd' => $bytes * 2,
                    'created_at' => time(), 'updated_at' => time()]);
                $expected += $bytes * 3;
            }
        }
        // 节点侧旧源同日有数也不得污染合计
        StatUser::create(['user_id' => $user->id, 'record_at' => $today, 'record_type' => 'd', 'server_rate' => 1, 'u' => 999999, 'd' => 999999, 'created_at' => time(), 'updated_at' => time()]);
        StatServer::create(['server_id' => $a->id, 'server_type' => 'trojan', 'record_type' => 'd', 'record_at' => $today, 'u' => 999999, 'd' => 999999, 'created_at' => time(), 'updated_at' => time()]);

        $usage = $this->withToken($this->tokenFor($user))->getJson('/api/v1/user/stat/vpnUsage')->json('data');
        $daily5 = collect($usage['daily'])->take(-5)->sum('total');
        $this->assertEquals($expected, $daily5);
        $this->assertEquals($expected, $usage['last7d']);

        $byNode = $this->withToken($this->tokenFor($user))->getJson('/api/v1/user/stat/vpnUsageByNode?range=7d')->json('data');
        $this->assertEquals($expected, $byNode['total']);
        $this->assertEquals($daily5, $byNode['total']);

        app('auth')->forgetGuards();
        $overview = $this->withToken($this->tokenFor($admin))->getJson('/api/v2/00000000/stat/vpnUsageOverview')->json('data');
        $this->assertEquals($expected, $overview['last7d']['total']);
        $adminDaily = $this->withToken($this->tokenFor($admin))->getJson('/api/v2/00000000/stat/vpnUsageDaily?days=5')->json('data');
        $this->assertEquals($expected, collect($adminDaily)->sum('total'));
        $adminNodes = $this->withToken($this->tokenFor($admin))->getJson('/api/v2/00000000/stat/vpnUsageNodes?range=7d&pageSize=100')->json('data');
        $this->assertEquals($expected, collect($adminNodes)->sum('range_total'));
        $adminUsers = $this->withToken($this->tokenFor($admin))->getJson('/api/v2/00000000/stat/vpnUsageUsers?range=7d&pageSize=100')->json('data');
        $this->assertEquals($expected, collect($adminUsers)->sum('range_total'));
    }
}
