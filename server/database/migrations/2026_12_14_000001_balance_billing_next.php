<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * 下一版服务端（方案第 1/3/4/5/6/7/8/9 节）：
 * 取消套餐改充值余额制、模型榜单每日抓取、新模型/调价公告、
 * 邀请奖励、免费试用（仅 VPN）。全部增量加表加列，不删旧套餐数据，
 * billing_mode 未翻到 balance 前旧逻辑照常运行，存量迁移另行执行。
 */
return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('v2_user')) {
            Schema::table('v2_user', function (Blueprint $table) {
                if (!Schema::hasColumn('v2_user', 'invite_code')) {
                    // 专属永久邀请码（区别于旧单次邀请码表 v2_invite_code）
                    $table->string('invite_code', 16)->nullable()->unique();
                }
                if (!Schema::hasColumn('v2_user', 'register_device_id')) {
                    $table->string('register_device_id', 128)->nullable()->index();
                }
                if (!Schema::hasColumn('v2_user', 'trial_status')) {
                    // none / active / ended / converted
                    $table->string('trial_status', 16)->default('none')->index();
                    $table->unsignedInteger('trial_started_at')->nullable();
                    $table->unsignedInteger('trial_expires_at')->nullable();
                    $table->unsignedBigInteger('trial_traffic_bytes')->default(0);
                    $table->unsignedBigInteger('trial_used_bytes')->default(0);
                }
                if (!Schema::hasColumn('v2_user', 'invite_reward_frozen')) {
                    $table->boolean('invite_reward_frozen')->default(false);
                }
                if (!Schema::hasColumn('v2_user', 'balance_warn_cents')) {
                    $table->integer('balance_warn_cents')->nullable();
                }
                if (!Schema::hasColumn('v2_user', 'first_recharge_at')) {
                    $table->unsignedInteger('first_recharge_at')->nullable();
                    $table->integer('first_recharge_cents')->nullable();
                }
            });
        }

        if (Schema::hasTable('v2_ai_model')) {
            Schema::table('v2_ai_model', function (Blueprint $table) {
                if (!Schema::hasColumn('v2_ai_model', 'ranking_group')) {
                    // closed / open / null（不在精选 16 内）
                    $table->string('ranking_group', 16)->nullable()->index();
                    $table->integer('ranking_rank')->nullable();
                    $table->integer('intelligence_index')->nullable();
                    $table->boolean('is_open_source')->default(false);
                    $table->unsignedInteger('ranking_updated_at')->nullable();
                    // 管理员手动停用：次日抓取不自动恢复启用
                    $table->boolean('admin_disabled')->default(false);
                    // 曾经入围过：重新入围公告注明「重新入围」
                    $table->boolean('ever_ranked')->default(false);
                }
            });
        }

        if (!Schema::hasTable('v2_ai_model_ranking_snapshot')) {
            Schema::create('v2_ai_model_ranking_snapshot', function (Blueprint $table) {
                $table->id();
                $table->char('snapshot_date', 10)->index();
                $table->string('model_id')->index();
                $table->string('name');
                $table->string('provider', 64);
                $table->string('ranking_group', 16);
                $table->integer('ranking_rank');
                $table->integer('intelligence_index')->nullable();
                $table->string('prompt_price', 32)->nullable();
                $table->string('completion_price', 32)->nullable();
                $table->unsignedInteger('context_length')->nullable();
                $table->integer('created_at')->nullable();
                $table->integer('updated_at')->nullable();
                $table->unique(['snapshot_date', 'ranking_group', 'ranking_rank'], 'rank_snap_date_group_rank');
            });
        }

        if (Schema::hasTable('v2_notice')) {
            Schema::table('v2_notice', function (Blueprint $table) {
                if (!Schema::hasColumn('v2_notice', 'kind')) {
                    // manual / model_new / price_change / trial
                    $table->string('kind', 32)->default('manual')->index();
                    $table->text('payload')->nullable();
                }
            });
        }

        if (!Schema::hasTable('v2_notice_read')) {
            Schema::create('v2_notice_read', function (Blueprint $table) {
                $table->id();
                $table->unsignedBigInteger('user_id')->index();
                $table->unsignedBigInteger('notice_id')->index();
                $table->integer('read_at');
                $table->unique(['user_id', 'notice_id']);
            });
        }

        if (!Schema::hasTable('v2_invite_reward')) {
            Schema::create('v2_invite_reward', function (Blueprint $table) {
                $table->id();
                $table->unsignedBigInteger('inviter_id')->index();
                $table->unsignedBigInteger('invitee_id')->unique();
                $table->string('invite_code', 32)->nullable();
                // pending / paid / frozen / clawed_back / rejected
                $table->string('status', 16)->default('pending')->index();
                $table->integer('reward_cents')->default(0);
                $table->integer('first_recharge_cents')->nullable();
                $table->unsignedInteger('first_recharge_at')->nullable();
                $table->unsignedInteger('paid_at')->nullable();
                $table->string('reason', 255)->nullable();
                $table->integer('created_at')->nullable();
                $table->integer('updated_at')->nullable();
            });
        }

        if (!Schema::hasTable('v2_price_change_log')) {
            Schema::create('v2_price_change_log', function (Blueprint $table) {
                $table->id();
                $table->string('param', 64)->index();
                $table->string('old_value', 255)->nullable();
                $table->string('new_value', 255)->nullable();
                $table->unsignedBigInteger('admin_id')->nullable();
                $table->integer('created_at')->nullable();
            });
        }

        if (!Schema::hasTable('v2_traffic_billing_log')) {
            Schema::create('v2_traffic_billing_log', function (Blueprint $table) {
                $table->id();
                $table->unsignedBigInteger('user_id')->index();
                $table->char('bill_date', 10)->index();
                // 当日计费字节（节点上报已乘倍率，口径同 v2_stat_user）
                $table->unsignedBigInteger('billable_bytes')->default(0);
                $table->unsignedBigInteger('trial_bytes')->default(0);
                $table->unsignedBigInteger('charged_bytes')->default(0);
                $table->integer('amount_cents')->default(0);
                $table->decimal('unit_price_cents_per_gb', 10, 2)->default(35);
                $table->integer('balance_after')->nullable();
                $table->string('status', 16)->default('settled');
                $table->integer('created_at')->nullable();
                $table->integer('updated_at')->nullable();
                $table->unique(['user_id', 'bill_date']);
            });
        }

        if (Schema::hasTable('v2_balance_log') && !Schema::hasColumn('v2_balance_log', 'meta')) {
            Schema::table('v2_balance_log', function (Blueprint $table) {
                $table->text('meta')->nullable();
            });
        }

        if (Schema::hasTable('v2_recharge_order') && !Schema::hasColumn('v2_recharge_order', 'refunded_at')) {
            Schema::table('v2_recharge_order', function (Blueprint $table) {
                $table->unsignedInteger('refunded_at')->nullable();
                $table->integer('refund_amount')->nullable();
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('v2_traffic_billing_log');
        Schema::dropIfExists('v2_price_change_log');
        Schema::dropIfExists('v2_invite_reward');
        Schema::dropIfExists('v2_notice_read');
        Schema::dropIfExists('v2_ai_model_ranking_snapshot');
        // v2_user / v2_ai_model / v2_notice 增量列保留，避免回滚丢数据
    }
};
