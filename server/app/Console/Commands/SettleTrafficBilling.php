<?php
namespace App\Console\Commands;
use App\Services\Billing\TrafficBillingService;
use Illuminate\Console\Command;
/** 连接流量结算（方案八第1、2项）：以客户端上报入账；默认结算近8天覆盖离线补报窗口，差额入账幂等 */
class SettleTrafficBilling extends Command {
    protected $signature = 'besthubs:settle-traffic-billing {--date= : 结算日期 Y-m-d，默认近8天}';
    protected $description = '按客户端上报结算连接流量（默认近8天差额入账；traffic_billing_enabled=0 时只统计不扣费）';
    public function handle(): int {
        $result = $this->option('date')
            ? TrafficBillingService::settleDay($this->option('date'))
            : TrafficBillingService::settleRecent(8);
        $this->info(json_encode($result, JSON_UNESCAPED_UNICODE));
        return self::SUCCESS;
    }
}
