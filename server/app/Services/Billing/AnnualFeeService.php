<?php

namespace App\Services\Billing;

use App\Models\AnnualFeeOrder;
use App\Models\User;
use App\Utils\Helper;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * 软件使用年费（方案四第17项）：一口价单一档位（2026-12-14 用户定
 * ¥599/年，不分个人/专业，PricingService annual_fee_cents 后台可调，
 * 设备上限维持 PricingService device_limit=8 台）。
 * 年费走订单（开通/续费年限），可用余额支付，账单来源标注「软件年费」；
 * Token 用量继续走余额扣费、标注「Token 用量」，两项分开记账。
 * 到期未续费：付费功能锁定（客户端按 statusArray 的 locked 执行），
 * 账号/余额/历史数据保留，续费即恢复。连接流量不收费（见 TrafficBillingService）。
 */
class AnnualFeeService
{
    /** 单一档位标识（存量 personal/pro 值统一按此版本展示） */
    public const PLAN = AnnualFeeOrder::PLAN_STANDARD;
    public const PLAN_LABEL = '软件年费';

    /** 现行年费价格（分/年，后台可调，客户端展示同源） */
    public static function priceCents(): int
    {
        return (int) PricingService::get('annual_fee_cents');
    }

    /** 设备上限（台，维持 8） */
    public static function deviceLimit(): int
    {
        return (int) PricingService::get('device_limit');
    }

    public static function isActive(User $user): bool
    {
        return !empty($user->annual_expires_at) && (int) $user->annual_expires_at > time();
    }

    /**
     * 付费功能是否可用（服务端校验口径）：年费有效期内，或试用期内。
     * 到期且无试用 => locked=true，客户端锁定付费功能并提示续费，不删数据。
     */
    public static function hasPaidAccess(User $user): bool
    {
        return self::isActive($user) || TrialService::isActive($user);
    }

    /** 账号接口年费状态：版本、到期日、是否锁定（供客户端显示/锁定） */
    public static function statusArray(User $user): array
    {
        $expires = $user->annual_expires_at ? (int) $user->annual_expires_at : null;
        $active = self::isActive($user);
        $trialActive = TrialService::isActive($user);
        $status = $active ? 'active' : ($trialActive ? 'trial' : ($expires ? 'expired' : 'none'));
        return [
            'status' => $status, // active / trial / expired / none
            'plan' => $user->annual_plan ? self::PLAN : null,
            'plan_label' => $user->annual_plan ? self::PLAN_LABEL : null,
            'started_at' => $user->annual_started_at ? (int) $user->annual_started_at : null,
            'expires_at' => $expires,
            'active' => $active,
            'locked' => !$active && !$trialActive,
            'days_remaining' => $expires ? max(0, (int) ceil(($expires - time()) / 86400)) : null,
            'price_cents_per_year' => self::priceCents(),
            'price_yuan_per_year' => self::priceCents() / 100,
            'device_limit' => self::deviceLimit(),
        ];
    }

    /**
     * 余额支付年费（开通/续费）：校验余额充足（不透支），扣余额记账单
     * 「软件年费」，到期日自 max(现在, 现到期日) 起顺延年限。
     * 成功后按邀请返佣口径给邀请人返佣（范围含年费订单）。
     *
     * @return array{order: AnnualFeeOrder, balance_cents: int, annual_fee: array}
     * @throws \InvalidArgumentException 年限不合法
     * @throws \RuntimeException 余额不足
     */
    public static function purchaseWithBalance(int $userId, int $years = 1): array
    {
        if ($years < 1 || $years > 10) {
            throw new \InvalidArgumentException('续费年限须为 1-10 年');
        }
        $plan = self::PLAN;
        $unit = self::priceCents();
        $amount = $unit * $years;

        return DB::transaction(function () use ($userId, $plan, $years, $unit, $amount) {
            $user = User::lockForUpdate()->findOrFail($userId);
            if ((int) $user->balance < $amount) {
                throw new \RuntimeException('余额不足，请先充值后再支付软件年费');
            }
            $order = AnnualFeeOrder::create([
                'user_id' => $userId,
                'trade_no' => Helper::generateOrderNo(),
                'plan' => $plan,
                'years' => $years,
                'unit_price_cents' => $unit,
                'amount_cents' => $amount,
                'status' => AnnualFeeOrder::STATUS_PENDING,
                'pay_method' => 'balance',
                'source' => 'purchase',
                'expires_before' => $user->annual_expires_at ? (int) $user->annual_expires_at : null,
            ]);
            self::applyPaidOrder($user, $order);
            if ($amount > 0) {
                WalletService::apply($userId, -$amount, WalletService::TYPE_ANNUAL_FEE, $order->trade_no,
                    sprintf('软件年费（%d 年）', $years),
                    ['source' => '软件年费', 'plan' => $plan, 'years' => $years,
                     'annual_fee_trade_no' => $order->trade_no,
                     'expires_after' => (int) $order->expires_after]);
            }
            $user->refresh();
            // 邀请返佣范围含年费订单（与余额充值同比例，后台可调）
            InviteRewardService::onAnnualFeePaid($user, $order);
            return [
                'order' => $order->refresh(),
                'balance_cents' => (int) $user->balance,
                'annual_fee' => self::statusArray($user),
            ];
        });
    }

