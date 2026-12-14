<?php
namespace App\Console\Commands;
use App\Services\Billing\AnnualFeeConversionService;
use Illuminate\Console\Command;

/**
 * 存量年费权益折算余额（方案七第4项）。
 * 默认演练模式不执行；确认后加 --execute。同批次同用户只折算一次。
 */
class AnnualFeeToBalance extends Command {
    protected $signature = 'besthubs:annual-fee-to-balance {--execute : 真正执行折算（默认只演练）} {--batch=plan7-annual-to-balance : 折算批次（幂等键）}';
    protected $description = '存量年费权益按剩余天数折算余额（默认演练，--execute 执行）';
    public function handle(): int {
        $result = AnnualFeeConversionService::run(!$this->option('execute'), (string) $this->option('batch'));
        $this->info(json_encode($result, JSON_UNESCAPED_UNICODE));
        if ($result['dry_run']) $this->warn('演练模式：未执行折算。确认后加 --execute。');
        return self::SUCCESS;
    }
}
