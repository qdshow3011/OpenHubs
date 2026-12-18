<?php

namespace App\Services\Billing;

use App\Models\InviteCode;
use App\Models\InviteCommission;
use App\Models\InviteReward;
use App\Models\RechargeOrder;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Schema;

/**
 * 邀请返佣（方案3第12项，取代首充固定 ¥100）：专属永久邀请码/链接，
 * 注册可选填；被邀请人每笔余额充值到账、每笔软件年费订单支付（方案四第17项返佣范围含年费与充值），按后台比例（默认 8%）给邀请人
 * 返佣入余额，不设上限、逐笔记录比例快照，调比例只影响新充值；
 * 自邀（本人/同设备）不返，退款按比例扣回（可记负额），后台可冻结资格。
 * 旧固定奖励表 v2_invite_reward 保留，存量已发不追回；其首充单退款仍扣回。
 * 注：系统未存付款账户标识，同支付账户自邀暂无法判定（见部署汇报缺口）。
 */
class InviteRewardService
{
    /** 生成/补齐用户专属永久邀请码 */
    public static function ensureCode(User $user): string
    {
        if (!empty($user->invite_code)) {
            return $user->invite_code;
        }
        do {
            $code = strtoupper(substr(str_replace(['0', 'O', '1', 'I', 'L'], '', bin2hex(random_bytes(6))), 0, 8));
            if (strlen($code) < 8) {
                $code = str_pad($code, 8, 'X');
            }
        } while (User::where('invite_code', $code)->exists());
        $user->invite_code = $code;
        if ($user->exists) {
            $user->save();
        }
        return $code;
    }

    public static function inviteLink(User $user): string
    {
        $base = rtrim((string) (admin_setting('app_url') ?: config('app.url', '')), '/');
        return $base . '/#/register?invite_code=' . self::ensureCode($user);
    }

    /**
     * 解析注册填写的邀请码：先专属永久码，后旧单次码（兼容存量）。
     * @return array{inviter_id:?int, valid:bool}
     */
    public static function resolveCode(?string $code): array
    {
        $code = trim((string) $code);
        if ($code === '') {
            return ['inviter_id' => null, 'valid' => false];
        }
        if (Schema::hasColumn('v2_user', 'invite_code')) {
            $inviter = User::where('invite_code', strtoupper($code))->first();
            if ($inviter) {
                return ['inviter_id' => (int) $inviter->id, 'valid' => true];
            }
        }
        $legacy = InviteCode::where('code', $code)->where('status', InviteCode::STATUS_UNUSED)->first();
        if ($legacy) {
            if (!(int) admin_setting('invite_never_expire', 0)) {
                $legacy->status = InviteCode::STATUS_USED;
                $legacy->save();
            }
            return ['inviter_id' => (int) $legacy->user_id, 'valid' => true];
        }
        return ['inviter_id' => null, 'valid' => false];
    }

    /** 注册成功后登记：返佣关系以 invite_user_id 为准，不再建固定奖励待发记录 */
    public static function recordRegistration(User $invitee, ?string $codeUsed): void
    {
        // 方案3起逐笔返佣在充值到账时按 invite_user_id 判定，无需预登记。
        // 保留方法签名兼容注册流程调用。
    }

    /** 当前返佣比例（百分比，后台可调、调价公告即时生效） */
    public static function ratePercent(): float
    {
        return max(0.0, min(100.0, (float) PricingService::get('invite_commission_rate_percent')));
    }

    /**
     * 被邀请人每笔充值到账时调用：按当前比例返佣给邀请人，自动入余额。
     * 同一充值单号唯一记录，重复回调不重复返佣。$isFirstRecharge 保留签名兼容。
     */
    public static function onRechargePaid(User $invitee, RechargeOrder $order, bool $isFirstRecharge = false): void
    {
        self::onPaid($invitee, (string) $order->trade_no, (int) $order->amount, 'recharge');
    }

    /** 被邀请人软件年费订单支付成功时调用：同比例返佣（赠送单金额 0 不返） */
    public static function onAnnualFeePaid(User $invitee, \App\Models\AnnualFeeOrder $order): void
    {
        if ((int) $order->amount_cents <= 0) {
            return;
        }
        self::onPaid($invitee, (string) $order->trade_no, (int) $order->amount_cents, 'annual_fee');
    }

