<?php

namespace Tests\Feature\Web;

use App\Models\Knowledge;
use Database\Seeders\KnowledgeManualsSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/**
 * 下一版个人中心（AI 对话为核心）+ 落地页文案 + 三本手册种子。
 * 方案第 10/11/13/14 节。
 */
class PersonalCenterNextWebTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('app.key', 'base64:' . base64_encode(str_repeat('a', 32)));
    }

    public function test_dashboard_serves_ai_core_personal_center(): void
    {
        foreach (['/dashboard', '/center', '/login', '/register', '/ai', '/recharge', '/knowledge', '/invite', '/node'] as $path) {
            $this->get($path)
                ->assertOk()
                ->assertSee('personal-center.js', false)
                ->assertSee('AI最佳模型试用', false);
        }
    }

    public function test_legacy_dashboard_still_serves_spa_shell(): void
    {
        $this->get('/dashboard-legacy')
            ->assertOk()
            ->assertSee('umi.js', false)
            ->assertSee('BH_BASE', false);
    }

    public function test_landing_shell_shows_login_entry_only_when_logged_out(): void
    {
        // 2026-12-14 口径：落地页登录后才能查阅。根路径只下发登录入口壳，
        // 不展示介绍内容/下载/价格/VPN 字样；壳页 JS 检测到 localStorage
        // 登录令牌后才向带鉴权的 /user/landing 加载内容。
        $html = $this->get('/')->assertOk()->getContent();
        $this->assertStringContainsString('/login', $html);
        $this->assertStringContainsString('登录', $html);
        $this->assertStringContainsString('VUE_NAIVE_ACCESS_TOKEN', $html);
        $this->assertStringContainsString('/user/landing', $html);
        foreach (['AI最佳模型试用', 'AI 应用加速', 'AI应用加速', '对话主流大模型',
                  'AI单对话', 'AI 单对话', '单对话', '四标签新界面', '四海通',
                  '下载', 'VPN', '0.35', '/downloads', '/user/downloads',
                  '管理后台', '/register'] as $hidden) {
            $this->assertStringNotContainsString($hidden, $html, "未登录落地壳仍暴露：{$hidden}");
        }
    }

    public function test_landing_content_requires_login(): void
    {
        // 防直链：未登录直接请求内容接口一律 403，且响应不含落地内容。
        $response = $this->get('/user/landing')->assertStatus(403);
        $this->assertStringNotContainsString('AI最佳模型试用', $response->getContent());
        $this->assertStringNotContainsString('客户端下载', $response->getContent());
    }

    public function test_manuals_seeder_writes_three_manuals_idempotently(): void
    {
        $seeder = new KnowledgeManualsSeeder();
        $seeder->run();
        $seeder->run();

        foreach (['客户端使用手册', '个人中心使用手册', '管理后台使用手册'] as $title) {
            $rows = Knowledge::where('language', 'zh-CN')
                ->where('category', '使用文档')
                ->where('title', $title)
                ->get();
            $this->assertCount(1, $rows, "手册应幂等写入一份：{$title}");
            $body = (string) $rows->first()->body;
            $this->assertStringContainsString('BestHubs', $body);
            $this->assertStringNotContainsString('四海通', $body);
            $this->assertStringNotContainsString('单对话', $body);
        }
    }

    public function test_manual_markdown_converter_escapes_html(): void
    {
        $html = KnowledgeManualsSeeder::markdownToHtml("# 标题\n\n<script>alert(1)</script> **粗体**\n\n- 一项");
        $this->assertStringNotContainsString('<script>', $html);
        $this->assertStringContainsString('<strong>粗体</strong>', $html);
        $this->assertStringContainsString('<li>一项</li>', $html);
    }
}
