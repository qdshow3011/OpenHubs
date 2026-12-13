<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * v0.2.0 阶段2 AI应用重构：应用助手（自建）、跨会话记忆、对话设置。
 * 预设助手不落库（AiAssistant::presets() 下发），只存用户自建助手。
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('v2_ai_assistant', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('user_id')->index();
            $table->string('name', 64);
            $table->string('description', 255)->nullable();
            $table->text('system_prompt');
            $table->string('model_id', 128)->nullable(); // 默认模型，空=自动配置
            $table->double('temperature')->nullable();
            $table->double('top_p')->nullable();
            $table->integer('max_tokens')->nullable();
            $table->integer('sort')->default(0);
            $table->timestamps();
        });

        Schema::create('v2_ai_memory', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('user_id')->index();
            $table->text('content');
            $table->string('source', 32)->default('manual'); // manual=用户手动添加
            $table->timestamps();
        });

        Schema::create('v2_ai_chat_setting', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('user_id')->unique();
            $table->boolean('memory_enabled')->default(true);
            $table->text('custom_instruction')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('v2_ai_chat_setting');
        Schema::dropIfExists('v2_ai_memory');
        Schema::dropIfExists('v2_ai_assistant');
    }
};
