<?php

namespace Tests\Feature\Server;

use App\Http\Controllers\V2\Admin\Server\LatencyController;
use App\Models\Server;
use App\Models\ServerGroup;
use App\Models\ServerLatencyLatest;
use App\Models\ServerLatencyReport;
use App\Models\User;
use App\Services\ServerLatencyService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Request;
use Tests\TestCase;

class LatencyReportTest extends TestCase
{
    use RefreshDatabase;

    private ServerGroup $group;
    private ServerGroup $otherGroup;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('app.key', 'base64:' . base64_encode(str_repeat('a', 32)));
        $this->group = ServerGroup::forceCreate(['name' => 'fixture-group']);
        $this->otherGroup = ServerGroup::forceCreate(['name' => 'other-group']);
    }

    private function makeUser(array $overrides = []): User
    {
        return User::create(array_merge([
            'email' => 'latency-' . uniqid() . '@example.com',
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

    private function makeServer(array $overrides = []): Server
    {
        return Server::create(array_merge([
            'type' => 'trojan',
            'name' => 'Fixture Node',
            'rate' => 1,
            'host' => 'fixture-host.example.com',
            'port' => '443',
            'server_port' => 443,
            'group_ids' => [(string) $this->group->id],
            'route_ids' => [],
            'tags' => [],
            'show' => true,
            'enabled' => true,
            'sort' => 10,
            'protocol_settings' => [],
        ], $overrides));
    }

    private function report(User $user, array $results)
    {
        return $this->withToken($this->tokenFor($user))
            ->postJson('/api/v1/user/servers/report-latency', ['results' => $results]);
    }

    private function makeResult(int $serverId, string $status, ?int $delayMs = null): array
    {
        return [
            'server_id' => $serverId,
            'delay_ms' => $delayMs,
            'status' => $status,
            'tested_at' => time(),
        ];
    }

    public function test_report_requires_auth(): void
    {
        $this->postJson('/api/v1/user/servers/report-latency', ['results' => []])
            ->assertForbidden();
    }

    public function test_report_stores_results_and_updates_latest(): void
    {
        $user = $this->makeUser();
        $server = $this->makeServer(['name' => 'HK 01']);

        $this->report($user, [$this->makeResult($server->id, 'ok', 123)])
            ->assertOk()
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('data.accepted', 1)
            ->assertJsonPath('data.skipped', 0)
            ->assertJsonPath('data.auto_removed', []);

        $this->assertSame(1, ServerLatencyReport::count());
        $latest = ServerLatencyLatest::find($server->id);
        $this->assertNotNull($latest);
        $this->assertSame(123, (int) $latest->delay_ms);
        $this->assertSame('ok', $latest->status);
        $this->assertSame(0, (int) $latest->consecutive_failures);
    }

    public function test_report_skips_servers_the_user_cannot_see(): void
    {
        $user = $this->makeUser();
        // v0.2.2 登录即全部节点：其他权限组节点可见，仅 show=false 不可见
        $otherGroup = $this->makeServer(['name' => 'Other Group Node', 'group_ids' => [(string) $this->otherGroup->id]]);
        $invisible = $this->makeServer(['name' => 'Hidden Node', 'show' => false]);
        $ghostId = 999999;

        $this->report($user, [
            $this->makeResult($otherGroup->id, 'ok', 100),
            $this->makeResult($invisible->id, 'ok', 100),
            $this->makeResult($ghostId, 'ok', 100),
        ])
            ->assertOk()
            ->assertJsonPath('data.accepted', 1)
            ->assertJsonPath('data.skipped', 2);

        $this->assertSame(1, ServerLatencyReport::count());
    }

    public function test_three_consecutive_failures_auto_removes_from_groups(): void
    {
        $user = $this->makeUser();
        $dead = $this->makeServer(['name' => 'Dead Node']);
        $alive = $this->makeServer(['name' => 'Alive Node', 'sort' => 11]);

        // Two counted failures: streak 2, still grouped.
        foreach ([1, 2] as $round) {
            $this->report($user, [
                $this->makeResult($dead->id, 'timeout'),
                $this->makeResult($alive->id, 'ok', 50),
            ])->assertOk();
        }
        $this->assertSame([(string) $this->group->id], $dead->refresh()->group_ids);
        $this->assertSame(2, (int) ServerLatencyLatest::find($dead->id)->consecutive_failures);

        // Third counted failure: removed from every group, record kept.
        $response = $this->report($user, [
            $this->makeResult($dead->id, 'failed'),
            $this->makeResult($alive->id, 'ok', 50),
        ])->assertOk();
        $response->assertJsonPath('data.auto_removed', [$dead->id]);

        $dead->refresh();
        $this->assertSame([], $dead->group_ids);
        $latest = ServerLatencyLatest::find($dead->id);
        $this->assertNotNull($latest->auto_removed_at);
        $this->assertSame('连续 3 次延迟测试失败', $latest->auto_removed_reason);
        $this->assertSame([(string) $this->group->id], $latest->removed_group_ids);

        // A later success does not silently re-add the group.
        $this->report($user, [$this->makeResult($dead->id, 'ok', 80)])->assertOk();
        $this->assertSame([], $dead->refresh()->group_ids);
    }

    public function test_all_failed_batch_does_not_move_the_streak(): void
    {
        $user = $this->makeUser();
        $node = $this->makeServer(['name' => 'Flaky Node']);

        // Three all-failed batches: stored, but the streak never moves.
        foreach ([1, 2, 3] as $round) {
            $this->report($user, [$this->makeResult($node->id, 'timeout')])->assertOk();
        }
        $this->assertSame([(string) $this->group->id], $node->refresh()->group_ids);
        $latest = ServerLatencyLatest::find($node->id);
        $this->assertSame(0, (int) $latest->consecutive_failures);
        $this->assertSame('timeout', $latest->status);
        $this->assertSame(3, ServerLatencyReport::where('server_id', $node->id)->count());
    }

    public function test_success_resets_the_streak(): void
    {
        $user = $this->makeUser();
        $node = $this->makeServer(['name' => 'Recovering Node']);
        $alive = $this->makeServer(['name' => 'Alive Node', 'sort' => 11]);

        foreach ([1, 2] as $round) {
            $this->report($user, [
                $this->makeResult($node->id, 'timeout'),
                $this->makeResult($alive->id, 'ok', 50),
            ])->assertOk();
        }
        $this->report($user, [$this->makeResult($node->id, 'ok', 90)])->assertOk();
        $this->assertSame(0, (int) ServerLatencyLatest::find($node->id)->consecutive_failures);
        $this->assertSame([(string) $this->group->id], $node->refresh()->group_ids);
    }

    public function test_admin_list_shows_latency_fields_and_filters(): void
    {
        $user = $this->makeUser();
        $okNode = $this->makeServer(['name' => 'OK Node']);
        $deadNode = $this->makeServer(['name' => 'Dead Node', 'sort' => 11]);
        $neverNode = $this->makeServer(['name' => 'Never Node', 'sort' => 12]);

        $this->report($user, [
            $this->makeResult($okNode->id, 'ok', 120),
            $this->makeResult($deadNode->id, 'timeout'),
        ])->assertOk();

        $controller = app(LatencyController::class);
        $data = $this->data($controller->list(Request::create('/', 'GET')));
        $this->assertCount(3, $data);
        $byName = collect($data)->keyBy('name');
        $this->assertSame(120, $byName['OK Node']['delay_ms']);
        $this->assertSame('ok', $byName['OK Node']['status']);
        $this->assertSame('timeout', $byName['Dead Node']['status']);
        $this->assertSame('never', $byName['Never Node']['status']);
        $this->assertNull($byName['Never Node']['delay_ms']);

        $failed = $this->data($controller->list(Request::create('/', 'GET', ['status' => 'failed'])));
        $this->assertSame([], $failed);
        $timeout = $this->data($controller->list(Request::create('/', 'GET', ['status' => 'timeout'])));
        $this->assertCount(1, $timeout);
        $this->assertSame('Dead Node', $timeout[0]['name']);
    }

    public function test_admin_restore_puts_node_back_and_clears_auto_removal(): void
    {
        $user = $this->makeUser();
        $node = $this->makeServer(['name' => 'Removed Node']);
        $alive = $this->makeServer(['name' => 'Alive Node', 'sort' => 11]);

        foreach ([1, 2, 3] as $round) {
            $this->report($user, [
                $this->makeResult($node->id, 'timeout'),
                $this->makeResult($alive->id, 'ok', 50),
            ])->assertOk();
        }
        $this->assertSame([], $node->refresh()->group_ids);
        $this->assertNotNull(ServerLatencyLatest::find($node->id)->auto_removed_at);

        $controller = app(LatencyController::class);
        $response = $controller->restore(Request::create('/', 'POST', [
            'server_id' => $node->id,
            'group_ids' => [$this->group->id],
        ]));
        $this->assertSame('success', json_decode($response->getContent(), true)['status']);

        $this->assertSame([(string) $this->group->id], $node->refresh()->group_ids);
        $latest = ServerLatencyLatest::find($node->id);
        $this->assertNull($latest->auto_removed_at);
        $this->assertSame(0, (int) $latest->consecutive_failures);
    }

    public function test_save_clears_auto_removal_when_admin_readds_groups(): void
    {
        $user = $this->makeUser();
        $node = $this->makeServer(['name' => 'Removed Node']);
        $alive = $this->makeServer(['name' => 'Alive Node', 'sort' => 11]);

        foreach ([1, 2, 3] as $round) {
            $this->report($user, [
                $this->makeResult($node->id, 'timeout'),
                $this->makeResult($alive->id, 'ok', 50),
            ])->assertOk();
        }
        $this->assertNotNull(ServerLatencyLatest::find($node->id)->auto_removed_at);

        app(ServerLatencyService::class)->clearAutoRemoved($node->id);
        $latest = ServerLatencyLatest::find($node->id);
        $this->assertNull($latest->auto_removed_at);
        $this->assertSame(0, (int) $latest->consecutive_failures);
    }

    private function data($response): array
    {
        return json_decode($response->getContent(), true)['data'] ?? [];
    }
}
