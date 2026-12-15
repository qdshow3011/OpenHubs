<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * 用户权限组多选：v2_user 新增 group_ids JSON 数组列。
 * 旧单选 group_id 保留为“首选组/兼容字段”（= group_ids[0]，无选择时为 null）。
 * 存量回填：group_id 非空者 group_ids=[group_id]；group_id 为空者保持 NULL
 * （NULL=未做过选择、按旧 group_id 兜底；显式空数组 []=已选择“不选任何组”、
 * 下发无节点——两者语义不同，见 User::groupIds()）。
 */
return new class extends Migration
{
    public function up(): void
    {
        if (!Schema::hasColumn('v2_user', 'group_ids')) {
            Schema::table('v2_user', function (Blueprint $table) {
                $table->json('group_ids')->nullable()->after('group_id');
            });
        }
        DB::table('v2_user')
            ->whereNotNull('group_id')
            ->whereNull('group_ids')
            ->orderBy('id')
            ->chunkById(500, function ($users) {
                foreach ($users as $user) {
                    DB::table('v2_user')->where('id', $user->id)
                        ->update(['group_ids' => json_encode([(int) $user->group_id])]);
                }
            });
    }

    public function down(): void
    {
        if (Schema::hasColumn('v2_user', 'group_ids')) {
            Schema::table('v2_user', function (Blueprint $table) {
                $table->dropColumn('group_ids');
            });
        }
    }
};
