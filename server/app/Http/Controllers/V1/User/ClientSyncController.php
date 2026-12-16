<?php

namespace App\Http\Controllers\V1\User;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\Ai\ModelRankingService;
use App\Services\Billing\NoticeService;
use App\Services\Billing\PricingService;
use App\Services\Billing\TrialService;
use App\Services\Billing\WalletService;
use Illuminate\Http\Request;

/**
 * 客户端启动同步（方案 4.3/7）：一次拉取模型榜单（精选16）+ 价格参数，
 * 登录态附带余额/试用/未读公告。同步失败客户端沿用本地缓存，不阻塞启动。
 */
class ClientSyncController extends Controller
{
    public function sync(Request $request)
    {
        $user = User::findOrFail($request->user()->id);
        return $this->success([
            'billing_mode' => PricingService::get('billing_mode'),
            'pricing' => PricingService::all(),
            'ranking' => ModelRankingService::current(),
            'balance_cents' => (int) $user->balance,
            'warn_level' => WalletService::warnLevel($user),
            'today_spend' => WalletService::todaySpend($user->id),
            'trial' => TrialService::statusArray($user),
            'annual_fee' => \App\Services\Billing\AnnualFeeService::statusArray($user),
            'notices_unread' => NoticeService::unreadCount($user->id),
            'server_time' => time(),
        ]);
    }

    /** 未登录同步（注册/登录页展示价格与榜单） */
    public function guestSync(Request $request)
    {
        return $this->success([
            'billing_mode' => PricingService::get('billing_mode'),
            'pricing' => PricingService::all(),
            'ranking' => ModelRankingService::current(),
            'server_time' => time(),
        ]);
    }
}
