<?php

namespace App\Http\Controllers\V2\Admin;

use App\Http\Controllers\Controller;
use App\Models\InviteCommission;
use App\Models\InviteReward;
use App\Models\PriceChangeLog;
use App\Models\TrafficBillingLog;
use App\Models\User;
use App\Services\Ai\ModelRankingService;
use App\Services\BalanceService;
use App\Services\Billing\PlanMigrationService;
use App\Services\Billing\PricingService;
use Illuminate\Http\Request;

/**
 * 余额制管理后台（方案 6.5/7/8）：价格参数、榜单抓取、邀请返佣流水与冻结、
 * 流量扣费流水、存量迁移对账（只读报告；执行走命令行并先备份）。
 */
class BillingController extends Controller
{
    public function pricing()
    {
        return $this->success([
            'params' => PricingService::all(),
            'labels' => collect(PricingService::PARAMS)->map(fn ($v, $k) => [
                'param' => $k, 'label' => $v[1], 'unit' => $v[2],
            ])->values(),
            'ranking_fail_streak' => (int) admin_setting('pricing_ranking_fail_streak', 0),
            'ranking_last_ok_at' => admin_setting('pricing_ranking_last_ok_at') ? (int) admin_setting('pricing_ranking_last_ok_at') : null,
        ]);
    }

    /** 改价：即时生效 + 变更日志 + 当日合并调价公告（billing_mode 不在此翻转） */
    public function savePricing(Request $request)
    {
        $values = $request->input('params', []);
        if (!is_array($values)) {
            return $this->fail([422, 'params 须为对象']);
        }
        unset($values['billing_mode']);
        $changes = PricingService::update($values, $request->user()->id ?? null);
        return $this->success(['changes' => $changes, 'params' => PricingService::all()]);
    }

    public function priceChangeLogs(Request $request)
    {
        $page = max(1, (int) $request->input('page', 1));
        $perPage = min(100, max(1, (int) $request->input('per_page', 50)));
        $query = PriceChangeLog::orderByDesc('id');
        $total = (clone $query)->count();
        return $this->success([
            'logs' => $query->forPage($page, $perPage)->get(),
            'total' => $total,
        ]);
    }

    /** 手动触发榜单抓取（方案 4.2） */
    public function syncRanking()
    {
        try {
            $result = app(ModelRankingService::class)->fetchAndApply();
            return $this->success($result + ['ranking' => ModelRankingService::current()]);
        } catch (\Throwable $e) {
            return $this->fail([502, $e->getMessage()]);
        }
    }

    public function ranking()
    {
        return $this->success(ModelRankingService::current() + [
            'fail_streak' => (int) admin_setting('pricing_ranking_fail_streak', 0),
        ]);
    }

    /** 邀请返佣流水（方案3第12项：逐笔；旧固定奖励存量单列 legacy） */
    public function inviteRewards(Request $request)
    {
        $page = max(1, (int) $request->input('page', 1));
        $perPage = min(100, max(1, (int) $request->input('per_page', 50)));
        $query = InviteCommission::orderByDesc('id');
        if ($request->input('status')) {
            $query->where('status', $request->input('status'));
        }
        $total = (clone $query)->count();
        $rows = $query->forPage($page, $perPage)->get()->map(fn (InviteCommission $r) => [
            'id' => $r->id,
            'inviter_id' => (int) $r->inviter_id,
            'inviter_email' => User::whereKey($r->inviter_id)->value('email'),
            'invitee_id' => (int) $r->invitee_id,
            'invitee_email' => User::whereKey($r->invitee_id)->value('email'),
            'recharge_trade_no' => $r->recharge_trade_no,
            'source_type' => $r->source_type ?? 'recharge',
            'recharge_cents' => (int) $r->recharge_cents,
            'rate_percent' => (float) $r->rate_percent,
            'commission_cents' => (int) $r->commission_cents,
            'reward_cents' => (int) $r->commission_cents,
            'clawed_cents' => (int) $r->clawed_cents,
            'status' => $r->status,
            'paid_at' => $r->paid_at ? (int) $r->paid_at : null,
            'reason' => $r->reason,
        ]);
        return $this->success([
            'rewards' => $rows,
            'commissions' => $rows,
            'total' => $total,
            'commission_rate_percent' => \App\Services\Billing\InviteRewardService::ratePercent(),
            'legacy_total' => InviteReward::count(),
        ]);
    }

