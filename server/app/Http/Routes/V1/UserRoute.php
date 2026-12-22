<?php
namespace App\Http\Routes\V1;

use App\Http\Controllers\V1\User\ClientController;
use App\Http\Controllers\V1\User\CommController;
use App\Http\Controllers\V1\User\GiftCardController;
use App\Http\Controllers\V1\User\InviteController;
use App\Http\Controllers\V1\User\KnowledgeController;
use App\Http\Controllers\V1\User\LatencyController;
use App\Http\Controllers\V1\User\TrafficReportController;
use App\Http\Controllers\V1\User\NoticeController;
use App\Http\Controllers\V1\DiscontinuedController;
use App\Http\Controllers\V1\User\ServerController;
use App\Http\Controllers\V1\User\StatController;
use App\Http\Controllers\V1\User\TelegramController;
use App\Http\Controllers\V1\User\TicketController;
use App\Http\Controllers\V1\User\UserController;
use App\Http\Controllers\V1\User\AiController;
use App\Http\Controllers\V1\User\AiAppsController;
use App\Http\Controllers\V1\User\BalanceController;
use App\Http\Controllers\V1\User\AnnualFeeController;
use App\Http\Controllers\V1\User\ClientSyncController;
use Illuminate\Contracts\Routing\Registrar;

