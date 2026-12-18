<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * 方案四第17项收费结构：软件使用年费 + Token 用量费。
 * - v2_user 增加年费版本/到期（到期锁付费功能、不删数据，锁定由客户端按状态接口执行）。
 * - 新建年费订单表（开通/续费年限，余额支付或存量赠送）。
 * - 邀请返佣记录增加来源类型（recharge 余额充值 / annual_fee 软件年费），
 *   recharge_trade_no 列继续作来源单号唯一键（年费单号同列，保证幂等）。
 * 连接流量不再收费：流量同步/统计保留，扣费由后台开关 traffic_billing_enabled 控制（默认关）。
 */
return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('v2_user') && !Schema::hasColumn('v2_user', 'annual_plan')) {
            Schema::table('v2_user', function (Blueprint $table) {
                // standard 单一档位（一口价 ¥599/年）/ null 未开通
                $table->string('annual_plan', 16)->nullable()->index();
                $table->unsignedInteger('annual_started_at')->nullable();
                $table->unsignedInteger('annual_expires_at')->nullable()->index();
            });
        }

        if (!Schema::hasTable('v2_annual_fee_order')) {
            Schema::create('v2_annual_fee_order', function (Blueprint $table) {
                $table->id();
                $table->unsignedBigInteger('user_id')->index();
                $table->string('trade_no', 64)->unique();
                // standard（单一档位）
                $table->string('plan', 16);
                $table->unsignedInteger('years')->default(1);
                // 下单时单价快照（分/年）与订单总额（分）；赠送单为 0
                $table->integer('unit_price_cents')->default(0);
                $table->integer('amount_cents')->default(0);
                // pending / paid / cancelled
                $table->string('status', 16)->default('pending')->index();
                // balance 余额支付 / gift 存量赠送 / admin 后台开通
                $table->string('pay_method', 16)->default('balance');
                // purchase 购买续费 / gift_migration 存量过渡赠送
                $table->string('source', 32)->default('purchase')->index();
                // 赠送批次（同批次同用户只赠一次，命令幂等）
                $table->string('batch', 64)->nullable()->index();
                $table->unsignedInteger('expires_before')->nullable();
                $table->unsignedInteger('expires_after')->nullable();
                $table->unsignedInteger('paid_at')->nullable();
                $table->string('remark', 255)->nullable();
                $table->integer('created_at')->nullable();
                $table->integer('updated_at')->nullable();
            });
        }

        if (Schema::hasTable('v2_invite_commission') && !Schema::hasColumn('v2_invite_commission', 'source_type')) {
            Schema::table('v2_invite_commission', function (Blueprint $table) {
                // recharge 余额充值 / annual_fee 软件年费订单
                $table->string('source_type', 16)->default('recharge')->index();
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('v2_annual_fee_order');
        // v2_user 年费列与返佣 source_type 保留，避免回滚丢到期数据
    }
};
