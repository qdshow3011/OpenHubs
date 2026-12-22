<?php

namespace App\Services\Ai;

use App\Models\AiInternalApp;
use App\Models\AiModel;
use App\Models\User;

/**
 * 内部应用目录（AI应用修改方案）：八个内部应用 + 模型池 10（顶级4/开源3/免费3）。
 *
 * 可用模型判定：
 * - 后台已配置 allowed_models（非 null）时以配置为准；
 * - 未配置时按应用默认规则：image 仅生图模型（config ai.image_model 及名称/ID
 *   含 image 的模型；池中无生图模型时把生图模型加入池顶级类首位并置可用、
 *   顶级类末位移出，保证池仍 10 个且至少 1 个可用）；拍照识题（learn）仅
 *   支持图片输入者可用；skydive 仅同时支持图片输入与工具调用者可用
 *   （按模型 capabilities 元数据，缺失时按名称启发式）；其余池中对话模型全可用。
 *   能力约束在后台已勾选 allowed_models 时同样生效（勾了不支持图片的模型
 *   对拍照识题仍置灰，方案 1.9/1.10）。
 * - 默认模型（方案 1.10，不写死）：default_mode=auto_free 时从可用免费模型
 *   按排名（池内顺序）选第一个可用者，免费名单变化/不可用自动顺延；无可用
 *   免费时明示并选最便宜可用。default_mode=specified 时用后台指定
 *   default_model（保存时校验可用与能力），指定不可用时同样顺延不留空。
 */
class AiInternalAppService
{
    public function __construct(private AiModelCategoryService $categories)
    {
    }

    /**
     * 模型池 10：顶级4/开源3/免费3（来自 AiModelCategoryService::clientPayload，一公司一模型）。
     * image 应用专用池在 poolForApp() 里做生图模型注入。
     *
     * @return array<int,array{id:string,name:string,category:string,price_hint:string,_price:float,_capabilities:array,_kind:string}>
     */
    public function modelPool(): array
    {
        $payload = $this->categories->clientPayload();
        $pool = [];
        $seen = [];
        foreach (['top', 'open', 'free'] as $category) {
            foreach (($payload[$category] ?? []) as $item) {
                $id = (string) ($item['id'] ?? '');
                if ($id === '' || isset($seen[$id])) {
                    continue;
                }
                $seen[$id] = true;
                $pool[] = $this->poolEntry($item, $category);
            }
        }
        return $pool;
    }

    private function poolEntry(array $item, string $category): array
    {
        $promptPrice = (float) ($item['prompt_price'] ?? 0);
        $completionPrice = (float) ($item['completion_price'] ?? 0);
        $capabilities = $item['capabilities'] ?? [];
        if (!is_array($capabilities)) {
            $capabilities = [];
        }
        if (!array_is_list($capabilities)) {
            $capabilities = array_keys(array_filter($capabilities));
        }
        return [
            'id' => (string) $item['id'],
            'name' => (string) ($item['name'] ?? $item['id']),
            'category' => $category,
            'price_hint' => $this->priceHint($promptPrice, $completionPrice, $category),
            '_price' => $promptPrice + $completionPrice,
            '_capabilities' => $capabilities,
            '_kind' => (string) ($item['kind'] ?? 'chat'),
            '_rank' => (int) ($item['category_rank'] ?? 999),
            '_available' => (bool) ($item['available'] ?? true),
        ];
    }

    private function priceHint(float $promptPrice, float $completionPrice, string $category): string
    {
        if ($category === 'free' || ($promptPrice <= 0 && $completionPrice <= 0)) {
            return '免费';
        }
        // 展示价与扣费同源：基础价 × 生效倍率(单模型>分类>基础) × 汇率
        $mult = \App\Services\Billing\PricingService::effectiveMultiplier(null, $category);
        $fx = (float) \App\Services\Billing\PricingService::get('usd_cny_rate');
        $cnyPer1m = ($promptPrice + $completionPrice) * $mult * $fx * 1000000;
        return '约 ¥' . rtrim(rtrim(number_format($cnyPer1m, 2, '.', ''), '0'), '.') . '/百万Token';
    }

    /** 生图模型 ID（后台配置 ai.image_model，缺省 gemini flash image） */
    public function imageModelId(): string
    {
        return (string) config('ai.image_model', 'google/gemini-2.5-flash-image');
    }

