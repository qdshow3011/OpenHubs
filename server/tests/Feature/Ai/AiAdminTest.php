<?php

namespace Tests\Feature\Ai;

use App\Http\Controllers\V2\Admin\AiController;
use App\Models\AiModel;
use App\Models\AiUsage;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Tests\TestCase;

class AiAdminTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('app.key', 'base64:' . base64_encode(str_repeat('a', 32)));
        config()->set('ai.openrouter_api_key', 'secret-openrouter-key-value');
    }

    private function controller(): AiController
    {
        return app(AiController::class);
    }

    private function data($response): array
    {
        return json_decode($response->getContent(), true)['data'] ?? [];
    }

    public function test_save_config_persists_non_secret_and_never_leaks_key(): void
    {
        $response = $this->controller()->saveConfig(Request::create('/', 'POST', [
            'openrouter_base_url' => 'https://openrouter.ai/api/v1',
            'cny_per_credit' => 7.80,
            'monthly_cap_cents' => 500000,
            'default_reserve_cents' => 80,
            'default_max_output_tokens' => 4096,
            'base_url' => 'https://www.getopenhubs.com/v1',
            'aliases' => ['besthubs/fast' => 'openai/gpt-6-luna'],
            // 即使传入密钥也必须被忽略，绝不保存/回显
            'openrouter_api_key' => 'attacker-supplied-key',
        ]));
        $data = $this->data($response);
        $this->assertSame(7.80, $data['cny_per_credit']);
        $this->assertSame(500000, $data['monthly_cap_cents']);
        $this->assertTrue($data['openrouter_key_configured']);
        $this->assertArrayNotHasKey('openrouter_api_key', $data);
        $this->assertStringNotContainsString('secret-openrouter-key-value', $response->getContent());
        $this->assertStringNotContainsString('attacker-supplied-key', $response->getContent());
        $this->assertEquals(7.80, (float) \App\Models\Setting::where('name', 'ai_cny_per_credit')->value('value'));
        $this->assertNull(\App\Models\Setting::where('name', 'ai_openrouter_api_key')->value('value'));

        $fetch = $this->data($this->controller()->fetchConfig());
        $this->assertSame(4096, $fetch['default_max_output_tokens']);
        $this->assertSame('openai/gpt-6-luna', $fetch['aliases']['besthubs/fast']);
    }

    public function test_save_config_validates_numeric_ranges(): void
    {
        $this->expectException(ValidationException::class);
        $this->controller()->saveConfig(Request::create('/', 'POST', [
            'cny_per_credit' => 0,
            'monthly_cap_cents' => -1,
        ]));
    }

    public function test_model_toggle_and_grouped_list(): void
    {
        AiModel::create([
            'model_id' => 'openai/gpt-6-luna', 'name' => 'GPT Luna', 'provider' => 'openai',
            'kind' => 'chat', 'enabled' => true,
        ]);
        AiModel::create([
            'model_id' => 'anthropic/claude-sonnet-5.5', 'name' => 'Claude Sonnet', 'provider' => 'anthropic',
            'kind' => 'chat', 'enabled' => true,
        ]);

        $data = $this->data($this->controller()->toggleModel(Request::create('/', 'POST', [
            'model_id' => 'openai/gpt-6-luna', 'enabled' => false,
        ])));
        $this->assertFalse($data['enabled']);
        $this->assertFalse((bool) AiModel::where('model_id', 'openai/gpt-6-luna')->value('enabled'));

        $list = $this->data($this->controller()->models());
        $this->assertArrayHasKey('openai', $list['by_provider']);
        $this->assertArrayHasKey('anthropic', $list['by_provider']);
    }

    public function test_usage_logs_pagination_without_prompt_content(): void
    {
        for ($i = 1; $i <= 25; $i++) {
            AiUsage::create([
                'user_id' => 1, 'model_id' => 'openai/gpt-6-luna', 'endpoint' => 'chat/completions',
                'prompt_tokens' => 10, 'completion_tokens' => 5, 'cost_cents' => $i, 'status' => 'settled',
            ]);
        }
        $page1 = $this->data($this->controller()->usageLogs(Request::create('/', 'GET', ['page' => 1, 'per_page' => 20])));
        $this->assertSame(25, $page1['total']);
        $this->assertCount(20, $page1['data']);
        $this->assertSame(2, $page1['last_page']);
        $this->assertArrayNotHasKey('prompt', $page1['data'][0]);

        $page2 = $this->data($this->controller()->usageLogs(Request::create('/', 'GET', ['page' => 2, 'per_page' => 20])));
        $this->assertCount(5, $page2['data']);
    }
}
