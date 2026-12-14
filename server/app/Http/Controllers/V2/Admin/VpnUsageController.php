<?php

namespace App\Http\Controllers\V2\Admin;

use App\Http\Controllers\Controller;
use App\Models\Server;
use App\Models\StatServer;
use App\Models\StatUserServer;
use App\Models\User;
use App\Services\UserServerTrafficService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * VPN 用量统计（管理后台“用量统计”页，方案八第 1、2 项）。
 * 单独成控制器：不依赖 StatisticalService（其构造器直连 Redis，本地无
 * Redis 时会让整个控制器 500；本页的聚合全部是 SQL，不需要它）。
 * 单一事实源：客户端上报 v2_stat_user_server（用户×节点×日，
 * Asia/Shanghai 日切分，原始字节无倍率折算）。总览、按日、按节点、
 * 按用户与个人中心（V1 StatController）、扣费入账
 * （TrafficBillingService）同源同区间（自然日对齐：7d/30d 含今日
 * 共 7/30 个自然日），日期合计恒等于节点合计恒等于用户合计。
 * 节点侧上报（v2_stat_server / v2_stat_user，只有自建节点大阪-01
 * 有节点侧通道）降为审计对照列 node_report_*，不进入任何合计——
 * 两源覆盖节点完全不同正是 2026-12-14 实测“按日期与按节点相差
 * 约 30 倍”的根因。客户端未上报的节点/用户为 0，前端据实显示
 * “暂无上报数据”，不摊派。与 AI token 用量完全无关。
 */
class VpnUsageController extends Controller
{
    /** VPN 用量统计总览（客户端上报口径，与个人中心同源）。 */
    public function vpnUsageOverview()
    {
        $now = time();
        $monthStart = strtotime(date('Y-m-1'));
        $sumRange = function (int $from) {
            $t = UserServerTrafficService::rangeTotals($from);
            return ['upload' => $t['u'], 'download' => $t['d'], 'total' => $t['total']];
        };
        $onlineNodes = Server::all()->filter(fn ($server) => !!$server->is_online)->count();
        return [
            'data' => [
                'source' => 'client_report',
                'today' => $sumRange(UserServerTrafficService::rangeStart('today')),
                'last7d' => $sumRange(UserServerTrafficService::rangeStart('7d')),
                'last30d' => $sumRange(UserServerTrafficService::rangeStart('30d')),
                'month' => $sumRange($monthStart),
                'total' => $sumRange(0),
                'online_nodes' => $onlineNodes,
                'total_nodes' => Server::count(),
                'online_users' => User::where('t', '>=', $now - 600)->count(),
                'total_users' => User::count(),
                'stat_since' => StatUserServer::min('record_at'),
                // 审计对照：节点侧上报累计（仅自建节点），不进入上方口径
                'legacy_node_side_total' => (int) StatServer::sum(DB::raw('u + d')),
            ],
        ];
    }

    private function vpnUsageRangeStart(string $range): int
    {
        return UserServerTrafficService::rangeStart($range);
    }

    /**
     * 按节点统计：区间/今日/近7日/近30日/累计均取客户端上报；
     * node_report_range_total 为节点侧审计对照（仅自建节点有值），
     * client_* 为兼容旧前端的同值字段。source: client=有客户端
     * 上报，node_only_legacy=仅节点侧有数（未计入合计），none=均无。
     */
    public function vpnUsageNodes(Request $request)
    {
        $request->validate([
            'range' => 'nullable|in:today,7d,30d,all',
            'search' => 'nullable|string|max:100',
            'pageSize' => 'nullable|integer|min:1|max:1000',
        ]);
        $range = $request->input('range', '7d');
        $from = $this->vpnUsageRangeStart($range);
        $byDay = function (int $start) {
            return collect(UserServerTrafficService::totalsByServer($start))
                ->map(fn ($t) => $t['total'])->all();
        };
        $sums = $byDay($from);
        $todaySums = $byDay($this->vpnUsageRangeStart('today'));
        $d7Sums = $byDay($this->vpnUsageRangeStart('7d'));
        $d30Sums = $byDay($this->vpnUsageRangeStart('30d'));
        $cumSums = $byDay(0);
        // 节点侧审计对照（区间内 v2_stat_server 合计）
        $nodeReport = StatServer::selectRaw('server_id, SUM(u + d) as total')
            ->when($from > 0, fn ($q) => $q->where('record_at', '>=', $from))
            ->groupBy('server_id')->pluck('total', 'server_id');

        $query = Server::query();
        if ($request->input('search')) {
            $query->where('name', 'like', '%' . $request->input('search') . '%');
        }
        $pageSize = (int) $request->input('pageSize', 20);
        $pageNum = max(1, (int) $request->input('page', 1));
        $all = $query->orderBy('id')->get()->map(function ($server) use ($sums, $todaySums, $d7Sums, $d30Sums, $cumSums, $nodeReport) {
            $clientTotal = (int) ($sums[$server->id] ?? 0);
            $nodeTotal = (int) ($nodeReport[$server->id] ?? 0);
            $source = match (true) {
                $clientTotal > 0 => 'client',
                $nodeTotal > 0 => 'node_only_legacy',
                default => 'none',
            };
            return [
                'id' => $server->id,
                'name' => $server->name,
                'type' => $server->type,
                'host' => $server->host,
                'port' => $server->port,
                'rate' => $server->rate,
                'is_online' => (int) $server->is_online,
                'online_users' => (int) $server->online,
                'online_connections' => (int) $server->online_conn,
                // 主口径：客户端上报（与按日期/按用户/个人中心同源）
                'range_total' => $clientTotal,
                'today' => (int) ($todaySums[$server->id] ?? 0),
                'last7d' => (int) ($d7Sums[$server->id] ?? 0),
                'last30d' => (int) ($d30Sums[$server->id] ?? 0),
                'cumulative' => (int) ($cumSums[$server->id] ?? 0),
                // 兼容旧前端字段（同值）
                'client_range_total' => $clientTotal,
                'client_today' => (int) ($todaySums[$server->id] ?? 0),
                'client_last7d' => (int) ($d7Sums[$server->id] ?? 0),
                'client_last30d' => (int) ($d30Sums[$server->id] ?? 0),
                // 审计对照：节点侧上报区间合计与节点累计计数，不计入合计
                'node_report_range_total' => $nodeTotal,
                'node_cumulative' => (int) (($server->u ?? 0) + ($server->d ?? 0)),
                'source' => $source,
            ];
        })->sortByDesc('range_total')->values();
        $total = $all->count();
        $list = $all->slice(($pageNum - 1) * $pageSize, $pageSize)->values();
        return ['data' => $list, 'total' => $total, 'current_page' => $pageNum, 'last_page' => max(1, (int) ceil($total / $pageSize))];
    }

