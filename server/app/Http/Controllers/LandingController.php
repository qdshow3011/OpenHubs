<?php

namespace App\Http\Controllers;

use Illuminate\Http\Response;

/**
 * 落地页（2026-12-14 口径）：登录后才能查阅。
 *
 * 登录态是 localStorage 里的 Sanctum 令牌，服务端根路由无法直接判定，
 * 故拆两步：
 *   1. index() 只下发登录入口壳（landing.blade.php），不含任何介绍内容；
 *      壳页 JS 检测到登录令牌后才请求内容，无令牌不发请求。
 *   2. content() 下发落地内容片段（landing-content.blade.php，含下载入口），
 *      路由带 user 鉴权中间件，未登录直链一律 403，拿不到内容。
 */
class LandingController extends Controller
{
    /** 根路径：极简登录入口壳，未登录只见登录入口。 */
    public function index(): Response
    {
        return response()->view('landing')
            ->header('Cache-Control', 'no-store');
    }

    /** 落地内容片段：须登录（路由 user 中间件），禁止缓存外泄。 */
    public function content(): Response
    {
        return response()->view('landing-content')
            ->header('Cache-Control', 'private, no-store');
    }
}
