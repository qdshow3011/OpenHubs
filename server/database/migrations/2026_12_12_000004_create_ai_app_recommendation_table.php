<?php

use Database\Seeders\AiAppRecommendationSeeder;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('v2_ai_app_recommendation', function (Blueprint $table) {
            $table->id();
            $table->string('slug', 64)->unique();
            $table->string('name', 64);
            $table->string('company', 64);
            $table->string('tagline', 255)->nullable(); // 一句话用途
            $table->string('icon_url', 512)->nullable();
            // 各平台官方下载地址；该平台无官方应用时留空（如实标注，不给假链接）
            $table->string('ios_url', 512)->nullable();
            $table->string('android_url', 512)->nullable();
            $table->string('windows_url', 512)->nullable();
            $table->string('macos_url', 512)->nullable();
            $table->string('web_url', 512)->nullable();
            $table->string('region_note', 255)->nullable(); // 地区可用性标注
            $table->string('scene_key', 64)->nullable(); // 点应用联动的场景优选 key
            $table->integer('sort')->default(0);
            $table->boolean('enabled')->default(true)->index();
            $table->timestamps();
        });

        // 首批九个随 migration 落库，部署即有清单；seeder 可重复执行补齐/更新。
        // seeders 走 classmap 自动加载，部署若未重跑 composer dump-autoload 类会找不到，
        // 故缺类时直接 require 文件兜底，避免 migration 中途失败。
        if (!class_exists(AiAppRecommendationSeeder::class)) {
            require_once database_path('seeders/AiAppRecommendationSeeder.php');
        }
        (new AiAppRecommendationSeeder())->run();
    }

    public function down(): void
    {
        Schema::dropIfExists('v2_ai_app_recommendation');
    }
};
