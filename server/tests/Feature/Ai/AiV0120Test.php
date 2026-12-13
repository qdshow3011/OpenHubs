<?php

namespace Tests\Feature\Ai;

use App\Http\Controllers\V1\User\AiController as UserAiController;
use App\Http\Controllers\V2\Admin\AiController as AdminAiController;
use App\Models\AiAppRecommendation;
use App\Models\AiEntitlement;
use App\Models\AiKey;
use App\Models\AiModel;
use App\Models\AiUsage;
use App\Models\User;
use App\Services\Ai\AiModelSyncService;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Validation\ValidationException;
use Tests\TestCase;

/**
 * v0.1.20 阶段3服务端：七家模型同步与精选分组、应用推荐清单、
 * AI用量聚合、对话开关配置。
 */
class AiV0120Test extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        // RefreshDatabase 的 migrate:fresh 在此环境静默失败，缺表时补跑。
        if (!\Illuminate\Support\Facades\Schema::hasTable('v2_ai_model')) {
            \Illuminate\Support\Facades\Artisan::call('migrate:fresh', ['--force' => true]);
        }
        config()->set('app.key', 'base64:' . base64_encode(str_repeat('a', 32)));
        config()->set('ai.cny_per_credit', 7.60);
        config()->set('ai.openrouter_base_url', 'https://openrouter.example/api/v1');
        config()->set('ai.openrouter_api_key', 'test-key');
    }

    private function makeUser(): User
    {
        return User::create([
            'email' => 'v0120-' . uniqid() . '@example.com',
            'password' => 'fixture-password-hash',
            'uuid' => '44444444-4444-4444-8444-' . str_pad((string) random_int(0, 999999999999), 12, '0', STR_PAD_LEFT),
            'token' => str_repeat('t', 32),
            'balance' => 0,
        ]);
    }

    private function userRequest(User $user, array $params = []): Request
    {
        $request = Request::create('/', 'GET', $params);
        $request->setUserResolver(fn () => $user);
        return $request;
    }

    private function data($response): array
    {
        return json_decode($response->getContent(), true)['data'] ?? [];
    }

    private function upstreamItem(string $id, int $created): array
    {
        return [
            'id' => $id,
            'name' => $id,
            'created' => $created,
            'context_length' => 200000,
            'pricing' => ['prompt' => '0.000002', 'completion' => '0.000008'],
            'architecture' => ['modality' => 'text+image->text', 'input_modalities' => ['text', 'image']],
            'supported_parameters' => ['tools', 'reasoning', 'temperature', 'top_p'],
            'top_provider' => ['max_completion_tokens' => 16384],
            'default_parameters' => ['temperature' => 0.6, 'top_p' => 0.95],
        ];
    }

    public function test_sync_covers_seven_providers_and_defaults_featured_top_two(): void
    {
        // 已有模型的人工精选标记与锁定展示参数，同步不得覆盖
        AiModel::create([
            'model_id' => 'deepseek/deepseek-v3.2', 'name' => '旧名', 'provider' => 'deepseek',
            'kind' => 'chat', 'enabled' => true, 'is_featured' => false, 'featured_sort' => 9,
            'max_output_tokens' => 111, 'tagline' => '人工定位', 'display_params_locked' => true,
        ]);

        $items = [];
        foreach (['openai', 'anthropic', 'google', 'x-ai', 'meta-llama'] as $provider) {
            for ($i = 1; $i <= 5; $i++) {
                $items[] = $this->upstreamItem("$provider/model-$i", 1700000000 + $i);
            }
        }
        foreach (['deepseek/deepseek-v3.2', 'deepseek/deepseek-r1', 'deepseek/deepseek-chat-v3-0324', 'deepseek/deepseek-v3.1-terminus', 'deepseek/deepseek-other'] as $i => $id) {
            $items[] = $this->upstreamItem($id, 1700000100 + $i);
        }
        foreach (['qwen/qwen3-max', 'qwen/qwen3-235b-a22b-2507', 'qwen/qwen3-coder-plus', 'qwen/qwen3-32b', 'qwen/qwen3-other'] as $i => $id) {
            $items[] = $this->upstreamItem($id, 1700000200 + $i);
        }
        Http::fake([
            'openrouter.example/api/v1/models' => Http::response(['data' => $items]),
            'openrouter.example/api/v1/embeddings/models' => Http::response(['data' => []]),
        ]);

        $result = app(AiModelSyncService::class)->sync();
        $this->assertSame(28, $result['chat']); // 七家各 4
        $this->assertSame(
            ['openai', 'anthropic', 'google', 'x-ai', 'meta-llama', 'deepseek', 'qwen'],
            $result['providers']
        );
        foreach (['openai', 'anthropic', 'google', 'x-ai', 'meta-llama', 'deepseek', 'qwen'] as $provider) {
            $this->assertSame(4, AiModel::where('provider', $provider)->where('enabled', true)->count(), $provider);
        }

        // 新模型默认精选每家前 2；通义千问按优先名单顺序（旗舰在前）
        $qwenFeatured = AiModel::where('provider', 'qwen')->where('is_featured', true)
            ->orderBy('featured_sort')->pluck('model_id')->all();
        $this->assertSame(['qwen/qwen3-max', 'qwen/qwen3-235b-a22b-2507'], $qwenFeatured);
        // 展示参数来自上游
        $qwenMax = AiModel::where('model_id', 'qwen/qwen3-max')->firstOrFail();
        $this->assertSame(16384, $qwenMax->max_output_tokens);
        $this->assertEqualsWithDelta(0.6, $qwenMax->default_temperature, 0.001);
        $this->assertEqualsWithDelta(0.95, $qwenMax->default_top_p, 0.001);

        // 人工标记/锁定参数不被同步覆盖（名称等目录字段照常更新）
        $deepseek = AiModel::where('model_id', 'deepseek/deepseek-v3.2')->firstOrFail();
        $this->assertFalse((bool) $deepseek->is_featured);
        $this->assertSame(9, (int) $deepseek->featured_sort);
        $this->assertSame(111, (int) $deepseek->max_output_tokens);
        $this->assertSame('人工定位', $deepseek->tagline);
        // DeepSeek 家新模型仍按名次设精选（r1 名次 1）
        $this->assertTrue((bool) AiModel::where('model_id', 'deepseek/deepseek-r1')->value('is_featured'));
    }

    public function test_overview_featured_groups_and_display_params(): void
    {
        $user = $this->makeUser();
        foreach ([
            ['deepseek/deepseek-v3.2', 'deepseek', 0],
            ['qwen/qwen3-max', 'qwen', 0],
            ['openai/gpt-6.2-sol', 'openai', 0],
        ] as [$id, $provider, $sort]) {
            AiModel::create([
                'model_id' => $id, 'name' => $id, 'provider' => $provider, 'kind' => 'chat',
                'context_length' => 256000, 'max_output_tokens' => 32768,
                'prompt_price' => '0.000002', 'completion_price' => '0.000008',
                'default_temperature' => 0.7, 'default_top_p' => 0.9,
                'capabilities' => ['tools' => true, 'reasoning' => true, 'image' => true, 'streaming' => true],
                'endpoints' => ['chat/completions', 'responses', 'messages'],
                'enabled' => true, 'is_featured' => true, 'featured_sort' => $sort,
            ]);
        }
        config()->set('ai.chat_image_input_enabled', false);
        config()->set('ai.chat_default_model', 'qwen/qwen3-max');

        $data = $this->data(app(UserAiController::class)->overview($this->userRequest($user)));
        $this->assertSame(
            ['openai', 'anthropic', 'google', 'x-ai', 'meta-llama', 'deepseek', 'qwen'],
            array_column($data['featured_models'], 'provider')
        );
        $deepseekGroup = $data['featured_models'][5];
        $this->assertSame('DeepSeek（深度求索）', $deepseekGroup['company']);
        $model = $deepseekGroup['models'][0];
        $this->assertSame(256000, $model['context_length']);
        $this->assertSame(32768, $model['max_output_tokens']);
        $this->assertEqualsWithDelta(15.2, $model['prompt_price_cny_per_1m'], 0.0001); // 0.000002*7.6*1e6
        $this->assertEqualsWithDelta(60.8, $model['completion_price_cny_per_1m'], 0.0001);
        $this->assertSame(['视觉', '工具调用', '推理', '流式'], $model['capability_labels']);
        $this->assertEqualsWithDelta(0.7, $model['default_params']['temperature'], 0.001);
        $this->assertEqualsWithDelta(0.9, $model['default_params']['top_p'], 0.001);
        $this->assertSame(32768, $model['default_params']['max_output_tokens']);
        // 无精选模型的公司给空组，不丢七家结构
        $this->assertSame([], $data['featured_models'][1]['models']);
        // 应用推荐与对话开关随 overview 下发
        $this->assertCount(9, $data['app_recommendations']);
        $this->assertFalse($data['chat_settings']['image_input_enabled']);
        $this->assertSame('qwen/qwen3-max', $data['chat_settings']['default_model']);
    }

    public function test_app_recommendations_seed_and_admin_crud(): void
    {
        // migration 种子九个，字段齐全
        $this->assertSame(9, AiAppRecommendation::count());
        $chatgpt = AiAppRecommendation::where('slug', 'chatgpt')->firstOrFail();
        $this->assertSame('OpenAI', $chatgpt->company);
        $this->assertNotEmpty($chatgpt->ios_url);
        $this->assertNotEmpty($chatgpt->android_url);
        $this->assertNotEmpty($chatgpt->web_url);
        $this->assertStringContainsString('境外 Apple ID', $chatgpt->region_note);
        foreach (['chatgpt', 'claude', 'gemini', 'grok', 'copilot', 'perplexity', 'deepseek', 'doubao', 'kimi'] as $slug) {
            $this->assertTrue(AiAppRecommendation::where('slug', $slug)->exists(), $slug);
        }

        $admin = app(AdminAiController::class);
        $created = $this->data($admin->createAppRecommendation(Request::create('/', 'POST', [
            'slug' => 'test-app', 'name' => 'TestApp', 'company' => 'TestCo',
            'tagline' => '测试用途', 'web_url' => 'https://example.com', 'sort' => 5,
        ])));
        $this->assertSame('test-app', $created['slug']);
        $this->assertSame('https://example.com', $created['downloads']['web']);

        // slug 重复被拒
        $dup = $admin->createAppRecommendation(Request::create('/', 'POST', [
            'slug' => 'test-app', 'name' => 'Dup', 'company' => 'TestCo',
        ]));
        $this->assertSame('fail', json_decode($dup->getContent(), true)['status']);

        // 非法 URL 校验失败
        try {
            $admin->createAppRecommendation(Request::create('/', 'POST', [
                'slug' => 'bad-url', 'name' => 'Bad', 'company' => 'TestCo', 'ios_url' => 'not-a-url',
            ]));
            $this->fail('应抛校验异常');
        } catch (ValidationException) {
            $this->addToAssertionCount(1);
        }

        $updated = $this->data($admin->updateAppRecommendation(Request::create('/', 'POST', [
            'id' => $created['id'], 'tagline' => '改后用途', 'sort' => 1,
        ])));
        $this->assertSame('改后用途', $updated['tagline']);
        $this->assertSame(1, $updated['sort']);

        // 停用后用户端不再下发；管理端仍可见
        $admin->toggleAppRecommendation(Request::create('/', 'POST', ['id' => $created['id'], 'enabled' => false]));
        $userList = $this->data(app(UserAiController::class)->appRecommendations());
        $this->assertCount(9, $userList['apps']);
        $this->assertNotContains('test-app', array_column($userList['apps'], 'slug'));
        $adminList = $this->data($admin->appRecommendations());
        $this->assertCount(10, $adminList['apps']);

        $admin->deleteAppRecommendation(Request::create('/', 'POST', ['id' => $created['id']]));
        $this->assertSame(9, AiAppRecommendation::count());
    }

    public function test_usage_summary_aggregation(): void
    {
        $user = $this->makeUser();
        AiEntitlement::create([
            'user_id' => $user->id, 'quota_cents' => 10000, 'used_cents' => 8500,
            'reserved_cents' => 0, 'addon_cents' => 2000, 'addon_used_cents' => 500,
            'addon_expires_at' => time() + 86400 * 30,
            'period_start' => Carbon::now()->startOfMonth()->timestamp,
            'period_end' => time() + 86400 * 10, 'status' => 'active',
        ]);
        $key = AiKey::create([
            'user_id' => $user->id, 'name' => 'Cursor', 'key_hash' => hash('sha256', 'x'),
            'key_prefix' => 'bh-sk-x', 'enabled' => true,
        ]);
        $usage = function (?int $keyId, string $model, int $cost, Carbon $at) use ($user) {
            $row = AiUsage::create([
                'user_id' => $user->id, 'ai_key_id' => $keyId, 'model_id' => $model,
                'endpoint' => 'chat', 'prompt_tokens' => 100, 'completion_tokens' => 50,
                'cost_cents' => $cost, 'status' => 'settled',
            ]);
            $row->created_at = $at;
            $row->save();
        };
        $usage(null, 'deepseek/deepseek-v3.2', 300, Carbon::now());               // 今天·客户端对话
        $usage($key->id, 'qwen/qwen3-max', 100, Carbon::now());                   // 今天·虚拟密钥
        $usage(null, 'deepseek/deepseek-v3.2', 200, Carbon::now()->subDay());     // 昨天·客户端对话
        $usage(null, 'deepseek/deepseek-v3.2', 999, Carbon::now()->subDays(70));  // 30 天外且不在上月，不计入
        $usage(null, 'deepseek/deepseek-v3.2', 150, Carbon::now()->subMonthNoOverflow()); // 上月同期
        // 未结算不计入
        AiUsage::create([
            'user_id' => $user->id, 'model_id' => 'deepseek/deepseek-v3.2', 'endpoint' => 'chat',
            'cost_cents' => 777, 'status' => 'reserved',
        ]);

        $data = $this->data(app(UserAiController::class)->usageSummary($this->userRequest($user, ['days' => 30])));
        $this->assertSame(30, $data['days']);
        $this->assertCount(30, $data['daily']);
        $today = $data['daily'][29];
        $this->assertSame(Carbon::now()->format('Y-m-d'), $today['date']);
        $this->assertSame(400, $today['cost_cents']);
        $this->assertSame(200, $data['daily'][28]['cost_cents']);
        $this->assertSame(600, $data['totals']['cost_cents']);
        $this->assertSame(3, $data['totals']['requests']);

        $byModel = collect($data['by_model'])->keyBy('model_id');
        $this->assertSame(500, $byModel['deepseek/deepseek-v3.2']['cost_cents']);
        $this->assertEqualsWithDelta(83.3, $byModel['deepseek/deepseek-v3.2']['share_percent'], 0.05);
        $this->assertSame(100, $byModel['qwen/qwen3-max']['cost_cents']);

        $bySource = collect($data['by_source'])->keyBy('source');
        $this->assertSame(500, $bySource['chat']['cost_cents']);
        $this->assertSame('客户端对话', $bySource['chat']['label']);
        $this->assertSame(100, $bySource['api_key']['cost_cents']);
        $this->assertSame('虚拟密钥', $bySource['api_key']['label']);

        // 额度：总 12000、已用 9000（75%）、剩余 1500+1500=3000、超额包剩 1500
        $this->assertSame(12000, $data['quota']['total_cents']);
        $this->assertSame(9000, $data['quota']['total_used_cents']);
        $this->assertEqualsWithDelta(75.0, $data['quota']['used_percent'], 0.05);
        $this->assertSame('normal', $data['quota']['alert_level']);
        $this->assertSame(3000, $data['quota']['remaining_cents']);
        $this->assertSame(1500, $data['quota']['addon']['remaining_cents']);
        $this->assertNotEmpty($data['quota']['addon']['expires_at']);

        // 预测：近7日均耗 600/7≈86 分/日，剩余 3000 分约可用 34 天
        $this->assertSame(600, $data['forecast']['last7_cost_cents']);
        $this->assertSame(86, $data['forecast']['avg_daily_cost_cents']);
        $this->assertSame(34, $data['forecast']['estimated_days']);
        $this->assertNotEmpty($data['forecast']['estimated_exhaust_date']);

        // 本月 vs 上月同期（上月同期那笔 150 分；本月含今天/昨天，跨月首日时昨天属上月，故只断言上月侧与结构）
        $this->assertSame(150, $data['month_compare']['last_month_same_period']['cost_cents']);
        $this->assertArrayHasKey('change_percent', $data['month_compare']);
        $this->assertSame(Carbon::now()->format('Y-m'), $data['month_compare']['this_month']['month']);
    }

    public function test_admin_model_featured_edit_and_chat_switches(): void
    {
        $admin = app(AdminAiController::class);
        AiModel::create([
            'model_id' => 'qwen/qwen3-max', 'name' => 'Qwen3 Max', 'provider' => 'qwen',
            'kind' => 'chat', 'enabled' => true,
        ]);
        $updated = $this->data($admin->updateModel(Request::create('/', 'POST', [
            'model_id' => 'qwen/qwen3-max', 'is_featured' => true, 'featured_sort' => 1,
            'max_output_tokens' => 8192, 'default_temperature' => 0.5, 'tagline' => '旗舰推理',
        ])));
        $this->assertTrue($updated['is_featured']);
        $this->assertSame(1, $updated['featured_sort']);
        $this->assertSame(8192, $updated['max_output_tokens']);
        $this->assertTrue($updated['display_params_locked']); // 校正即锁定

        // 对话开关保存/读取
        $config = $this->data($admin->saveConfig(Request::create('/', 'POST', [
            'chat_image_input_enabled' => false,
            'chat_default_model' => 'qwen/qwen3-max',
        ])));
        $this->assertFalse($config['chat_image_input_enabled']);
        $this->assertSame('qwen/qwen3-max', $config['chat_default_model']);
        $fetch = $this->data($admin->fetchConfig());
        $this->assertFalse($fetch['chat_image_input_enabled']);
        $this->assertSame('qwen/qwen3-max', $fetch['chat_default_model']);
    }

    public function test_chat_rejects_image_when_disabled(): void
    {
        $user = $this->makeUser();
        config()->set('ai.chat_image_input_enabled', false);
        $request = Request::create('/', 'POST', [
            'model' => 'qwen/qwen3-max',
            'messages' => [[
                'role' => 'user',
                'content' => [
                    ['type' => 'text', 'text' => '看图'],
                    ['type' => 'image_url', 'image_url' => ['url' => 'data:image/png;base64,xx']],
                ],
            ]],
        ]);
        $request->setUserResolver(fn () => $user);
        $response = app(UserAiController::class)->chat($request);
        $this->assertSame(403, $response->getStatusCode());
        $this->assertStringContainsString('image_input_disabled', $response->getContent());
    }
}
