<?php
namespace App\Console\Commands;
use App\Services\Ai\ModelRankingService;
use Illuminate\Console\Command;
/** 每日抓取 OpenRouter 排行榜梳理精选 16（方案第 4 节）；--seed 落编制日快照 */
class SyncModelRanking extends Command {
    protected $signature = 'besthubs:sync-model-ranking {--seed : 落方案编制日快照种子（不抓取、不公告）}';
    protected $description = '抓取 OpenRouter 智能指数榜单，更新闭源10+开源6精选模型';
    public function handle(ModelRankingService $service): int {
        try {
            $result = $this->option('seed') ? $service->applySeed() : $service->fetchAndApply();
            $this->info(json_encode($result, JSON_UNESCAPED_UNICODE));
            return self::SUCCESS;
        } catch (\Throwable $e) {
            $this->error($e->getMessage());
            return self::FAILURE;
        }
    }
}
