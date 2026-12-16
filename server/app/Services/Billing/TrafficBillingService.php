<?php

namespace App\Services\Billing;

use App\Services\UserServerTrafficService;
use App\Models\TrafficBillingLog;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

/**
 * 连接流量每日结算（方案八第 1、2 项：客户端上报为单一事实源）。
 * 计量口径：客户端上报 v2_stat_user_server 当日 u+d（原始字节，
 * 无倍率折算；节点倍率字段全站为 1.00，名称中的 2x/3x 未入账，
 * 如需倍率计费须先统一倍率口径再改此处），与按日期/按节点/
 * 个人中心/管理后台展示同源，扣费流水与展示合计勾稽一致。
 * 节点侧上报（v2_stat_user，仅自建节点）不再入账，避免与客户端
 * 上报重复计算同一流量。
 * 后台开关 traffic_billing_enabled：1=按量扣费（¥0.35/GB、试用
 * 额度优先、最低计费单位 0.01GB），0=只统计不扣费（落
 * status=stats_only、金额 0）。
 * 幂等与补报：v2_traffic_billing_log (user_id, bill_date) 唯一；
 * 客户端离线缓存补报（7 天内）使某日上报在结算后继续增长时，
 * 重结算只对增量差额入账（已入账字节 = trial+charged），
 * 不重复扣、不漏扣。每日任务结算近 8 天覆盖补报窗口。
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
        $rows = UserServerTrafficService::userTotalsOnDay($recordAt);
        foreach ($rows as $userId => $bytes) {
            $result = self::settleUserDay((int) $userId, $date, (int) $bytes);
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

    /** 结算近 $days 天（含昨天往前），覆盖客户端离线补报窗口；差额入账幂等。 */
    public static function settleRecent(int $days = 8): array
    {
        $out = [];
        for ($i = 1; $i <= $days; $i++) {
            $out[] = self::settleDay(date('Y-m-d', strtotime("-{$i} day")));
        }
        return $out;
    }

    /**
     * 单用户单日结算（差额入账）：$billableBytes 为该日客户端上报
     * 当前累计。首次结算全额入账；补报增长后重结算只入账增量
     * （增量 = 当前累计 - 已入账 trial+charged）；无增量返回 null。
     * 只统计模式同样更新累计快照，开关打开后按未入账部分补扣。
     */
    public static function settleUserDay(int $userId, string $date, int $billableBytes): ?array
    {
        return DB::transaction(function () use ($userId, $date, $billableBytes) {
            $log = TrafficBillingLog::where('user_id', $userId)
                ->where('bill_date', $date)->lockForUpdate()->first();
            $accounted = $log ? (int) $log->trial_bytes + (int) $log->charged_bytes : 0;
            $delta = $billableBytes - $accounted;
            if ($log && $delta <= 0 && (int) $log->billable_bytes >= $billableBytes) {
                return null;
            }
            $user = User::lockForUpdate()->find($userId);
            if (!$user) {
                return null;
            }
            if (!self::billingEnabled()) {
                // 只统计不扣费：更新累计快照，不扣余额、不写账单、不消耗试用额度
                $attrs = [
                    'billable_bytes' => max($billableBytes, (int) ($log->billable_bytes ?? 0)),
                    'balance_after' => (int) $user->balance,
                    'status' => $log && $accounted > 0 ? $log->status : 'stats_only',
                ];
                if ($log) {
                    $log->update($attrs);
                } else {
                    TrafficBillingLog::create(array_merge($attrs, [
                        'user_id' => $userId, 'bill_date' => $date,
                        'trial_bytes' => 0, 'charged_bytes' => 0,
                        'amount_cents' => 0, 'unit_price_cents_per_gb' => 0,
                    ]));
                }
                return ['amount_cents' => 0, 'trial_bytes' => 0, 'charged_bytes' => 0];
            }
            if ($delta <= 0) {
                return null;
            }
            $trialBytes = 0;
            $chargedBytes = $delta;
            // 试用额度优先：试用未转换（active/ended）且当日仍在试用窗口内
            $dayStart = strtotime($date);
            $inTrialWindow = in_array($user->trial_status ?? 'none', ['active', 'ended'], true)
                && ($user->trial_started_at === null || (int) $user->trial_started_at <= $dayStart + 86399)
                && ($user->trial_expires_at === null || (int) $user->trial_expires_at >= $dayStart);
            if ($inTrialWindow && $delta > 0) {
                $trialRemaining = max(0, (int) $user->trial_traffic_bytes - (int) $user->trial_used_bytes);
                $trialBytes = min($delta, $trialRemaining);
                if ($trialBytes > 0) {
                    $user->trial_used_bytes = (int) $user->trial_used_bytes + $trialBytes;
                    $chargedBytes = $delta - $trialBytes;
                }
            }
            $amountCents = 0;
            if ($chargedBytes > 0) {
                // 最低计费单位只在该日首次产生扣费时适用，补报增量按实际字节
                $effective = $accounted > 0 ? $chargedBytes : max($chargedBytes, self::MIN_BILLABLE_BYTES);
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
                    'trade_no' => 'traffic:' . $date . ($accounted > 0 ? ':adj' . $billableBytes : ''),
                    'remark' => sprintf('VPN 流量费 %s（%.3f GB，客户端上报%s）', $date, $chargedBytes / 1073741824, $accounted > 0 ? '补报增量' : ''),
                    'meta' => json_encode([
                        'bill_date' => $date,
                        'billable_bytes' => $billableBytes,
                        'delta_bytes' => $delta,
                        'trial_bytes' => $trialBytes,
                        'charged_bytes' => $chargedBytes,
                        'unit_price_cents_per_gb' => (int) PricingService::get('traffic_price_cents_per_gb'),
                    ], JSON_UNESCAPED_UNICODE),
                ]);
            }
            $attrs = [
                'billable_bytes' => $billableBytes,
                'trial_bytes' => (int) ($log->trial_bytes ?? 0) + $trialBytes,
                'charged_bytes' => (int) ($log->charged_bytes ?? 0) + $chargedBytes,
                'amount_cents' => (int) ($log->amount_cents ?? 0) + $amountCents,
                'unit_price_cents_per_gb' => (int) PricingService::get('traffic_price_cents_per_gb'),
                'balance_after' => $balanceAfter,
                'status' => 'settled',
            ];
            if ($log) {
                $log->update($attrs);
            } else {
                TrafficBillingLog::create(array_merge($attrs, [
                    'user_id' => $userId, 'bill_date' => $date,
                ]));
            }
            return ['amount_cents' => $amountCents, 'trial_bytes' => $trialBytes, 'charged_bytes' => $chargedBytes];
        });
    }
}