    /** 返佣统一入口：$sourceType=recharge 余额充值 / annual_fee 软件年费，单号唯一幂等 */
    private static function onPaid(User $invitee, string $tradeNo, int $amount, string $sourceType): void
    {
        if (!Schema::hasTable('v2_invite_commission')) {
            return;
        }
        $inviterId = (int) ($invitee->invite_user_id ?? 0);
        if ($inviterId <= 0 && Schema::hasTable('v2_invite_reward')) {
            // 存量关系兜底：旧奖励记录里登记的邀请人
            $inviterId = (int) InviteReward::where('invitee_id', $invitee->id)->value('inviter_id');
        }
        if ($inviterId <= 0) {
            return;
        }
        if (InviteCommission::where('recharge_trade_no', $tradeNo)->exists()) {
            return; // 幂等
        }
        $rate = self::ratePercent();
        $commission = (int) round($amount * $rate / 100);
        $base = [
            'inviter_id' => $inviterId,
            'invitee_id' => (int) $invitee->id,
            'recharge_trade_no' => $tradeNo,
            'recharge_cents' => $amount,
            'rate_percent' => $rate,
            'commission_cents' => $commission,
        ];
        if (Schema::hasColumn('v2_invite_commission', 'source_type')) {
            $base['source_type'] = $sourceType;
        }
        $sourceLabel = $sourceType === 'annual_fee' ? '软件年费' : '充值';
        $reject = function (string $status, string $reason) use ($base) {
            InviteCommission::create($base + ['status' => $status, 'reason' => $reason]);
        };
        if ($inviterId === (int) $invitee->id) {
            $reject(InviteCommission::STATUS_REJECTED, '自邀（本人），不返佣');
            return;
        }
        $inviter = User::find($inviterId);
        if (!$inviter) {
            $reject(InviteCommission::STATUS_REJECTED, '邀请人不存在');
            return;
        }
        if (!empty($invitee->register_device_id) && !empty($inviter->register_device_id)
            && $invitee->register_device_id === $inviter->register_device_id) {
            $reject(InviteCommission::STATUS_REJECTED, '自邀（同设备），不返佣');
            return;
        }
        if (!empty($inviter->invite_reward_frozen)) {
            $reject(InviteCommission::STATUS_FROZEN, '邀请人返佣资格已被冻结');
            return;
        }
        if ($commission <= 0) {
            $reject(InviteCommission::STATUS_REJECTED, '返佣比例为 0 或金额不足一分，不返佣');
            return;
        }
        DB::transaction(function () use ($base, $inviter, $invitee, $tradeNo, $amount, $sourceType, $sourceLabel, $rate, $commission) {
            $record = InviteCommission::create($base + [
                'status' => InviteCommission::STATUS_PAID,
                'paid_at' => time(),
            ]);
            WalletService::apply((int) $inviter->id, $commission, WalletService::TYPE_INVITE_REWARD,
                'invite_commission:' . $tradeNo,
                '邀请返佣（被邀请人' . $sourceLabel . ' ¥' . number_format($amount / 100, 2) . ' × ' . rtrim(rtrim(number_format($rate, 2), '0'), '.') . '%）',
                ['invitee_id' => (int) $invitee->id, 'recharge_trade_no' => $tradeNo,
                 'recharge_cents' => $amount, 'rate_percent' => $rate,
                 'commission_id' => (int) $record->id, 'source' => '邀请返佣']);
        });
        Log::info('invite commission paid', ['inviter_id' => $inviterId, 'invitee_id' => $invitee->id,
            'source_type' => $sourceType, 'recharge_cents' => $amount, 'commission_cents' => $commission]);
    }

