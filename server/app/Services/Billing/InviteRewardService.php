<?php

namespace App\Services\Billing;

use App\Models\InviteCode;
use App\Models\InviteReward;
use App\Models\RechargeOrder;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Schema;

/**
 * 邀请奖励（方案第 8 节）：专属永久邀请码/链接，注册可选填；
 * 被邀请人首充 ≥¥100 到账后邀请人得 ¥100 入余额，每人一次、不设上限；
 * 自邀（同设备/同支付账户）不奖，退款扣回（可记负额），后台可冻结资格。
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

    /** 注册成功后登记待奖励记录（首充达标才发） */
    public static function recordRegistration(User $invitee, ?string $codeUsed): void
    {
        if (!Schema::hasTable('v2_invite_reward') || empty($invitee->invite_user_id)) {
            return;
        }
        if ((int) $invitee->invite_user_id === (int) $invitee->id) {
            return;
        }
        InviteReward::firstOrCreate(
            ['invitee_id' => $invitee->id],
            [
                'inviter_id' => (int) $invitee->invite_user_id,
                'invite_code' => $codeUsed,
                'status' => InviteReward::STATUS_PENDING,
                'reward_cents' => (int) PricingService::get('invite_reward_cents'),
            ]
        );
    }

    /**
     * 被邀请人充值到账时调用：仅首充判定，首充 < 门槛不发且不追溯。
     * $isFirstRecharge 由调用方按 first_recharge_at 是否为空判定。
     */
    public static function onRechargePaid(User $invitee, RechargeOrder $order, bool $isFirstRecharge): void
    {
        if (!Schema::hasTable('v2_invite_reward')) {
            return;
        }
        $reward = InviteReward::where('invitee_id', $invitee->id)->first();
        if (!$reward || $reward->status !== InviteReward::STATUS_PENDING) {
            return;
        }
        if (!$isFirstRecharge) {
            return; // 首充已判定过（不足额），之后补充不追溯
        }
        $reward->first_recharge_cents = (int) $order->amount;
        $reward->first_recharge_at = time();
        $min = (int) PricingService::get('invite_first_recharge_min_cents');
        if ((int) $order->amount < $min) {
            $reward->status = InviteReward::STATUS_REJECTED;
            $reward->reason = '首充不足 ¥' . ($min / 100) . '，不发邀请奖励';
            $reward->save();
            return;
        }
        $inviter = User::find($reward->inviter_id);
        if (!$inviter) {
            $reward->status = InviteReward::STATUS_REJECTED;
            $reward->reason = '邀请人不存在';
            $reward->save();
            return;
        }
        // 防刷：自邀同设备
        if (!empty($invitee->register_device_id) && !empty($inviter->register_device_id)
            && $invitee->register_device_id === $inviter->register_device_id) {
            $reward->status = InviteReward::STATUS_REJECTED;
            $reward->reason = '自邀（同设备），不发奖励';
            $reward->save();
            return;
        }
        if (!empty($inviter->invite_reward_frozen)) {
            $reward->status = InviteReward::STATUS_FROZEN;
            $reward->reason = '邀请人奖励资格已被冻结';
            $reward->save();
            return;
        }
        DB::transaction(function () use ($reward, $inviter) {
            $amount = (int) PricingService::get('invite_reward_cents');
            $reward->reward_cents = $amount;
            $reward->status = InviteReward::STATUS_PAID;
            $reward->paid_at = time();
            $reward->save();
            WalletService::apply((int) $inviter->id, $amount, WalletService::TYPE_INVITE_REWARD,
                'invite:' . $reward->invitee_id, '邀请奖励（被邀请人首充达标）',
                ['invitee_id' => (int) $reward->invitee_id]);
        });
        Log::info('invite reward paid', ['inviter_id' => $reward->inviter_id, 'invitee_id' => $reward->invitee_id]);
    }

    /** 被邀请人首充退款/拒付：已发奖励从邀请人余额扣回（可记负额） */
    public static function clawbackForRefund(User $invitee, string $reason = '被邀请人首充退款'): bool
    {
        if (!Schema::hasTable('v2_invite_reward')) {
            return false;
        }
        $reward = InviteReward::where('invitee_id', $invitee->id)
            ->where('status', InviteReward::STATUS_PAID)->first();
        if (!$reward) {
            return false;
        }
        DB::transaction(function () use ($reward, $reason) {
            $reward->status = InviteReward::STATUS_CLAWED_BACK;
            $reward->reason = $reason;
            $reward->save();
            WalletService::apply((int) $reward->inviter_id, -(int) $reward->reward_cents,
                WalletService::TYPE_INVITE_CLAWBACK, 'invite:' . $reward->invitee_id,
                '邀请奖励扣回（' . $reason . '）', ['invitee_id' => (int) $reward->invitee_id]);
        });
        return true;
    }

    /** 邀请人视角记录 */
    public static function recordsFor(int $inviterId): array
    {
        if (!Schema::hasTable('v2_invite_reward')) {
            return [];
        }
        return InviteReward::where('inviter_id', $inviterId)->orderByDesc('id')->get()
            ->map(function (InviteReward $r) {
                $invitee = User::find($r->invitee_id);
                return [
                    'id' => $r->id,
                    'invitee_id' => (int) $r->invitee_id,
                    'invitee_email' => $invitee?->email,
                    'registered_at' => $invitee?->created_at ? (is_numeric($invitee->created_at) ? (int) $invitee->created_at : $invitee->created_at->timestamp) : null,
                    'first_recharge_cents' => $r->first_recharge_cents !== null ? (int) $r->first_recharge_cents : null,
                    'first_recharge_at' => $r->first_recharge_at ? (int) $r->first_recharge_at : null,
                    'reward_cents' => (int) $r->reward_cents,
                    'status' => $r->status,
                    'paid_at' => $r->paid_at ? (int) $r->paid_at : null,
                    'reason' => $r->reason,
                ];
            })->values()->all();
    }
}