    /** 订单落账：顺延到期日、写版本。调用方须已持用户行锁并在事务内。 */
    private static function applyPaidOrder(User $user, AnnualFeeOrder $order): void
    {
        $now = time();
        $base = max($now, (int) ($user->annual_expires_at ?? 0));
        $expiresAfter = strtotime('+' . (int) $order->years . ' years', $base);
        if (empty($user->annual_started_at) || (int) ($user->annual_expires_at ?? 0) <= $now) {
            $user->annual_started_at = $now;
        }
        $user->annual_plan = $order->plan;
        $user->annual_expires_at = $expiresAfter;
        $user->save();
        $order->status = AnnualFeeOrder::STATUS_PAID;
        $order->paid_at = $now;
        $order->expires_after = $expiresAfter;
        $order->save();
    }

    /**
     * 存量用户过渡赠送一年（拟定，默认不自动执行）：
     * 由命令 besthubs:grant-annual-fee-year --execute 或后台接口显式触发。
     * 同批次同用户只赠一次（batch 幂等），已有更长到期日者在其到期日后顺延一年。
     * 赠送不扣费、不进账单、不触发邀请返佣。
     *
     * @return array{batch:string, plan:string, dry_run:bool, eligible:int, granted:int, skipped:int}
     */
    public static function grantExistingUsersOneYear(bool $dryRun = true, string $batch = 'existing-users-1y'): array
    {
        $plan = self::PLAN;
        $summary = ['batch' => $batch, 'plan' => $plan, 'dry_run' => $dryRun,
            'eligible' => 0, 'granted' => 0, 'skipped' => 0];
        if (!Schema::hasTable('v2_annual_fee_order')) {
            return $summary;
        }
        User::query()->select('id')->chunkById(200, function ($users) use (&$summary, $dryRun, $plan, $batch) {
            foreach ($users as $row) {
                $already = AnnualFeeOrder::where('user_id', $row->id)
                    ->where('source', 'gift_migration')->where('batch', $batch)->exists();
                if ($already) {
                    $summary['skipped']++;
                    continue;
                }
                $summary['eligible']++;
                if ($dryRun) {
                    continue;
                }
                DB::transaction(function () use ($row, $plan, $batch, &$summary) {
                    // 事务内复查幂等
                    if (AnnualFeeOrder::where('user_id', $row->id)
                        ->where('source', 'gift_migration')->where('batch', $batch)
                        ->lockForUpdate()->exists()) {
                        $summary['skipped']++;
                        return;
                    }
                    $user = User::lockForUpdate()->find($row->id);
                    if (!$user) {
                        $summary['skipped']++;
                        return;
                    }
                    $order = AnnualFeeOrder::create([
                        'user_id' => (int) $user->id,
                        'trade_no' => Helper::generateOrderNo(),
                        'plan' => $plan,
                        'years' => 1,
                        'unit_price_cents' => 0,
                        'amount_cents' => 0,
                        'status' => AnnualFeeOrder::STATUS_PENDING,
                        'pay_method' => 'gift',
                        'source' => 'gift_migration',
                        'batch' => $batch,
                        'expires_before' => $user->annual_expires_at ? (int) $user->annual_expires_at : null,
                        'remark' => '存量用户过渡赠送一年软件年费',
                    ]);
                    self::applyPaidOrder($user, $order);
                    $summary['granted']++;
                });
            }
        });
        return $summary;
    }

    /** 用户年费订单列表（客户端/账号页） */
    public static function ordersFor(int $userId, int $page = 1, int $perPage = 20): array
    {
        if (!Schema::hasTable('v2_annual_fee_order')) {
            return ['orders' => [], 'total' => 0];
        }
        $query = AnnualFeeOrder::where('user_id', $userId)->orderByDesc('id');
        $total = (clone $query)->count();
        $orders = $query->forPage(max(1, $page), min(50, max(1, $perPage)))->get()
            ->map(fn (AnnualFeeOrder $o) => [
                'trade_no' => $o->trade_no,
                'plan' => $o->plan,
                'plan_label' => self::PLAN_LABEL,
                'years' => (int) $o->years,
                'amount_cents' => (int) $o->amount_cents,
                'status' => $o->status,
                'pay_method' => $o->pay_method,
                'source' => $o->source,
                'expires_after' => $o->expires_after ? (int) $o->expires_after : null,
                'paid_at' => $o->paid_at ? (int) $o->paid_at : null,
                'created_at' => $o->created_at ? (is_numeric($o->created_at) ? (int) $o->created_at : $o->created_at->timestamp) : null,
            ])->values()->all();
        return ['orders' => $orders, 'total' => $total];
    }
}
