<?php
namespace App\Http\Routes\V1;

use App\Http\Controllers\V1\Guest\CommController;
use App\Http\Controllers\V1\Guest\PaymentController;
use App\Http\Controllers\V1\DiscontinuedController;
use App\Http\Controllers\V1\Guest\TelegramController;
use App\Http\Controllers\V1\User\ClientSyncController;
use Illuminate\Contracts\Routing\Registrar;

class GuestRoute
{
    public function map(Registrar $router)
    {
        $router->group([
            'prefix' => 'guest'
        ], function ($router) {
            // Plan
            $router->any('/plan/fetch', [DiscontinuedController::class, 'plan']); // v0.2.2 套餐已取消
            // Telegram
            $router->post('/telegram/webhook', [TelegramController::class, 'webhook']);
            // Payment
            $router->match(['get', 'post'], '/payment/notify/{method}/{uuid}', [PaymentController::class, 'notify']);
            // 方案七多通道 Webhook（Stripe/Paddle/Airwallex/QFPay/AsiaPay 验签入账）
            $router->post('/payment/webhook/{channel}', [PaymentController::class, 'channelWebhook']);
            // Comm
            $router->get('/comm/config', [CommController::class, 'config']);
            // 未登录同步：价格参数 + 模型榜单
            $router->get('/client/sync', [ClientSyncController::class, 'guestSync']);
        });
    }
}
