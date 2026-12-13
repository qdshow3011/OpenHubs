<?php

namespace App\Services\Billing;

use App\Models\AiEntitlement;
use App\Models\BalanceLog;
use App\Models\Plan;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * 存量套餐用户迁移到充值余额制（方案 6.1）。
 * 折算口径（对账基准）：
 *  - 剩余流量 = max(0, transfer_enable + 未到期超额流量 - (u+d))，套餐已到期按 0；
 *    按流量单价（默认 ¥0.35/GB）折人民币分（向下取整到分）。
 *  - AI 剩余额度 = 当前周期可用（quota-used，周期有效时）+ 超额池可用，
 *    本身即人民币分，1:1 入余额。
 *  - 已有余额保留不动；折算额以 type=migration 流水入账，明细进 meta。
 * 幂等：trade_no=migration:balance-v1 已存在者跳过。默认只出对账报告不执行。
 */
class PlanMigrationService
{
    public const TRADE_NO = 'migration:balance-v1';

    /** 单用户折算明细（不落库） */
    public static function computeForUser(User $user): array
    {
        $now = time();
        $planActive = $user->plan_id !== null
            && ($user->expired_at === null || (int) $user->expired_at > $now);
        $addonBytes = 0;
        if (Schema::hasColumn('v2_user', 'addon_traffic_bytes')
            && ($user->addon_traffic_expires_at === null || (int) $user->addon_traffic_expires_at > $now)) {
            $addonBytes = (int) ($user->addon_traffic_bytes ?? 0);
        }
        $remainingBytes = $planActive
            ? max(0, (int) $user->transfer_enable + $addonBytes - ((int) $user->u + (int) $user->d))
            : 0;
        $trafficCents = (int) floor($remainingBytes / 1073741824 * (int) PricingService::get('traffic_price_cents_per_gb'));

        $aiCents = 0;
        $ent = AiEntitlement::where('user_id', $user->id)->first();
        if ($ent) {
            $cycle = $ent->isCycleActive() ? max(0, (int) $ent->quota_cents - (int) $ent->used_cents) : 0;
            $addon = $ent->isAddonActive() ? max(0, (int) $ent->addon_cents - (int) $ent->addon_used_cents) : 0;
            $aiCents = $cycle + $addon;
        }
        return [
            'user_id' => (int) $user->id,
            'email' => $user->email,
            'plan_id' => $user->plan_id ? (int) $user->plan_id : null,
            'plan_name' => $user->plan_id ? optional(Plan::find($user->plan_id))->name : null,
            'plan_active' => $planActive,
            'expired_at' => $user->expired_at ? (int) $user->expired_at : null,
            'remaining_traffic_bytes' => $remainingBytes,
            'remaining_traffic_gb' => round($remainingBytes / 1073741824, 3),
            'traffic_cents' => $trafficCents,
            'ai_quota_cents' => $aiCents,
            'total_cents' => $trafficCents + $aiCents,
            'balance_before_cents' => (int) $user->balance,
            'already_migrated' => BalanceLog::where('user_id', $user->id)
                ->where('trade_no', self::TRADE_NO)->exists(),
        ];
    }

    /** 全量对账报告（dry-run 与执行共用口径） */
    public static function report(): array
    {
        $rows = [];
        $totals = ['users' => 0, 'traffic_cents' => 0, 'ai_quota_cents' => 0, 'total_cents' => 0, 'already_migrated' => 0];
        User::orderBy('id')->chunkById(200, function ($users) use (&$rows, &$totals) {
            foreach ($users as $user) {
                $row = self::computeForUser($user);
                if ($row['total_cents'] <= 0 && !$row['already_migrated']) {
                    continue;
                }
                $rows[] = $row;
                $totals['users']++;
                if ($row['already_migrated']) {
                    $totals['already_migrated']++;
                } else {
                    $totals['traffic_cents'] += $row['traffic_cents'];
                    $totals['ai_quota_cents'] += $row['ai_quota_cents'];
                    $totals['total_cents'] += $row['total_cents'];
                }
            }
        });
        return [
            'generated_at' => time(),
            'unit_price_cents_per_gb' => (int) PricingService::get('traffic_price_cents_per_gb'),
            'totals' => $totals,
            'rows' => $rows,
        ];
    }

