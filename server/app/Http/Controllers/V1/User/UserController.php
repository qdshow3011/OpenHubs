<?php

namespace App\Http\Controllers\V1\User;

use App\Http\Controllers\Controller;
use App\Http\Requests\User\UserChangePassword;
use App\Http\Requests\User\UserTransfer;
use App\Http\Requests\User\UserUpdate;
use App\Models\Order;
use App\Models\Plan;
use App\Models\ServerGroup;
use App\Models\Ticket;
use App\Models\User;
use App\Services\Auth\LoginService;
use App\Services\AuthService;
use App\Services\Plugin\HookManager;
use App\Services\UserService;
use App\Utils\CacheKey;
use App\Utils\Helper;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;

class UserController extends Controller
{
    protected $loginService;

    public function __construct(
        LoginService $loginService
    ) {
        $this->loginService = $loginService;
    }

    public function getActiveSession(Request $request)
    {
        $user = $request->user();
        $authService = new AuthService($user);
        return $this->success($authService->getSessions());
    }

    public function removeActiveSession(Request $request)
    {
        $user = $request->user();
        $authService = new AuthService($user);
        return $this->success($authService->removeSession($request->input('session_id')));
    }

    public function checkLogin(Request $request)
    {
        $data = [
            'is_login' => $request->user()?->id ? true : false
        ];
        if ($request->user()?->is_admin) {
            $data['is_admin'] = true;
        }
        return $this->success($data);
    }

    public function changePassword(UserChangePassword $request)
    {
        $user = $request->user();
        if (
            !Helper::multiPasswordVerify(
                $user->password_algo,
                $user->password_salt,
                $request->input('old_password'),
                $user->password
            )
        ) {
            return $this->fail([400, __('The old password is wrong')]);
        }
        $user->password = password_hash($request->input('new_password'), PASSWORD_DEFAULT);
        $user->password_algo = NULL;
        $user->password_salt = NULL;
        if (!$user->save()) {
            return $this->fail([400, __('Save failed')]);
        }
        
        $currentToken = $user->currentAccessToken();
        if ($currentToken) {
            $user->tokens()->where('id', '!=', $currentToken->id)->delete();
        } else {
            $user->tokens()->delete();
        }
        
        return $this->success(true);
    }

    public function info(Request $request)
    {
        $user = User::where('id', $request->user()->id)
            ->select([
                'email',
                'transfer_enable',
                'last_login_at',
                'created_at',
                'banned',
                'remind_expire',
                'remind_traffic',
                'expired_at',
                'balance',
                'commission_balance',
                'plan_id',
                'group_id',
                'discount',
                'commission_rate',
                'telegram_id',
                'uuid',
                'annual_plan',
                'annual_started_at',
                'annual_expires_at',
                'trial_status',
                'trial_expires_at',
                'trial_used_bytes',
                'trial_traffic_bytes'
            ])
            ->first();
        if (!$user) {
            return $this->fail([400, __('The user does not exist')]);
        }
        // 方案3第5/15项：显示权限组名，不显示套餐名
        $user['group_name'] = $user->group_id ? ServerGroup::whereKey($user->group_id)->value('name') : null;
        $user['plan_name'] = $user['group_name'];
        $user['avatar_url'] = 'https://cdn.v2ex.com/gravatar/' . md5($user->email) . '?s=64&d=identicon';
        // 方案四第17项：年费状态（版本、到期日）供客户端账号页显示
        $user['annual_fee'] = \App\Services\Billing\AnnualFeeService::statusArray($user);
        unset($user['trial_status'], $user['trial_expires_at'], $user['trial_used_bytes'], $user['trial_traffic_bytes']);
        return $this->success($user);
    }

    public function getStat(Request $request)
    {
        $stat = [
            Order::where('status', 0)
                ->where('user_id', $request->user()->id)
                ->count(),
            Ticket::where('status', 0)
                ->where('user_id', $request->user()->id)
                ->count(),
            User::where('invite_user_id', $request->user()->id)
                ->count()
        ];
        return $this->success($stat);
    }

    public function getSubscribe(Request $request)
    {
        // v0.2.2：无套餐概念，返回节点配置链接 + 余额账号状态。
        $user = User::where('id', $request->user()->id)
            ->select([
                'plan_id',
                'group_id',
                'token',
                'balance',
                'email',
                'uuid',
                'device_limit',
                'speed_limit',
                'banned',
                'trial_status',
                'trial_expires_at',
                'trial_used_bytes',
                'trial_traffic_bytes',
                'annual_plan',
                'annual_started_at',
                'annual_expires_at',
            ])
            ->first();
        if (!$user) {
            return $this->fail([404, __('The user does not exist'), 'user_not_found']);
        }
        // 方案3第5/15项：配置命名用权限组名；余额制下 plan.name 同步改为组名，
        // 客户端配置栏/日志不再出现套餐名（如「测试2026」）
        $user['group_name'] = $user->group_id ? ServerGroup::whereKey($user->group_id)->value('name') : null;
        if ($user->plan_id) {
            $user['plan'] = Plan::find($user->plan_id);
            if ($user['plan'] && \App\Services\Billing\PricingService::isBalanceMode() && $user['group_name']) {
                $user['plan']->name = $user['group_name'];
            }
        }
        $user['subscribe_url'] = Helper::getSubscribeUrl($user['token']);
        $user['account'] = (new UserService())->accountStatus($user);
        $user['annual_fee'] = \App\Services\Billing\AnnualFeeService::statusArray($user);
        unset($user['banned'], $user['trial_status'], $user['trial_expires_at'], $user['trial_used_bytes'], $user['trial_traffic_bytes']);
        $user = HookManager::filter('user.subscribe.response', $user);
        return $this->success($user);
    }

    public function resetSecurity(Request $request)
    {
        $user = $request->user();
        $user->uuid = Helper::guid(true);
        $user->token = Helper::guid();
        if (!$user->save()) {
            return $this->fail([400, __('Reset failed')]);
        }
        return $this->success(Helper::getSubscribeUrl($user->token));
    }

    public function update(UserUpdate $request)
    {
        $updateData = $request->only([
            'remind_expire',
            'remind_traffic'
        ]);

        $user = $request->user();
        try {
            $user->update($updateData);
        } catch (\Exception $e) {
            return $this->fail([400, __('Save failed')]);
        }

        return $this->success(true);
    }

    public function transfer(UserTransfer $request)
    {
        $amount = $request->input('transfer_amount');
        try {
            DB::transaction(function () use ($request, $amount) {
                $user = User::lockForUpdate()->find($request->user()->id);
                if (!$user) {
                    throw new \Exception(__('The user does not exist'));
                }
                if ($amount > $user->commission_balance) {
                    throw new \Exception(__('Insufficient commission balance'));
                }
                $user->commission_balance -= $amount;
                $user->balance += $amount;
                if (!$user->save()) {
                    throw new \Exception(__('Transfer failed'));
                }
            });
        } catch (\Exception $e) {
            return $this->fail([400, $e->getMessage()]);
        }
        return $this->success(true);
    }

    public function getQuickLoginUrl(Request $request)
    {
        $user = $request->user();

        $url = $this->loginService->generateQuickLoginUrl($user, $request->input('redirect'));
        return $this->success($url);
    }
}
