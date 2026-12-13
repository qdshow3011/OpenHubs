<?php

namespace Tests\Feature\User;

use App\Models\Notice;
use App\Models\Plan;
use App\Models\Server;
use App\Models\ServerGroup;
use App\Models\User;
use App\Models\UserDevice;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ClientBootstrapTest extends TestCase
{
    use RefreshDatabase;

    private ServerGroup $group;
    private Plan $plan;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('app.key', 'base64:' . base64_encode(str_repeat('a', 32)));
        $this->group = ServerGroup::forceCreate(['name' => 'fixture-group']);
        $this->plan = Plan::create([
            'group_id' => $this->group->id,
            'transfer_enable' => 100,
            'name' => 'Fixture Plan',
            'show' => true,
        ]);
    }

    public function test_bootstrap_requires_auth(): void
    {
        $this->getJson('/api/v1/user/client/bootstrap')->assertForbidden();
        $this->getJson('/api/v1/user/client/devices')->assertForbidden();
        $this->postJson('/api/v1/user/client/subscription/reset')->assertForbidden();
    }

    public function test_bootstrap_returns_contract_shape_and_filters_nodes_without_leaking_credentials(): void
    {
        $user = $this->makeUser();
        $this->makeServer(['name' => '香港 01', 'tags' => ['streaming'], 'sort' => 2]);
        $this->makeServer([
            'name' => 'Maintenance Node',
            'tags' => ['region:JP'],
            'sort' => 1,
            'maintenance' => true,
        ]);
        // Other permission group and hidden nodes must not appear.
        $otherGroup = ServerGroup::forceCreate(['name' => 'other-group']);
        $this->makeServer(['name' => 'Other Group Node', 'group_ids' => [$otherGroup->id]]);
        $this->makeServer(['name' => 'Hidden Node', 'show' => false]);
        Notice::create([
            'title' => 'Fixture Notice',
            'content' => 'Hello',
            'show' => true,
            'tags' => ['公告'],
        ]);
        Notice::create(['title' => 'Hidden Notice', 'content' => 'No', 'show' => false]);

        $response = $this->withToken($this->tokenFor($user))
            ->getJson('/api/v1/user/client/bootstrap')
            ->assertOk()
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('data.user.email', 'fixture@example.com')
            ->assertJsonPath('data.user.group_name', 'fixture-group')
            ->assertJsonPath('data.user.plan_name', 'fixture-group')
            ->assertJsonPath('data.user.transfer_enable', 107374182400)
            ->assertJsonPath('data.user.device_limit', 2)
            ->assertJsonPath('data.subscription.status', 'active')
            ->assertJsonPath('data.subscription.traffic_exhausted', false)
            ->assertJsonCount(2, 'data.nodes')
            ->assertJsonPath('data.nodes.0.name', 'Maintenance Node')
            ->assertJsonPath('data.nodes.0.region', 'JP')
            ->assertJsonPath('data.nodes.0.maintenance', true)
            ->assertJsonPath('data.nodes.1.region', 'HK')
            ->assertJsonPath('data.nodes.1.maintenance', false)
            ->assertJsonCount(1, 'data.announcements')
            ->assertJsonPath('data.announcements.0.title', 'Fixture Notice')
            ->assertJsonPath('data.service.maintenance', false)
            ->assertJsonPath('data.service.email_configured', false)
            ->assertJsonPath('data.service.payment_configured', false);

        $this->assertIsInt($response->json('data.service.server_time'));
        $this->assertNotEmpty($response->json('data.service.messages'));
        foreach (['id', 'name', 'type', 'rate', 'tags', 'online', 'maintenance', 'sort', 'region'] as $key) {
            $this->assertArrayHasKey($key, $response->json('data.nodes.0'));
        }
        // Display metadata only: no host/port/protocol/upstream/subscription secrets.
        $body = $response->getContent();
        foreach ([
            'fixture-host.example.com',
            'fixture-protocol-password',
            'fixture-upstream-credential',
            'upstream_credential',
            'protocol_settings',
            $user->token,
            $user->uuid,
            'subscribe_url',
            'Other Group Node',
            'Hidden Node',
            'Hidden Notice',
        ] as $secret) {
            $this->assertStringNotContainsString($secret, $body);
        }
    }

    public function test_bootstrap_reports_expired_and_traffic_exhausted(): void
    {
        $expired = $this->makeUser([
            'email' => 'expired@example.com',
            'expired_at' => time() - 3600,
        ]);
        $this->withToken($this->tokenFor($expired))
            ->getJson('/api/v1/user/client/bootstrap')
            ->assertOk()
            ->assertJsonPath('data.subscription.status', 'expired')
            ->assertJsonPath('data.subscription.traffic_exhausted', false);

        $exhausted = $this->makeUser([
            'email' => 'exhausted@example.com',
            'transfer_enable' => 1000,
            'u' => 600,
            'd' => 400,
        ]);
        $this->withToken($this->tokenFor($exhausted))
            ->getJson('/api/v1/user/client/bootstrap')
            ->assertOk()
            ->assertJsonPath('data.subscription.status', 'traffic_exhausted')
            ->assertJsonPath('data.subscription.traffic_exhausted', true);

        $noPlan = $this->makeUser([
            'email' => 'noplan@example.com',
            'plan_id' => null,
            'group_id' => null,
            'transfer_enable' => 0,
            'expired_at' => null,
        ]);
        $this->withToken($this->tokenFor($noPlan))
            ->getJson('/api/v1/user/client/bootstrap')
            ->assertOk()
            ->assertJsonPath('data.subscription.status', 'no_plan')
            ->assertJsonPath('data.user.plan_name', null)
            ->assertJsonCount(0, 'data.nodes');
    }

    public function test_device_register_list_limit_and_kick_revokes_bound_session(): void
    {
        $user = $this->makeUser(); // device_limit = 2
        $mainToken = $this->tokenFor($user);
        $secondToken = $this->tokenFor($user);

        $this->withToken($secondToken)
            ->postJson('/api/v1/user/client/devices/register', [
                'device_id' => 'device-b',
                'name' => 'Phone',
                'platform' => 'ios',
                'app_version' => '1.0.0',
            ])
            ->assertOk()
            ->assertJsonPath('data.device_id', 'device-b')
            ->assertJsonPath('data.is_current', true);

        // Re-registering the same device updates it instead of duplicating.
        $this->withToken($secondToken)
            ->postJson('/api/v1/user/client/devices/register', [
                'device_id' => 'device-b',
                'name' => 'Phone Renamed',
                'platform' => 'ios',
            ])
            ->assertOk()
            ->assertJsonPath('data.name', 'Phone Renamed');
        $this->assertSame(1, UserDevice::where('user_id', $user->id)->count());

        $this->withToken($mainToken)
            ->postJson('/api/v1/user/client/devices/register', [
                'device_id' => 'device-a',
                'platform' => 'android',
            ])
            ->assertOk();

        // device_limit reached for a third distinct device.
        $this->withToken($mainToken)
            ->postJson('/api/v1/user/client/devices/register', [
                'device_id' => 'device-c',
                'platform' => 'windows',
            ])
            ->assertStatus(400);

        $this->withToken($mainToken)
            ->getJson('/api/v1/user/client/devices')
            ->assertOk()
            ->assertJsonPath('data.count', 2)
            ->assertJsonPath('data.device_limit', 2);

        // Validation errors keep the framework 422 shape used by other FormRequests.
        $this->withToken($mainToken)
            ->postJson('/api/v1/user/client/devices/register', ['device_id' => 'bad id!'])
            ->assertStatus(422);

        // Kick device-b from the main session: its bound token stops working.
        $this->withToken($mainToken)
            ->postJson('/api/v1/user/client/devices/remove', ['device_id' => 'device-b'])
            ->assertOk()
            ->assertJsonPath('data.removed', true)
            ->assertJsonPath('data.session_revoked', true);
        $this->withToken($secondToken)
            ->getJson('/api/v1/user/client/bootstrap')
            ->assertForbidden();

        // Removing again (or another user's device) is a plain 404.
        $this->withToken($mainToken)
            ->postJson('/api/v1/user/client/devices/remove', ['device_id' => 'device-b'])
            ->assertStatus(404);
    }

    public function test_subscription_reset_rotates_token_and_uuid(): void
    {
        $user = $this->makeUser();
        $oldToken = $user->token;
        $oldUuid = $user->uuid;

        $response = $this->withToken($this->tokenFor($user))
            ->postJson('/api/v1/user/client/subscription/reset')
            ->assertOk()
            ->assertJsonPath('status', 'success');
        $this->assertNotEmpty($response->json('data.subscribe_url'));

        $user->refresh();
        $this->assertNotSame($oldToken, $user->token);
        $this->assertNotSame($oldUuid, $user->uuid);
        $this->assertStringContainsString($user->token, $response->json('data.subscribe_url'));
    }

    private function tokenFor(User $user): string
    {
        return $user->createToken('fixture')->plainTextToken;
    }

    private function makeUser(array $overrides = []): User
    {
        return User::create(array_merge([
            'email' => 'fixture@example.com',
            'password' => 'fixture-password-hash',
            'uuid' => '44444444-4444-4444-8444-444444444444',
            'token' => str_repeat('t', 32),
            'group_id' => $this->group->id,
            'plan_id' => $this->plan->id,
            'transfer_enable' => 107374182400,
            'u' => 100,
            'd' => 200,
            'expired_at' => time() + 86400,
            'device_limit' => 2,
        ], $overrides));
    }

    private function makeServer(array $overrides = []): Server
    {
        return Server::create(array_merge([
            'type' => 'vless',
            'name' => 'Fixture Node',
            'rate' => 1,
            'host' => 'fixture-host.example.com',
            'port' => '443',
            'server_port' => 443,
            'group_ids' => [$this->group->id],
            'route_ids' => [],
            'tags' => [],
            'show' => true,
            'enabled' => true,
            'maintenance' => false,
            'sort' => 10,
            'protocol_settings' => ['password' => 'fixture-protocol-password'],
            'upstream_credential' => 'fixture-upstream-credential',
        ], $overrides));
    }
}