    private function isImageModel(array $entry): bool
    {
        return $entry['id'] === $this->imageModelId()
            || str_contains(strtolower($entry['id']), 'image')
            || str_contains(strtolower($entry['name']), 'image');
    }

    private function supportsVisionAndTools(array $entry): bool
    {
        $caps = $entry['_capabilities'];
        if ($caps !== []) {
            return in_array('image', $caps, true) && in_array('tools', $caps, true);
        }
        // 元数据缺失时名称启发式：主流多模态+工具调用家族
        $id = strtolower($entry['id']);
        foreach (['gpt-4o', 'gpt-5', 'gpt-6', 'claude', 'gemini', 'qwen', 'llama-4', 'grok'] as $needle) {
            if (str_contains($id, $needle)) {
                return true;
            }
        }
        return false;
    }

    /**
     * 某应用的模型池：image 池中无生图模型时注入生图模型到顶级类首位，
     * 顶级类末位移出（池保持 10 个、顶级仍 5 个）。
     */
    public function poolForApp(AiInternalApp $app): array
    {
        $pool = $this->modelPool();
        if ($app->key !== 'image') {
            return $pool;
        }
        foreach ($pool as $entry) {
            if ($this->isImageModel($entry)) {
                return $pool;
            }
        }
        $imageId = $this->imageModelId();
        $model = AiModel::where('model_id', $imageId)->first();
        $entry = [
            'id' => $imageId,
            'name' => $model?->name ?: $imageId,
            'category' => 'top',
            'price_hint' => '约 ¥' . number_format(((int) \App\Services\Billing\PricingService::get('image_price_cents')) / 100, 2) . '/张',
            '_price' => (float) ($model?->prompt_price ?? 0) + (float) ($model?->completion_price ?? 0),
            '_capabilities' => ['image'],
            '_kind' => 'chat',
            '_rank' => 0,
            '_available' => true,
        ];
        // 顶级类末位移出，生图模型置顶级类首位
        $topIndexes = array_keys(array_filter($pool, fn ($e) => $e['category'] === 'top'));
        if ($topIndexes !== []) {
            array_splice($pool, (int) end($topIndexes), 1);
        }
        array_unshift($pool, $entry);
        return $pool;
    }

    /** 模型是否支持图片输入（capabilities 元数据优先，缺失时名称启发式） */
    public function supportsImage(array $entry): bool
    {
        $caps = $entry['_capabilities'] ?? [];
        if ($caps !== []) {
            return in_array('image', $caps, true);
        }
        $id = strtolower($entry['id']);
        foreach (['gpt-4o', 'gpt-5', 'gpt-6', 'claude', 'gemini', 'qwen2-vl', 'qwen-vl', 'llama-4', 'grok', 'vision', '-vl'] as $needle) {
            if (str_contains($id, $needle)) {
                return true;
            }
        }
        return false;
    }

    /** 应用的硬能力约束：learn 须图片、skydive 须图片+工具，其余无（search 带图时运行时另校验） */
    public function requiredCapability(AiInternalApp $app): ?string
    {
        return match ($app->key) {
            'learn' => 'image',
            'skydive' => 'image_tools',
            default => null,
        };
    }

    public function entryMeetsCapability(?string $capability, array $entry): bool
    {
        return match ($capability) {
            'image' => $this->supportsImage($entry) && !$this->isImageModel($entry),
            'image_tools' => $this->supportsVisionAndTools($entry),
            default => true,
        };
    }

    /** 按模型 ID 查图片能力（池内优先，池外查模型目录 capabilities/启发式）；未知返回 false */
    public function modelSupportsImage(string $modelId, ?AiInternalApp $app = null): bool
    {
        $pool = $app ? $this->poolForApp($app) : $this->modelPool();
        foreach ($pool as $entry) {
            if ($entry['id'] === $modelId) {
                return $this->supportsImage($entry) && !$this->isImageModel($entry);
            }
        }
        $model = AiModel::where('model_id', $modelId)->first();
        if ($model) {
            $caps = $model->capabilities ?? [];
            if (is_array($caps) && $caps !== []) {
                if (!array_is_list($caps)) {
                    $caps = array_keys(array_filter($caps));
                }
                return in_array('image', $caps, true);
            }
        }
        return $this->supportsImage(['id' => $modelId, '_capabilities' => []]);
    }

