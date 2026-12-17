<?php
namespace App\Http\Routes\V2;

use App\Http\Controllers\V2\Admin\ConfigController;
use App\Http\Controllers\V2\Admin\MailTemplateController;
use App\Http\Controllers\V2\Admin\PlanController;
use App\Http\Controllers\V2\Admin\Server\GroupController;
use App\Http\Controllers\V2\Admin\Server\RouteController;
use App\Http\Controllers\V2\Admin\Server\LatencyController;
use App\Http\Controllers\V2\Admin\Server\ManageController;
use App\Http\Controllers\V2\Admin\Server\MachineController;
use App\Http\Controllers\V2\Admin\Server\UpstreamSubscriptionController;
use App\Http\Controllers\V2\Admin\OrderController;
use App\Http\Controllers\V2\Admin\UserController;
use App\Http\Controllers\V2\Admin\StatController;
use App\Http\Controllers\V2\Admin\VpnUsageController;
use App\Http\Controllers\V2\Admin\NoticeController;
use App\Http\Controllers\V2\Admin\TicketController;
use App\Http\Controllers\V2\Admin\CouponController;
use App\Http\Controllers\V2\Admin\GiftCardController;
use App\Http\Controllers\V2\Admin\KnowledgeController;
use App\Http\Controllers\V2\Admin\PaymentController;
use App\Http\Controllers\V2\Admin\SystemController;
use App\Http\Controllers\V2\Admin\ThemeController;
use App\Http\Controllers\V2\Admin\TrafficResetController;
use App\Http\Controllers\V2\Admin\AiController;
use App\Http\Controllers\V2\Admin\AiAppRegistryController;
use App\Http\Controllers\V2\Admin\BalanceController;
use App\Http\Controllers\V2\Admin\BillingController;
use App\Http\Controllers\V2\Admin\DualAppController;
use Illuminate\Contracts\Routing\Registrar;

