<?php
namespace App\Console\Commands;
use App\Services\Billing\TrafficBillingService;
use Illuminate\Console\Command;
/** 连接流量每日汇总（方案四第17项）：默认只统计不扣费，开关开启才扣费；默认结算昨天 */
class SettleTrafficBilling extends Command {
    protected $signature = 'besthubs:settle-traffic-billing {--date= : 结算日期 Y-m-d，默认昨天}';
    protected $description = '汇总昨日连接流量用量（默认只统计不扣费；traffic_billing_enabled=1 时恢复 ¥0.35/GB×倍率扣费）';
    public function handle(): int {
        $result = TrafficBillingService::settleDay($this->option('date') ?: null);
        $this->info(json_encode($result, JSON_UNESCAPED_UNICODE));
        return self::SUCCESS;
    }
}
