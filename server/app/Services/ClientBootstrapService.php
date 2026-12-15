<?php

namespace App\Services;

use App\Models\Notice;
use App\Models\Payment;
use App\Models\Server;
use App\Models\ServerGroup;
use App\Models\User;
use Illuminate\Support\Facades\Schema;

/**
 * Aggregates everything a logged-in client needs on startup.
 *
 * Security boundary: nodes are display metadata only. Host, port, protocol
 * settings, upstream credentials and subscription tokens are never included;
 * actual node credentials keep flowing through the existing subscription
 * endpoint (ClientController::subscribe) only.
 */
class ClientBootstrapService
{
    public function build(User $user): array
    {
        $now = time();
        // v0.2.2 取消订阅/套餐：状态只看余额/试用/停用，节点按所选权限组并集下发。
        $account = (new UserService())->accountStatus($user);
        // 方案3第5/15项：配置命名显示权限组名，不显示套餐名（如「测试2026」）
        $groupName = $user->group_id ? ServerGroup::whereKey($user->group_id)->value('name') : null;
        $transferEnable = (int) ($user->transfer_enable ?? 0);

        return [
            'user' => [
                'email' => $user->email,
                'balance_cents' => (int) $user->balance,
                'group_id' => $user->group_id ? (int) $user->group_id : null,
                'group_name' => $groupName,
                // 兼容旧客户端字段名，内容已改权限组名
                'plan_name' => $groupName,
                'expired_at' => $user->expired_at !== null ? (int) $user->expired_at : null,
                'transfer_enable' => $transferEnable,
                'u' => (int) ($user->u ?? 0),
                'd' => (int) ($user->d ?? 0),
                'device_limit' => $user->device_limit !== null ? (int) $user->device_limit : null,
            ],
            'account' => $account,
            // 兼容旧客户端的 subscription 键：status 已改为余额口径
            // active|trial|insufficient_balance|banned，不再有
            // expired/traffic_exhausted/no_plan。
            'subscription' => [
                'status' => $account['status'],
                'balance_cents' => $account['balance_cents'],
                'recharge_min_cents' => $account['recharge_min_cents'],
                'message' => $account['message'],
            ],
            'nodes' => $this->nodesFor($user),
            'groups' => self::groupsPayload($user),
            'scenarios' => ScenarioRoutingService::bootstrapMetadata(),
            'announcements' => $this->announcements(),
            'service' => $this->serviceStatus($now),
        ];
    }

    public static function statusMessage(string $status): string
    {
        return match ($status) {
            'active' => '余额充足，按量扣费中。',
            'trial' => '免费试用中，充值后可用全部节点与 AI。',
            'insufficient_balance' => '余额不足，请充值（最低 100 元）后继续使用。',
            // 旧状态文案保留兼容（余额制下 build() 不再产生这三种状态）
            'expired' => '订阅已过期，续费后可继续使用。',
            'traffic_exhausted' => '本周期流量已用完，等待重置或购买流量后可继续使用。',
            'no_plan' => '尚未开通，开通后可使用节点。',
            'banned' => '账号已被停用，请联系客服。',
            default => '账号状态未知，请刷新后重试。',
        };
    }

    public static function parseRegion(?string $region, ?array $tags, string $name): ?string
    {
        return ScenarioRoutingService::regionCode($region, $tags, $name);
    }

    /**
     * Display metadata for nodes in the user's selected permission
     * groups (union); account.status gates actual use.
     */
    /**
     * 可选权限组 + 当前选择（供客户端「配置节点组」勾选）。
     * 与 GET /api/v1/user/client/groups 同一结构。
     */
    public static function groupsPayload(User $user): array
    {
        $selected = $user->groupIds();
        $groups = \App\Models\ServerGroup::query()->orderBy('id')->get()
            ->map(function ($group) use ($selected) {
                return [
                    'id' => (int) $group->id,
                    'name' => $group->name,
                    'server_count' => Server::whereJsonContains('group_ids', (string) $group->id)
                        ->where('show', true)->count(),
                    'selected' => in_array((int) $group->id, $selected, true),
                ];
            })->values()->all();
        return [
            'groups' => $groups,
            'selected_group_ids' => $selected,
            'group_id' => $user->group_id !== null ? (int) $user->group_id : null,
        ];
    }

