<?php

namespace App\Services;

use App\Models\Notice;
use App\Models\Payment;
use App\Models\Plan;
use App\Models\ServerGroup;
use App\Models\Server;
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
        // 方案3第5/15项：配置命名显示权限组名，不显示套餐名（如「测试2026」）
        $groupName = $user->group_id ? ServerGroup::whereKey($user->group_id)->value('name') : null;
        $used = (int) ($user->u ?? 0) + (int) ($user->d ?? 0);
        $transferEnable = (int) ($user->transfer_enable ?? 0);
        [$status, $trafficExhausted] = self::deriveSubscriptionStatus(
            (bool) $user->banned,
            $user->plan_id ? (int) $user->plan_id : null,
            $user->expired_at !== null ? (int) $user->expired_at : null,
            $transferEnable,
            $used,
            $now
        );

        return [
            'user' => [
                'email' => $user->email,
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
            'subscription' => [
                'status' => $status,
                'expired_at' => $user->expired_at !== null ? (int) $user->expired_at : null,
                'traffic_exhausted' => $trafficExhausted,
                'message' => self::statusMessage($status),
            ],
            'nodes' => $this->nodesFor($user),
            'scenarios' => ScenarioRoutingService::bootstrapMetadata(),
            'announcements' => $this->announcements(),
            'service' => $this->serviceStatus($now),
        ];
    }

    /**
     * @return array{0: string, 1: bool} [status, traffic_exhausted]
     * status: active|expired|traffic_exhausted|no_plan|banned
     */
    public static function deriveSubscriptionStatus(
        bool $banned,
        ?int $planId,
        ?int $expiredAt,
        int $transferEnable,
        int $used,
        int $now
    ): array {
        // transfer_enable <= 0 means unlimited quota (same convention as
        // StatController::vpnUsage quota=null), never traffic-exhausted.
        $trafficExhausted = $transferEnable > 0 && $used >= $transferEnable;

        if ($banned) {
            return ['banned', $trafficExhausted];
        }
        if (!$planId) {
            return ['no_plan', $trafficExhausted];
        }
        // expired_at = 0 is the legacy "no expiry granted" value and counts as expired,
        // matching UserService::isAvailable(); null means no expiry.
        if ($expiredAt !== null && $expiredAt <= $now) {
            return ['expired', $trafficExhausted];
        }
        if ($trafficExhausted) {
            return ['traffic_exhausted', true];
        }
        return ['active', false];
    }

    public static function statusMessage(string $status): string
    {
        return match ($status) {
            'active' => '订阅正常。',
            'expired' => '订阅已过期，续费后可继续使用。',
            'traffic_exhausted' => '本周期流量已用完，等待重置或购买流量后可继续使用。',
            'no_plan' => '尚未开通，开通后可使用节点。',
            'banned' => '账号已被停用，请联系客服。',
            default => '订阅状态未知，请刷新后重试。',
        };
    }

    public static function parseRegion(?string $region, ?array $tags, string $name): ?string
    {
        return ScenarioRoutingService::regionCode($region, $tags, $name);
    }

    /**
     * Display metadata for nodes in the user's permission group.
     * Listed even when the subscription is expired/exhausted so the client can
     * show what renewal would restore; subscription.status gates actual use.
     */
    private function nodesFor(User $user): array
    {
        if (!$user->group_id) {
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
            ->filter(function (Server $server) use ($user) {
                foreach ($server->group_ids ?? [] as $groupId) {
                    if ((string) $groupId === (string) $user->group_id) {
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
            $messages[] = '支付方式尚未配置，暂时无法在线付款开通或续费。';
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
