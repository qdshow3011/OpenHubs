<?php

namespace App\Services\Ai;

use App\Models\AiModel;
use App\Models\AiModelRankingSnapshot;
use App\Models\PriceChangeLog;
use App\Services\Billing\NoticeService;
use App\Services\Billing\PricingService;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use RuntimeException;

/**
 * 模型排名每日抓取与同步（方案第 1/4/5 节）：
 * OpenRouter 排行榜 Artificial Analysis 智能指数，闭源前 10 + 开源前 6，
 * 结果存 DB（v2_ai_model 榜单字段 + 每日快照留档），新入围自动公告，
 * 抓取失败保留上一日结果并计数告警（连续 3 天升级，见 fail_streak）。
 * 手动停用（admin_disabled）的模型不自动恢复启用。
 */
class ModelRankingService
{
    /** 方案编制日快照（2026-12-12 榜单），首次部署种子；model_id 为 OpenRouter 口径，抓取时按 id/名称对齐修正 */
    public const SEED = [
        // [model_id, name, provider, group, rank, index, tagline]
        ['anthropic/claude-fable-5.2', 'Claude Fable 5.2', 'anthropic', 'closed', 1, 65, '综合最强，复杂推理与长程任务'],
        ['openai/gpt-6.3-astra', 'GPT-6.3 Astra', 'openai', 'closed', 2, 64, '综合次强，通用旗舰'],
        ['google/gemini-4-neon', 'Gemini 4 Neon', 'google', 'closed', 3, 62, '多模态与长上下文'],
        ['openai/gpt-6.2-astra', 'GPT-6.2 Astra', 'openai', 'closed', 4, 62, 'OpenAI 旗舰档'],
        ['google/gemini-4-carbon', 'Gemini 4 Carbon', 'google', 'closed', 5, 60, 'Google 主力档，性价比优于 Neon'],
        ['anthropic/claude-opus-5.5', 'Claude Opus 5.5', 'anthropic', 'closed', 6, 59, '编程与智能体主力'],
        ['openai/gpt-6-astra', 'GPT-6 Astra', 'openai', 'closed', 7, 57, '上代旗舰，稳定性参照'],
        ['openai/gpt-6.2-sol', 'GPT-6.2 Sol', 'openai', 'closed', 8, 57, 'OpenAI 主力档'],
        ['anthropic/claude-sonnet-5.5', 'Claude Sonnet 5.5', 'anthropic', 'closed', 9, 55, '日常主力，速度与成本均衡'],
        ['openai/gpt-6.1-sol', 'GPT-6.1 Sol', 'openai', 'closed', 10, 55, 'OpenAI 经济主力档'],
        ['moonshotai/kimi-k3.1-pro', 'Kimi K3.1 Pro', 'moonshotai', 'open', 1, 47, '开源最强档，编程与中文长文'],
        ['minimax/minimax-m4', 'MiniMax-M4', 'minimax', 'open', 2, 47, '与 Kimi 同档，输入成本低'],
        ['xiaomi/mimo-v2.6-pro', 'MiMo-V2.6-Pro', 'xiaomi', 'open', 3, 46, 'MIT 许可开源，综合强'],
        ['z-ai/glm-5.4', 'GLM-5.4', 'z-ai', 'open', 4, 42, '开源主力，综合均衡'],
        ['amazon/ergo-1.0', 'Amazon Ergo 1.0', 'amazon', 'open', 5, 38, '美国开源代表'],
        ['deepseek/deepseek-v4.1-flash', 'DeepSeek V4.1 Flash', 'deepseek', 'open', 6, 32, '用量第一、成本最低，日常走量'],
    ];

    public const CLOSED_LIMIT = 10;
    public const OPEN_LIMIT = 6;

    /** 当前榜单（客户端同步/个人中心同源） */
    public static function current(): array
    {
        $models = AiModel::whereNotNull('ranking_group')->where('kind', 'chat')
            ->orderBy('ranking_group')->orderBy('ranking_rank')->get();
        $group = fn (string $g) => $models->where('ranking_group', $g)
            ->map(fn (AiModel $m) => array_merge($m->toPublicArray(), [
                'ranking_group' => $m->ranking_group,
                'ranking_rank' => (int) $m->ranking_rank,
                'intelligence_index' => $m->intelligence_index !== null ? (int) $m->intelligence_index : null,
                'is_open_source' => (bool) $m->is_open_source,
                'available' => (bool) $m->enabled && $m->prompt_price !== null,
            ]))->values()->all();
        $closed = $group('closed');
        $open = $group('open');
        // 默认模型必须落在当前榜单内：闭源默认均衡档 Sonnet（不在榜时回退闭源第一），
        // 开源默认榜单开源第一（当前 Kimi K3.1 Pro；原硬编码 DeepSeek V4.1 Flash 已不在榜）。
        $closedIds = array_column($closed, 'id');
        return [
            'closed' => $closed,
            'open' => $open,
            'updated_at' => $models->max('ranking_updated_at') ? (int) $models->max('ranking_updated_at') : null,
            'defaults' => [
                'closed_model_id' => in_array('anthropic/claude-sonnet-5.5', $closedIds, true)
                    ? 'anthropic/claude-sonnet-5.5'
                    : ($closed[0]['id'] ?? 'anthropic/claude-sonnet-5.5'),
                'open_model_id' => $open[0]['id'] ?? 'moonshotai/kimi-k3.1-pro',
            ],
        ];
    }

