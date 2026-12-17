<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * OpenHubs方案2第6项 应用仓库化：
 * v2_ai_internal_app 升级为应用注册表——新增 program_type（builtin/chat）
 * 与 program（程序定义 JSON）。现有七应用（+退役 search）登记为 builtin，
 * 程序定义 {entry:key} 指向客户端内置页；后台手工添加的应用为 chat，
 * program.system_prompt 驱动通用对话运行。幂等，可重跑。
 */
return new class extends Migration
{
    public function up(): void
    {
        if (!Schema::hasTable('v2_ai_internal_app')) {
            return;
        }
        Schema::table('v2_ai_internal_app', function (Blueprint $table) {
            if (!Schema::hasColumn('v2_ai_internal_app', 'program_type')) {
                $table->string('program_type', 32)->default('builtin');
            }
            if (!Schema::hasColumn('v2_ai_internal_app', 'program')) {
                $table->json('program')->nullable();
            }
        });
        $builtin = ['image', 'search', 'translate', 'learn', 'ppt', 'data', 'skydive', 'words'];
        foreach (DB::table('v2_ai_internal_app')->get() as $row) {
            $isBuiltin = in_array($row->key, $builtin, true);
            $update = [];
            if (empty($row->program_type)) {
                $update['program_type'] = $isBuiltin ? 'builtin' : 'chat';
            }
            if (empty($row->program)) {
                $update['program'] = json_encode(
                    $isBuiltin ? ['entry' => $row->key] : ['system_prompt' => '', 'welcome' => ''],
                    JSON_UNESCAPED_UNICODE
                );
            }
            if ($update !== []) {
                DB::table('v2_ai_internal_app')->where('id', $row->id)->update($update);
            }
        }
    }

    public function down(): void
    {
        if (!Schema::hasTable('v2_ai_internal_app')) {
            return;
        }
        Schema::table('v2_ai_internal_app', function (Blueprint $table) {
            if (Schema::hasColumn('v2_ai_internal_app', 'program')) {
                $table->dropColumn('program');
            }
            if (Schema::hasColumn('v2_ai_internal_app', 'program_type')) {
                $table->dropColumn('program_type');
            }
        });
    }
};
