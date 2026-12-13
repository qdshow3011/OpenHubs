<?php

namespace Tests\Feature\Ai;

use App\Http\Controllers\V1\User\AiController as UserAiController;
use App\Models\AiAssistant;
use App\Models\AiEntitlement;
use App\Models\AiMemory;
use App\Models\AiModel;
use App\Models\AiUsage;
use App\Models\User;
use App\Services\Ai\AiGatewayService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request as HttpRequest;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

/**
 * v0.2.0 阶段2服务端：应用助手/记忆 CRUD 与注入、联网搜索插件计费、
 * 图片生成网关结算。均走同一 AI 额度账本。
 */
class AiV020Stage2Test extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        if (!\Illuminate\Support\Facades\Schema::hasTable('v2_ai_model')) {
            \Illuminate\Support\Facades\Artisan::call('migrate:fresh', ['--force' => true]);
        }
        config()->set('app.key', 'base64:' . base64_encode(str_repeat('a', 32)));
        config()->set('ai.cny_per_credit', 7.60);
        config()->set('ai.openrouter_base_url', 'https://openrouter.example/api/v1');
        config()->set('ai.openrouter_api_key', 'test-key');
        config()->set('ai.web_search_price_cents', 16);
        config()->set('ai.image_price_cents', 35);
        config()->set('ai.image_reserve_cents', 80);
        AiModel::create([
            'model_id' => 'openai/gpt-4o-mini', 'name' => 'GPT', 'provider' => 'openai',
            'kind' => 'chat', 'context_length' => 128000,
            'prompt_price' => '0.00000015', 'completion_price' => '0.0000006',
            'capabilities' => ['tools' => true], 'enabled' => true,
        ]);
    }

    private function makeUser(): User
    {
        $user = User::create([
            'email' => 'v020-' . uniqid() . '@example.com',
            'password' => 'fixture-password-hash',
            'uuid' => '44444444-4444-4444-8444-' . str_pad((string) random_int(0, 999999999999), 12, '0', STR_PAD_LEFT),
            'token' => str_repeat('t', 32),
            'balance' => 0,
        ]);
        AiEntitlement::create([
            'user_id' => $user->id, 'quota_cents' => 10000, 'used_cents' => 0,
            'reserved_cents' => 0, 'period_start' => time() - 86400,
            'period_end' => time() + 86400 * 20, 'status' => 'active',
        ]);
        return $user;
    }

    private function userRequest(User $user, array $params = [], string $method = 'POST'): Request
    {
        $request = Request::create('/', $method, $params);
        $request->setUserResolver(fn () => $user);
        return $request;
    }

    private function data($response): array
    {
        return json_decode($response->getContent(), true)['data'] ?? [];
    }

    public function test_assistant_and_memory_crud_and_overview(): void
    {
        $user = $this->makeUser();
        $controller = app(UserAiController::class);

        $created = $this->data($controller->createAssistant($this->userRequest($user, [
            'name' => '我的助手', 'system_prompt' => '只说要点', 'temperature' => 0.3,
        ])));
        $this->assertStringStartsWith('user:', $created['id']);
        $this->assertFalse($created['is_preset']);

        $list = $this->data($controller->assistants($this->userRequest($user, [], 'GET')));
        // 6 预设 + 1 自建
        $this->assertCount(7, $list['assistants']);
        $this->assertSame('preset:general', $list['assistants'][0]['id']);

        $memory = $this->data($controller->createMemory($this->userRequest($user, ['content' => '用户住在青岛'])));
        $this->assertSame('用户住在青岛', $memory['content']);

        $overview = $this->data($controller->overview($this->userRequest($user, [], 'GET')));
        $this->assertCount(7, $overview['assistants']);
        $this->assertCount(1, $overview['memories']);
        $this->assertTrue($overview['chat_setting']['memory_enabled']);
        $this->assertTrue($overview['tools']['web_search_enabled']);
        $this->assertSame(35, $overview['tools']['image_price_cents']);

        // 他人助手/记忆不可见不可删
        $other = $this->makeUser();
        $ownId = (int) substr($created['id'], 5);
        $this->assertSame(404, $controller->deleteAssistant($this->userRequest($other), $ownId)->getStatusCode());
        $this->assertSame(404, $controller->deleteMemory($this->userRequest($other), $memory['id'])->getStatusCode());

        $controller->deleteAssistant($this->userRequest($user), $ownId);
        $controller->clearMemories($this->userRequest($user));
        $this->assertSame(0, AiAssistant::where('user_id', $user->id)->count());
        $this->assertSame(0, AiMemory::where('user_id', $user->id)->count());
    }

    public function test_chat_injects_assistant_memory_and_web_search_billing(): void
    {
        $user = $this->makeUser();
        $controller = app(UserAiController::class);
        $controller->createMemory($this->userRequest($user, ['content' => '用户偏好简洁回答']));
        $controller->updateChatSettings($this->userRequest($user, ['custom_instruction' => '称呼用户为老板']));

        $sent = null;
        Http::fake(function (HttpRequest $request) use (&$sent) {
            $sent = $request->data();
            return Http::response([
                'id' => 'gen-1',
                'choices' => [['message' => ['role' => 'assistant', 'content' => 'ok']]],
                // 无 usage.cost：token 自算 + 联网搜索固定费 16 分
                'usage' => ['prompt_tokens' => 100, 'completion_tokens' => 50],
            ], 200);
        });

        $response = $controller->chat($this->userRequest($user, [
            'model' => 'openai/gpt-4o-mini',
            'assistant_id' => 'preset:coding',
            'web_search' => true,
            'messages' => [['role' => 'user', 'content' => '查一下今天新闻']],
        ]));
        $this->assertSame(200, $response->getStatusCode());
        $this->assertSame([['id' => 'web', 'max_results' => 5]], $sent['plugins']);
        $system = $sent['messages'][0]['content'];
        $this->assertStringContainsString('资深软件工程师', $system);
        $this->assertStringContainsString('称呼用户为老板', $system);
        $this->assertStringContainsString('用户偏好简洁回答', $system);

        $usage = AiUsage::where('user_id', $user->id)->firstOrFail();
        $this->assertSame('chat+web_search', $usage->endpoint);
        $this->assertSame('settled', $usage->status);
        // token 成本约 0 分（向上取整 1 分）+ 搜索固定费 16 分
        $this->assertGreaterThanOrEqual(16, (int) $usage->cost_cents);
        $this->assertLessThanOrEqual(17, (int) $usage->cost_cents);
    }

    public function test_temporary_chat_skips_memory(): void
    {
        $user = $this->makeUser();
        $controller = app(UserAiController::class);
        $controller->createMemory($this->userRequest($user, ['content' => '秘密记忆']));
        $sent = null;
        Http::fake(function (HttpRequest $request) use (&$sent) {
            $sent = $request->data();
            return Http::response([
                'choices' => [['message' => ['role' => 'assistant', 'content' => 'ok']]],
                'usage' => ['prompt_tokens' => 10, 'completion_tokens' => 5, 'cost' => 0.001],
            ], 200);
        });
        $controller->chat($this->userRequest($user, [
            'model' => 'openai/gpt-4o-mini',
            'temporary' => true,
            'messages' => [['role' => 'user', 'content' => 'hi']],
        ]));
        $this->assertStringNotContainsString('秘密记忆', json_encode($sent['messages'], JSON_UNESCAPED_UNICODE));
    }

    public function test_image_generation_settles_flat_price_without_upstream_cost(): void
    {
        $user = $this->makeUser();
        $sent = null;
        Http::fake(function (HttpRequest $request) use (&$sent) {
            $sent = $request->data();
            return Http::response([
                'id' => 'gen-img',
                'choices' => [['message' => [
                    'role' => 'assistant', 'content' => '画好了',
                    'images' => [['image_url' => ['url' => 'data:image/png;base64,AAAA']]],
                ]]],
                'usage' => ['prompt_tokens' => 20, 'completion_tokens' => 100],
            ], 200);
        });
        $data = $this->data(app(UserAiController::class)->generateImage(
            $this->userRequest($user, ['prompt' => '一只猫'])
        ));
        $this->assertSame(['image', 'text'], $sent['modalities']);
        $this->assertSame(['data:image/png;base64,AAAA'], $data['images']);
        $this->assertSame(35, $data['cost_cents']);
        $usage = AiUsage::where('user_id', $user->id)->firstOrFail();
        $this->assertSame('image_generation', $usage->endpoint);
        $this->assertSame(35, (int) $usage->cost_cents);
        $ent = AiEntitlement::where('user_id', $user->id)->firstOrFail();
        $this->assertSame(35, (int) $ent->used_cents);
        $this->assertSame(0, (int) $ent->reserved_cents);
    }

    public function test_extract_images_shapes(): void
    {
        $this->assertSame([], AiGatewayService::extractImages([]));
        $this->assertSame(
            ['data:image/png;base64,X'],
            AiGatewayService::extractImages(['choices' => [['message' => ['content' => [
                ['type' => 'image_url', 'image_url' => ['url' => 'data:image/png;base64,X']],
            ]]]]])
        );
    }
}
