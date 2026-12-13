<?php

namespace App\Services;

use App\Models\Server;
use App\Models\ServerGroup;
use App\Models\ServerLatencyLatest;
use App\Models\ServerLatencyReport;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class ServerLatencyService
{
    public const AUTO_REMOVE_THRESHOLD = 3;

    public const SOURCE_CLIENT = 'client';

    public const SOURCE_MANUAL = 'manual';

    public const SOURCES = [self::SOURCE_CLIENT, self::SOURCE_MANUAL];

    /**
     * Record one batch of client delay-test results.
     *
     * Counting rule: consecutive failures are counted per server, merged
     * across reporting users, because a failure is a property of the node.
     * A failure only counts when its batch contains at least one success:
     * a batch where every node failed cannot tell a dead node apart from
     * the reporter's own network being down, so it is stored but does not
     * move the streak. A success for a node resets its streak to zero.
     * A single-node test therefore can reset a streak but never builds
     * one, which is the conservative side of the rule.
     *
     * @param array<int, array{server_id: int, delay_ms: int|null, status: string, tested_at: int, source?: string, detail?: string|null}> $results
     * @return array{accepted: int, skipped: int, auto_removed: int[]}
     */
    public function recordBatch(User $user, array $results): array
    {
        $visibleIds = collect(ServerService::getAvailableServers($user))
            ->map(fn ($server) => (int) $server['id'])
            ->all();
        $visible = array_fill_keys($visibleIds, true);

        $accepted = [];
        foreach ($results as $result) {
            $serverId = (int) ($result['server_id'] ?? 0);
            if ($serverId <= 0 || !isset($visible[$serverId])) {
                continue;
            }
            // Last result in the batch wins for a repeated server.
            $accepted[$serverId] = [
                'server_id' => $serverId,
                'delay_ms' => $result['delay_ms'] ?? null,
                'status' => $result['status'],
                'tested_at' => (int) $result['tested_at'],
                'source' => $this->normalizeSource($result['source'] ?? self::SOURCE_CLIENT),
                'detail' => isset($result['detail']) ? mb_substr((string) $result['detail'], 0, 255) : null,
            ];
        }
        $skipped = count($results) - count($accepted);
        if (empty($accepted)) {
            return ['accepted' => 0, 'skipped' => $skipped, 'auto_removed' => []];
        }

        $batchHasSuccess = collect($accepted)
            ->contains(fn ($row) => $row['status'] === ServerLatencyReport::STATUS_OK);

        return [
            'accepted' => count($accepted),
            'skipped' => $skipped,
            'auto_removed' => $this->store(array_values($accepted), $user->id, $batchHasSuccess),
        ];
    }

    /**
     * Record one admin manual test (server-side probe).
     *
     * Uses exactly the same streak / auto-remove rule as recordBatch: the
     * single-result batch has no other success, so a manual failure is
     * stored and shown, but does not by itself advance the consecutive
     * failure streak; a manual success resets the streak to zero. Admin
     * removal therefore always needs client-reported streaks, and a manual
     * test can never silently auto-remove a node on its own.
     *
     * @param array{status: string, delay_ms: int|null, detail: string, method: string} $result
     * @return array{server_id: int, status: string, delay_ms: int|null, detail: string, tested_at: int, consecutive_failures: int, auto_removed: bool, source: string}
     */
    public function recordManual(Server $server, array $result, int $reporterId = 0): array
    {
        $testedAt = time();
        $row = [
            'server_id' => $server->id,
            'delay_ms' => $result['delay_ms'] ?? null,
            'status' => $result['status'],
            'tested_at' => $testedAt,
            'source' => self::SOURCE_MANUAL,
            'detail' => mb_substr((string) ($result['detail'] ?? ''), 0, 255),
        ];
        $batchHasSuccess = $row['status'] === ServerLatencyReport::STATUS_OK;
        $autoRemoved = $this->store([$row], $reporterId, $batchHasSuccess);
        $latest = ServerLatencyLatest::find($server->id);

        return [
            'server_id' => $server->id,
            'status' => $row['status'],
            'delay_ms' => $row['delay_ms'],
            'detail' => $row['detail'],
            'tested_at' => $testedAt,
            'consecutive_failures' => (int) ($latest?->consecutive_failures ?? 0),
            'auto_removed' => in_array($server->id, $autoRemoved, true),
            'source' => self::SOURCE_MANUAL,
        ];
    }

    /**
     * Store accepted rows and maintain the latest table.
     *
     * @param array<int, array{server_id: int, delay_ms: int|null, status: string, tested_at: int, source: string, detail: string|null}> $rows
     * @return int[] server ids auto-removed from all groups by this store
     */
    private function store(array $rows, int $reporterId, bool $batchHasSuccess): array
    {
        $now = time();
        $autoRemoved = [];

        DB::transaction(function () use ($rows, $reporterId, $batchHasSuccess, $now, &$autoRemoved) {
            foreach ($rows as $row) {
                ServerLatencyReport::create([
                    'server_id' => $row['server_id'],
                    'user_id' => $reporterId,
                    'delay_ms' => $row['delay_ms'],
                    'status' => $row['status'],
                    'tested_at' => $row['tested_at'],
                    'source' => $row['source'],
                    'detail' => $row['detail'],
                ]);

                $latest = ServerLatencyLatest::firstOrNew([
                    'server_id' => $row['server_id'],
                ]);
                $latest->delay_ms = $row['delay_ms'];
                $latest->status = $row['status'];
                $latest->tested_at = $row['tested_at'];
                $latest->source = $row['source'];
                $latest->last_reported_by = $reporterId === 0 ? $latest->last_reported_by : $reporterId;
                if ($row['status'] === ServerLatencyReport::STATUS_OK) {
                    $latest->consecutive_failures = 0;
                } elseif ($batchHasSuccess) {
                    $latest->consecutive_failures = (int) ($latest->consecutive_failures ?? 0) + 1;
                }
                $latest->save();

                if (
                    $batchHasSuccess
                    && (int) $latest->consecutive_failures === self::AUTO_REMOVE_THRESHOLD
                ) {
                    $server = Server::find($row['server_id']);
                    if ($server && $server->show) {
                        // v0.2.2 节点全量下发不再看权限组，摘除须同时
                        // show=false 才真正下线；group_ids 仍清空留痕。
                        $removedGroups = $server->group_ids ?? [];
                        $server->group_ids = [];
                        $server->show = false;
                        $server->save();
                        $latest->auto_removed_at = $now;
                        $latest->auto_removed_reason = '连续 ' . self::AUTO_REMOVE_THRESHOLD . ' 次延迟测试失败';
                        $latest->removed_group_ids = $removedGroups;
                        $latest->save();
                        $autoRemoved[] = $row['server_id'];
                        foreach ($removedGroups as $groupId) {
                            NodeSyncService::notifyUsersUpdatedByGroup((int) $groupId);
                        }
                        Log::info('server latency auto-removed server from groups', [
                            'server_id' => $row['server_id'],
                            'groups' => $removedGroups,
                            'consecutive_failures' => $latest->consecutive_failures,
                        ]);
                    }
                }
            }
        });

        return $autoRemoved;
    }

    private function normalizeSource(mixed $source): string
    {
        return in_array($source, self::SOURCES, true) ? (string) $source : self::SOURCE_CLIENT;
    }

    /**
     * Clear the auto-removal state when an admin puts a node back into a
     * group, so a fresh streak of failures is needed to remove it again.
     */
    public function clearAutoRemoved(int $serverId): void
    {
        $latest = ServerLatencyLatest::find($serverId);
        if (!$latest) {
            return;
        }
        $latest->consecutive_failures = 0;
        $latest->auto_removed_at = null;
        $latest->auto_removed_reason = null;
        $latest->removed_group_ids = null;
        $latest->save();
        $server = Server::find($serverId);
        if ($server && !$server->show) {
            $server->show = true;
            $server->save();
        }
    }

    /**
     * Rows for the admin latency page: every server with its latest test
     * result, plus a filter on the latency status.
     */
    public function latestForAdmin(?string $status): array
    {
        $servers = Server::orderBy('sort', 'ASC')->get();
        $latest = ServerLatencyLatest::all()->keyBy('server_id');
        $groups = ServerGroup::all()->keyBy('id');

        $rows = [];
        foreach ($servers as $server) {
            $row = $latest->get($server->id);
            $rowStatus = $row ? $row->status : 'never';
            if ($status === 'auto_removed' && !$row?->auto_removed_at) {
                continue;
            }
            if ($status !== null && $status !== 'auto_removed' && $rowStatus !== $status) {
                continue;
            }
            $rows[] = [
                'server_id' => $server->id,
                'name' => $server->name,
                'type' => $server->type,
                'host' => $server->host,
                'port' => $server->port,
                'groups' => collect($server->group_ids ?? [])
                    ->map(fn ($id) => ['id' => (int) $id, 'name' => $groups->get((int) $id)?->name ?? (string) $id])
                    ->all(),
                'delay_ms' => $row?->delay_ms,
                'status' => $rowStatus,
                'source' => $row?->source,
                'tested_at' => $row?->tested_at,
                'consecutive_failures' => (int) ($row?->consecutive_failures ?? 0),
                'last_reported_by' => $row?->last_reported_by,
                'auto_removed_at' => $row?->auto_removed_at,
                'auto_removed_reason' => $row?->auto_removed_reason,
                'removed_group_ids' => $row?->removed_group_ids,
            ];
        }

        return $rows;
    }

    /**
     * Test history (report): every stored test, newest first.
     *
     * @return array{data: array, total: int, current_page: int, last_page: int, per_page: int}
     */
    public function history(?int $serverId, ?string $source, ?string $status, int $page = 1, int $perPage = 20): array
    {
        $query = ServerLatencyReport::query()
            ->leftJoin('v2_server', 'v2_server.id', '=', 'v2_server_latency_reports.server_id')
            ->select([
                'v2_server_latency_reports.id',
                'v2_server_latency_reports.server_id',
                'v2_server_latency_reports.delay_ms',
                'v2_server_latency_reports.status',
                'v2_server_latency_reports.source',
                'v2_server_latency_reports.detail',
                'v2_server_latency_reports.tested_at',
                'v2_server.name as server_name',
                'v2_server.type as server_type',
            ])
            ->orderByDesc('v2_server_latency_reports.tested_at')
            ->orderByDesc('v2_server_latency_reports.id');

        if ($serverId !== null) {
            $query->where('v2_server_latency_reports.server_id', $serverId);
        }
        if ($source !== null) {
            $query->where('v2_server_latency_reports.source', $source);
        }
        if ($status !== null) {
            $query->where('v2_server_latency_reports.status', $status);
        }

        $paginator = $query->paginate(max(1, min(100, $perPage)), ['*'], 'page', max(1, $page));

        return [
            'data' => $paginator->items(),
            'total' => $paginator->total(),
            'current_page' => $paginator->currentPage(),
            'last_page' => $paginator->lastPage(),
            'per_page' => $paginator->perPage(),
        ];
    }
}