class UserRoute
{
    public function map(Registrar $router)
    {
        $router->group([
            'prefix' => 'user',
            'middleware' => 'user'
        ], function ($router) {
            // User
            $router->get('/resetSecurity', [UserController::class, 'resetSecurity']);
            $router->get('/info', [UserController::class, 'info']);
            $router->post('/changePassword', [UserController::class, 'changePassword']);
            $router->post('/update', [UserController::class, 'update']);
            $router->get('/getSubscribe', [UserController::class, 'getSubscribe']);
            $router->get('/getStat', [UserController::class, 'getStat']);
            $router->get('/checkLogin', [UserController::class, 'checkLogin']);
            $router->post('/transfer', [UserController::class, 'transfer']);
            $router->post('/getQuickLoginUrl', [UserController::class, 'getQuickLoginUrl']);
            $router->get('/getActiveSession', [UserController::class, 'getActiveSession']);
            $router->post('/removeActiveSession', [UserController::class, 'removeActiveSession']);
            // v0.2.2 取消商店/套餐订单：旧接口 410 明确原因；
            // 支付方式迁到余额口径，旧路径保留别名兼容已发版客户端。
            $router->any('/order/save', [DiscontinuedController::class, 'plan']);
            $router->any('/order/checkout', [DiscontinuedController::class, 'plan']);
            $router->any('/order/check', [DiscontinuedController::class, 'plan']);
            $router->any('/order/detail', [DiscontinuedController::class, 'plan']);
            $router->any('/order/fetch', [DiscontinuedController::class, 'plan']);
            $router->any('/order/cancel', [DiscontinuedController::class, 'plan']);
            $router->get('/order/getPaymentMethod', [BalanceController::class, 'paymentMethods']);
            $router->get('/balance/payment-methods', [BalanceController::class, 'paymentMethods']);
            // Balance / recharge
            $router->get('/balance/info', [BalanceController::class, 'info']);
            $router->post('/balance/recharge', [BalanceController::class, 'recharge']);
            $router->get('/balance/check', [BalanceController::class, 'check']);
            $router->get('/balance/recharge/orders', [BalanceController::class, 'rechargeOrders']);
            $router->post('/balance/recharge/continue', [BalanceController::class, 'continueRecharge']);
            $router->post('/balance/recharge/cancel', [BalanceController::class, 'cancelRecharge']);
            // 统一账单 / 价格参数 / 预警阈值（余额制）
            $router->get('/balance/bill', [BalanceController::class, 'bill']);
            $router->get('/balance/pricing', [BalanceController::class, 'pricing']);
            $router->post('/balance/warn-threshold', [BalanceController::class, 'setWarnThreshold']);
            // 软件年费（方案四第17项）：状态/订单 + 余额支付开通续费
            $router->get('/annual-fee', [AnnualFeeController::class, 'info']);
            $router->post('/annual-fee/purchase', [AnnualFeeController::class, 'purchase']);
            // 客户端启动同步：榜单 + 价格 + 余额/试用
            $router->get('/client/sync', [ClientSyncController::class, 'sync'])
                ->middleware('throttle:60,1');
            // Plan（已取消，410）
            $router->any('/plan/fetch', [DiscontinuedController::class, 'plan']);
            // Invite
            $router->get('/invite/save', [InviteController::class, 'save']);
            $router->get('/invite/fetch', [InviteController::class, 'fetch']);
            $router->get('/invite/details', [InviteController::class, 'details']);
            // Notice
            $router->get('/notice/fetch', [NoticeController::class, 'fetch']);
            $router->post('/notice/read', [NoticeController::class, 'markRead']);
            $router->get('/notice/detail', [NoticeController::class, 'detail']);
            // Ticket
            $router->post('/ticket/reply', [TicketController::class, 'reply']);
            $router->post('/ticket/close', [TicketController::class, 'close']);
            $router->post('/ticket/save', [TicketController::class, 'save']);
            $router->get('/ticket/fetch', [TicketController::class, 'fetch']);
            $router->post('/ticket/withdraw', [TicketController::class, 'withdraw']);
            // Server
            $router->get('/server/fetch', [ServerController::class, 'fetch']);
            $router->post('/servers/report-latency', [LatencyController::class, 'report'])
                ->middleware('throttle:30,1');
            // 客户端流量上报（用户×节点×日累计值；与延迟上报同一鉴权与节流）
            $router->post('/servers/report-traffic', [TrafficReportController::class, 'report'])
                ->middleware('throttle:30,1');
            // Client bootstrap / devices / subscription reset
            $router->get('/client/bootstrap', [ClientController::class, 'bootstrap'])
                ->middleware('throttle:60,1');
            $router->get('/client/groups', [ClientController::class, 'groups'])
                ->middleware('throttle:60,1');
            $router->post('/client/groups', [ClientController::class, 'saveGroups'])
                ->middleware('throttle:30,1');
            $router->get('/client/devices', [ClientController::class, 'devices'])
                ->middleware('throttle:60,1');
            $router->post('/client/devices/register', [ClientController::class, 'registerDevice'])
                ->middleware('throttle:30,1');
            $router->post('/client/devices/remove', [ClientController::class, 'removeDevice'])
                ->middleware('throttle:30,1');
            $router->post('/client/subscription/reset', [ClientController::class, 'resetSubscription'])
                ->middleware('throttle:5,1');
            // Coupon（商店优惠券已取消，410）
            $router->any('/coupon/check', [DiscontinuedController::class, 'plan']);
            // Gift Card
            $router->post('/gift-card/check', [GiftCardController::class, 'check']);
            $router->post('/gift-card/redeem', [GiftCardController::class, 'redeem']);
            $router->get('/gift-card/history', [GiftCardController::class, 'history']);
            $router->get('/gift-card/detail', [GiftCardController::class, 'detail']);
            $router->get('/gift-card/types', [GiftCardController::class, 'types']);
            // Telegram
            $router->get('/telegram/getBotInfo', [TelegramController::class, 'getBotInfo']);
            // Comm
            $router->get('/comm/config', [CommController::class, 'config']);
            $router->Post('/comm/getStripePublicKey', [CommController::class, 'getStripePublicKey']);
            // Knowledge
            $router->get('/knowledge/fetch', [KnowledgeController::class, 'fetch']);
            $router->get('/knowledge/getCategory', [KnowledgeController::class, 'getCategory']);
            // Stat
            $router->get('/stat/getTrafficLog', [StatController::class, 'getTrafficLog']);
            // VPN 用量统计（个人中心“我的流量”页；只返回登录用户自己的数据）
            $router->get('/stat/vpnUsage', [StatController::class, 'vpnUsage']);
            // 本人按节点用量（客户端上报口径；旧版客户端未上报的节点 has_data=false）
            $router->get('/stat/vpnUsageByNode', [StatController::class, 'vpnUsageByNode']);
            // AI 大模型
            $router->get('/ai/overview', [AiController::class, 'overview']);
            // 方案九：大模型三分类（每类前3）与应用仓库同步
            $router->get('/ai/model-categories', [AiController::class, 'modelCategories']);
            $router->get('/ai/app-store', [AiController::class, 'appStore']);
            // 方案3：本人密钥清单返回完整密钥（listKeys/toOwnerArray）
            $router->get('/ai/keys', [AiController::class, 'listKeys']);
            $router->post('/ai/keys', [AiController::class, 'createKey']);
            $router->post('/ai/keys/{id}/update', [AiController::class, 'updateKey']);
            $router->post('/ai/keys/{id}/disable', [AiController::class, 'disableKey']);
            $router->post('/ai/keys/{id}/enable', [AiController::class, 'enableKey']);
            $router->post('/ai/keys/{id}/delete', [AiController::class, 'deleteKey']);
            $router->get('/ai/usage', [AiController::class, 'usage']);
            // AI用量聚合（图表页：按日/按模型/按来源+额度/预测/本月对比）
            $router->get('/ai/usage-summary', [AiController::class, 'usageSummary']);
            // AI应用修改方案：内部应用（更多/应用列表）
            $router->get('/ai/apps', [AiAppsController::class, 'index']);
            // AI应用商店第一批：角色形象包（列表/购买/启用）
            $router->get('/ai/persona-packs', [AiAppsController::class, 'personaPacks']);
            $router->post('/ai/persona-packs/{key}/buy', [AiAppsController::class, 'buyPersonaPack']);
            $router->post('/ai/persona-packs/{key}/activate', [AiAppsController::class, 'activatePersonaPack']);
            $router->post('/ai/apps/{key}/run', [AiAppsController::class, 'run']);
            $router->get('/ai/apps/{key}/history', [AiAppsController::class, 'history']);
            $router->post('/ai/apps/history/{id}/delete', [AiAppsController::class, 'deleteHistory']);
            // 方案12：应用使用次数（有效操作计数/未登录合并）、AI历史会话（含原联网搜索迁移）
            $router->post('/ai/apps/{key}/usage', [AiAppsController::class, 'recordUsage']);
            $router->post('/ai/apps/usage/merge', [AiAppsController::class, 'mergeUsage']);
            $router->get('/ai/chat-history', [AiController::class, 'chatHistory']);
            $router->post('/ai/chat-history/{id}/delete', [AiController::class, 'deleteChatHistory']);
            // 应用推荐清单（只读下发）
            $router->get('/ai/app-recommendations', [AiController::class, 'appRecommendations']);
            // 方案11「为你推荐」：最新应用宣传语（整卡直达应用）
            $router->get('/ai/recommendations', [AiController::class, 'recommendations']);
            // 方案五第14项：新建会话「为你推荐」问题（轮换约4条，后台可配置）
            $router->get('/ai/suggested-questions', [AiController::class, 'suggestedQuestions'])
                ->middleware('throttle:60,1');
            $router->post('/ai/chat', [AiController::class, 'chat']);
            // v0.2.0 阶段2：图片生成、应用助手、跨会话记忆、对话设置
            $router->post('/ai/images', [AiController::class, 'generateImage']);
            $router->get('/ai/assistants', [AiController::class, 'assistants']);
            $router->post('/ai/assistants', [AiController::class, 'createAssistant']);
            $router->post('/ai/assistants/{id}/update', [AiController::class, 'updateAssistant']);
            $router->post('/ai/assistants/{id}/delete', [AiController::class, 'deleteAssistant']);
            $router->get('/ai/memories', [AiController::class, 'memories']);
            $router->post('/ai/memories', [AiController::class, 'createMemory']);
            $router->post('/ai/memories/clear', [AiController::class, 'clearMemories']);
            $router->post('/ai/memories/{id}/delete', [AiController::class, 'deleteMemory']);
            $router->post('/ai/chat-settings', [AiController::class, 'updateChatSettings']);
            // AI 额度兑换码（个人中心“我的兑换码”页调用；控制器方法已上线，路由此前漏注册）
            $router->post('/ai/redeem', [AiController::class, 'redeem']);
            $router->get('/ai/redeem-codes', [AiController::class, 'myRedeemCodes']);
        });
    }
}