class AdminRoute
{
    public function map(Registrar $router)
    {
        $router->group([
            'prefix' => admin_setting('secure_path', admin_setting('frontend_admin_path', hash('crc32b', config('app.key')))),
            'middleware' => ['admin', 'log'],
        ], function ($router) {
            // Config
            $router->group([
                'prefix' => 'config'
            ], function ($router) {
                $router->get('/fetch', [ConfigController::class, 'fetch']);
                $router->post('/save', [ConfigController::class, 'save']);
                $router->get('/getEmailTemplate', [ConfigController::class, 'getEmailTemplate']);
                $router->get('/getThemeTemplate', [ConfigController::class, 'getThemeTemplate']);
                $router->post('/setTelegramWebhook', [ConfigController::class, 'setTelegramWebhook']);
                $router->post('/testSendMail', [ConfigController::class, 'testSendMail']);
            });

            // 节点延迟
            $router->group([
                'prefix' => 'server/latency'
            ], function ($router) {
                $router->get('/list', [LatencyController::class, 'list']);
                $router->post('/restore', [LatencyController::class, 'restore']);
                $router->post('/test', [LatencyController::class, 'test']);
                $router->get('/history', [LatencyController::class, 'history']);
            });

            // AI 大模型
            $router->group([
                'prefix' => 'ai'
            ], function ($router) {
                $router->get('/config/fetch', [AiController::class, 'fetchConfig']);
                $router->post('/config/save', [AiController::class, 'saveConfig']);
                $router->get('/models', [AiController::class, 'models']);
                $router->post('/models/toggle', [AiController::class, 'toggleModel']);
                $router->get('/user-overview', [AiController::class, 'userOverview']);
                $router->get('/usage-logs', [AiController::class, 'usageLogs']);
                $router->post('/sync-models', [AiController::class, 'syncModels']);
                // 方案九：大模型三分类（顶级前20、开源/免费各前10）同步与查看、首字延迟统计
                $router->get('/model-categories', [AiController::class, 'modelCategories']);
                $router->post('/model-categories/sync', [AiController::class, 'syncModelCategories']);
                $router->post('/model-categories/manual', [AiController::class, 'manualModelCategory']);
                $router->get('/first-token-stats', [AiController::class, 'firstTokenStats']);
                // 方案九旧应用仓库路由保留兼容（外部条目已归档清除，下发改内部应用）
                $router->get('/app-store', [AiController::class, 'appRecommendations']);
                $router->post('/app-store/create', [AiController::class, 'createAppRecommendation']);
                $router->post('/app-store/update', [AiController::class, 'updateAppRecommendation']);
                $router->post('/app-store/toggle', [AiController::class, 'toggleAppRecommendation']);
                $router->post('/app-store/delete', [AiController::class, 'deleteAppRecommendation']);
                $router->post('/app-store/sort', [AiController::class, 'sortAppRecommendations']);
                $router->post('/adjust-quota', [AiController::class, 'adjustQuota']);
                $router->get('/usage-summary', [AiController::class, 'usageSummary']);
                $router->post('/models/create', [AiController::class, 'createModel']);
                $router->post('/models/update', [AiController::class, 'updateModel']);
                $router->post('/models/delete', [AiController::class, 'deleteModel']);
                // AI渠道管理
                $router->get('/channels', [AiController::class, 'channels']);
                $router->post('/channels/create', [AiController::class, 'createChannel']);
                $router->post('/channels/update', [AiController::class, 'updateChannel']);
                $router->post('/channels/delete', [AiController::class, 'deleteChannel']);
                $router->post('/channels/toggle', [AiController::class, 'toggleChannel']);
                $router->post('/channels/set-default', [AiController::class, 'setDefaultChannel']);
                $router->post('/channels/test', [AiController::class, 'testChannel']);
                // AI虚拟密钥（管理员）
                $router->get('/keys', [AiController::class, 'adminKeys']);
                $router->post('/keys/create', [AiController::class, 'createAdminKey']);
                $router->post('/keys/toggle', [AiController::class, 'toggleAdminKey']);
                $router->post('/keys/delete', [AiController::class, 'deleteAdminKey']);
                // AI用户额度列表与变动日志
                $router->get('/entitlements', [AiController::class, 'entitlementList']);
                $router->get('/quota-logs', [AiController::class, 'quotaLogs']);
                $router->post('/entitlements/toggle', [AiController::class, 'toggleEntitlement']);
                $router->post('/entitlements/reset-usage', [AiController::class, 'resetEntitlementUsage']);
                // AI兑换码（用户侧兑换：POST /api/v1/user/ai/redeem）
                $router->get('/redeem-codes', [AiController::class, 'redeemCodes']);
                $router->post('/redeem-codes/generate', [AiController::class, 'generateRedeemCodes']);
                $router->post('/redeem-codes/void', [AiController::class, 'voidRedeemCode']);
                // 应用推荐管理（客户端/个人中心下发，保存即生效）
                $router->get('/app-recommendations', [AiController::class, 'appRecommendations']);
                $router->post('/app-recommendations/create', [AiController::class, 'createAppRecommendation']);
                $router->post('/app-recommendations/update', [AiController::class, 'updateAppRecommendation']);
                $router->post('/app-recommendations/toggle', [AiController::class, 'toggleAppRecommendation']);
                $router->post('/app-recommendations/delete', [AiController::class, 'deleteAppRecommendation']);
                // 内部应用管理（AI应用修改方案+方案11）：八应用开关/排序/可用模型/默认口径/宣传语推荐
                $router->get('/internal-apps', [AiController::class, 'internalApps']);
                $router->post('/internal-apps/update', [AiController::class, 'updateInternalApp']);
                $router->post('/internal-apps/sort', [AiController::class, 'sortInternalApps']);
                // OpenHubs方案2第6项 应用仓库化：手工添加/编辑/删除应用程序
                $router->post('/internal-apps/create', [AiAppRegistryController::class, 'create']);
                $router->post('/internal-apps/registry-update', [AiAppRegistryController::class, 'update']);
                $router->post('/internal-apps/delete', [AiAppRegistryController::class, 'delete']);
                // 方案12：原联网搜索历史迁移状态/重试（日志归档）
                $router->get('/search-history-migration', [AiController::class, 'searchHistoryMigration']);
                $router->post('/search-history-migration/retry', [AiController::class, 'retrySearchHistoryMigration']);
                // 方案11 词库管理：词书/单词增删改、导入导出、上下架、版本回滚（记审计）
                $router->get('/vocab/books', [\App\Http\Controllers\V2\Admin\VocabController::class, 'books']);
                $router->post('/vocab/books/save', [\App\Http\Controllers\V2\Admin\VocabController::class, 'saveBook']);
                $router->post('/vocab/books/delete', [\App\Http\Controllers\V2\Admin\VocabController::class, 'deleteBook']);
                $router->get('/vocab/words', [\App\Http\Controllers\V2\Admin\VocabController::class, 'words']);
                $router->post('/vocab/words/save', [\App\Http\Controllers\V2\Admin\VocabController::class, 'saveWord']);
                $router->post('/vocab/words/delete', [\App\Http\Controllers\V2\Admin\VocabController::class, 'deleteWord']);
                $router->post('/vocab/import', [\App\Http\Controllers\V2\Admin\VocabController::class, 'import']);
                $router->get('/vocab/export', [\App\Http\Controllers\V2\Admin\VocabController::class, 'export']);
                $router->get('/vocab/versions', [\App\Http\Controllers\V2\Admin\VocabController::class, 'versions']);
                $router->post('/vocab/rollback', [\App\Http\Controllers\V2\Admin\VocabController::class, 'rollback']);
            });

            // 双 App 统一管理：注册/流水/订单/设备来源、公告知识库投放、双站文案版本
            $router->group(['prefix' => 'dual-app'], function ($router) {
                $router->get('/overview', [DualAppController::class, 'overview']);
                $router->get('/recent', [DualAppController::class, 'recent']);
                $router->post('/site/save', [DualAppController::class, 'saveSite']);
                $router->post('/target/save', [DualAppController::class, 'saveTarget']);
            });

            // Balance / recharge
            $router->group(['prefix' => 'balance'], function ($router) {
                $router->get('/users', [BalanceController::class, 'users']);
                $router->post('/adjust', [BalanceController::class, 'adjust']);
                $router->get('/recharge-orders', [BalanceController::class, 'rechargeOrders']);
                $router->get('/logs', [BalanceController::class, 'logs']);
            });

            // 余额制：价格参数 / 榜单 / 邀请奖励 / 流量扣费 / 迁移对账
            $router->group(['prefix' => 'billing'], function ($router) {
                $router->get('/pricing', [BillingController::class, 'pricing']);
                $router->post('/pricing/save', [BillingController::class, 'savePricing']);
                $router->get('/price-change-logs', [BillingController::class, 'priceChangeLogs']);
                $router->get('/ranking', [BillingController::class, 'ranking']);
                $router->post('/ranking/sync', [BillingController::class, 'syncRanking']);
                $router->get('/invite-rewards', [BillingController::class, 'inviteRewards']);
                $router->post('/invite-rewards/freeze', [BillingController::class, 'freezeInviteReward']);
                $router->get('/traffic-billing-logs', [BillingController::class, 'trafficBillingLogs']);
                $router->get('/migration-report', [BillingController::class, 'migrationReport']);
                $router->post('/refund-recharge', [BillingController::class, 'refundRecharge']);
                // 软件年费：订单流水 + 存量赠送一年（默认演练，execute=1 才执行）
                $router->get('/annual-fee-orders', [BillingController::class, 'annualFeeOrders']);
                $router->post('/annual-fee/grant-existing', [BillingController::class, 'grantAnnualFeeExisting']);
                // 方案七：支付通道开关/排序/密钥 + 模拟回调 + 对账
                $router->get('/payment-channels', [BillingController::class, 'paymentChannels']);
                $router->post('/payment-channels/save', [BillingController::class, 'savePaymentChannels']);
                $router->post('/payment-channels/simulate-webhook', [BillingController::class, 'simulatePaymentWebhook']);
                $router->get('/payment-reconciliation', [BillingController::class, 'paymentReconciliation']);
                $router->post('/payment-channels/simulate-full-chain', [BillingController::class, 'simulatePaymentFullChain']);
                // 财务管理：充值/邀请/返佣/OP余额
                $router->get('/finance-overview', [BillingController::class, 'financeOverview']);
                $router->get('/recharge-management', [BillingController::class, 'rechargeManagement']);
                $router->post('/recharge-management/manual-credit', [BillingController::class, 'manualCreditRecharge']);
                $router->get('/invite-management', [BillingController::class, 'inviteManagement']);
                $router->post('/commission-rate/save', [BillingController::class, 'saveCommissionRate']);
                $router->get('/openrouter-balance', [BillingController::class, 'openRouterBalance']);
                $router->post('/openrouter-balance/threshold', [BillingController::class, 'openRouterBalance']);
            });

            // Mail Templates
            $router->group([
                'prefix' => 'mail/template'
            ], function ($router) {
                $router->get('/list', [MailTemplateController::class, 'list']);
                $router->get('/get', [MailTemplateController::class, 'get']);
                $router->post('/save', [MailTemplateController::class, 'save']);
                $router->post('/reset', [MailTemplateController::class, 'reset']);
                $router->post('/test', [MailTemplateController::class, 'test']);
            });

            // Plan
            $router->group([
                'prefix' => 'plan'
            ], function ($router) {
                $router->get('/fetch', [PlanController::class, 'fetch']);
                $router->post('/save', [PlanController::class, 'save']);
                $router->post('/drop', [PlanController::class, 'drop']);
                $router->post('/update', [PlanController::class, 'update']);
                $router->post('/sort', [PlanController::class, 'sort']);
            });

            // Server
            $router->group([
                'prefix' => 'server/group'
            ], function ($router) {
                $router->get('/fetch', [GroupController::class, 'fetch']);
                $router->get('/health', [GroupController::class, 'health']);
                $router->post('/save', [GroupController::class, 'save']);
                $router->post('/drop', [GroupController::class, 'drop']);
            });
            $router->group([
                'prefix' => 'server/route'
            ], function ($router) {
                $router->get('/fetch', [RouteController::class, 'fetch']);
                $router->post('/save', [RouteController::class, 'save']);
                $router->post('/drop', [RouteController::class, 'drop']);
            });
            // 节点管理接口
            $router->group([
                'prefix' => 'server/manage'
            ], function ($router) {
                $router->get('/getNodes', [ManageController::class, 'getNodes']);
                $router->post('/update', [ManageController::class, 'update']);
                $router->post('/save', [ManageController::class, 'save']);
                $router->post('/drop', [ManageController::class, 'drop']);
                $router->post('/copy', [ManageController::class, 'copy']);
                $router->post('/sort', [ManageController::class, 'sort']);
                $router->post('/batchDelete', [ManageController::class, 'batchDelete']);
                $router->post('/batchUpdate', [ManageController::class, 'batchUpdate']);
                $router->post('/resetTraffic', [ManageController::class, 'resetTraffic']);
                $router->post('/batchResetTraffic', [ManageController::class, 'batchResetTraffic']);
                $router->get('/generateEchKey', [ManageController::class, 'generateEchKey']);
            });

            // 上游节点导入接口
            $router->group([
                'prefix' => 'server/upstream-subscription'
            ], function ($router) {
                $router->get('/fetch', [UpstreamSubscriptionController::class, 'fetch']);
                $router->post('/preview', [UpstreamSubscriptionController::class, 'preview']);
                $router->post('/save', [UpstreamSubscriptionController::class, 'save']);
                $router->post('/import', [UpstreamSubscriptionController::class, 'import']);
                $router->post('/sync', [UpstreamSubscriptionController::class, 'sync']);
                $router->post('/drop', [UpstreamSubscriptionController::class, 'drop']);
            });

            // 机器管理接口
            $router->group([
                'prefix' => 'server/machine'
            ], function ($router) {
                $router->get('/fetch', [MachineController::class, 'fetch']);
                $router->post('/save', [MachineController::class, 'save']);
                $router->post('/drop', [MachineController::class, 'drop']);
                $router->post('/resetToken', [MachineController::class, 'resetToken']);
                $router->get('/getToken', [MachineController::class, 'getToken']);
                $router->get('/installCommand', [MachineController::class, 'installCommand']);
                $router->get('/nodes', [MachineController::class, 'nodes']);
                $router->get('/history', [MachineController::class, 'history']);
            });

            // Order
            $router->group([
                'prefix' => 'order'
            ], function ($router) {
                $router->any('/fetch', [OrderController::class, 'fetch']);
                $router->post('/update', [OrderController::class, 'update']);
                $router->post('/assign', [OrderController::class, 'assign']);
                $router->post('/paid', [OrderController::class, 'paid']);
                $router->post('/cancel', [OrderController::class, 'cancel']);
                $router->post('/detail', [OrderController::class, 'detail']);
                $router->post('/destroy', [OrderController::class, 'destroy']);
            });

            // User
            $router->group([
                'prefix' => 'user'
            ], function ($router) {
                $router->any('/fetch', [UserController::class, 'fetch']);
                $router->post('/update', [UserController::class, 'update']);
                $router->get('/getUserInfoById', [UserController::class, 'getUserInfoById']);
                $router->post('/generate', [UserController::class, 'generate']);
                $router->post('/dumpCSV', [UserController::class, 'dumpCSV']);
                $router->post('/sendMail', [UserController::class, 'sendMail']);
                $router->post('/ban', [UserController::class, 'ban']);
                $router->post('/resetSecret', [UserController::class, 'resetSecret']);
                $router->post('/setInviteUser', [UserController::class, 'setInviteUser']);
                $router->post('/destroy', [UserController::class, 'destroy']);
            });

            // Stat
            $router->group([
                'prefix' => 'stat'
            ], function ($router) {
                $router->get('/getOverride', [StatController::class, 'getOverride']);
                $router->get('/getStats', [StatController::class, 'getStats']);
                $router->get('/getServerLastRank', [StatController::class, 'getServerLastRank']);
                $router->get('/getServerYesterdayRank', [StatController::class, 'getServerYesterdayRank']);
                $router->get('/getOrder', [StatController::class, 'getOrder']);
                $router->any('/getStatUser', [StatController::class, 'getStatUser']);
                $router->get('/getRanking', [StatController::class, 'getRanking']);
                $router->get('/getStatRecord', [StatController::class, 'getStatRecord']);
                $router->get('/getTrafficRank', [StatController::class, 'getTrafficRank']);
                // VPN 用量统计（管理后台“用量统计”页；与 AI 用量无关；单独
                // 控制器，不走 StatController——后者构造器直连 Redis）
                $router->get('/vpnUsageOverview', [VpnUsageController::class, 'vpnUsageOverview']);
                $router->get('/vpnUsageNodes', [VpnUsageController::class, 'vpnUsageNodes']);
                $router->get('/vpnUsageUsers', [VpnUsageController::class, 'vpnUsageUsers']);
                $router->get('/vpnUsageDaily', [VpnUsageController::class, 'vpnUsageDaily']);
                $router->get('/vpnUsageExport', [VpnUsageController::class, 'vpnUsageExport']);
            });

            // Notice
            $router->group([
                'prefix' => 'notice'
            ], function ($router) {
                $router->get('/fetch', [NoticeController::class, 'fetch']);
                $router->post('/save', [NoticeController::class, 'save']);
                $router->post('/update', [NoticeController::class, 'update']);
                $router->post('/drop', [NoticeController::class, 'drop']);
                $router->post('/show', [NoticeController::class, 'show']);
                $router->post('/sort', [NoticeController::class, 'sort']);
            });

            // Ticket
            $router->group([
                'prefix' => 'ticket'
            ], function ($router) {
                $router->any('/fetch', [TicketController::class, 'fetch']);
                $router->post('/reply', [TicketController::class, 'reply']);
                $router->post('/close', [TicketController::class, 'close']);
            });

            // Coupon
            $router->group([
                'prefix' => 'coupon'
            ], function ($router) {
                $router->any('/fetch', [CouponController::class, 'fetch']);
                $router->post('/generate', [CouponController::class, 'generate']);
                $router->post('/drop', [CouponController::class, 'drop']);
                $router->post('/show', [CouponController::class, 'show']);
                $router->post('/update', [CouponController::class, 'update']);
            });

            // Gift Card
            $router->group([
                'prefix' => 'gift-card'
            ], function ($router) {
                // Template management
                $router->any('/templates', [GiftCardController::class, 'templates']);
                $router->post('/create-template', [GiftCardController::class, 'createTemplate']);
                $router->post('/update-template', [GiftCardController::class, 'updateTemplate']);
                $router->post('/delete-template', [GiftCardController::class, 'deleteTemplate']);

                // Code management
                $router->post('/generate-codes', [GiftCardController::class, 'generateCodes']);
                $router->any('/codes', [GiftCardController::class, 'codes']);
                $router->post('/toggle-code', [GiftCardController::class, 'toggleCode']);
                $router->get('/export-codes', [GiftCardController::class, 'exportCodes']);
                $router->post('/update-code', [GiftCardController::class, 'updateCode']);
                $router->post('/delete-code', [GiftCardController::class, 'deleteCode']);

                // Usage records
                $router->any('/usages', [GiftCardController::class, 'usages']);

                // Statistics
                $router->any('/statistics', [GiftCardController::class, 'statistics']);
                $router->get('/types', [GiftCardController::class, 'types']);
            });

            // Knowledge
            $router->group([
                'prefix' => 'knowledge'
            ], function ($router) {
                $router->get('/fetch', [KnowledgeController::class, 'fetch']);
                $router->get('/getCategory', [KnowledgeController::class, 'getCategory']);
                $router->post('/save', [KnowledgeController::class, 'save']);
                $router->post('/show', [KnowledgeController::class, 'show']);
                $router->post('/drop', [KnowledgeController::class, 'drop']);
                $router->post('/sort', [KnowledgeController::class, 'sort']);
            });

            // Payment  
            $router->group([
                'prefix' => 'payment'
            ], function ($router) {
                $router->get('/fetch', [PaymentController::class, 'fetch']);
                $router->get('/getPaymentMethods', [PaymentController::class, 'getPaymentMethods']);
                $router->post('/getPaymentForm', [PaymentController::class, 'getPaymentForm']);
                $router->post('/save', [PaymentController::class, 'save']);
                $router->post('/drop', [PaymentController::class, 'drop']);
                $router->post('/show', [PaymentController::class, 'show']);
                $router->post('/sort', [PaymentController::class, 'sort']);
            });

            // System
            $router->group([
                'prefix' => 'system'
            ], function ($router) {
                $router->get('/getSystemStatus', [SystemController::class, 'getSystemStatus']);
                $router->get('/getQueueStats', [SystemController::class, 'getQueueStats']);
                $router->get('/getQueueWorkload', [SystemController::class, 'getQueueWorkload']);
                $router->get('/getQueueMasters', '\\Laravel\\Horizon\\Http\\Controllers\\MasterSupervisorController@index');
                $router->get('/getHorizonFailedJobs', [SystemController::class, 'getHorizonFailedJobs']);
                $router->any('/getAuditLog', [SystemController::class, 'getAuditLog']);
            });

            // Update
            // $router->group([
            //     'prefix' => 'update'
            // ], function ($router) {
            //     $router->get('/check', [UpdateController::class, 'checkUpdate']);
            //     $router->post('/execute', [UpdateController::class, 'executeUpdate']);
            // });

            // Theme
            $router->group([
                'prefix' => 'theme'
            ], function ($router) {
                $router->get('/getThemes', [ThemeController::class, 'getThemes']);
                $router->post('/upload', [ThemeController::class, 'upload']);
                $router->post('/delete', [ThemeController::class, 'delete']);
                $router->post('/saveThemeConfig', [ThemeController::class, 'saveThemeConfig']);
                $router->post('/getThemeConfig', [ThemeController::class, 'getThemeConfig']);
            });

            // Plugin
            $router->group([
                'prefix' => 'plugin'
            ], function ($router) {
                $router->get('/types', [\App\Http\Controllers\V2\Admin\PluginController::class, 'types']);
                $router->get('/getPlugins', [\App\Http\Controllers\V2\Admin\PluginController::class, 'index']);
                $router->post('/upload', [\App\Http\Controllers\V2\Admin\PluginController::class, 'upload']);
                $router->post('/delete', [\App\Http\Controllers\V2\Admin\PluginController::class, 'delete']);
                $router->post('install', [\App\Http\Controllers\V2\Admin\PluginController::class, 'install']);
                $router->post('uninstall', [\App\Http\Controllers\V2\Admin\PluginController::class, 'uninstall']);
                $router->post('enable', [\App\Http\Controllers\V2\Admin\PluginController::class, 'enable']);
                $router->post('disable', [\App\Http\Controllers\V2\Admin\PluginController::class, 'disable']);
                $router->get('config', [\App\Http\Controllers\V2\Admin\PluginController::class, 'getConfig']);
                $router->post('config', [\App\Http\Controllers\V2\Admin\PluginController::class, 'updateConfig']);
                $router->post('upgrade', [\App\Http\Controllers\V2\Admin\PluginController::class, 'upgrade']);
            });

            // 流量重置管理
            $router->group([
                'prefix' => 'traffic-reset'
            ], function ($router) {
                $router->get('logs', [TrafficResetController::class, 'logs']);
                $router->get('stats', [TrafficResetController::class, 'stats']);
                $router->get('user/{userId}/history', [TrafficResetController::class, 'userHistory']);
                $router->post('reset-user', [TrafficResetController::class, 'resetUser']);
            });
        });

    }
}