    /** 支持图片且对该应用可用的模型（供置灰提示推荐，免费优先、按排名） */
    public function imageCapableModels(AiInternalApp $app): array
    {
        $entries = array_values(array_filter(
            $this->poolForApp($app),
            fn ($e) => $this->isAllowed($app, $e) && $this->supportsImage($e) && !$this->isImageModel($e)
        ));
        usort($entries, fn ($a, $b) => [$a['category'] === 'free' ? 0 : 1, $a['_rank'] ?? 999]
            <=> [$b['category'] === 'free' ? 0 : 1, $b['_rank'] ?? 999]);
        return array_map(fn ($e) => ['id' => $e['id'], 'name' => $e['name'], 'category' => $e['category']], $entries);
    }

    /** 某模型对某应用是否可用（后台配置优先，未配置走默认规则；能力约束恒生效） */
    public function isAllowed(AiInternalApp $app, array $entry): bool
    {
        if (!($entry['_available'] ?? true)) {
            return false;
        }
        if (!$this->entryMeetsCapability($this->requiredCapability($app), $entry)) {
            return false;
        }
        if ($app->allowed_models !== null) {
            return in_array($entry['id'], (array) $app->allowed_models, true);
        }
        return match ($app->key) {
            'image' => $this->isImageModel($entry),
            'skydive' => $this->supportsVisionAndTools($entry),
            default => $entry['_kind'] === 'chat' && !$this->isImageModel($entry),
        };
    }

    /** 应用下发模型列表（池 10，含 allowed 置灰标记） */
    public function modelsForApp(AiInternalApp $app): array
    {
        return array_map(fn (array $entry) => [
            'id' => $entry['id'],
            'name' => $entry['name'],
            'category' => $entry['category'],
            'allowed' => $this->isAllowed($app, $entry),
            'price_hint' => $entry['price_hint'],
            'supports_image' => $this->supportsImage($entry) && !$this->isImageModel($entry),
            'capabilities' => array_values((array) ($entry['_capabilities'] ?? [])),
            'available' => (bool) ($entry['_available'] ?? true),
        ], $this->poolForApp($app));
    }

    /**
     * 默认模型（方案 1.10）：不写死。specified 且指定模型可用时用指定；
     * 否则从可用免费模型按排名选第一个（名单变化/不可用自动顺延）；
     * 无可用免费时选最便宜可用并明示。$capability 额外能力约束（如 search 带图须 image）。
     *
     * @return array{model:?string,source:string,free_available:bool,notice:?string}
     */
    public function defaultModelInfo(AiInternalApp $app, ?string $capability = null): array
    {
        $capability = $capability ?? $this->requiredCapability($app);
        $allowed = array_values(array_filter(
            $this->poolForApp($app),
            fn ($e) => $this->isAllowed($app, $e) && $this->entryMeetsCapability($capability, $e)
        ));
        if ($allowed === []) {
            return ['model' => null, 'source' => 'none', 'free_available' => false,
                'notice' => '当前无可用模型，请联系管理员配置'];
        }
        if (($app->default_mode ?? 'auto_free') === 'specified' && $app->default_model) {
            foreach ($allowed as $entry) {
                if ($entry['id'] === $app->default_model) {
                    return ['model' => $entry['id'], 'source' => 'specified',
                        'free_available' => $entry['category'] === 'free', 'notice' => null];
                }
            }
            // 指定模型已不可用：顺延自动规则，不留空默认（下方继续）
        }
        $free = array_values(array_filter($allowed, fn ($e) => $e['category'] === 'free'));
        if ($free !== []) {
            usort($free, fn ($a, $b) => ($a['_rank'] ?? 999) <=> ($b['_rank'] ?? 999));
            return ['model' => $free[0]['id'], 'source' => 'free', 'free_available' => true, 'notice' => null];
        }
        $sorted = $allowed;
        usort($sorted, fn ($a, $b) => $a['_price'] <=> $b['_price']);
        return ['model' => $sorted[0]['id'], 'source' => 'cheapest', 'free_available' => false,
            'notice' => '当前无可用免费模型，已选最便宜的可用模型，将按量扣费'];
    }

