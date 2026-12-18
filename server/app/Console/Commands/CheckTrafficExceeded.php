<?php

namespace App\Console\Commands;

use App\Models\Server;
use App\Models\User;
use App\Services\NodeSyncService;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Redis;

class CheckTrafficExceeded extends Command
{
    protected $signature = 'check:traffic-exceeded';
    protected $description = '检查流量超标用户并通知节点';

    public function handle()
    {
        $count = Redis::scard('traffic:pending_check');
        if ($count <= 0) {
            return;
        }

        $pendingUserIds = array_map('intval', Redis::spop('traffic:pending_check', $count));

        $exceededUsers = User::toBase()
            ->whereIn('id', $pendingUserIds)
            ->whereRaw('u + d >= transfer_enable')
            ->where('transfer_enable', '>', 0)
            ->where('banned', 0)
            ->select(['id', 'group_id', 'group_ids'])
            ->get();

        if ($exceededUsers->isEmpty()) {
            return;
        }

        // 多选并集：按用户所选各组汇总要移除的节点（节点去重、用户去重）。
        $usersByServer = [];
        foreach ($exceededUsers as $row) {
            $raw = $row->group_ids ?? null;
            $groupIds = $raw !== null
                ? User::normalizeGroupIds(is_array($raw) ? $raw : json_decode((string) $raw, true))
                : ($row->group_id ? [(int) $row->group_id] : []);
            if (!$groupIds) {
                continue;
            }
            $servers = Server::where(function ($query) use ($groupIds) {
                foreach ($groupIds as $groupId) {
                    $query->orWhereJsonContains('group_ids', (string) $groupId);
                }
            })->get(['id']);
            foreach ($servers as $server) {
                $usersByServer[$server->id][(int) $row->id] = true;
            }
        }
        $notifiedCount = 0;
        foreach ($usersByServer as $serverId => $userIdSet) {
            if (!NodeSyncService::isNodeOnline($serverId)) {
                continue;
            }
            NodeSyncService::push($serverId, 'sync.user.delta', [
                'action' => 'remove',
                'users' => array_map(fn($id) => ['id' => $id], array_keys($userIdSet)),
            ]);
            $notifiedCount++;
        }

        $this->info("Checked " . count($pendingUserIds) . " users, notified {$notifiedCount} nodes for " . $exceededUsers->count() . " exceeded users.");
    }
}
