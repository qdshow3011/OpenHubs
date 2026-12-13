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

    public function test_landing_copy_uses_new_wording_only(): void
    {
        $html = $this->get('/')->assertOk()->getContent();
        $this->assertStringContainsString('AI最佳模型试用', $html);
        $this->assertStringContainsString('全新界面一键优选', $html);
        foreach (['AI单对话', 'AI 单对话', 'AI应用：单对话', '单对话', '四标签新界面', '四海通'] as $old) {
            $this->assertStringNotContainsString($old, $html, "落地页仍含旧文案：{$old}");
        }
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
