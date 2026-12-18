<?php

use App\Services\ThemeService;
use App\Services\UpdateService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\File;

/*
|--------------------------------------------------------------------------
| Web Routes
|--------------------------------------------------------------------------
|
| Here is where you can register web routes for your application. These
| routes are loaded by the RouteServiceProvider within a group which
| contains the "web" middleware group. Now create something great!
|
*/


$dashboard = function (Request $request) {
    if (admin_setting('app_url') && admin_setting('safe_mode_enable', 0)) {
        $requestHost = $request->getHost();
        $configHost = parse_url(admin_setting('app_url'), PHP_URL_HOST);
        
        if ($requestHost !== $configHost) {
            abort(403);
        }
    }

    $theme = admin_setting('frontend_theme', 'shtong');
    $themeService = new ThemeService();

    try {
        if (!$themeService->exists($theme)) {
            if ($theme !== 'shtong') {
                Log::warning('Theme not found, switching to default theme', ['theme' => $theme]);
                $theme = 'shtong';
                admin_setting(['frontend_theme' => $theme]);
            }
            $themeService->switch($theme);
        }

        if (!$themeService->getThemeViewPath($theme)) {
            throw new Exception('主题视图文件不存在');
        }

        $publicThemePath = public_path('theme/' . $theme);
        if (!File::exists($publicThemePath)) {
            $themePath = $themeService->getThemePath($theme);
            if (!$themePath || !File::copyDirectory($themePath, $publicThemePath)) {
                throw new Exception('主题初始化失败');
            }
            Log::info('Theme initialized in public directory', ['theme' => $theme]);
        }

        $renderParams = [
            'title' => admin_setting('app_name', 'BestHubs'),
            'theme' => $theme,
            'version' => app(UpdateService::class)->getCurrentVersion(),
            'description' => admin_setting('app_description', 'BestHubs'),
            'logo' => admin_setting('logo'),
            'theme_config' => $themeService->getConfig($theme)
        ];
        return view('theme::' . $theme . '.dashboard', $renderParams);
    } catch (Exception $e) {
        Log::error('Theme rendering failed', [
            'theme' => $theme,
            'error' => $e->getMessage()
        ]);
        abort(500, '主题加载失败');
    }
};

// 落地页公开（方案七第4项，取消登录隐藏）：繁体为主简体可切换，
// AI 应用加速+按量计费，境外主体信息与协议链接齐备。
Route::get('/', [\App\Http\Controllers\LandingController::class, 'index']);
Route::get('/legal/{doc}', [\App\Http\Controllers\LegalController::class, 'show'])
    ->where('doc', 'terms|privacy|refund');

// 客户端下载改登录后定向（方案四第 17 项）：发行文件移出 public，
// 存 storage/app/downloads/{version}/。登录用户先列文件/换短期签名链接，
// 再凭签名链接下载；旧公开直链 /downloads/... 一律 404。
// /user/landing 兼容旧入口（同公开落地页）；下载文件仍须登录签名。
Route::middleware(['user', 'throttle:60,1'])->group(function () {
    Route::get('/user/landing', [\App\Http\Controllers\LandingController::class, 'content']);
    Route::get('/user/downloads', [\App\Http\Controllers\DownloadController::class, 'index']);
    Route::get('/user/downloads/{version}/{file}/link', [\App\Http\Controllers\DownloadController::class, 'link'])
        ->where(['version' => 'v[0-9]+(\.[0-9]+){1,3}', 'file' => '[^/]+']);
});
Route::get('/download/{version}/{file}', [\App\Http\Controllers\DownloadController::class, 'download'])
    ->middleware('signed')
    ->where(['version' => 'v[0-9]+(\.[0-9]+){1,3}', 'file' => '[^/]+'])
    ->name('client.download');
Route::get('/downloads/{any}', function () {
    abort(404);
})->where('any', '.*');

