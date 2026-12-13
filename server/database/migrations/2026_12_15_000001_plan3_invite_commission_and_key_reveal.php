<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * 方案3服务端（第 9/12 项）：
 * - 邀请改按被邀请人每笔充值返佣：新建逐笔返佣记录表，旧固定奖励表
 *   v2_invite_reward 保留不动（存量已发不追回）。
 * - AI 密钥永久呈现：v2_ai_key 增加加密存储列（Crypt 加密，解密仅本人接口）；
 *   存量密钥此前只存哈希、无法还原，该列为空，须新建/轮换后才可呈现。
 */
return new class extends Migration
{
    public function up(): void
    {
        if (!Schema::hasTable('v2_invite_commission')) {
            Schema::create('v2_invite_commission', function (Blueprint $table) {
                $table->id();
                $table->unsignedBigInteger('inviter_id')->index();
                $table->unsignedBigInteger('invitee_id')->index();
                // 被邀请人充值单号，唯一保证同一笔充值只返佣一次（回调幂等）
                $table->string('recharge_trade_no', 64)->unique();
                $table->integer('recharge_cents');
                // 返佣时比例快照（百分比，如 8 = 8%），后台调比例只影响新充值
                $table->decimal('rate_percent', 6, 2)->default(8);
                $table->integer('commission_cents')->default(0);
                // paid / clawed_back / rejected / frozen
                $table->string('status', 16)->default('paid')->index();
                $table->integer('clawed_cents')->default(0);
                $table->unsignedInteger('paid_at')->nullable();
                $table->unsignedInteger('clawed_at')->nullable();
                $table->string('reason', 255)->nullable();
                $table->integer('created_at')->nullable();
                $table->integer('updated_at')->nullable();
            });
        }
        if (Schema::hasTable('v2_ai_key') && !Schema::hasColumn('v2_ai_key', 'key_encrypted')) {
            Schema::table('v2_ai_key', function (Blueprint $table) {
                $table->text('key_encrypted')->nullable();
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('v2_invite_commission');
        // key_encrypted 保留，避免回滚丢可呈现密钥
    }
};