    /** 种子落库（无榜单时初始化，不发公告） */
    public function applySeed(): array
    {
        $entries = array_map(fn ($s) => [
            'model_id' => $s[0], 'name' => $s[1], 'provider' => $s[2],
            'group' => $s[3], 'rank' => $s[4], 'index' => $s[5], 'tagline' => $s[6],
            'prompt_price' => null, 'completion_price' => null, 'context_length' => null,
        ], self::SEED);
        // 已有目录模型带入现价
        foreach ($entries as &$e) {
            $existing = AiModel::where('model_id', $e['model_id'])->first();
            if ($existing) {
                $e['prompt_price'] = $existing->prompt_price;
                $e['completion_price'] = $existing->completion_price;
                $e['context_length'] = $existing->context_length;
            }
        }
        return $this->apply($entries, announce: false);
    }

    /**
     * 每日抓取：排行榜（智能指数）+ OpenRouter /models（基础价/可用性）合并梳理。
     * 任一环节失败抛异常且不触碰现有榜单，fail_streak+1。
     */
    public function fetchAndApply(): array
    {
        try {
            $catalog = $this->fetchCatalog();
            try {
                $ranked = $this->fetchRankings();
            } catch (\Throwable $rankError) {
                // OpenRouter 无独立 rankings 接口（/rankings/benchmarks 实测 404）：
                // 智能指数就在 /models 的 benchmarks.artificial_analysis 里，
                // 以目录数据兜底梳理，口径同源。
                $ranked = $this->rankedFromCatalog($catalog);
                if ($ranked === []) {
                    throw $rankError;
                }
                Log::warning('model ranking source fallback to catalog benchmarks', ['error' => $rankError->getMessage()]);
            }
            $entries = $this->select($ranked, $catalog);
            if (count(array_filter($entries, fn ($e) => $e['group'] === 'closed')) < self::CLOSED_LIMIT
                || count(array_filter($entries, fn ($e) => $e['group'] === 'open')) < self::OPEN_LIMIT) {
                throw new RuntimeException('榜单数据不足（闭源/开源未凑满 10/6），保留上一日结果');
            }
            $result = $this->apply($entries, announce: true);
            admin_setting(['pricing_ranking_fail_streak' => 0, 'pricing_ranking_last_ok_at' => time()]);
            return $result;
        } catch (\Throwable $e) {
            $streak = (int) admin_setting('pricing_ranking_fail_streak', 0) + 1;
            admin_setting(['pricing_ranking_fail_streak' => $streak]);
            Log::warning('model ranking fetch failed', ['streak' => $streak, 'error' => $e->getMessage()]);
            throw new RuntimeException($e->getMessage() . "（连续失败 {$streak} 天" . ($streak >= 3 ? '，已升级提醒' : '') . '）', 0, $e);
        }
    }

    /** OpenRouter 模型目录：id => [prompt_price, completion_price, context_length, name] */
    private function fetchCatalog(): array
    {
        $url = rtrim((string) config('ai.openrouter_base_url'), '/') . '/models';
        $headers = config('ai.openrouter_api_key')
            ? ['Authorization' => 'Bearer ' . config('ai.openrouter_api_key')] : [];
        $response = Http::timeout(60)->withHeaders($headers)->get($url);
        if (!$response->successful() || !is_array($response->json('data'))) {
            throw new RuntimeException('OpenRouter 模型目录请求失败，HTTP ' . $response->status());
        }
        $catalog = [];
        foreach ($response->json('data') as $item) {
            if (!is_array($item) || empty($item['id'])) {
                continue;
            }
            $catalog[(string) $item['id']] = [
                // 目录名带厂商前缀（"Anthropic: Claude ..."），展示名去掉前缀
                'name' => preg_replace('/^[^:]{1,40}:\s+/', '', (string) ($item['name'] ?? $item['id'])),
                'prompt_price' => isset($item['pricing']['prompt']) ? (string) $item['pricing']['prompt'] : null,
                'completion_price' => isset($item['pricing']['completion']) ? (string) $item['pricing']['completion'] : null,
                'context_length' => $item['context_length'] ?? null,
                // 目录若带基准字段一并带出，供排行榜源缺失时兜底
                'index' => $item['benchmarks']['artificial_analysis']['intelligence_index']
                    ?? $item['intelligence_index'] ?? null,
                // 真实字段为 is_open_weight（2026-12-13 实测 /models 形状）
                'open_source' => $item['is_open_weight'] ?? $item['open_source'] ?? $item['is_open_source'] ?? null,
            ];
        }
        return $catalog;
    }