    /** 按用户统计：区间与累计均取客户端上报，与个人中心同源。 */
    public function vpnUsageUsers(Request $request)
    {
        $request->validate([
            'range' => 'nullable|in:today,7d,30d,all',
            'search' => 'nullable|string|max:100',
            'pageSize' => 'nullable|integer|min:1|max:1000',
        ]);
        $range = $request->input('range', '7d');
        $from = $this->vpnUsageRangeStart($range);
        $sums = UserServerTrafficService::totalsByUser($from);
        $cumSums = UserServerTrafficService::totalsByUser(0);

        $query = User::query()->with('plan');
        if ($request->input('search')) {
            $query->where('email', 'like', '%' . $request->input('search') . '%');
        }
        $pageSize = (int) $request->input('pageSize', 20);
        $pageNum = max(1, (int) $request->input('page', 1));
        $all = $query->orderBy('id')->get()->map(function ($user) use ($sums, $cumSums) {
            $used = (int) ($cumSums[$user->id] ?? 0);
            $quota = $user->transfer_enable ? (int) $user->transfer_enable : null;
            return [
                'id' => $user->id,
                'email' => $user->email,
                'plan' => $user->plan ? $user->plan->name : null,
                'range_total' => (int) ($sums[$user->id] ?? 0),
                'cycle_used' => $used,
                'quota' => $quota,
                'remaining' => $quota === null ? null : max(0, $quota - $used),
                'expired_at' => $user->expired_at ? (int) $user->expired_at : null,
            ];
        })->sortByDesc('range_total')->values();
        $total = $all->count();
        $list = $all->slice(($pageNum - 1) * $pageSize, $pageSize)->values();
        return ['data' => $list, 'total' => $total, 'current_page' => $pageNum, 'last_page' => max(1, (int) ceil($total / $pageSize))];
    }

    /** 全站按日流量序列（客户端上报，近 N 个自然日，缺失补 0）。 */
    public function vpnUsageDaily(Request $request)
    {
        $request->validate(['days' => 'nullable|integer|min:1|max:90']);
        $days = (int) $request->input('days', 30);
        $list = collect(UserServerTrafficService::dailySeries(null, $days))
            ->map(fn ($r) => [
                'date' => $r['date'],
                'upload' => $r['u'],
                'download' => $r['d'],
                'total' => $r['total'],
            ])->all();
        return ['data' => $list];
    }

    /** 用量统计 CSV 导出（节点/用户二选一，范围与列表页一致）。 */
    public function vpnUsageExport(Request $request)
    {
        $request->validate([
            'type' => 'required|in:node,user',
            'range' => 'nullable|in:today,7d,30d,all',
        ]);
        $type = $request->input('type');
        $range = $request->input('range', '7d');
        $sub = clone $request;
        $sub->merge(['pageSize' => 1000]);
        $res = $type === 'node' ? $this->vpnUsageNodes($sub) : $this->vpnUsageUsers($sub);
        $rows = $res['data'];
        $filename = 'vpn-usage-' . $type . '-' . $range . '-' . date('Ymd') . '.csv';
        $headers = ['Content-Type' => 'text/csv; charset=UTF-8'];
        return response()->streamDownload(function () use ($type, $rows) {
            $out = fopen('php://output', 'w');
            fwrite($out, "\xEF\xBB\xBF");
            if ($type === 'node') {
                fputcsv($out, ['节点ID', '节点', '类型', '主机', '端口', '倍率', '是否在线', '在线用户数', '区间流量(字节,客户端上报)', '今日流量(字节)', '近7日流量(字节)', '近30日流量(字节)', '累计流量(字节,客户端上报)', '节点侧上报区间流量(字节,审计对照不计入合计)', '数据来源']);
                foreach ($rows as $r) {
                    fputcsv($out, [$r['id'], $r['name'], $r['type'], $r['host'], $r['port'], $r['rate'], $r['is_online'], $r['online_users'], $r['range_total'], $r['today'], $r['last7d'], $r['last30d'], $r['cumulative'], $r['node_report_range_total'] ?? 0, $r['source'] ?? 'none']);
                }
            } else {
                fputcsv($out, ['用户ID', '邮箱', '套餐', '区间流量(字节,客户端上报)', '累计已用(字节,客户端上报)', '套餐总量(字节)', '剩余(字节)', '到期时间']);
                foreach ($rows as $r) {
                    fputcsv($out, [$r['id'], $r['email'], $r['plan'] ?? '', $r['range_total'], $r['cycle_used'], $r['quota'] ?? '', $r['remaining'] ?? '', $r['expired_at'] ? date('Y-m-d H:i:s', $r['expired_at']) : '']);
                }
            }
            fclose($out);
        }, $filename, $headers);
    }
}
