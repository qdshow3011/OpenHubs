<?php

namespace App\Services\Billing;

use App\Models\StatUser;
use App\Models\TrafficBillingLog;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

/**
 * 连接流量每日汇总（方案四第17项）：连接流量不对外收费，
 * 流量同步机制保留、只做用量统计展示，不扣费、不进账单、不消耗试用额度。
 * 后台开关 traffic_billing_enabled=1 时恢复旧按量扣费逻辑（¥0.35/GB×倍率、
 * 试用额度优先、最低计费单位 0.01GB），默认 0（只统计）。
 * 计量口径：v2_stat_user 当日 u+d（节点上报已乘节点倍率，与现行用量统计同源）。
 * 幂等：v2_traffic_billing_log (user_id, bill_date) 唯一，已结算跳过；
 * 只统计模式落 status=stats_only、金额 0 的统计行。
 */
class TrafficBillingService
{
    public const MIN_BILLABLE_BYTES = 10737418; // 0.01 GiB

    /** 连接流量扣费开关（后台可调，默认关=只统计；置 1 恢复按量扣费） */
    public static function billingEnabled(): bool
    {
        return (int) PricingService::get('traffic_billing_enabled') === 1;
    }

    /** 结算某日（默认昨天）全部用户，返回汇总 */
    public static function settleDay(?string $date = null): array
    {
        $date = $date ?: date('Y-m-d', strtotime('-1 day'));
        $recordAt = strtotime($date);
        $summary = ['date' => $date, 'users' => 0, 'charged_cents' => 0, 'trial_bytes' => 0, 'skipped' => 0,
            'mode' => self::billingEnabled() ? 'billing' : 'stats_only'];
        if (!PricingService::isBalanceMode()) {
            $summary['skipped_reason'] = 'not_balance_mode';
            return $summary;
        }
        $rows = StatUser::where('record_type', 'd')->where('record_at', $recordAt)
            ->selectRaw('user_id, SUM(u + d) AS bytes')->groupBy('user_id')->get();
        foreach ($rows as $row) {
            $result = self::settleUserDay((int) $row->user_id, $date, (int) $row->bytes);
            if ($result === null) {
                $summary['skipped']++;
                continue;
            }
            $summary['users']++;
            $summary['charged_cents'] += $result['amount_cents'];
            $summary['trial_bytes'] += $result['trial_bytes'];
        }
        Log::info('traffic billing settled', $summary);
        return $summary;
    }

    /** 单用户单日结算；已结算返回 null */
    public static function settleUserDay(int $userId, string $date, int $billableBytes): ?array
    {
        if (TrafficBillingLog::where('user_id', $userId)->where('bill_date', $date)->exists()) {
            return null;
        }
        return DB::transaction(function () use ($userId, $date, $billableBytes) {
            // 事务内复查幂等
            if (TrafficBillingLog::where('user_id', $userId)->where('bill_date', $date)->lockForUpdate()->exists()) {
                return null;
            }
            $user = User::lockForUpdate()->find($userId);
            if (!$user) {
                return null;
            }
            if (!self::billingEnabled()) {
                // 只统计不扣费：不扣余额、不写账单、不消耗试用额度
                TrafficBillingLog::create([
                    'user_id' => $userId,
                    'bill_date' => $date,
                    'billable_bytes' => $billableBytes,
                    'trial_bytes' => 0,
                    'charged_bytes' => 0,
                    'amount_cents' => 0,
                    'unit_price_cents_per_gb' => 0,
                    'balance_after' => (int) $user->balance,
                    'status' => 'stats_only',
                ]);
                return ['amount_cents' => 0, 'trial_bytes' => 0, 'charged_bytes' => 0];
            }
            $trialBytes = 0;
            $chargedBytes = $billableBytes;
            // 试用额度优先：试用未转换（active/ended）且当日仍在试用窗口内
            $dayStart = strtotime($date);
            $inTrialWindow = in_array($user->trial_status ?? 'none', ['active', 'ended'], true)
                && ($user->trial_started_at === null || (int) $user->trial_started_at <= $dayStart + 86399)
                && ($user->trial_expires_at === null || (int) $user->trial_expires_at >= $dayStart);
            if ($inTrialWindow && $billableBytes > 0) {
                $trialRemaining = max(0, (int) $user->trial_traffic_bytes - (int) $user->trial_used_bytes);
                $trialBytes = min($billableBytes, $trialRemaining);
                if ($trialBytes > 0) {
                    $user->trial_used_bytes = (int) $user->trial_used_bytes + $trialBytes;
                    $chargedBytes = $billableBytes - $trialBytes;
                }
            }
            $amountCents = 0;
            if ($chargedBytes > 0) {
                $effective = max($chargedBytes, self::MIN_BILLABLE_BYTES);
                $amountCents = PricingService::trafficCostCents($effective);
            }
            $balanceAfter = (int) $user->balance;
            if ($amountCents > 0) {
                $user->balance = (int) $user->balance - $amountCents;
                $balanceAfter = (int) $user->balance;
            }
            TrialService::refreshStatus($user);
            $user->save();
            if ($amountCents > 0) {
                \App\Models\BalanceLog::create([
                    'user_id' => $userId,
                    'amount' => -$amountCents,
                    'balance_after' => $balanceAfter,
                    'type' => WalletService::TYPE_TRAFFIC,
                    'trade_no' => 'traffic:' . $date,
                    'remark' => sprintf('VPN 流量费 %s（%.3f GB，含节点倍率）', $date, $chargedBytes / 1073741824),
                    'meta' => json_encode([
                        'bill_date' => $date,
                        'billable_bytes' => $billableBytes,
                        'trial_bytes' => $trialBytes,
                        'charged_bytes' => $chargedBytes,
                        'unit_price_cents_per_gb' => (int) PricingService::get('traffic_price_cents_per_gb'),
                    ], JSON_UNESCAPED_UNICODE),
                ]);
            }
            TrafficBillingLog::create([
                'user_id' => $userId,
                'bill_date' => $date,
                'billable_bytes' => $billableBytes,
                'trial_bytes' => $trialBytes,
                'charged_bytes' => $chargedBytes,
                'amount_cents' => $amountCents,
                'unit_price_cents_per_gb' => (int) PricingService::get('traffic_price_cents_per_gb'),
                'balance_after' => $balanceAfter,
                'status' => 'settled',
            ]);
            return ['amount_cents' => $amountCents, 'trial_bytes' => $trialBytes, 'charged_bytes' => $chargedBytes];
        });
    }
}
