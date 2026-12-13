<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class AiModel extends Model
{
    protected $table = 'v2_ai_model';
    protected $guarded = ['id'];
    protected $casts = [
        'capabilities' => 'array',
        'endpoints' => 'array',
        'enabled' => 'boolean',
        'is_featured' => 'boolean',
        'display_params_locked' => 'boolean',
        'context_length' => 'integer',
        'max_output_tokens' => 'integer',
        'featured_sort' => 'integer',
        'is_open_source' => 'boolean',
        'admin_disabled' => 'boolean',
        'ever_ranked' => 'boolean',
        'ranking_rank' => 'integer',
        'intelligence_index' => 'integer',
        'default_temperature' => 'float',
        'default_top_p' => 'float',
    ];

    /** 模型配置页七家公司（v0.1.20 设计 3.3）：provider 前缀 => 公司展示名，顺序即下发顺序 */
    public const FEATURED_PROVIDERS = [
        'openai' => 'OpenAI',
        'anthropic' => 'Anthropic',
        'google' => 'Google',
        'x-ai' => 'xAI',
        'meta-llama' => 'Meta',
        'deepseek' => 'DeepSeek（深度求索）',
        'qwen' => '通义千问（阿里）',
    ];

    private const CAPABILITY_LABELS = [
        'image' => '视觉',
        'tools' => '工具调用',
        'reasoning' => '推理',
        'streaming' => '流式',
    ];

    /**
     * 精选分组下发：七家固定顺序（暂无精选模型的公司给空组，客户端显示待同步），
     * 七家之外的精选模型按 provider 追加在后。每家内部按 featured_sort 排序。
     *
     * @return list<array{provider:string, company:string, models:list<array>}>
     */
    public static function featuredGroups(): array
    {
        $featured = self::where('enabled', true)->where('is_featured', true)
            ->where('kind', 'chat')
            ->orderBy('featured_sort')->orderBy('sort')->orderBy('model_id')
            ->get()->groupBy('provider');

        $groups = [];
        foreach (self::FEATURED_PROVIDERS as $provider => $company) {
            $groups[] = [
                'provider' => $provider,
                'company' => $company,
                'models' => ($featured[$provider] ?? collect())
                    ->map(fn (self $m) => $m->toPublicArray())->values()->all(),
            ];
        }
        foreach ($featured as $provider => $models) {
            if (isset(self::FEATURED_PROVIDERS[$provider])) {
                continue;
            }
            $groups[] = [
                'provider' => $provider,
                'company' => $provider,
                'models' => $models->map(fn (self $m) => $m->toPublicArray())->values()->all(),
            ];
        }
        return $groups;
    }

    public function toPublicArray(): array
    {
        $capabilities = $this->capabilities ?? [];
        if (!array_is_list($capabilities)) {
            $capabilities = array_keys(array_filter($capabilities));
        }
        $aliases = array_keys(array_filter((array) config('ai.aliases', []), fn ($target) => $target === $this->model_id));
        $promptPrice = (float) ($this->prompt_price ?? 0);
        $completionPrice = (float) ($this->completion_price ?? 0);
        $priceTier = $promptPrice <= 0 ? 'free' : ($promptPrice < 0.000001 ? 'economy' : ($promptPrice < 0.000005 ? 'standard' : 'flagship'));
        // 人民币展示价：余额制下 基础价(美元/token) × 倍率(默认1.8) × 汇率 × 100万（方案第3节）；
        // 套餐制沿用旧结算汇率口径，迁移翻转前不改变现行展示。
        $balanceMode = \App\Services\Billing\PricingService::isBalanceMode();
        $cnyPerCredit = (float) config('ai.cny_per_credit', 7.60);
        $maxOutput = $this->max_output_tokens ?? (int) config('ai.default_max_output_tokens', 2048);
        return [
            'id' => $this->model_id,
            'name' => $this->name,
            'provider' => $this->provider,
            'company' => self::FEATURED_PROVIDERS[$this->provider] ?? $this->provider,
            'kind' => $this->kind,
            'category' => $this->kind,
            'tagline' => $this->tagline ?: match ($priceTier) {
                'flagship' => '旗舰推理',
                'standard' => '均衡全能',
                'economy' => '快速便宜',
                default => '免费体验',
            },
            'is_featured' => (bool) $this->is_featured,
            'featured_sort' => (int) $this->featured_sort,
            'context_length' => $this->context_length,
            'max_output_tokens' => $maxOutput,
            'capabilities' => $capabilities,
            // 能力标签固定顺序：视觉/工具调用/推理/流式
            'capability_labels' => array_values(array_filter(array_map(
                fn ($cap, $label) => in_array($cap, $capabilities, true) ? $label : null,
                array_keys(self::CAPABILITY_LABELS),
                self::CAPABILITY_LABELS
            ))),
            'aliases' => $aliases,
            'price_tier' => $priceTier,
            'prompt_price' => $this->prompt_price,
            'completion_price' => $this->completion_price,
            'prompt_price_cny_per_1m' => $balanceMode
                ? \App\Services\Billing\PricingService::tokenPriceCnyPer1m($this->prompt_price)
                : round($promptPrice * $cnyPerCredit * 1000000, 4),
            'completion_price_cny_per_1m' => $balanceMode
                ? \App\Services\Billing\PricingService::tokenPriceCnyPer1m($this->completion_price)
                : round($completionPrice * $cnyPerCredit * 1000000, 4),
            'ranking_group' => $this->ranking_group ?? null,
            'ranking_rank' => isset($this->ranking_rank) ? (int) $this->ranking_rank : null,
            'intelligence_index' => isset($this->intelligence_index) ? (int) $this->intelligence_index : null,
            'is_open_source' => (bool) ($this->is_open_source ?? false),
            'default_params' => [
                'temperature' => $this->default_temperature ?? 0.7,
                'top_p' => $this->default_top_p ?? 1.0,
                'max_output_tokens' => $maxOutput,
            ],
            'endpoints' => $this->endpoints ?? [],
        ];
    }
}