    public function defaultModelForApp(AiInternalApp $app, ?string $capability = null): ?string
    {
        return $this->defaultModelInfo($app, $capability)['model'];
    }

    /** 全站默认模型规则（后台可改，admin_setting ai_default_model_rule JSON） */
    public function globalDefaultRule(): array
    {
        $raw = null;
        try {
            $raw = admin_setting('ai_default_model_rule');
        } catch (\Throwable) {
        }
        $rule = is_string($raw) ? json_decode($raw, true) : (is_array($raw) ? $raw : null);
        if (!is_array($rule) || !in_array($rule['mode'] ?? '', ['auto_free', 'specified'], true)) {
            return ['mode' => 'auto_free', 'model' => null];
        }
        return ['mode' => $rule['mode'], 'model' => $rule['model'] ?? null];
    }

    /** AI应用主对话默认模型：按全站规则从可用免费模型自动选（不写死），无免费选最便宜并明示 */
    public function mainChatDefaultModelInfo(): array
    {
        $pool = array_values(array_filter(
            $this->modelPool(),
            fn ($e) => ($e['_available'] ?? true) && $e['_kind'] === 'chat' && !$this->isImageModel($e)
        ));
        $rule = $this->globalDefaultRule();
        if ($rule['mode'] === 'specified' && $rule['model']) {
            foreach ($pool as $entry) {
                if ($entry['id'] === $rule['model']) {
                    return ['model' => $entry['id'], 'source' => 'specified', 'rule' => $rule,
                        'free_available' => $entry['category'] === 'free', 'notice' => null];
                }
            }
        }
        $free = array_values(array_filter($pool, fn ($e) => $e['category'] === 'free'));
        if ($free !== []) {
            usort($free, fn ($a, $b) => ($a['_rank'] ?? 999) <=> ($b['_rank'] ?? 999));
            return ['model' => $free[0]['id'], 'source' => 'free', 'rule' => $rule,
                'free_available' => true, 'notice' => null];
        }
        if ($pool === []) {
            return ['model' => null, 'source' => 'none', 'rule' => $rule, 'free_available' => false,
                'notice' => '当前无可用模型'];
        }
        usort($pool, fn ($a, $b) => $a['_price'] <=> $b['_price']);
        return ['model' => $pool[0]['id'], 'source' => 'cheapest', 'rule' => $rule, 'free_available' => false,
            'notice' => '当前无可用免费模型，已选最便宜的可用模型，将按量扣费'];
    }

    /**
     * 「为你推荐」（方案 1.11）：最新应用宣传语。后台可配宣传语/是否推荐/排序；
     * 未配宣传语或未启用/未推荐的应用不进入推荐区。整卡点击直达应用（action_value=key）。
     */
    public function recommendations(?User $user = null): array
    {
        $apps = array_values(array_filter(AiInternalApp::visibleApps(), fn (AiInternalApp $app) =>
            (bool) ($app->recommended ?? true)
            && trim((string) ($app->slogan ?? '')) !== ''));
        $stats = $user ? app(AiAppUsageService::class)->statsFor((int)$user->id) : [];
        $apps = AiAppUsageService::sortApps($apps, $stats);
        return array_map(fn (AiInternalApp $app) => [
            'key' => $app->key,
            'name' => $app->name,
            'slogan' => $app->slogan,
            'line' => $app->name . '：' . $app->slogan,
            'icon' => $app->icon ?? $app->key,
            'desktop_only' => (bool) $app->desktop_only,
            'recommend_sort' => (int) ($app->recommend_sort ?? 0),
            'launched_at' => $app->launched_at ? \Carbon\Carbon::parse($app->launched_at)->toIso8601String() : null,
            'use_count' => (int)($stats[$app->key]['use_count'] ?? 0),
            'last_used_at' => $stats[$app->key]['last_used_at'] ?? null,
            'search_keywords' => array_values((array)($app->search_keywords ?? [])),
            'requires_vpn' => $app->requires_vpn === null ? null : (bool)$app->requires_vpn,
            'vpn_scenes' => array_values((array)($app->vpn_scenes ?? [])),
            'vpn_node_scope' => array_values((array)($app->vpn_node_scope ?? [])),
            'category' => $app->storeCategory(),
            'category_label' => $app->storeCategoryLabel(),
            'featured' => $app->isFeatured(),
            'action_type' => 'internal',
            'action_value' => $app->key,
        ], $apps);
    }

