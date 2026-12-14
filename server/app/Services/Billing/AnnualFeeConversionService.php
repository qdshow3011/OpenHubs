<?php
namespace App\Services\Billing;

use App\Models\BalanceLog;
use App\Models\User;
use Illuminate\Support\Facades\Schema;

/**
 * 方案七第4项：存量年费权益折算余额平移。
 * 折算口径：剩余天数/365 × 年费单价（后台 annual_fee_cents），
 * 赠送权益同口径折算。默认演练不执行；同批次同用户只折算一次
 * （balance_log trade_no 幂等键），执行后清年费到期字段。
 */
class AnnualFeeConversionService
{
    public static function creditCents(int $expiresAt, int $now, int $annualPriceCents): int
    {
        if ($expiresAt <= $now || $annualPriceCents <= 0) return 0;
        $days = min(3650, (int) ceil(($expiresAt - $now) / 86400));
        return (int) round($annualPriceCents * $days / 365);
    }

    public static function run(bool $dryRun = true, string $batch = 'plan7-annual-to-balance'): array
    {
        $now = time();
        $price = (int) PricingService::get('annual_fee_cents');
        $users = Schema::hasColumn('v2_user', 'annual_expires_at')
            ? User::whereNotNull('annual_expires_at')->where('annual_expires_at', '>', $now)->get()
            : collect();
        $rows = []; $total = 0; $skipped = 0;
        foreach ($users as $user) {
            $tradeNo = 'ANNUALCONV-' . $batch . '-' . $user->id;
            $credit = self::creditCents((int) $user->annual_expires_at, $now, $price);
            if ($credit <= 0) { $skipped++; continue; }
            if (Schema::hasTable('v2_balance_log') && BalanceLog::where('trade_no', $tradeNo)->exists()) {
                $skipped++; continue; // 同批次已折算，幂等跳过
            }
            $rows[] = ['user_id' => (int) $user->id, 'expires_at' => (int) $user->annual_expires_at,
                'remaining_days' => (int) ceil(((int) $user->annual_expires_at - $now) / 86400),
                'credit_cents' => $credit];
            $total += $credit;
            if (!$dryRun) {
                WalletService::apply((int) $user->id, $credit, 'annual_conversion', $tradeNo,
                    '存量年费权益折算余额（方案七）');
                $user->annual_plan = null;
                $user->annual_started_at = null;
                $user->annual_expires_at = null;
                $user->save();
            }
        }
        return ['dry_run' => $dryRun, 'batch' => $batch, 'annual_price_cents' => $price,
            'users' => count($rows), 'total_credit_cents' => $total, 'skipped' => $skipped, 'rows' => $rows];
    }
}
