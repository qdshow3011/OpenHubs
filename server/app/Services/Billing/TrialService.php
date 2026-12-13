<?php

namespace App\Services\Billing;

use App\Models\User;
use Illuminate\Support\Facades\Schema;

/**
 * 免费试用（方案第 9 节）：新用户注册自动开通 10GB / 7 天，仅 VPN 不含 Token；
 * 同邮箱、同设备只开一次；充值到账即结束试用转余额制，剩余试用流量作废；
 * 试用期仅标准节点（倍率 ≤1）可用。
 */
class TrialService
{
    public static function grantOnRegister(User $user, ?string $deviceId = null): bool
    {
        if (!PricingService::isBalanceMode() || !Schema::hasColumn('v2_user', 'trial_status')) {
            return false;
        }
        if (($user->trial_status ?? 'none') !== 'none') {
            return false;
        }
        // 同设备重复注册不开通第二次（邮箱唯一性由注册本身保证）
        if ($deviceId !== null && $deviceId !== ''
            && User::where('register_device_id', $deviceId)->where('id', '!=', $user->id)
                ->where('trial_status', '!=', 'none')->exists()) {
            return false;
        }
        $now = time();
        $user->trial_status = 'active';
        $user->trial_started_at = $now;
        $user->trial_expires_at = $now + (int) PricingService::get('trial_days') * 86400;
        $user->trial_traffic_bytes = (int) PricingService::get('trial_traffic_gb') * 1073741824;
        $user->trial_used_bytes = 0;
        if ($deviceId) {
            $user->register_device_id = $deviceId;
        }
        $user->save();
        return true;
    }

    public static function isActive(User $user): bool
    {
        return ($user->trial_status ?? 'none') === 'active'
            && ($user->trial_expires_at === null || (int) $user->trial_expires_at > time())
            && (int) ($user->trial_used_bytes ?? 0) < (int) ($user->trial_traffic_bytes ?? 0);
    }

    /** 试用已过期/耗尽时落状态（惰性结算，读状态时调用） */
    public static function refreshStatus(User $user): User
    {
        if (($user->trial_status ?? 'none') === 'active' && !self::isActive($user)) {
            $user->trial_status = 'ended';
            $user->save();
        }
        return $user;
    }

    /** 充值到账：结束试用转余额制，剩余试用流量作废 */
    public static function endOnRecharge(User $user): void
    {
        if (in_array($user->trial_status ?? 'none', ['active', 'ended'], true)) {
            $user->trial_status = 'converted';
            $user->save();
        }
    }

    /** 是否只能用试用（余额 ≤0 且试用中）：节点限标准倍率、Token 锁定 */
    public static function isTrialOnly(User $user): bool
    {
        return PricingService::isBalanceMode() && (int) $user->balance <= 0 && self::isActive($user);
    }

    public static function statusArray(User $user): array
    {
        self::refreshStatus($user);
        $total = (int) ($user->trial_traffic_bytes ?? 0);
        $used = (int) ($user->trial_used_bytes ?? 0);
        $expires = $user->trial_expires_at ? (int) $user->trial_expires_at : null;
        return [
            'status' => $user->trial_status ?? 'none',
            'active' => self::isActive($user),
            'traffic_total_bytes' => $total,
            'traffic_used_bytes' => $used,
            'traffic_remaining_bytes' => max(0, $total - $used),
            'started_at' => $user->trial_started_at ? (int) $user->trial_started_at : null,
            'expires_at' => $expires,
            'days_remaining' => $expires ? max(0, (int) ceil(($expires - time()) / 86400)) : null,
            'vpn_only' => true,
        ];
    }
}