    /**
     * 被邀请人充值退款/拒付：对应逐笔返佣按退款比例扣回（可记负额）。
     * $tradeNo 指定充值单；为空时扣回该被邀请人全部已付返佣（兼容旧调用）。
     * 无逐笔记录且命中旧固定奖励首充金额时，扣回旧奖励（存量已发本身不追回，
     * 仅退款时扣回）。
     */
    public static function clawbackForRefund(User $invitee, ?string $tradeNo = null, ?int $refundCents = null, string $reason = '被邀请人充值退款'): bool
    {
        $done = false;
        if (Schema::hasTable('v2_invite_commission')) {
            $query = InviteCommission::where('invitee_id', $invitee->id)
                ->where('status', InviteCommission::STATUS_PAID);
            if ($tradeNo !== null && $tradeNo !== '') {
                $query->where('recharge_trade_no', $tradeNo);
            }
            foreach ($query->get() as $record) {
                $claw = (int) $record->commission_cents - (int) $record->clawed_cents;
                if ($refundCents !== null && (int) $record->recharge_cents > 0) {
                    $claw = min($claw, (int) round((int) $record->commission_cents * min($refundCents, (int) $record->recharge_cents) / (int) $record->recharge_cents));
                }
                if ($claw <= 0) {
                    continue;
                }
                DB::transaction(function () use ($record, $claw, $reason) {
                    $record->clawed_cents = (int) $record->clawed_cents + $claw;
                    if ($record->clawed_cents >= (int) $record->commission_cents) {
                        $record->status = InviteCommission::STATUS_CLAWED_BACK;
                    }
                    $record->clawed_at = time();
                    $record->reason = $reason;
                    $record->save();
                    WalletService::apply((int) $record->inviter_id, -$claw,
                        WalletService::TYPE_INVITE_CLAWBACK, 'invite_commission:' . $record->recharge_trade_no,
                        '邀请返佣扣回（' . $reason . '）',
                        ['invitee_id' => (int) $record->invitee_id, 'recharge_trade_no' => $record->recharge_trade_no,
                         'commission_id' => (int) $record->id, 'source' => '邀请返佣']);
                });
                $done = true;
            }
        }
        if (!$done && Schema::hasTable('v2_invite_reward')) {
            $legacy = InviteReward::where('invitee_id', $invitee->id)
                ->where('status', InviteReward::STATUS_PAID)->first();
            $hitLegacy = $legacy && ($tradeNo === null || $tradeNo === ''
                || ($refundCents !== null && (int) $legacy->first_recharge_cents === $refundCents)
                || ($refundCents === null && (int) ($invitee->first_recharge_cents ?? 0) > 0
                    && (int) $legacy->first_recharge_cents === (int) $invitee->first_recharge_cents));
            if ($hitLegacy) {
                DB::transaction(function () use ($legacy, $reason) {
                    $legacy->status = InviteReward::STATUS_CLAWED_BACK;
                    $legacy->reason = $reason;
                    $legacy->save();
                    WalletService::apply((int) $legacy->inviter_id, -(int) $legacy->reward_cents,
                        WalletService::TYPE_INVITE_CLAWBACK, 'invite:' . $legacy->invitee_id,
                        '邀请奖励扣回（' . $reason . '）', ['invitee_id' => (int) $legacy->invitee_id, 'source' => '邀请返佣']);
                });
                $done = true;
            }
        }
        return $done;
    }

    /** 累计返佣（已付减已扣回，分） */
    public static function totalCommissionFor(int $inviterId): int
    {
        if (!Schema::hasTable('v2_invite_commission')) {
            return 0;
        }
        $paid = (int) InviteCommission::where('inviter_id', $inviterId)
            ->whereIn('status', [InviteCommission::STATUS_PAID, InviteCommission::STATUS_CLAWED_BACK])
            ->sum('commission_cents');
        $clawed = (int) InviteCommission::where('inviter_id', $inviterId)->sum('clawed_cents');
        return $paid - $clawed;
    }

    /** 邀请人视角逐笔返佣记录（被邀请人、充值金额、比例、返佣金额、时间） */
    public static function recordsFor(int $inviterId): array
    {
        if (!Schema::hasTable('v2_invite_commission')) {
            return [];
        }
        return InviteCommission::where('inviter_id', $inviterId)->orderByDesc('id')->get()
            ->map(function (InviteCommission $r) {
                $invitee = User::find($r->invitee_id);
                return [
                    'id' => $r->id,
                    'invitee_id' => (int) $r->invitee_id,
                    'invitee_email' => $invitee?->email,
                    'registered_at' => $invitee?->created_at ? (is_numeric($invitee->created_at) ? (int) $invitee->created_at : $invitee->created_at->timestamp) : null,
                    'recharge_trade_no' => $r->recharge_trade_no,
                    'source_type' => $r->source_type ?? 'recharge',
                    'recharge_cents' => (int) $r->recharge_cents,
                    'rate_percent' => (float) $r->rate_percent,
                    'commission_cents' => (int) $r->commission_cents,
                    // 兼容旧客户端字段名
                    'reward_cents' => (int) $r->commission_cents,
                    'first_recharge_cents' => (int) $r->recharge_cents,
                    'clawed_cents' => (int) $r->clawed_cents,
                    'status' => $r->status,
                    'paid_at' => $r->paid_at ? (int) $r->paid_at : null,
                    'created_at' => $r->created_at ? (is_numeric($r->created_at) ? (int) $r->created_at : $r->created_at->timestamp) : null,
                    'reason' => $r->reason,
                ];
            })->values()->all();
    }
}
