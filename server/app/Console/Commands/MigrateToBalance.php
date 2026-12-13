<?php
namespace App\Console\Commands;
use App\Services\Billing\PlanMigrationService;
use Illuminate\Console\Command;
/**
 * 存量套餐迁移到充值余额制（方案 6.1）。
 * 默认 dry-run 只出对账报告；--execute 才入账并翻 billing_mode，
 * 执行前必须先备份 DB 并核对报告（本命令不做备份、不自动执行）。
 */
class MigrateToBalance extends Command {
    protected $signature = 'besthubs:migrate-to-balance {--execute : 真正执行迁移（默认只出对账报告）} {--report= : 报告 JSON 输出路径} {--no-flip : 执行但不翻 billing_mode}';
    protected $description = '套餐剩余流量+AI额度折算余额迁移（默认 dry-run 对账）';
    public function handle(): int {
        if (!$this->option('execute')) {
            $report = PlanMigrationService::report() + ['reconcile' => PlanMigrationService::reconcile()];
            $this->outputReport($report);
            $this->warn('dry-run：未执行任何入账。确认备份 DB 并核对报告后加 --execute。');
            return self::SUCCESS;
        }
        if (!$this->confirm('已备份生产 DB 并核对对账报告？执行后将入账折算余额' . ($this->option('no-flip') ? '' : '并翻转 billing_mode=balance'))) {
            $this->warn('已取消');
            return self::SUCCESS;
        }
        $result = PlanMigrationService::execute(flipMode: !$this->option('no-flip'));
        $this->outputReport($result);
        return self::SUCCESS;
    }
    private function outputReport(array $report): void {
        $json = json_encode($report, JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT);
        if ($path = $this->option('report')) {
            file_put_contents($path, $json);
            $this->info('报告已写 ' . $path);
        }
        $totals = $report['totals'] ?? $report['report_totals'] ?? [];
        $this->info('用户数 ' . ($totals['users'] ?? '-') . '，折算合计 ¥' . round(($totals['total_cents'] ?? 0) / 100, 2)
            . '（流量 ¥' . round(($totals['traffic_cents'] ?? 0) / 100, 2)
            . ' + AI额度 ¥' . round(($totals['ai_quota_cents'] ?? 0) / 100, 2) . '）');
        if (!$this->option('report')) {
            $this->line($json);
        }
    }
}