    private function nodesFor(User $user): array
    {
        // 按用户所选权限组并集展示节点（2026-12-15 权限组多选；
        // 未选任何组=无节点）。余额/试用把关在 account.status 与节点侧。
        $groupIds = array_map('strval', $user->groupIds());
        if (!$groupIds) {
            return [];
        }
        $hasRegion = Schema::hasColumn('v2_server', 'region');
        $hasMaintenance = Schema::hasColumn('v2_server', 'maintenance');
        $columns = ['id', 'name', 'type', 'rate', 'rate_time_enable', 'rate_time_ranges',
            'tags', 'sort', 'show', 'enabled', 'group_ids', 'parent_id',
            'transfer_enable', 'u', 'd'];
        if ($hasRegion) {
            $columns[] = 'region';
        }
        if ($hasMaintenance) {
            $columns[] = 'maintenance';
        }

        return Server::query()
            ->where('show', true)
            ->orderBy('sort', 'ASC')
            ->orderBy('id', 'ASC')
            ->get($columns)
            ->filter(function (Server $server) use ($groupIds) {
                foreach ($server->group_ids ?? [] as $groupId) {
                    if (in_array((string) $groupId, $groupIds, true)) {
                        return true;
                    }
                }
                return false;
            })
            ->map(function (Server $server) {
                $tags = array_values(array_filter($server->tags ?? [], 'is_string'));
                $maintenance = (bool) ($server->maintenance ?? false) || $server->enabled === false;
                $nodeQuotaExhausted = !empty($server->transfer_enable)
                    && ((int) $server->u + (int) $server->d) >= (int) $server->transfer_enable;
                $online = (bool) $server->is_online;
                return [
                    'id' => (int) $server->id,
                    'name' => $server->name,
                    'type' => $server->type,
                    'rate' => $server->getCurrentRate(),
                    'tags' => $tags,
                    'online' => $online,
                    'maintenance' => $maintenance,
                    'sort' => $server->sort !== null ? (int) $server->sort : null,
                    'region' => self::parseRegion($server->region ?? null, $tags, (string) $server->name),
                    'available' => $online && !$maintenance && !$nodeQuotaExhausted,
                ];
            })
            ->values()
            ->all();
    }

    private function announcements(): array
    {
        return Notice::query()
            ->where('show', true)
            ->orderBy('sort', 'ASC')
            ->orderBy('id', 'DESC')
            ->limit(5)
            ->get(['id', 'title', 'content', 'tags', 'img_url', 'created_at', 'updated_at'])
            ->map(fn (Notice $notice) => [
                'id' => (int) $notice->id,
                'title' => $notice->title,
                'content' => $notice->content,
                'tags' => is_array($notice->tags) ? array_values($notice->tags) : [],
                'img_url' => $notice->img_url,
                'created_at' => self::toTimestamp($notice->created_at),
                'updated_at' => self::toTimestamp($notice->updated_at),
            ])
            ->all();
    }

    private function serviceStatus(int $now): array
    {
        // External configuration is reported honestly, never assumed configured.
        $emailConfigured = (bool) admin_setting('email_host') && (bool) admin_setting('email_from_address');
        $paymentConfigured = Schema::hasTable('v2_payment')
            && Payment::query()->where('enable', 1)->exists();
        $messages = [];
        if (!$emailConfigured) {
            $messages[] = '邮件服务尚未配置，注册验证与找回密码邮件暂时无法发送。';
        }
        if (!$paymentConfigured) {
            $messages[] = '支付方式尚未配置，暂时无法在线充值。';
        }
        return [
            'server_time' => $now,
            'maintenance' => app()->isDownForMaintenance(),
            'email_configured' => $emailConfigured,
            'payment_configured' => $paymentConfigured,
            'messages' => $messages,
        ];
    }

    private static function toTimestamp($value): ?int
    {
        if ($value === null) {
            return null;
        }
        if (is_numeric($value)) {
            return (int) $value;
        }
        $timestamp = strtotime((string) $value);
        return $timestamp === false ? null : $timestamp;
    }
}