    /**
     * 排行榜源：后台可配 URL（pricing_ranking_source_url），默认 OpenRouter rankings 接口。
     * 兼容多种 JSON 形状，统一归一为 list of {model_id,name,provider,index,open_source}。
     */
    private function fetchRankings(): array
    {
        $url = (string) (admin_setting('pricing_ranking_source_url')
            ?: config('ai.ranking_source_url', 'https://openrouter.ai/api/v1/rankings/benchmarks'));
        $headers = config('ai.openrouter_api_key')
            ? ['Authorization' => 'Bearer ' . config('ai.openrouter_api_key')] : [];
        $response = Http::timeout(60)->withHeaders($headers)->get($url);
        if (!$response->successful()) {
            throw new RuntimeException('OpenRouter 排行榜请求失败，HTTP ' . $response->status());
        }
        $data = $response->json('data') ?? $response->json();
        if (!is_array($data) || $data === []) {
            throw new RuntimeException('OpenRouter 排行榜数据为空，保留上一日结果');
        }
        $out = [];
        foreach ($data as $item) {
            if (!is_array($item)) {
                continue;
            }
            $id = (string) ($item['model_id'] ?? $item['id'] ?? $item['slug'] ?? '');
            $index = $item['intelligence_index']
                ?? $item['benchmarks']['artificial_analysis']['intelligence_index']
                ?? $item['artificial_analysis']['intelligence_index']
                ?? $item['score'] ?? null;
            if ($id === '' || $index === null || !is_numeric($index)) {
                continue;
            }
            $out[] = [
                'model_id' => $id,
                'name' => (string) ($item['name'] ?? $id),
                'provider' => (string) ($item['provider'] ?? (strstr($id, '/', true) ?: 'unknown')),
                'index' => (int) round((float) $index),
                'open_source' => (bool) ($item['is_open_weight'] ?? $item['open_source'] ?? $item['is_open_source'] ?? $item['open_weights'] ?? false),
            ];
        }
        if ($out === []) {
            throw new RuntimeException('OpenRouter 排行榜无可用智能指数数据，保留上一日结果');
        }
        return $out;
    }

    /** 从 /models 目录 benchmarks 梳理榜单行（rankings 接口不可用时兜底） */
    private function rankedFromCatalog(array $catalog): array
    {
        $out = [];
        foreach ($catalog as $id => $item) {
            $index = $item['index'] ?? null;
            if ($index === null || !is_numeric($index)) {
                continue;
            }
            $out[] = [
                'model_id' => (string) $id,
                'name' => (string) ($item['name'] ?? $id),
                'provider' => (string) (strstr((string) $id, '/', true) ?: 'unknown'),
                'index' => (int) round((float) $index),
                'open_source' => (bool) ($item['open_source'] ?? false),
            ];
        }
        return $out;
    }

    /** 梳理：同模型多变体取最高分，已下架（不在目录）跳过顺延，闭源 10 / 开源 6 */
    public function select(array $ranked, array $catalog): array
    {
        $best = [];
        foreach ($ranked as $r) {
            $base = explode(':', $r['model_id'])[0];
            if (!isset($catalog[$r['model_id']]) && !isset($catalog[$base])) {
                continue; // 已下架或无可用端点，跳过顺延
            }
            $candidateId = isset($catalog[$r['model_id']]) ? $r['model_id'] : $base;
            if (!isset($best[$base]) || $r['index'] > $best[$base]['index']
                || ($r['index'] === $best[$base]['index'] && $candidateId === $base && $best[$base]['model_id'] !== $base)) {
                // 同分变体（:batch/:tee 等）优先基础 id，避免榜单指向变体端点
                $best[$base] = array_merge($r, ['model_id' => $candidateId]);
            }
        }
        $closed = [];
        $open = [];
        foreach ($best as $r) {
            if ($r['open_source']) {
                $open[] = $r;
            } else {
                $closed[] = $r;
            }
        }
        $byIndex = fn ($a, $b) => $b['index'] <=> $a['index'];
        usort($closed, $byIndex);
        usort($open, $byIndex);
        $entries = [];
        foreach ([['closed', $closed, self::CLOSED_LIMIT], ['open', $open, self::OPEN_LIMIT]] as [$group, $list, $limit]) {
            foreach (array_slice($list, 0, $limit) as $i => $r) {
                $cat = $catalog[$r['model_id']] ?? [];
                $entries[] = [
                    'model_id' => $r['model_id'],
                    'name' => $cat['name'] ?? $r['name'],
                    'provider' => $r['provider'],
                    'group' => $group,
                    'rank' => $i + 1,
                    'index' => $r['index'],
                    'tagline' => null,
                    'prompt_price' => $cat['prompt_price'] ?? null,
                    'completion_price' => $cat['completion_price'] ?? null,
                    'context_length' => $cat['context_length'] ?? null,
                ];
            }
        }
        return $entries;
    }

