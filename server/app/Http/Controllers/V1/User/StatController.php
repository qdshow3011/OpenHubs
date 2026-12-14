<?php

namespace App\Http\Controllers\V1\User;

use App\Http\Controllers\Controller;
use App\Http\Resources\TrafficLogResource;
use App\Models\StatUser;
use App\Models\StatUserServer;
use App\Services\ServerService;
use App\Services\UserServerTrafficService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * 个人中心 VPN 流量统计（方案八第 1、2 项）。
 *
 * 单一事实源：客户端上报的 v2_stat_user_server（用户×节点×日，
 * Asia/Shanghai 日切分，原始字节、无倍率折算）。按日期（vpnUsage /
 * getTrafficLog）与按节点（vpnUsageByNode）从同一张表、同一自然日
 * 区间聚合，同一区间日期合计恒等于节点合计；管理后台与扣费入账
 * 同源（见 VpnUsageController / TrafficBillingService）。
 *
 * 历史口径说明：2026-12-14 前按日期取节点侧上报 v2_stat_user
 * （只有自建节点大阪-01 有节点侧通道，上游节点全无），与按节点
 * 的客户端上报覆盖范围完全不同，同一账号近 5 天实测相差约 30 倍。
 * 节点侧数据保留在 legacy_node_side 字段作审计对照，不再进入
 * 展示合计与扣费。客户端未上报的日期/节点为 0，据实展示，
 * 不摊派、不回补。
 */
class StatController extends Controller
{
    public function getTrafficLog(Request $request)
    {
        $startDate = now()->startOfMonth()->timestamp;
        $records = StatUserServer::query()
            ->where('user_id', $request->user()->id)
            ->where('record_at', '>=', $startDate)
            ->selectRaw('user_id, record_at, SUM(u) as u, SUM(d) as d, 1.0 as server_rate')
            ->groupBy('user_id', 'record_at')
            ->orderBy('record_at', 'DESC')
            ->get();

        $data = TrafficLogResource::collection(collect($records));
        return $this->success($data);
    }

    /**
     * 本人 VPN 用量统计（个人中心“我的流量”页、客户端账号页）。
     * 只返回登录用户自己的数据；口径：客户端上报 v2_stat_user_server，
     * 区间按自然日对齐（7d/30d 含今日共 7/30 个自然日），与
     * vpnUsageByNode 同区间合计恒等。cycle_used 为客户端上报累计，
     * quota 取 transfer_enable（0/空 = 不限量）。与 AI token 用量无关。
     */
    public function vpnUsage(Request $request)
    {
        $user = $request->user();
        $todayStart = strtotime('today');
        $monthStart = strtotime(date('Y-m-1'));
        $sum = fn (int $from) => UserServerTrafficService::userRangeTotal((int) $user->id, $from);
        $daily = UserServerTrafficService::dailySeries((int) $user->id, 30);
        $used = $sum(0);
        $quota = $user->transfer_enable ? (int) $user->transfer_enable : null;
        $groupName = $user->group_id ? \App\Models\ServerGroup::whereKey($user->group_id)->value('name') : null;
        return $this->success([
            'source' => 'client_report',
            'today' => $sum($todayStart),
            'month' => $sum($monthStart),
            'last7d' => $sum(UserServerTrafficService::rangeStart('7d')),
            'last30d' => $sum(UserServerTrafficService::rangeStart('30d')),
            'cycle_used' => $used,
            'quota' => $quota,
            'remaining' => $quota === null ? null : max(0, $quota - $used),
            'group_name' => $groupName,
            // 兼容旧字段名，内容已改权限组名（方案3第5/15项）
            'plan' => $groupName,
            'expired_at' => $user->expired_at ? (int) $user->expired_at : null,
            'daily' => $daily,
            // 审计对照：节点侧上报（仅自建节点）近 30 日合计，不进入上方口径
            'legacy_node_side' => [
                'last30d' => (int) StatUser::where('user_id', $user->id)
                    ->where('record_type', 'd')
                    ->where('record_at', '>=', UserServerTrafficService::rangeStart('30d'))
                    ->sum(DB::raw('u + d')),
                'note' => '节点侧上报仅覆盖自建节点，与客户端上报口径不同，不计入合计与扣费',
            ],
        ]);
    }

    /**
     * 本人按节点用量（个人中心“我的流量”页按节点分摊、客户端账号页）。
     * 与 vpnUsage 同源同区间：range 合计恒等于 vpnUsage 对应区间
     * （today/last7d/last30d；all 对应 cycle_used）。只列该用户可见
     * 节点；未上报节点 total 为 0 且 has_data=false，前端据实显示
     * “该节点暂无上报数据”。已摘组/不可见节点的历史上报计入
     * unattributed_total，保证合计勾稽不丢数。
     */
    public function vpnUsageByNode(Request $request)
    {
        $request->validate(['range' => 'nullable|in:today,7d,30d,all']);
        $range = $request->input('range', '7d');
        $from = UserServerTrafficService::rangeStart($range);
        $user = $request->user();
        $totals = UserServerTrafficService::userTotalsByServer((int) $user->id, $from);
        $servers = ServerService::getAvailableServers($user);
        $visibleIds = [];
        $list = collect($servers)->map(function ($server) use ($totals, &$visibleIds) {
            $visibleIds[(int) $server['id']] = true;
            $t = $totals[(int) $server['id']] ?? ['u' => 0, 'd' => 0, 'total' => 0];
            return [
                'id' => (int) $server['id'],
                'name' => $server['name'],
                'type' => $server['type'],
                'upload' => (int) $t['u'],
                'download' => (int) $t['d'],
                'total' => (int) $t['total'],
                'has_data' => ((int) $t['total']) > 0,
            ];
        })->sortByDesc('total')->values();
        $unattributed = 0;
        foreach ($totals as $serverId => $t) {
            if (!isset($visibleIds[(int) $serverId])) {
                $unattributed += (int) $t['total'];
            }
        }
        return $this->success([
            'source' => 'client_report',
            'range' => $range,
            'total' => (int) $list->sum('total') + $unattributed,
            'unattributed_total' => $unattributed,
            'reported_nodes' => (int) $list->where('has_data', true)->count(),
            'nodes' => $list,
        ]);
    }
}
