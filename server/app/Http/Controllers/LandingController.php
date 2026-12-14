<?php

namespace App\Http\Controllers;

use App\Services\Billing\PricingService;
use App\Services\EntityService;
use Illuminate\Http\Response;

/**
 * 落地页（方案七第4项）：取消登录隐藏，恢复公开落地页。
 * 繁体中文（香港用词）为主、简体可切换；突出 AI 应用加速+按量计费；
 * 境外主体信息位与协议链接齐备（主体未就绪只露品牌）。
 * 客户端下载文件仍登录后签名下载（文件分发口径不变）。
 */
class LandingController extends Controller
{
    public function index(): Response
    {
        $pricing = PricingService::all();
        return response()->view('landing', [
            'entity' => EntityService::info(),
            'hkdPerGb' => $pricing['traffic_price_hkd_per_gb'] ?? 0.38,
            'cnyPerGb' => $pricing['traffic_price_yuan_per_gb'] ?? 0.35,
        ])->header('Cache-Control', 'public, max-age=300');
    }

    /** 兼容旧 /user/landing：同公开落地页内容。 */
    public function content(): Response
    {
        return $this->index();
    }
}