    /**
     * 执行迁移：逐用户入账 + 统一设备上限/默认组；全部完成后翻 billing_mode。
     * 生产执行前必须先备份 DB（命令层强制确认，本方法不做备份）。
     */
    public static function execute(bool $flipMode = true, ?int $adminId = null): array
    {
        $report = self::report();
        $credited = 0;
        $creditedCents = 0;
        foreach ($report['rows'] as $row) {
            if ($row['already_migrated'] || $row['total_cents'] <= 0) {
                continue;
            }
            DB::transaction(function () use ($row, &$credited, &$creditedCents) {
                $user = User::lockForUpdate()->find($row['user_id']);
                if (!$user || BalanceLog::where('user_id', $user->id)->where('trade_no', self::TRADE_NO)->exists()) {
                    return;
                }
                // 事务内按最新数据重算，避免报告生成后用量变化造成多折
                $fresh = self::computeForUser($user);
                if ($fresh['total_cents'] > 0) {
                    WalletService::apply((int) $user->id, $fresh['total_cents'], WalletService::TYPE_MIGRATION,
                        self::TRADE_NO,
                        sprintf('套餐迁移折算：剩余流量 %.3f GB 折 ¥%.2f + AI 剩余额度 ¥%.2f',
                            $fresh['remaining_traffic_gb'], $fresh['traffic_cents'] / 100, $fresh['ai_quota_cents'] / 100),
                        $fresh);
                    $credited++;
                    $creditedCents += $fresh['total_cents'];
                }
                $user->refresh();
                $user->device_limit = (int) PricingService::get('device_limit');
                if (empty($user->group_id)) {
                    $user->group_id = self::defaultGroupId();
                }
                InviteRewardService::ensureCode($user);
                $user->save();
            });
        }
        // 无折算额用户也补齐邀请码/设备上限/默认组，保证余额制下可用
        User::whereNull('invite_code')->orderBy('id')->chunkById(200, function ($users) {
            foreach ($users as $user) {
                InviteRewardService::ensureCode($user);
                if (empty($user->group_id)) {
                    $user->group_id = self::defaultGroupId();
                }
                $user->device_limit = $user->device_limit ?: (int) PricingService::get('device_limit');
                $user->save();
            }
        });
        if ($flipMode) {
            PricingService::update(['billing_mode' => 'balance'], $adminId);
        }
        return [
            'credited_users' => $credited,
            'credited_cents' => $creditedCents,
            'report_totals' => $report['totals'],
            'billing_mode' => PricingService::get('billing_mode'),
            'reconcile' => self::reconcile(),
        ];
    }

    /** 对账：迁移流水合计 vs 报告口径（执行后应相等，already_migrated 计入流水侧） */
    public static function reconcile(): array
    {
        $logSum = (int) BalanceLog::where('trade_no', self::TRADE_NO)->sum('amount');
        $logUsers = (int) BalanceLog::where('trade_no', self::TRADE_NO)->distinct()->count('user_id');
        return [
            'migration_log_users' => $logUsers,
            'migration_log_total_cents' => $logSum,
        ];
    }

    /** 余额制默认权限组：后台配置优先，否则取现有套餐最常用组（kaisheng 组） */
    public static function defaultGroupId(): ?int
    {
        $configured = (int) PricingService::get('balance_default_group_id');
        if ($configured > 0) {
            return $configured;
        }
        $groupId = Plan::whereNotNull('group_id')->selectRaw('group_id, COUNT(*) AS c')
            ->groupBy('group_id')->orderByDesc('c')->value('group_id');
        return $groupId ? (int) $groupId : null;
    }
}
