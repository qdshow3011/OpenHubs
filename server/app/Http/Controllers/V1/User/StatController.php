<?php

namespace App\Http\Controllers\V1\User;

use App\Http\Controllers\Controller;
use App\Http\Resources\TrafficLogResource;
use App\Models\StatUser;
use App\Services\ServerService;
use App\Services\StatisticalService;
use App\Services\UserServerTrafficService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class StatController extends Controller
{
    public function getTrafficLog(Request $request)
    {
        $startDate = now()->startOfMonth()->timestamp;
        $records = StatUser::query()
            ->where('user_id', $request->user()->id)
            ->where('record_at', '>=', $startDate)
            ->orderBy('record_at', 'DESC')
            ->get();

        $data = TrafficLogResource::collection(collect($records));
        return $this->success($data);
    }

    /**
     * 本人 VPN 用量统计（个人中心“我的流量”页）。
     * 只返回登录用户自己的数据；口径：v2_stat_user 日汇总（节点流量上报写入），
     * 本周期已用取 v2_user.u/d 累计，套餐总量取 transfer_enable（0/空 = 不限量）。
     * 与 AI 的 token 用量无关。
     * 注意：服务端按“用户×日”和“节点×日”分别记账，未记录“某用户在某节点
     * 用了多少”，故本接口不提供按节点分摊——前端据实说明，不编造分摊数。
     */
    public function vpnUsage(Request $request)
    {
        $user = $request->user();
        $todayStart = strtotime('today');
        $monthStart = strtotime(date('Y-m-1'));
        $sum = function (int $from) use ($user) {
            return (int) StatUser::where('user_id', $user->id)
                ->where('record_at', '>=', $from)
                ->sum(DB::raw('u + d'));
        };
        $dailyStart = strtotime(date('Y-m-d', strtotime('-29 days')));
        $rows = StatUser::where('user_id', $user->id)
            ->where('record_at', '>=', $dailyStart)
            ->selectRaw('record_at, SUM(u) as u, SUM(d) as d, SUM(u + d) as total')
            ->groupBy('record_at')->orderBy('record_at')->get()
            ->keyBy(function ($r) {
                return date('Y-m-d', (int) $r->record_at);
            });
        $daily = [];
        for ($i = 29; $i >= 0; $i--) {
            $date = date('Y-m-d', strtotime("-{$i} days"));
            $daily[] = [
                'date' => $date,
                'u' => (int) ($rows[$date]->u ?? 0),
                'd' => (int) ($rows[$date]->d ?? 0),
                'total' => (int) ($rows[$date]->total ?? 0),
            ];
        }
        $used = (int) (($user->u ?? 0) + ($user->d ?? 0));
        $quota = $user->transfer_enable ? (int) $user->transfer_enable : null;
        return $this->success([
            'today' => $sum($todayStart),
            'month' => $sum($monthStart),
            'last7d' => $sum(time() - 7 * 86400),
            'last30d' => $sum(time() - 30 * 86400),
            'cycle_used' => $used,
            'quota' => $quota,
            'remaining' => $quota === null ? null : max(0, $quota - $used),
            'group_name' => $user->group_id ? \App\Models\ServerGroup::whereKey($user->group_id)->value('name') : null,
            // 兼容旧字段名，内容已改权限组名（方案3第5/15项）
            'plan' => $user->group_id ? \App\Models\ServerGroup::whereKey($user->group_id)->value('name') : null,
            'expired_at' => $user->expired_at ? (int) $user->expired_at : null,
            'daily' => $daily,
        ]);
    }

    /**
     * 本人按节点用量（个人中心“我的流量”页按节点分摊、客户端账号页用量统计）。
     * 只返回登录用户自己的数据，且只列该用户可见的节点。
     * 口径：客户端上报的 v2_stat_user_server（用户×节点×日）；节点侧上报的
     * v2_stat_server 是全站汇总、无法分到个人，故不在此出现。
     * 旧版客户端没有上报时，对应节点 total 为 0 且 has_data=false，前端据实
     * 显示“该节点暂无上报数据”，绝不把全站流量摊派到各节点上。
     */
    public function vpnUsageByNode(Request $request)
    {
        $request->validate(['range' => 'nullable|in:today,7d,30d,all']);
        $range = $request->input('range', '7d');
        $from = match ($range) {
            'today' => strtotime('today'),
            '7d' => time() - 7 * 86400,
            '30d' => time() - 30 * 86400,
            default => 0,
        };
        $user = $request->user();
        $totals = UserServerTrafficService::userTotalsByServer((int) $user->id, $from);
        $servers = ServerService::getAvailableServers($user);
        $list = collect($servers)->map(function ($server) use ($totals) {
            $t = $totals[(int) $server['id']] ?? ['u' => 0, 'd' => 0, 'total' => 0];
            return [
                'id' => (int) $server['id'],
                'name' => $server['name'],
                'type' => $server['type'],
                'upload' => (int) $t['u'],
                'download' => (int) $t['d'],
                'total' => (int) $t['total'],
                // 该节点在区间内是否有任何客户端上报数据
                'has_data' => ((int) $t['total']) > 0,
            ];
        })->sortByDesc('total')->values();
        return $this->success([
            'range' => $range,
            'total' => (int) $list->sum('total'),
            'reported_nodes' => (int) $list->where('has_data', true)->count(),
            'nodes' => $list,
        ]);
    }
}
