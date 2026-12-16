<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * 方案七第1/4/6项：多通道订单字段 + 收费返回余额充值制。
 * - v2_recharge_order 增加 channel/currency/pay_amount_cents/fx_rate/
 *   channel_trade_no/disputed_at（外币下单快照，账本仍人民币分）。
 * - 流量扣费恢复 ¥0.35/GB×倍率（pricing_traffic_billing_enabled=1），
 *   年费停售（逻辑层 AnnualFeeController 拒绝新购，存量走折算命令）。
 */
return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('v2_recharge_order')) {
            Schema::table('v2_recharge_order', function (Blueprint $table) {
                if (!Schema::hasColumn('v2_recharge_order', 'channel')) $table->string('channel', 24)->nullable()->index();
                if (!Schema::hasColumn('v2_recharge_order', 'currency')) $table->string('currency', 8)->default('CNY');
                if (!Schema::hasColumn('v2_recharge_order', 'pay_amount_cents')) $table->integer('pay_amount_cents')->nullable();
                if (!Schema::hasColumn('v2_recharge_order', 'fx_rate')) $table->decimal('fx_rate', 12, 6)->nullable();
                if (!Schema::hasColumn('v2_recharge_order', 'channel_trade_no')) $table->string('channel_trade_no', 128)->nullable();
                if (!Schema::hasColumn('v2_recharge_order', 'disputed_at')) $table->unsignedInteger('disputed_at')->nullable();
            });
        }
        // 收费返回余额制：恢复流量按量扣费（后台开关仍可调）
        try {
            if (Schema::hasTable('v2_settings')) {
                DB::table('v2_settings')->updateOrInsert(
                    ['name' => 'pricing_traffic_billing_enabled'], ['value' => '1']);
            }
        } catch (\Throwable) {
            // 设置表结构差异时不阻断迁移，默认值已在 PricingService 改为 1
        }
    }

    public function down(): void
    {
        // 通道字段保留，避免回滚丢订单快照
    }
};