    /** 落库：快照留档 + 更新目录榜单字段 + 新入围公告；移出者清榜单标记保留目录 */
    public function apply(array $entries, bool $announce = true): array
    {
        return DB::transaction(function () use ($entries, $announce) {
            $date = date('Y-m-d');
            $previousIds = AiModel::whereNotNull('ranking_group')->pluck('model_id')->all();
            $newEntrants = [];
            $keepIds = [];
            foreach ($entries as $e) {
                $keepIds[] = $e['model_id'];
                AiModelRankingSnapshot::updateOrCreate(
                    ['snapshot_date' => $date, 'ranking_group' => $e['group'], 'ranking_rank' => $e['rank']],
                    [
                        'model_id' => $e['model_id'], 'name' => $e['name'], 'provider' => $e['provider'],
                        'intelligence_index' => $e['index'],
                        'prompt_price' => $e['prompt_price'], 'completion_price' => $e['completion_price'],
                        'context_length' => $e['context_length'],
                    ]
                );
                $model = AiModel::firstOrNew(['model_id' => $e['model_id']]);
                $wasRanked = in_array($e['model_id'], $previousIds, true);
                $oldPromptPrice = $model->prompt_price;
                $model->fill([
                    'name' => $e['name'],
                    'provider' => $e['provider'],
                    'kind' => 'chat',
                    'ranking_group' => $e['group'],
                    'ranking_rank' => $e['rank'],
                    'intelligence_index' => $e['index'],
                    'is_open_source' => $e['group'] === 'open',
                    'ranking_updated_at' => time(),
                    'is_featured' => true,
                    'featured_sort' => $e['rank'],
                    'endpoints' => $model->endpoints ?: ['chat/completions', 'responses', 'messages'],
                    'capabilities' => $model->capabilities ?: ['tools' => true, 'streaming' => true],
                ]);
                if ($e['prompt_price'] !== null) {
                    $model->prompt_price = $e['prompt_price'];
                    $model->completion_price = $e['completion_price'];
                }
                if ($e['context_length'] !== null) {
                    $model->context_length = $e['context_length'];
                }
                if (!empty($e['tagline']) && empty($model->tagline)) {
                    $model->tagline = $e['tagline'];
                }
                // 手动停用不自动恢复；其余新入围自动启用
                $model->enabled = !($model->admin_disabled ?? false);
                $reentered = !$wasRanked && (bool) ($model->ever_ranked ?? false);
                if (!$wasRanked && $announce) {
                    $newEntrants[] = [
                        'model_id' => $e['model_id'], 'name' => $e['name'], 'provider' => $e['provider'],
                        'group' => $e['group'], 'rank' => $e['rank'], 'index' => $e['index'],
                        'tagline' => $model->tagline ?? '',
                        'prompt_cny' => PricingService::tokenPriceCnyPer1m($model->prompt_price),
                        'completion_cny' => PricingService::tokenPriceCnyPer1m($model->completion_price),
                        'reentered' => $reentered,
                    ];
                }
                $model->ever_ranked = true;
                $model->save();
                // 精选模型基础价变化记变更日志（方案 3.4）
                if ($oldPromptPrice !== null && $e['prompt_price'] !== null && (string) $oldPromptPrice !== (string) $e['prompt_price']) {
                    PriceChangeLog::create([
                        'param' => 'model_price:' . $e['model_id'],
                        'old_value' => (string) $oldPromptPrice,
                        'new_value' => (string) $e['prompt_price'],
                    ]);
                }
            }
            // 移出榜单：清榜单标记，目录保留供虚拟密钥调用
            AiModel::whereNotNull('ranking_group')->whereNotIn('model_id', $keepIds)
                ->update(['ranking_group' => null, 'ranking_rank' => null]);
            if ($announce && $newEntrants !== []) {
                NoticeService::publishNewModels($newEntrants);
            }
            return [
                'date' => $date,
                'closed' => count(array_filter($entries, fn ($e) => $e['group'] === 'closed')),
                'open' => count(array_filter($entries, fn ($e) => $e['group'] === 'open')),
                'new_entrants' => array_column($newEntrants, 'model_id'),
            ];
        });
    }
}
