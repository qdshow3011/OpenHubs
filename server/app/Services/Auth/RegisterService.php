<?php

namespace App\Services\Auth;

use App\Exceptions\ApiException;
use App\Models\InviteCode;
use App\Models\Plan;
use App\Models\User;
use App\Services\CaptchaService;
use App\Services\Plugin\HookManager;
use App\Services\UserService;
use App\Utils\CacheKey;
use App\Utils\Dict;
use App\Utils\Helper;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;

class RegisterService
{
    /**
     * 验证用户注册请求
     *
     * @param Request $request 请求对象
     * @return array [是否通过, 错误消息]
     */
    public function validateRegister(Request $request): array
    {
        $emailIdentity = User::normalizeEmail((string) $request->input('email'));

        // 检查IP注册限制
        if ((int) admin_setting('register_limit_by_ip_enable', 0)) {
            $registerCountByIP = Cache::get(CacheKey::get('REGISTER_IP_RATE_LIMIT', $request->ip())) ?? 0;
            if ((int) $registerCountByIP >= (int) admin_setting('register_limit_count', 3)) {
                return [
                    false,
                    [
                        429,
                        __('Register frequently, please try again after :minute minute', [
                            'minute' => admin_setting('register_limit_expire', 60)
                        ]), 'rate_limited'
                    ]
                ];
            }
        }

        // 检查验证码
        $captchaService = app(CaptchaService::class);
        [$captchaValid, $captchaError] = $captchaService->verify($request);
        if (!$captchaValid) {
            return [false, $captchaError];
        }

        // 检查邮箱白名单
        if ((int) admin_setting('email_whitelist_enable', 0)) {
            if (
                !Helper::emailSuffixVerify(
                    $request->input('email'),
                    admin_setting('email_whitelist_suffix', Dict::EMAIL_WHITELIST_SUFFIX_DEFAULT)
                )
            ) {
                return [false, [400, __('Email suffix is not in the Whitelist')]];
            }
        }

        // 检查Gmail限制
        if ((int) admin_setting('email_gmail_limit_enable', 0)) {
            $prefix = explode('@', $request->input('email'))[0];
            if (strpos($prefix, '.') !== false || strpos($prefix, '+') !== false) {
                return [false, [400, __('Gmail alias is not supported')]];
            }
        }

        // 检查是否关闭注册
        if ((int) admin_setting('stop_register', 0)) {
            return [false, [403, __('Registration has closed'), 'registration_closed']];
        }

        // 检查邀请码要求
        if ((int) admin_setting('invite_force', 0)) {
            if (empty($request->input('invite_code'))) {
                return [false, [422, __('You must use the invitation code to register'), 'invite_code_required']];
            }
        }

        // 检查邮箱是否存在
        $exist = User::byEmail($emailIdentity)->first();
        if ($exist) {
            return [false, [409, __('Email already exists'), 'email_exists']];
        }

        return [true, null];
    }

    /**
     * 处理邀请码
     *
     * @param string $inviteCode 邀请码
     * @return int|null 邀请人ID
     */
    public function handleInviteCode(string $inviteCode): int|null
    {
        // 专属永久邀请码优先，旧单次码兼容（方案第 8 节）；
        // 非强制邀请时无效码不阻断注册，按无邀请处理
        $resolved = \App\Services\Billing\InviteRewardService::resolveCode($inviteCode);
        if (!$resolved['valid']) {
            if ((int) admin_setting('invite_force', 0)) {
                throw new ApiException(__('Invalid invitation code'));
            }
            return null;
        }
        return $resolved['inviter_id'];
    }



    /**
     * 注册用户
     *
     * @param Request $request 请求对象
     * @return array [成功状态, 用户对象或错误信息]
     */
    public function register(Request $request): array
    {
        // 验证注册数据
        [$valid, $error] = $this->validateRegister($request);
        if (!$valid) {
            return [false, $error];
        }

        HookManager::call('user.register.before', $request);

        $email = User::normalizeEmail((string) $request->input('email'));
        $password = $request->input('password');
        $inviteCode = $request->input('invite_code');

        // 处理邀请码获取邀请人ID
        $inviteUserId = null;
        if ($inviteCode) {
            $inviteUserId = $this->handleInviteCode($inviteCode);
        }

        // 创建用户
        $userService = app(UserService::class);
        $user = $userService->createUser([
            'email' => $email,
            'password' => $password,
            'invite_user_id' => $inviteUserId,
        ]);

        // The unique index is the final guard against concurrent registrations.
        try {
            if (!$user->save()) {
                return [false, [500, __('Register failed'), 'server_error']];
            }
        } catch (UniqueConstraintViolationException $exception) {
            if (User::byEmail($email)->exists()) {
                return [false, [409, __('Email already exists'), 'email_exists']];
            }

            throw $exception;
        }

        // 余额制：登记邀请奖励待发记录 + 开通免费试用（仅 VPN，方案 8/9 节）
        \App\Services\Billing\InviteRewardService::recordRegistration($user, $inviteCode ? (string) $inviteCode : null);
        \App\Services\Billing\TrialService::grantOnRegister($user, $request->input('device_id') ? (string) $request->input('device_id') : null);

        HookManager::call('user.register.after', $user);

        // 更新最近登录时间
        $user->last_login_at = time();
        $user->save();

        // 更新IP注册计数
        if ((int) admin_setting('register_limit_by_ip_enable', 0)) {
            $registerCountByIP = Cache::get(CacheKey::get('REGISTER_IP_RATE_LIMIT', $request->ip())) ?? 0;
            Cache::put(
                CacheKey::get('REGISTER_IP_RATE_LIMIT', $request->ip()),
                (int) $registerCountByIP + 1,
                (int) admin_setting('register_limit_expire', 60) * 60
            );
        }

        return [true, $user];
    }
}