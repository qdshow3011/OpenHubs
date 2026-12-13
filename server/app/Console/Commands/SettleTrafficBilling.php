<?php
namespace App\Console\Commands;
use App\Services\Billing\TrafficBillingService;
use Illuminate\Console\Command;
/** VPN 流量每日汇总扣费（方案 6.3），默认结算昨天 */
class SettleTrafficBilling extends Command {
    protected $signature = 'besthubs:settle-traffic-billing {--date= : 结算日期 Y-m-d，默认昨天}';
    protected $description = '按 ¥0.35/GB×节点倍率结算昨日 VPN 流量费（试用额度优先）';
    public function handle(): int {
        $result = TrafficBillingService::settleDay($this->option('date') ?: null);
        $this->info(json_encode($result, JSON_UNESCAPED_UNICODE));
        return self::SUCCESS;
    }
}
