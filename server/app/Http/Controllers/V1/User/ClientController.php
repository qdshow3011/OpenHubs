<?php

namespace App\Http\Controllers\V1\User;

use App\Http\Controllers\Controller;
use App\Http\Requests\User\ClientDeviceRegister;
use App\Models\User;
use App\Models\UserDevice;
use App\Services\ClientBootstrapService;
use App\Utils\Helper;
use Illuminate\Http\Request;

/**
 * Logged-in client endpoints: bootstrap aggregation, device registry and
 * subscription reset. Auth is the existing Sanctum bearer token ("user"
 * middleware); responses use the existing ApiResponse envelope.
 */
class ClientController extends Controller
{
    public function bootstrap(Request $request, ClientBootstrapService $service)
    {
        $user = User::find($request->user()->id);
        if (!$user) {
            return $this->fail([400, __('The user does not exist')]);
        }
        return $this->success($service->build($user));
    }

    /**
     * 可选权限组列表 + 当前选择（客户端「配置节点组」勾选）。
     * GET /api/v1/user/client/groups
     */
    public function groups(Request $request)
    {
        $user = User::find($request->user()->id);
        if (!$user) {
            return $this->fail([400, __('The user does not exist')]);
        }
        return $this->success(ClientBootstrapService::groupsPayload($user));
    }

    /**
     * 保存自己的权限组多选选择，订阅按所选组并集下发。
     * POST /api/v1/user/client/groups  body: {"group_ids":[2,4]}
     * group_ids 可为空数组（不选任何组=无节点）；组必须存在。
     * 返回与 GET 相同结构（已含最新 selected 标记）。
     */
    public function saveGroups(Request $request)
    {
        $validated = $request->validate([
            'group_ids' => 'present|array',
            'group_ids.*' => 'integer|exists:v2_server_group,id',
        ]);
        $user = User::find($request->user()->id);
        if (!$user) {
            return $this->fail([400, __('The user does not exist')]);
        }
        $user->setGroupIds($validated['group_ids']);
        $user->save();
        return $this->success(ClientBootstrapService::groupsPayload($user->refresh()));
    }

    public function devices(Request $request)
    {
        $user = $request->user();
        $currentTokenId = $this->currentTokenId($request);
        $devices = UserDevice::query()
            ->where('user_id', $user->id)
            ->orderByDesc('last_seen_at')
            ->orderByDesc('id')
            ->get()
            ->map(fn (UserDevice $device) => $this->presentDevice($device, $currentTokenId))
            ->all();

        return $this->success([
            'devices' => $devices,
            'count' => count($devices),
            'device_limit' => $user->device_limit !== null ? (int) $user->device_limit : null,
        ]);
    }

    public function registerDevice(ClientDeviceRegister $request)
    {
        $user = $request->user();
        $data = $request->validated();
        $device = UserDevice::query()
            ->where('user_id', $user->id)
            ->where('device_id', $data['device_id'])
            ->first();

        if (!$device && $user->device_limit !== null && (int) $user->device_limit > 0) {
            $count = UserDevice::query()->where('user_id', $user->id)->count();
            if ($count >= (int) $user->device_limit) {
                return $this->fail([400, '已达到设备数量上限，请先移除不用的设备。']);
            }
        }

        $device = UserDevice::updateOrCreate(
            ['user_id' => $user->id, 'device_id' => $data['device_id']],
            [
                'name' => $data['name'] ?? $device?->name,
                'platform' => $data['platform'] ?? $device?->platform,
                'app_version' => $data['app_version'] ?? $device?->app_version,
                'token_id' => $this->currentTokenId($request) ?? $device?->token_id,
                'last_seen_at' => time(),
            ]
        );

        return $this->success($this->presentDevice($device, $this->currentTokenId($request)));
    }

    public function removeDevice(Request $request)
    {
        $validated = $request->validate([
            'device_id' => ['required', 'string', 'max:128', 'regex:/^[A-Za-z0-9._-]+$/'],
        ], [
            'device_id.required' => '缺少设备标识。',
            'device_id.regex' => '设备标识格式不正确。',
        ]);

        $user = $request->user();
        $device = UserDevice::query()
            ->where('user_id', $user->id)
            ->where('device_id', $validated['device_id'])
            ->first();
        if (!$device) {
            return $this->fail([404, '设备不存在或已被移除。']);
        }

        $sessionRevoked = false;
        if ($device->token_id) {
            $sessionRevoked = $user->tokens()->where('id', $device->token_id)->delete() > 0;
        }
        $device->delete();

        return $this->success([
            'removed' => true,
            'session_revoked' => $sessionRevoked,
            'message' => $sessionRevoked
                ? '设备已移除，其登录会话已失效。'
                : '设备已移除。',
        ]);
    }

    /**
     * POST counterpart of the legacy GET /user/resetSecurity: rotates the
     * subscription token and node uuid. The new subscribe URL is returned to
     * the account owner only, same as the existing endpoint.
     * "Refresh" without rotation is simply re-calling bootstrap/getSubscribe.
     */
    public function resetSubscription(Request $request)
    {
        $user = $request->user();
        $user->uuid = Helper::guid(true);
        $user->token = Helper::guid();
        if (!$user->save()) {
            return $this->fail([400, __('Reset failed')]);
        }
        return $this->success([
            'subscribe_url' => Helper::getSubscribeUrl($user->token),
            'message' => '节点配置链接已重置，旧链接立即失效，请在客户端重新同步。',
        ]);
    }

    private function presentDevice(UserDevice $device, ?int $currentTokenId): array
    {
        return [
            'device_id' => $device->device_id,
            'name' => $device->name,
            'platform' => $device->platform,
            'app_version' => $device->app_version,
            'last_seen_at' => $device->last_seen_at !== null ? (int) $device->last_seen_at : null,
            'created_at' => is_numeric($device->created_at) ? (int) $device->created_at : null,
            'is_current' => $currentTokenId !== null && (int) $device->token_id === $currentTokenId,
        ];
    }

    private function currentTokenId(Request $request): ?int
    {
        $token = $request->user()?->currentAccessToken();
        $id = $token?->id ?? null;
        return is_numeric($id) ? (int) $id : null;
    }
}
