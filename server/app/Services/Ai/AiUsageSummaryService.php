<?php

namespace App\Services\Ai;

use App\Models\AiModel;
use App\Models\AiUsage;
use App\Models\User;
use Carbon\Carbon;

/**
 * AI用量聚合（v0.1.20 设计 3.7）：供客户端 AI用量图表页与个人中心共用。
 * 只统计已结算（settled）用量；来源按 ai_key_id 区分——为空是客户端内置对话，
 * 非空是虚拟密钥接入（与网关落账口径一致）。
 */
class AiUsageSummaryService
{
    public function __construct(private AiEntitlementService $entitlements)
    {
    }

    public function summary(User $user, int $days = 30): array
    {
        $days = max(1, min(90, $days));
        $today = Carbon::now()->startOfDay();
        $from = $today->copy()->subDays($days - 1);

        $base = fn () => AiUsage::where('user_id', $user->id)
            ->where('status', 'settled')
            ->where('created_at', '>=', $from);

        // 按日（零填充，图表直接可用）
        $dailyRows = $base()
            ->selectRaw('DATE(created_at) as day, SUM(cost_cents) as cost_cents, COUNT(*) as requests, SUM(prompt_tokens) as prompt_tokens, SUM(completion_tokens) as completion_tokens')
            ->groupBy('day')->get()->keyBy('day');
        $daily = [];
        for ($i = 0; $i < $days; $i++) {
            $date = $from->copy()->addDays($i);
            $row = $dailyRows[$date->format('Y-m-d')] ?? null;
            $daily[] = [
                'date' => $date->format('Y-m-d'),
                'cost_cents' => (int) ($row->cost_cents ?? 0),
                'requests' => (int) ($row->requests ?? 0),
                'prompt_tokens' => (int) ($row->prompt_tokens ?? 0),
                'completion_tokens' => (int) ($row->completion_tokens ?? 0),
                'total_tokens' => (int) ($row->prompt_tokens ?? 0) + (int) ($row->completion_tokens ?? 0),
            ];
        }

        $totalCost = (int) $base()->sum('cost_cents');

        // 按模型
        $modelNames = AiModel::pluck('name', 'model_id');
        $byModel = $base()
            ->selectRaw('model_id, SUM(cost_cents) as cost_cents, COUNT(*) as requests, SUM(prompt_tokens) as prompt_tokens, SUM(completion_tokens) as completion_tokens')
            ->groupBy('model_id')->orderByDesc('cost_cents')->get()
            ->map(fn ($row) => [
                'model_id' => $row->model_id,
                'name' => $modelNames[$row->model_id] ?? $row->model_id,
                'cost_cents' => (int) $row->cost_cents,
                'requests' => (int) $row->requests,
                'prompt_tokens' => (int) $row->prompt_tokens,
                'completion_tokens' => (int) $row->completion_tokens,
                'total_tokens' => (int) $row->prompt_tokens + (int) $row->completion_tokens,
                'share_percent' => $totalCost > 0 ? round((int) $row->cost_cents / $totalCost * 100, 1) : 0.0,
            ])->all();

        // 按来源：客户端对话 vs 虚拟密钥
        $sourceRows = $base()
            ->selectRaw("CASE WHEN ai_key_id IS NULL THEN 'chat' ELSE 'api_key' END as source, SUM(cost_cents) as cost_cents, COUNT(*) as requests, SUM(prompt_tokens) as prompt_tokens, SUM(completion_tokens) as completion_tokens")
            ->groupBy('source')->get()->keyBy('source');
        $bySource = [];
        foreach (['chat' => '客户端对话', 'api_key' => '虚拟密钥'] as $source => $label) {
            $row = $sourceRows[$source] ?? null;
            $bySource[] = [
                'source' => $source,
                'label' => $label,
                'cost_cents' => (int) ($row->cost_cents ?? 0),
                'requests' => (int) ($row->requests ?? 0),
                'prompt_tokens' => (int) ($row->prompt_tokens ?? 0),
                'completion_tokens' => (int) ($row->completion_tokens ?? 0),
                'total_tokens' => (int) ($row->prompt_tokens ?? 0) + (int) ($row->completion_tokens ?? 0),
                'share_percent' => $totalCost > 0 ? round((int) ($row->cost_cents ?? 0) / $totalCost * 100, 1) : 0.0,
            ];
        }

        // 额度总览（含超额包与 80%/95% 提醒档）
        $entitlement = $this->entitlements->overview($user);
        $quotaTotal = (int) $entitlement['quota_cents'] + (int) $entitlement['addon_cents'];
        $quotaUsed = (int) $entitlement['used_cents'] + (int) $entitlement['addon_used_cents'];
        $remaining = (int) $entitlement['available_cents'];
        $usedPercent = $quotaTotal > 0 ? round($quotaUsed / $quotaTotal * 100, 1) : 0.0;
        $quota = [
            'active' => (bool) $entitlement['active'],
            'plan_name' => $entitlement['plan_name'],
            'quota_cents' => (int) $entitlement['quota_cents'],
            'used_cents' => (int) $entitlement['used_cents'],
            'reserved_cents' => (int) $entitlement['reserved_cny_cents'],
            'total_cents' => $quotaTotal,
            'total_used_cents' => $quotaUsed,
            'remaining_cents' => $remaining,
            'used_percent' => $usedPercent,
            'alert_level' => $usedPercent >= 95 ? 'critical' : ($usedPercent >= 80 ? 'warning' : 'normal'),
            'period_end' => $entitlement['period_end'],
            'addon' => [
                'total_cents' => (int) $entitlement['addon_cents'],
                'used_cents' => (int) $entitlement['addon_used_cents'],
                'remaining_cents' => max(0, (int) $entitlement['addon_cents'] - (int) $entitlement['addon_used_cents']),
                'expires_at' => $entitlement['addon_expires_at'],
            ],
        ];

        // 预测：近 7 日均耗（含今天，零填充）估算剩余可用天数
        $last7 = array_slice($daily, -7);
        $last7Cost = array_sum(array_column($last7, 'cost_cents'));
        $avgDaily = $last7 ? (int) round($last7Cost / count($last7)) : 0;
        $estimatedDays = $avgDaily > 0 ? (int) floor($remaining / $avgDaily) : null;
        $forecast = [
            'last7_cost_cents' => $last7Cost,
            'avg_daily_cost_cents' => $avgDaily,
            'remaining_cents' => $remaining,
            'estimated_days' => $estimatedDays,
            'estimated_exhaust_date' => $estimatedDays !== null
                ? $today->copy()->addDays($estimatedDays)->format('Y-m-d')
                : null,
        ];

        // 本月 vs 上月（同期对比 + 上月整月）
        $monthStart = Carbon::now()->startOfMonth();
        $lastMonthStart = $monthStart->copy()->subMonth();
        $lastMonthSameEnd = $lastMonthStart->copy()
            ->addDays(min(Carbon::now()->day, $lastMonthStart->daysInMonth) - 1)
            ->endOfDay();
        $monthAgg = fn (Carbon $start, ?Carbon $end = null) => AiUsage::where('user_id', $user->id)
            ->where('status', 'settled')->where('created_at', '>=', $start)
            ->when($end, fn ($q) => $q->where('created_at', '<=', $end));
        $aggArray = function ($query) {
            $row = $query->selectRaw('SUM(cost_cents) as cost_cents, COUNT(*) as requests, SUM(prompt_tokens) as prompt_tokens, SUM(completion_tokens) as completion_tokens')->first();
            return [
                'cost_cents' => (int) ($row->cost_cents ?? 0),
                'requests' => (int) ($row->requests ?? 0),
                'prompt_tokens' => (int) ($row->prompt_tokens ?? 0),
                'completion_tokens' => (int) ($row->completion_tokens ?? 0),
                'total_tokens' => (int) ($row->prompt_tokens ?? 0) + (int) ($row->completion_tokens ?? 0),
            ];
        };
        $thisMonth = $aggArray($monthAgg($monthStart));
        $lastMonthSame = $aggArray($monthAgg($lastMonthStart, $lastMonthSameEnd));
        $lastMonthTotal = $aggArray($monthAgg($lastMonthStart, $monthStart->copy()->subSecond()));
        $monthCompare = [
            'this_month' => array_merge(['month' => $monthStart->format('Y-m')], $thisMonth),
            'last_month_same_period' => array_merge(['month' => $lastMonthStart->format('Y-m')], $lastMonthSame),
            'last_month_total' => array_merge(['month' => $lastMonthStart->format('Y-m')], $lastMonthTotal),
            'change_percent' => $lastMonthSame['cost_cents'] > 0
                ? round(($thisMonth['cost_cents'] - $lastMonthSame['cost_cents']) / $lastMonthSame['cost_cents'] * 100, 1)
                : null,
        ];

        return [
            'days' => $days,
            'from' => $from->format('Y-m-d'),
            'to' => $today->format('Y-m-d'),
            'quota' => $quota,
            'totals' => [
                'cost_cents' => $totalCost,
                'requests' => (int) $base()->count(),
                'prompt_tokens' => (int) $base()->sum('prompt_tokens'),
                'completion_tokens' => (int) $base()->sum('completion_tokens'),
            ],
            'daily' => $daily,
            'by_model' => $byModel,
            'by_source' => $bySource,
            'forecast' => $forecast,
            'month_compare' => $monthCompare,
        ];
    }
}
