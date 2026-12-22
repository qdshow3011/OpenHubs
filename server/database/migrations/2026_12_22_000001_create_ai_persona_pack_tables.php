<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * AI应用商店第一批：角色形象包。
 * - v2_ai_persona_pack：形象包目录（价格/语气/助手名/上下架/排序，后台可配）。
 * - v2_ai_user_persona：用户已拥有形象包（user_id+pack_key 唯一，active 唯一启用）。
 * - 种子出厂包：默认包免费 + 专业顾问/亲切伙伴 990 分 + 简洁极客 1990 分（幂等）。
 * 8 个 A 类应用不走迁移播种，由 AiInternalApp::seedDefaults() 幂等建行。
 */
return new class extends Migration
{
    public function up(): void
    {
        if (!Schema::hasTable('v2_ai_persona_pack')) {
            Schema::create('v2_ai_persona_pack', function (Blueprint $table) {
                $table->id();
                $table->string('key', 32)->unique();
                $table->string('name', 64);
                $table->string('description', 255)->nullable();
                $table->string('icon', 64)->nullable();
                $table->integer('price_cents')->default(0);
                $table->text('tone_prompt')->nullable();
                $table->string('assistant_name', 64)->nullable();
                $table->integer('sort')->default(0);
                $table->boolean('enabled')->default(true);
                $table->timestamps();
            });
        }
        if (!Schema::hasTable('v2_ai_user_persona')) {
            Schema::create('v2_ai_user_persona', function (Blueprint $table) {
                $table->id();
                $table->unsignedBigInteger('user_id')->index();
                $table->string('pack_key', 32);
                $table->boolean('active')->default(false);
                $table->timestamps();
                $table->unique(['user_id', 'pack_key']);
            });
        }
        $now = date('Y-m-d H:i:s');
        foreach (\App\Models\AiPersonaPack::DEFINITIONS as $key => $def) {
            if (!DB::table('v2_ai_persona_pack')->where('key', $key)->exists()) {
                DB::table('v2_ai_persona_pack')->insert($def + [
                    'key' => $key,
                    'enabled' => true,
                    'created_at' => $now,
                    'updated_at' => $now,
                ]);
            }
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('v2_ai_user_persona');
        Schema::dropIfExists('v2_ai_persona_pack');
    }
};