    /** 单个应用的用户端下发结构 */
    public function appPayload(AiInternalApp $app, array $stat = []): array
    {
        $default = $this->defaultModelInfo($app);
        return [
            'key' => $app->key,
            'name' => $app->name,
            'description' => $app->description ?? '',
            'icon' => $app->icon ?? $app->key,
            'sort' => (int) $app->sort,
            // AI应用商店：分类（slug+中文标签）与精选位，后台可配（存 config）
            'category' => $app->storeCategory(),
            'category_label' => $app->storeCategoryLabel(),
            'featured' => $app->isFeatured(),
            'enabled' => (bool) $app->enabled,
            'desktop_only' => (bool) $app->desktop_only,
            'placeholder' => $app->placeholder ?? '',
            'slogan' => $app->slogan ?? '',
            'recommended' => (bool) ($app->recommended ?? true),
            'recommend_sort' => (int) ($app->recommend_sort ?? 0),
            'default_mode' => $app->default_mode ?? 'auto_free',
            'default_model' => $default['model'],
            'default_model_source' => $default['source'],
            'default_model_notice' => $default['notice'],
            'free_model_available' => $default['free_available'],
            'models' => $this->modelsForApp($app),
            'config' => is_array($app->config) && $app->config !== [] ? $app->config : new \stdClass(),
            // 方案12：排序/搜索/自动联网下发字段
            'launched_at' => $app->launched_at ? \Carbon\Carbon::parse($app->launched_at)->toIso8601String() : null,
            'use_count' => (int)($stat['use_count'] ?? 0),
            'last_used_at' => $stat['last_used_at'] ?? null,
            'search_keywords' => array_values((array)($app->search_keywords ?? [])),
            'requires_vpn' => $app->requires_vpn === null ? null : (bool)$app->requires_vpn,
            'vpn_scenes' => array_values((array)($app->vpn_scenes ?? [])),
            'vpn_node_scope' => array_values((array)($app->vpn_node_scope ?? [])),
            'retired' => in_array($app->key, AiInternalApp::RETIRED_KEYS, true),
            // 方案2第6项 应用仓库化：程序类型与公开程序定义（不含 system_prompt）
            'program_type' => $app->programType(),
            'is_builtin' => $app->isBuiltin(),
            'program' => $app->publicProgram(),
        ];
    }

    /** GET /api/v1/user/ai/apps 下发 */
    public function userPayload(User $user): array
    {
        $mainDefault = $this->mainChatDefaultModelInfo();
        $stats = app(AiAppUsageService::class)->statsFor((int)$user->id);
        $apps = AiAppUsageService::sortApps(AiInternalApp::visibleApps(), $stats);
        return [
            // AI应用商店分类清单（客户端分类页/各分类榜单用，顺序即展示顺序）
            'categories' => array_map(
                fn ($slug, $label) => ['key' => $slug, 'label' => $label],
                array_keys(AiInternalApp::CATEGORIES),
                array_values(AiInternalApp::CATEGORIES)
            ),
            'apps' => array_map(fn (AiInternalApp $app) => $this->appPayload($app, $stats[$app->key] ?? []), $apps),
            'recommendations' => $this->recommendations($user),
            'usage_stats' => $stats === [] ? new \stdClass() : $stats,
            'sort_rule' => 'use_count_desc,last_used_desc,launched_desc',
            'default_model' => $mainDefault['model'],
            'default_model_source' => $mainDefault['source'],
            'default_model_notice' => $mainDefault['notice'],
            'balance_cents' => (int) $user->balance,
            'trial_locked' => $this->trialLocked($user),
        ];
    }

    /** 试用锁定：有余额直接可用；TrialService 存在（现网）时以其状态为准 */
    public function trialLocked(User $user): bool
    {
        if ((int) $user->balance > 0) {
            return false;
        }
        if (class_exists(\App\Services\Billing\TrialService::class)) {
            try {
                $status = \App\Services\Billing\TrialService::statusArray($user);
                return (bool) ($status['ai_locked'] ?? $status['locked'] ?? $status['trial_locked'] ?? false);
            } catch (\Throwable) {
            }
        }
        return false;
    }

