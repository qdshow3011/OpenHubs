<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // v0.1.20 模型配置页：精选标记/精选排序由管理后台维护、overview 下发分组；
        // 参数展示值（最大输出/默认温度/top_p/定位）以目录同步为准，
        // 管理员校正后 display_params_locked=1，同步不再覆盖这四项。
        Schema::table('v2_ai_model', function (Blueprint $table) {
            $table->boolean('is_featured')->default(false)->index();
            $table->integer('featured_sort')->default(0);
            $table->unsignedInteger('max_output_tokens')->nullable();
            $table->decimal('default_temperature', 4, 2)->nullable();
            $table->decimal('default_top_p', 4, 2)->nullable();
            $table->string('tagline', 128)->nullable();
            $table->boolean('display_params_locked')->default(false);
        });

        // 存量目录回填精选：每家启用的对话模型按现有 sort 取前 2 个（旗舰+均衡），
        // 之后由管理后台调整；同步只给新入目录模型设默认精选，不覆盖人工标记。
        $providers = DB::table('v2_ai_model')
            ->where('kind', 'chat')->where('enabled', true)
            ->distinct()->pluck('provider');
        foreach ($providers as $provider) {
            $ids = DB::table('v2_ai_model')
                ->where('kind', 'chat')->where('enabled', true)->where('provider', $provider)
                ->orderBy('sort')->orderBy('model_id')->limit(2)->pluck('id');
            foreach ($ids as $rank => $id) {
                DB::table('v2_ai_model')->where('id', $id)
                    ->update(['is_featured' => true, 'featured_sort' => $rank]);
            }
        }
    }

    public function down(): void
    {
        Schema::table('v2_ai_model', function (Blueprint $table) {
            $table->dropColumn([
                'is_featured', 'featured_sort', 'max_output_tokens',
                'default_temperature', 'default_top_p', 'tagline',
                'display_params_locked',
            ]);
        });
    }
};