// 下一版个人中心：以 AI最佳模型试用 对话为核心（参照 ChatGPT/LibreChat/LobeChat），
// 余额/账单/密钥/邀请/公告/文档/VPN 状态收纳侧栏；未登录先跳注册/登录（含邀请码），
// 登录后直达对话主界面。旧版 SPA 保留在 /dashboard-legacy（订单/工单等兼容入口），
// 登录态与新版共用同一 localStorage 键，两边互通。
$personalCenter = function () {
    return view('personal-center', [
        'title' => admin_setting('app_name', 'BestHubs'),
        'version' => app(UpdateService::class)->getCurrentVersion(),
    ]);
};
foreach (['dashboard', 'center', 'login', 'register', 'plan', 'order', 'node', 'traffic', 'invite', 'knowledge', 'ticket', 'profile', 'recharge', 'balance', 'ai'] as $path) {
    Route::get('/' . $path, $personalCenter);
    Route::get('/' . $path . '/{any}', $personalCenter)->where('any', '.*');
}
Route::get('/dashboard-legacy', $dashboard);
Route::get('/dashboard-legacy/{any}', $dashboard)->where('any', '.*');
Route::get('/forgetpassword', $dashboard);

//TODO:: 兼容
Route::get('/' . admin_setting('secure_path', admin_setting('frontend_admin_path', hash('crc32b', config('app.key')))), function () {
    return view('admin', [
        'title' => admin_setting('app_name', 'BestHubs'),
        'theme_sidebar' => admin_setting('frontend_theme_sidebar', 'light'),
        'theme_header' => admin_setting('frontend_theme_header', 'dark'),
        'theme_color' => admin_setting('frontend_theme_color', 'default'),
        'background_url' => admin_setting('frontend_background_url'),
        'version' => app(UpdateService::class)->getCurrentVersion(),
        'logo' => admin_setting('logo'),
        'secure_path' => admin_setting('secure_path', admin_setting('frontend_admin_path', hash('crc32b', config('app.key'))))
    ]);
});

Route::get('/' . admin_setting('secure_path', admin_setting('frontend_admin_path', hash('crc32b', config('app.key')))) . '/upstream-subscription', function () {
    return view('admin-upstream-subscription', [
        'title' => admin_setting('app_name', 'BestHubs'),
        'secure_path' => admin_setting('secure_path', admin_setting('frontend_admin_path', hash('crc32b', config('app.key'))))
    ]);
});

Route::get('/' . admin_setting('secure_path', admin_setting('frontend_admin_path', hash('crc32b', config('app.key')))) . '/balance-management', function () {
    return view('admin-balance', [
        'secure_path' => admin_setting('secure_path', admin_setting('frontend_admin_path', hash('crc32b', config('app.key'))))
    ]);
});

Route::get('/' . admin_setting('secure_path', admin_setting('frontend_admin_path', hash('crc32b', config('app.key')))) . '/ai-management', function () {
    return view('admin-ai-manage', [
        'secure_path' => admin_setting('secure_path', admin_setting('frontend_admin_path', hash('crc32b', config('app.key'))))
    ]);
});

Route::get('/' . admin_setting('secure_path', admin_setting('frontend_admin_path', hash('crc32b', config('app.key')))) . '/latency-management', function () {
    return view('admin-latency', [
        'secure_path' => admin_setting('secure_path', admin_setting('frontend_admin_path', hash('crc32b', config('app.key'))))
    ]);
});

Route::get('/' . admin_setting('secure_path', admin_setting('frontend_admin_path', hash('crc32b', config('app.key')))) . '/usage-management', function () {
    return view('admin-vpn-usage', [
        'secure_path' => admin_setting('secure_path', admin_setting('frontend_admin_path', hash('crc32b', config('app.key'))))
    ]);
});

Route::get('/' . (admin_setting('subscribe_path', 's')) . '/{token}', [\App\Http\Controllers\V1\Client\ClientController::class, 'subscribe'])
    ->middleware('client')
    ->name('client.subscribe');