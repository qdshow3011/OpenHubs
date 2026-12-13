<?php

namespace Tests\Feature\Web;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\File;
use Tests\TestCase;

/**
 * 方案四第 17 项 + 2026-12-14 口径：落地页登录后查阅（未登录只见登录
 * 入口，内容经带鉴权的 /user/landing 下发）+ 客户端下载登录后定向。
 * 发行文件在 storage/app/downloads/{version}/，旧公开直链 /downloads/... 失效。
 */
class ClientDownloadTest extends TestCase
{
    use RefreshDatabase;

    private string $fixtureDir;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('app.key', 'base64:' . base64_encode(str_repeat('a', 32)));
        $this->fixtureDir = storage_path('app/downloads/v9.9.9');
        File::ensureDirectoryExists($this->fixtureDir);
        File::put($this->fixtureDir . '/fixture-client.bin', 'fixture-bytes');
    }

    protected function tearDown(): void
    {
        File::deleteDirectory(storage_path('app/downloads/v9.9.9'));
        parent::tearDown();
    }

    private function makeUserToken(): string
    {
        $user = User::create([
            'email' => 'dl-' . uniqid() . '@example.com',
            'password' => 'fixture-password-hash',
            'uuid' => '55555555-5555-4555-8555-' . str_pad((string) random_int(0, 999999999999), 12, '0', STR_PAD_LEFT),
            'token' => str_repeat('t', 32),
            'balance' => 0,
        ]);

        return $user->createToken('fixture')->plainTextToken;
    }

    public function test_landing_shell_shows_login_entry_only_when_logged_out(): void
    {
        // 未登录访问 / 只见登录入口：无介绍内容、无下载、无价格/VPN 字样；
        // 壳页 JS 凭 localStorage 令牌向带鉴权的 /user/landing 加载内容。
        $html = $this->get('/')->assertOk()->getContent();
        $this->assertStringContainsString('/login', $html);
        $this->assertStringContainsString('VUE_NAIVE_ACCESS_TOKEN', $html);
        $this->assertStringContainsString('/user/landing', $html);
        foreach (['AI最佳模型试用', 'AI 应用加速', '对话主流大模型', '下载',
                  'VPN', '0.35', '/downloads', '/user/downloads',
                  '管理后台', 'github.com'] as $hidden) {
            $this->assertStringNotContainsString($hidden, $html, "未登录落地壳仍暴露：{$hidden}");
        }
    }

    public function test_landing_content_requires_login_and_serves_after_login(): void
    {
        // 防直链：未登录请求内容接口 403 且不含内容。
        $denied = $this->get('/user/landing')->assertStatus(403);
        $this->assertStringNotContainsString('AI最佳模型试用', $denied->getContent());
        $this->assertStringNotContainsString('客户端下载', $denied->getContent());

        // 登录后可查阅落地内容并下载：介绍 + 下载入口齐备，
        // 仍不出现价格/VPN/管理后台字样。
        $token = $this->makeUserToken();
        $html = $this->withToken($token)->get('/user/landing')
            ->assertOk()
            ->assertHeader('Cache-Control', 'no-store, private')
            ->getContent();
        $this->assertStringContainsString('AI最佳模型试用', $html);
        $this->assertStringContainsString('客户端下载', $html);
        $this->assertStringContainsString('/user/downloads', $html);
        $this->assertStringContainsString('/dashboard', $html);
        foreach (['VPN', '0.35', 'href="/downloads', '管理后台', 'github.com', '单对话'] as $hidden) {
            $this->assertStringNotContainsString($hidden, $html, "登录后落地内容仍含不应出现的文案：{$hidden}");
        }
    }

    public function test_old_public_download_link_is_gone(): void
    {
        $this->get('/downloads/v9.9.9/fixture-client.bin')->assertNotFound();
    }

    public function test_download_list_and_link_require_login(): void
    {
        $this->getJson('/user/downloads')->assertStatus(403);
        $this->getJson('/user/downloads/v9.9.9/fixture-client.bin/link')->assertStatus(403);
    }

    public function test_unsigned_download_is_forbidden(): void
    {
        $this->get('/download/v9.9.9/fixture-client.bin')->assertForbidden();
    }

    public function test_logged_in_user_gets_signed_link_and_downloads(): void
    {
        $token = $this->makeUserToken();

        $list = $this->withToken($token)->getJson('/user/downloads')->assertOk();
        $this->assertSame('v9.9.9', $list->json('data.version'));
        $this->assertContains('fixture-client.bin', array_column($list->json('data.files'), 'name'));

        $url = $this->withToken($token)
            ->getJson('/user/downloads/v9.9.9/fixture-client.bin/link')
            ->assertOk()
            ->json('data.url');
        $this->assertNotEmpty($url);

        $this->get($url)->assertOk()->assertDownload('fixture-client.bin');
    }

    public function test_link_for_missing_or_traversal_file_is_404(): void
    {
        $token = $this->makeUserToken();
        $this->withToken($token)->getJson('/user/downloads/v9.9.9/nope.bin/link')->assertNotFound();
        $this->withToken($token)->getJson('/user/downloads/v9.9.9/..%2F..%2F.env/link')->assertNotFound();
    }
}