    /**
     * 旧客户端兼容列表（overview app_store/app_recommendations）：
     * 内部应用按旧字段结构下发，action_type=internal、action_value=应用 key，
     * 不再含任何外部链接。
     */
    public function legacyList(?User $user = null): array
    {
        $stats = $user ? app(AiAppUsageService::class)->statsFor((int)$user->id) : [];
        $apps = AiAppUsageService::sortApps(AiInternalApp::visibleApps(), $stats);
        return array_map(function (AiInternalApp $app) use ($stats) {
            $default = $this->defaultModelInfo($app, self::requiredCapability($app));
            return [
            'id' => $app->id,
            'slug' => $app->key,
            'key' => $app->key,
            'name' => $app->name,
            'company' => 'BestHubs',
            'tagline' => $app->slogan ?? $app->description ?? '',
            'slogan' => $app->slogan ?? '',
            'description' => $app->description ?? '',
            'icon' => $app->icon ?? $app->key,
            'icon_url' => null,
            'category' => 'internal',
            'store_category' => $app->storeCategory(),
            'category_label' => $app->storeCategoryLabel(),
            'featured' => $app->isFeatured(),
            'action_type' => 'internal',
            'action_value' => $app->key,
            'downloads' => ['ios' => null, 'android' => null, 'windows' => null, 'macos' => null, 'web' => null],
            'ios_url' => null,
            'android_url' => null,
            'windows_url' => null,
            'macos_url' => null,
            'web_url' => null,
            'region_note' => $app->desktop_only ? '桌面端专属' : null,
            'scene_key' => null,
            'desktop_only' => (bool) $app->desktop_only,
            'placeholder' => $app->placeholder ?? '',
            'slogan' => $app->slogan ?? '',
            'recommended' => (bool) ($app->recommended ?? true),
            'recommend_sort' => (int) ($app->recommend_sort ?? 0),
            'default_mode' => $app->default_mode ?? 'auto_free',
            'default_model' => $default['model'],
            'default_model_source' => $default['source'],
            'default_model_notice' => $default['notice'],
            'free_model_available' => $default['free_available'],
            'pinned' => false,
            'sort' => (int) $app->sort,
            'enabled' => (bool) $app->enabled,
            'launched_at' => $app->launched_at ? \Carbon\Carbon::parse($app->launched_at)->toIso8601String() : null,
            'use_count' => (int)($stats[$app->key]['use_count'] ?? 0),
            'last_used_at' => $stats[$app->key]['last_used_at'] ?? null,
            'search_keywords' => array_values((array)($app->search_keywords ?? [])),
            'requires_vpn' => $app->requires_vpn === null ? null : (bool)$app->requires_vpn,
            'vpn_scenes' => array_values((array)($app->vpn_scenes ?? [])),
            'vpn_node_scope' => array_values((array)($app->vpn_node_scope ?? [])),
            ];
        }, $apps);
    }

    /** 后台下发：八应用 + 模型池10 + 每类后台10 供勾选 */
    public function adminPayload(): array
    {
        $apps = array_map(function (AiInternalApp $app) {
            $payload = $this->appPayload($app);
            $payload['allowed_models'] = $app->allowed_models; // null=未配置走默认规则
            // 方案2第6项：后台看完整程序定义（含 system_prompt）以便编辑
            $payload['program'] = $app->programArray();
            $payload['configured_default_model'] = $app->default_model;
            $payload['image_capable_models'] = $this->imageCapableModels($app);
            $totals = app(AiAppUsageService::class)->totals();
            $payload['total_use_count'] = (int)($totals[$app->key]['total_use_count'] ?? 0);
            $payload['total_user_count'] = (int)($totals[$app->key]['user_count'] ?? 0);
            return $payload;
        }, AiInternalApp::allApps());
        return [
            'apps' => $apps,
            'model_pool' => array_map(fn (array $entry) => [
                'id' => $entry['id'],
                'name' => $entry['name'],
                'category' => $entry['category'],
                'price_hint' => $entry['price_hint'],
            ], $this->modelPool()),
            'model_categories' => $this->categories->adminPayload(),
            'default_model_rule' => $this->globalDefaultRule(),
            'main_default_model' => $this->mainChatDefaultModelInfo(),
            'recommendations' => $this->recommendations(),
        ];
    }
}