    /** 冻结/解冻单个用户返佣资格（方案3第12项） */
    public function freezeInviteReward(Request $request)
    {
        $request->validate([
            'user_id' => 'required|integer',
            'frozen' => 'required|boolean',
        ]);
        $user = User::findOrFail($request->input('user_id'));
        $user->invite_reward_frozen = (bool) $request->input('frozen');
        $user->save();
        return $this->success(['user_id' => $user->id, 'frozen' => (bool) $user->invite_reward_frozen]);
    }

    /** 流量扣费流水（按日/按用户） */
    public function trafficBillingLogs(Request $request)
    {
        $page = max(1, (int) $request->input('page', 1));
        $perPage = min(100, max(1, (int) $request->input('per_page', 50)));
        $query = TrafficBillingLog::orderByDesc('bill_date')->orderByDesc('id');
        if ($request->input('user_id')) {
            $query->where('user_id', (int) $request->input('user_id'));
        }
        if ($request->input('bill_date')) {
            $query->where('bill_date', $request->input('bill_date'));
        }
        $total = (clone $query)->count();
        return $this->success(['logs' => $query->forPage($page, $perPage)->get(), 'total' => $total]);
    }

    /** 存量迁移对账报告（只读，不执行；执行走 besthubs:migrate-to-balance 并先备份 DB） */
    public function migrationReport()
    {
        return $this->success(PlanMigrationService::report() + [
            'reconcile' => PlanMigrationService::reconcile(),
            'billing_mode' => PricingService::get('billing_mode'),
        ]);
    }

    /** 软件年费订单流水（方案四第17项） */
    public function annualFeeOrders(Request $request)
    {
        $page = max(1, (int) $request->input('page', 1));
        $perPage = min(100, max(1, (int) $request->input('per_page', 50)));
        $query = \App\Models\AnnualFeeOrder::orderByDesc('id');
        if ($request->input('user_id')) {
            $query->where('user_id', (int) $request->input('user_id'));
        }
        $total = (clone $query)->count();
        return $this->success(['orders' => $query->forPage($page, $perPage)->get(), 'total' => $total]);
    }

    /**
     * 存量用户赠送一年软件年费（拟定过渡）：默认演练，
     * 传 execute=1 才真正执行；同批次幂等（见 AnnualFeeService）。
     */
    public function grantAnnualFeeExisting(Request $request)
    {
        $request->validate([
            'execute' => 'nullable|boolean',
            // 单一档位，旧 plan 参数兼容忽略
            'plan' => 'nullable|string',
            'batch' => 'nullable|string|max:64',
        ]);
        $result = \App\Services\Billing\AnnualFeeService::grantExistingUsersOneYear(
            !$request->boolean('execute'),
            $request->input('batch', 'existing-users-1y'));
        return $this->success($result);
    }

    /** 充值退款登记：扣回余额 + 邀请返佣扣回 */
    public function refundRecharge(Request $request)
    {
        $request->validate([
            'trade_no' => 'required|string|max:64',
            'refund_cents' => 'nullable|integer|min:1',
        ]);
        $ok = BalanceService::markRefunded($request->input('trade_no'),
            $request->input('refund_cents') ? (int) $request->input('refund_cents') : null);
        if (!$ok) {
            return $this->fail([400, '充值单不存在、未支付或已退款']);
        }
        return $this->success(true);
    }
}
