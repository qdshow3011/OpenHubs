<?php

namespace Tests\Feature\User;

use App\Models\Plan;
use App\Models\Server;
use App\Models\ServerGroup;
use App\Models\User;
use App\Services\ServerService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/**
 * 权限组多选：group_ids 并集下发、空数组=无节点、null 兜底旧 group_id、
 * 用户自选 API（GET/POST /api/v1/user/client/groups）。
 */
class UserGroupMultiSelectTest extends TestCase
{
    use RefreshDatabase;

    private ServerGroup $kaisheng;
    private ServerGroup $family;
    private Plan $plan;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('app.key', 'base64:' . base64_encode(str_repeat('a', 32)));
        $this->kaisheng = ServerGroup::forceCreate(['name' => 'kaisheng']);
        $this->family = ServerGroup::forceCreate(['name' => 'Family']);
        $this->plan = Plan::create([
            'group_id' => $this->kaisheng->id,
            'transfer_enable' => 100,
            'name' => 'Fixture Plan',
            'show' => true,
        ]);
        $this->makeServer('K Node', [(string) $this->kaisheng->id]);
        $this->makeServer('F Node 1', [(string) $this->family->id]);
        $this->makeServer('F Node 2', [(string) $this->family->id]);
    }

    public function test_single_multi_and_empty_selection_union(): void
    {
        $user = $this->makeUser();
        // null group_ids 兜底旧 group_id（kaisheng）
        $this->assertSame([$this->kaisheng->id], $user->groupIds());
        $this->assertSame(['K Node'], $this->availableNames($user));

        // 单选 Family：只见 Family 节点
        $user->setGroupIds([$this->family->id]);
        $user->save();
        $this->assertSame($this->family->id, $user->fresh()->group_id);
        $this->assertSame(['F Node 1', 'F Node 2'], $this->availableNames($user->fresh()));

        // 多选：并集
        $user->setGroupIds([$this->kaisheng->id, $this->family->id]);
        $user->save();
        $this->assertSame(['K Node', 'F Node 1', 'F Node 2'], $this->availableNames($user->fresh()));

        // 不选任何组：无节点（明确语义，非兜底）
        $user->setGroupIds([]);
        $user->save();
        $this->assertSame([], $user->fresh()->groupIds());
        $this->assertNull($user->fresh()->group_id);
        $this->assertSame([], $this->availableNames($user->fresh()));
    }

    public function test_groups_api_read_save_and_validation(): void
    {
        $user = $this->makeUser();
        $token = $user->createToken('fixture')->plainTextToken;

        $this->getJson('/api/v1/user/client/groups')->assertForbidden();

        $this->withToken($token)->getJson('/api/v1/user/client/groups')
            ->assertOk()
            ->assertJsonPath('data.selected_group_ids', [$this->kaisheng->id])
            ->assertJsonPath('data.groups.0.name', 'kaisheng')
            ->assertJsonPath('data.groups.0.selected', true)
            ->assertJsonPath('data.groups.1.name', 'Family')
            ->assertJsonPath('data.groups.1.selected', false)
            ->assertJsonPath('data.groups.1.server_count', 2);

        $this->withToken($token)->postJson('/api/v1/user/client/groups', [
            'group_ids' => [$this->kaisheng->id, $this->family->id],
        ])->assertOk()
            ->assertJsonPath('data.selected_group_ids', [$this->kaisheng->id, $this->family->id])
            ->assertJsonPath('data.groups.1.selected', true);

        // bootstrap 同步带 groups 且节点为并集
        $this->withToken($token)->getJson('/api/v1/user/client/bootstrap')
            ->assertOk()
            ->assertJsonCount(3, 'data.nodes')
            ->assertJsonPath('data.groups.selected_group_ids', [$this->kaisheng->id, $this->family->id]);

        // 不存在的组 422；空数组合法=无节点
        $this->withToken($token)->postJson('/api/v1/user/client/groups', ['group_ids' => [999999]])
            ->assertStatus(422);
        $this->withToken($token)->postJson('/api/v1/user/client/groups', ['group_ids' => []])
            ->assertOk()->assertJsonPath('data.selected_group_ids', []);
        $this->assertSame([], $this->availableNames($user->fresh()));
    }

    public function test_available_users_for_node_includes_multi_selected(): void
    {
        $user = $this->makeUser();
        $user->setGroupIds([$this->kaisheng->id, $this->family->id]);
        $user->save();
        $familyNode = Server::where('name', 'F Node 1')->first();
        $ids = ServerService::getAvailableUsers($familyNode)->pluck('id')->all();
        $this->assertContains($user->id, $ids);

        $user->setGroupIds([$this->kaisheng->id]);
        $user->save();
        $ids = ServerService::getAvailableUsers($familyNode)->pluck('id')->all();
        $this->assertNotContains($user->id, $ids);
    }

    private function availableNames(User $user): array
    {
        return collect(ServerService::getAvailableServers($user))->pluck('name')->values()->all();
    }

    private function makeUser(): User
    {
        return User::create([
            'email' => 'multi@example.com',
            'password' => 'fixture-password-hash',
            'uuid' => '55555555-5555-5555-8555-555555555555',
            'token' => str_repeat('m', 32),
            'group_id' => $this->kaisheng->id,
            'plan_id' => $this->plan->id,
            'transfer_enable' => 107374182400,
            'balance' => 10000,
            'u' => 0,
            'd' => 0,
            'expired_at' => time() + 86400,
            'device_limit' => 8,
        ]);
    }

    private function makeServer(string $name, array $groupIds): Server
    {
        return Server::create([
            'type' => 'vless',
            'name' => $name,
            'rate' => 1,
            'host' => 'fixture-host.example.com',
            'port' => '443',
            'server_port' => 443,
            'group_ids' => $groupIds,
            'route_ids' => [],
            'tags' => [],
            'show' => true,
            'enabled' => true,
            'maintenance' => false,
            'sort' => 10,
            'protocol_settings' => [],
        ]);
    }
}
