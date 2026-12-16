<?php
namespace App\Console\Commands;
use App\Services\Billing\AnnualFeeService;
use Illuminate\Console\Command;

/**
 * 存量用户过渡赠送一年软件年费（方案四第17项，拟定）。
 * 默认只演练不执行；确认后加 --execute 真正赠送。同批次同用户只赠一次。
 */
class GrantAnnualFeeYear extends Command {
    protected $signature = 'besthubs:grant-annual-fee-year {--execute : 真正执行赠送（默认只演练）} {--plan= : 已废止（单一档位），兼容忽略} {--batch=existing-users-1y : 赠送批次（幂等键）}';
    protected $description = '存量用户赠送一年软件年费（默认演练，--execute 执行，同批次幂等）';
    public function handle(): int {
        $result = AnnualFeeService::grantExistingUsersOneYear(
            !$this->option('execute'),
            (string) $this->option('batch'));
        $this->info(json_encode($result, JSON_UNESCAPED_UNICODE));
        if ($result['dry_run']) {
            $this->warn('演练模式：未赠送。确认后加 --execute 执行。');
        }
        return self::SUCCESS;
    }
}
