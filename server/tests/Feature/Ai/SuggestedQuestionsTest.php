<?php

namespace Tests\Feature\Ai;

use App\Models\User;
use App\Services\Ai\SuggestedQuestionsService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/**
 * 方案五第14项：GET /api/v1/user/ai/suggested-questions
 * 约 4 条轮换、后台池覆盖内置池、未登录拒绝。
 */
class SuggestedQuestionsTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('app.key', 'base64:' . base64_encode(str_repeat('a', 32)));
        config()->set('ai.suggested_questions', null);
    }

    private function makeUser(): User
    {
        return User::create([
            'email' => 'sq-' . uniqid() . '@example.com',
            'password' => 'fixture-password-hash',
            'uuid' => '44444444-4444-4444-8444-' . str_pad((string) random_int(0, 999999999999), 12, '0', STR_PAD_LEFT),
            'token' => str_repeat('t', 32),
            'balance' => 0,
        ]);
    }

    public function test_builtin_pool_returns_four_rotating_questions(): void
    {
        $user = $this->makeUser();
        $token = $user->createToken('fixture')->plainTextToken;

        $first = $this->withToken($token)
            ->getJson('/api/v1/user/ai/suggested-questions?seed=1')
            ->assertOk()
            ->json('data');
        $this->assertSame('builtin', $first['source']);
        $this->assertCount(4, $first['questions']);
        foreach ($first['questions'] as $question) {
            $this->assertNotSame('', $question['text']);
            $this->assertArrayHasKey('category', $question);
            $this->assertStringNotContainsString('{date}', $question['text']);
        }
        $this->assertNotEmpty($first['generated_at']);

        // 同 seed 同批次；换 seed 轮换到不同组合（不重复同一批）
        $again = $this->withToken($token)
            ->getJson('/api/v1/user/ai/suggested-questions?seed=1')
            ->assertOk()->json('data');
        $this->assertSame($first['questions'], $again['questions']);

        $batches = [];
        for ($seed = 1; $seed <= 6; $seed++) {
            $data = $this->withToken($token)
                ->getJson('/api/v1/user/ai/suggested-questions?seed=' . $seed)
                ->assertOk()->json('data');
            $batches[] = implode('|', array_column($data['questions'], 'text'));
        }
        $this->assertGreaterThan(1, count(array_unique($batches)));
    }

    public function test_admin_pool_overrides_builtin_and_count_is_clamped(): void
    {
        config()->set('ai.suggested_questions', [
            '后台问题一',
            ['text' => '后台问题二', 'category' => '时事'],
            ['text' => '后台问题三', 'category' => '生活'],
        ]);
        $service = app(SuggestedQuestionsService::class);
        $picked = $service->pick(seed: 7, count: 99);
        $this->assertSame('admin', $picked['source']);
        $this->assertCount(3, $picked['questions']);
        $texts = array_column($picked['questions'], 'text');
        sort($texts);
        $this->assertSame(['后台问题一', '后台问题三', '后台问题二'], $texts);
    }

    public function test_unauthenticated_is_rejected(): void
    {
        // user 中间件未登录统一 403，同其他 user 接口
        $this->getJson('/api/v1/user/ai/suggested-questions')
            ->assertStatus(403);
    }
}
