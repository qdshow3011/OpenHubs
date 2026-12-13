<?php

namespace App\Http\Controllers\V2\Admin;

use App\Http\Controllers\Controller;
use App\Models\AiAppRecommendation;
use App\Models\AiChannel;
use App\Models\AiEntitlement;
use App\Models\AiKey;
use App\Models\AiModel;
use App\Models\AiQuotaLog;
use App\Models\AiRedeemCode;
use App\Models\AiUsage;
use App\Models\User;
use App\Services\Ai\AiEntitlementService;
use App\Services\Ai\AiModelSyncService;
use App\Services\Ai\AiSceneModelService;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;

class AiController extends Controller
{
    /** 可在后台保存的非密钥配置：admin_setting 键 => config/ai.php 键 */
    private const SETTING_KEYS = [
        'ai_openrouter_base_url' => 'openrouter_base_url',
        'ai_cny_per_credit' => 'cny_per_credit',
        'ai_monthly_cap_cents' => 'monthly_cap_cents',
        'ai_default_reserve_cents' => 'default_reserve_cents',
        'ai_default_max_output_tokens' => 'default_max_output_tokens',
        'ai_base_url' => 'base_url',
        'ai_aliases' => 'aliases',
        'ai_scene_models' => 'scene_models',
        'ai_chat_image_input_enabled' => 'chat_image_input_enabled',
        'ai_chat_default_model' => 'chat_default_model',
        'ai_suggested_questions' => 'suggested_questions',
    ];

    private const ALIAS_KEYS = ['besthubs/fast', 'besthubs/balanced', 'besthubs/coding', 'besthubs/flagship'];

    public function __construct(
        private AiEntitlementService $entitlements,
        private AiModelSyncService $modelSync,
    ) {
    }

    /** AI上游渠道配置（只回状态，绝不回显密钥） */
    public function fetchConfig()
    {
        return $this->success($this->effectiveConfig());
    }

    /** 保存 AI 非密钥配置到 admin_setting；密钥仍只走环境变量，传入也会被忽略 */
    public function saveConfig(Request $request)
    {
        $validated = $request->validate([
            'openrouter_base_url' => 'sometimes|url|max:255',
            'cny_per_credit' => 'sometimes|numeric|min:0.01|max:100',
            'monthly_cap_cents' => 'sometimes|integer|min:0|max:100000000',
            'default_reserve_cents' => 'sometimes|integer|min:0|max:100000',
            'default_max_output_tokens' => 'sometimes|integer|min:1|max:200000',
            'base_url' => 'sometimes|url|max:255',
            'aliases' => 'sometimes|array',
            'aliases.*' => 'string|max:128',
            'scene_models' => 'sometimes|array',
            'scene_models.*' => 'array',
            'scene_models.*.*' => 'string|max:128',
            'chat_image_input_enabled' => 'sometimes|boolean',
            'chat_default_model' => 'sometimes|nullable|string|max:128',
            'suggested_questions' => 'sometimes|nullable|array|max:64',
            'suggested_questions.*' => 'sometimes',
        ]);
        $settings = [];
        foreach (self::SETTING_KEYS as $settingKey => $configKey) {
            if (!array_key_exists($configKey, $validated)) {
                continue;
            }
            $value = $validated[$configKey];
            if ($configKey === 'aliases') {
                $value = array_intersect_key($value, array_flip(self::ALIAS_KEYS));
                $settings[$settingKey] = json_encode($value);
                config()->set('ai.aliases', array_merge((array) config('ai.aliases', []), $value));
                continue;
            }
            if ($configKey === 'suggested_questions') {
                $pool = [];
                foreach ((array) $value as $item) {
                    if (is_string($item) && trim($item) !== '') {
                        $pool[] = ['text' => mb_substr(trim($item), 0, 200), 'category' => '推荐'];
                    } elseif (is_array($item) && !empty($item['text']) && is_string($item['text'])) {
                        $pool[] = [
                            'text' => mb_substr(trim($item['text']), 0, 200),
                            'category' => is_string($item['category'] ?? null) && $item['category'] !== ''
                                ? mb_substr($item['category'], 0, 32) : '推荐',
                        ];
                    }
                }
                $settings[$settingKey] = json_encode($pool);
                config()->set('ai.suggested_questions', $pool !== [] ? $pool : null);
                continue;
            }
            if ($configKey === 'scene_models') {
                $value = array_intersect_key($value, array_flip(AiSceneModelService::SCENARIOS));
                $settings[$settingKey] = json_encode($value);
                config()->set('ai.scene_models', $value);
                continue;
            }
            $settings[$settingKey] = is_bool($value) ? ($value ? '1' : '0') : $value;
            config()->set('ai.' . $configKey, $value);
        }
        if ($settings) {
            try {
                admin_setting($settings);
            } catch (\Throwable) {
                // Redis 缓存不可用时直写设置表，保证配置落库（缓存恢复后自动刷新）
                foreach ($settings as $key => $value) {
                    \App\Models\Setting::createOrUpdate(strtolower($key), $value);
                }
            }
        }
        return $this->success($this->effectiveConfig());
    }

    private function effectiveConfig(): array
    {
        $config = [];
        foreach (self::SETTING_KEYS as $settingKey => $configKey) {
            $saved = null;
            try {
                $saved = admin_setting($settingKey);
            } catch (\Throwable) {
                $saved = null;
            }
            $config[$configKey] = $saved ?? config('ai.' . $configKey);
        }
        if (is_string($config['aliases'])) {
            $decoded = json_decode($config['aliases'], true);
            $config['aliases'] = is_array($decoded) ? $decoded : (array) config('ai.aliases', []);
        }
        if (is_string($config['scene_models'] ?? null)) {
            $decoded = json_decode($config['scene_models'], true);
            $config['scene_models'] = is_array($decoded) ? $decoded : (array) config('ai.scene_models', []);
        }
        if (is_string($config['suggested_questions'] ?? null)) {
            $decoded = json_decode($config['suggested_questions'], true);
            $config['suggested_questions'] = is_array($decoded) ? $decoded : config('ai.suggested_questions');
        }
        $config['cny_per_credit'] = (float) $config['cny_per_credit'];
        $config['monthly_cap_cents'] = (int) $config['monthly_cap_cents'];
        $config['default_reserve_cents'] = (int) $config['default_reserve_cents'];
        $config['default_max_output_tokens'] = (int) $config['default_max_output_tokens'];
        $config['chat_image_input_enabled'] = filter_var($config['chat_image_input_enabled'] ?? true, FILTER_VALIDATE_BOOLEAN);
        $config['chat_default_model'] = $config['chat_default_model'] ?? null;
        // 密钥只显示是否已配置，绝不回显
        $config['openrouter_key_configured'] = !empty(config('ai.openrouter_api_key'));
        return $config;
    }

    /** AI模型目录：按公司分类 */
    public function models()
    {
        $models = AiModel::orderBy('provider')->orderBy('sort')->orderBy('model_id')->get()
            ->map(fn (AiModel $m) => $this->modelAdminArray($m));
        return $this->success([
            'models' => $models->values(),
            'by_provider' => $models->groupBy('provider')->map->values(),
        ]);
    }

    /** 管理端模型行：公开字段 + 单价 + 计费倍率 + 排序 + 所属渠道 */
    private function modelAdminArray(AiModel $model): array
    {
        return array_merge($model->toPublicArray(), [
            'enabled' => (bool) $model->enabled,
            'prompt_price' => $model->prompt_price,
            'completion_price' => $model->completion_price,
            'prompt_multiplier' => (float) ($model->prompt_multiplier ?? 1),
            'completion_multiplier' => (float) ($model->completion_multiplier ?? 1),
            'sort' => (int) $model->sort,
            'ranking_group' => $model->ranking_group ?? null,
            'ranking_rank' => isset($model->ranking_rank) ? (int) $model->ranking_rank : null,
            'intelligence_index' => isset($model->intelligence_index) ? (int) $model->intelligence_index : null,
            'is_open_source' => (bool) ($model->is_open_source ?? false),
            'admin_disabled' => (bool) ($model->admin_disabled ?? false),
            'prompt_price_cny_per_1m' => \App\Services\Billing\PricingService::tokenPriceCnyPer1m($model->prompt_price),
            'completion_price_cny_per_1m' => \App\Services\Billing\PricingService::tokenPriceCnyPer1m($model->completion_price),
            'channel_id' => $model->channel_id,
            'display_params_locked' => (bool) $model->display_params_locked,
        ]);
    }

    /** AI模型启用/停用 */
    public function toggleModel(Request $request)
    {
        $validated = $request->validate([
            'model_id' => 'required|string|max:191',
            'enabled' => 'required|boolean',
        ]);
        $model = AiModel::where('model_id', $validated['model_id'])->first();
        if (!$model) {
            return $this->fail([404, '模型不存在']);
        }
        $model->enabled = (bool) $validated['enabled'];
        // 手动停用标记：榜单每日抓取不自动恢复启用（方案 4.2）
        $model->admin_disabled = !$validated['enabled'];
        $model->save();
        return $this->success(array_merge($model->toPublicArray(), ['enabled' => (bool) $model->enabled]));
    }

    /** AI用户额度概览 */
    public function userOverview(Request $request)
    {
        $validated = $request->validate(['user_id' => 'required|integer']);
        $user = User::find($validated['user_id']);
        if (!$user) {
            return $this->fail([404, '用户不存在']);
        }
        return $this->success([
            'user' => ['id' => $user->id, 'email' => $user->email],
            'overview' => $this->entitlements->overview($user),
        ]);
    }

    /** AI调用日志（分页，无提示词正文） */
    public function usageLogs(Request $request)
    {
        $validated = $request->validate([
            'page' => 'sometimes|integer|min:1',
            'per_page' => 'sometimes|integer|min:1|max:100',
            'user_id' => 'sometimes|integer',
            'model_id' => 'sometimes|string|max:191',
            'status' => 'sometimes|string|max:16',
            'from' => 'sometimes|string|max:32',
            'to' => 'sometimes|string|max:32',
        ]);
        $query = AiUsage::query()->orderByDesc('id');
        if (!empty($validated['user_id'])) {
            $query->where('user_id', $validated['user_id']);
        }
        if (!empty($validated['model_id'])) {
            $query->where('model_id', $validated['model_id']);
        }
        if (!empty($validated['status'])) {
            $query->where('status', $validated['status']);
        }
        if (!empty($validated['from']) && ($ts = $this->parseTimeBound($validated['from']))) {
            $query->where('created_at', '>=', Carbon::createFromTimestamp($ts));
        }
        if (!empty($validated['to']) && ($ts = $this->parseTimeBound($validated['to'], true))) {
            $query->where('created_at', '<=', Carbon::createFromTimestamp($ts));
        }
        $paginator = $query->paginate($validated['per_page'] ?? 20, ['*'], 'page', $validated['page'] ?? 1);
        return $this->success([
            'data' => collect($paginator->items())->map(fn (AiUsage $u) => array_merge($u->toPublicArray(), [
                'user_id' => $u->user_id,
                'reserved_cents' => $u->reserved_cents,
                'request_id' => $u->request_id,
            ]))->values(),
            'total' => $paginator->total(),
            'page' => $paginator->currentPage(),
            'per_page' => $paginator->perPage(),
            'last_page' => $paginator->lastPage(),
        ]);
    }

    public function syncModels()
    {
        try {
            $result = $this->modelSync->sync();
        } catch (\Throwable $e) {
            return $this->fail([502, $e->getMessage()]);
        }
        return $this->success($result);
    }

    /** 给用户增减 AI 额度（人民币分，正增负减） */
    public function adjustQuota(Request $request)
    {
        $validated = $request->validate([
            'user_id' => 'required|integer',
            'delta_cents' => 'required|integer',
        ]);
        $user = User::find($validated['user_id']);
        if (!$user) {
            return $this->fail([404, '用户不存在']);
        }
        $this->entitlements->adjust($user, (int) $validated['delta_cents'], $request->user()?->id);
        return $this->success($this->entitlements->overview($user));
    }

    public function usageSummary(Request $request)
    {
        $from = $this->parseTimeBound((string) $request->input('from', ''));
        $to = $this->parseTimeBound((string) $request->input('to', ''), true);
        // Carbon 3 的 createFromTimestamp 默认返回 UTC 实例，月份标签需转回应用时区
        $tz = config('app.timezone', 'Asia/Shanghai');
        $monthStart = $from
            ? Carbon::createFromTimestamp($from)->setTimezone($tz)
            : Carbon::now()->startOfMonth();
        $base = AiUsage::where('status', 'settled')->where('created_at', '>=', $monthStart);
        if ($to) {
            $base->where('created_at', '<=', Carbon::createFromTimestamp($to));
        }
        if ($request->input('user_id')) {
            $base->where('user_id', (int) $request->input('user_id'));
        }
        $byModel = (clone $base)
            ->selectRaw('model_id, COUNT(*) as requests, SUM(cost_cents) as cost_cents, SUM(prompt_tokens) as prompt_tokens, SUM(completion_tokens) as completion_tokens')
            ->groupBy('model_id')->orderByDesc('cost_cents')->get();
        $byUser = (clone $base)
            ->selectRaw('user_id, COUNT(*) as requests, SUM(cost_cents) as cost_cents')
            ->groupBy('user_id')->orderByDesc('cost_cents')->limit(50)->get();
        return $this->success([
            'month' => $monthStart->format('Y-m'),
            'from' => $monthStart->timestamp,
            'to' => $to,
            'total_cost_cents' => (int) (clone $base)->sum('cost_cents'),
            'total_requests' => (clone $base)->count(),
            'by_model' => $byModel,
            'by_user' => $byUser,
        ]);
    }

    /**
     * 时间边界解析：接受 unix 秒时间戳或日期/日期时间字符串；
     * $endOfDay 为真且只给了日期时取当天 23:59:59。解析失败返回 null（忽略该条件）。
     */
    private function parseTimeBound(string $value, bool $endOfDay = false): ?int
    {
        $value = trim($value);
        if ($value === '') {
            return null;
        }
        if (ctype_digit($value)) {
            return (int) $value;
        }
        try {
            $ts = strtotime($value);
            if ($ts === false) {
                return null;
            }
            if ($endOfDay && preg_match('/^\d{4}-\d{2}-\d{2}$/', $value)) {
                $ts += 86399;
            }
            return $ts;
        } catch (\Throwable) {
            return null;
        }
    }

    // ---------------- AI渠道管理 ----------------

    /** AI渠道列表（密钥只回是否已配置） */
    public function channels()
    {
        $rows = AiChannel::orderBy('sort')->orderBy('id')->get();
        return $this->success($rows->map(fn (AiChannel $c) => $c->toPublicArray())->values());
    }

    /** 新建AI渠道 */
    public function createChannel(Request $request)
    {
        $validated = $request->validate([
            'name' => 'required|string|max:128',
            'provider' => 'required|string|max:64',
            'base_url' => 'required|url|max:255',
            'enabled' => 'sometimes|boolean',
            'is_default' => 'sometimes|boolean',
            'sort' => 'sometimes|integer',
            'api_key' => 'nullable|string|max:512',
            'backup_keys' => 'sometimes|array|max:' . AiChannel::MAX_BACKUP_KEYS,
            'backup_keys.*' => 'nullable|string|max:512',
        ]);
        return DB::transaction(function () use ($validated) {
            $channel = new AiChannel([
                'name' => $validated['name'],
                'provider' => $validated['provider'],
                'base_url' => rtrim($validated['base_url'], '/'),
                'enabled' => (bool) ($validated['enabled'] ?? true),
                'sort' => (int) ($validated['sort'] ?? 0),
            ]);
            $channel->setPlainKey($validated['api_key'] ?? null);
            if (array_key_exists('backup_keys', $validated)) {
                $channel->setPlainBackupKeys($validated['backup_keys']);
            }
            if (!empty($validated['is_default'])) {
                AiChannel::where('is_default', true)->update(['is_default' => false]);
                $channel->is_default = true;
            }
            $channel->save();
            return $this->success($channel->toPublicArray());
        });
    }

    /** 编辑AI渠道；api_key 留空表示不改动，clear_key=true 清除已存密钥 */
    public function updateChannel(Request $request)
    {
        $validated = $request->validate([
            'id' => 'required|integer',
            'name' => 'sometimes|string|max:128',
            'provider' => 'sometimes|string|max:64',
            'base_url' => 'sometimes|url|max:255',
            'enabled' => 'sometimes|boolean',
            'is_default' => 'sometimes|boolean',
            'sort' => 'sometimes|integer',
            'api_key' => 'nullable|string|max:512',
            'clear_key' => 'sometimes|boolean',
            'backup_keys' => 'sometimes|array|max:' . AiChannel::MAX_BACKUP_KEYS,
            'backup_keys.*' => 'nullable|string|max:512',
            'clear_backup_keys' => 'sometimes|boolean',
        ]);
        $channel = AiChannel::find($validated['id']);
        if (!$channel) {
            return $this->fail([404, '渠道不存在']);
        }
        foreach (['name', 'provider'] as $field) {
            if (array_key_exists($field, $validated)) {
                $channel->$field = $validated[$field];
            }
        }
        if (array_key_exists('base_url', $validated)) {
            $channel->base_url = rtrim($validated['base_url'], '/');
        }
        if (array_key_exists('enabled', $validated)) {
            $channel->enabled = (bool) $validated['enabled'];
        }
        // 编辑表单也会传 is_default；之前校验里没有它，设默认在编辑时静默失效
        if (!empty($validated['is_default'])) {
            AiChannel::where('is_default', true)->update(['is_default' => false]);
            $channel->is_default = true;
        } elseif (array_key_exists('is_default', $validated)) {
            $channel->is_default = false;
        }
        if (array_key_exists('sort', $validated)) {
            $channel->sort = (int) $validated['sort'];
        }
        if (!empty($validated['clear_key'])) {
            $channel->setPlainKey(null);
        } elseif (!empty($validated['api_key'])) {
            $channel->setPlainKey($validated['api_key']);
        }
        if (!empty($validated['clear_backup_keys'])) {
            $channel->setPlainBackupKeys([]);
        } elseif (array_key_exists('backup_keys', $validated)) {
            $channel->setPlainBackupKeys($validated['backup_keys']);
        }
        $channel->save();
        return $this->success($channel->toPublicArray());
    }

    /** 删除AI渠道；引用该渠道的模型 channel_id 置空 */
    public function deleteChannel(Request $request)
    {
        $validated = $request->validate(['id' => 'required|integer']);
        $channel = AiChannel::find($validated['id']);
        if (!$channel) {
            return $this->fail([404, '渠道不存在']);
        }
        DB::transaction(function () use ($channel) {
            AiModel::where('channel_id', $channel->id)->update(['channel_id' => null]);
            $channel->delete();
        });
        return $this->success(true);
    }

    /** 启用/停用AI渠道 */
    public function toggleChannel(Request $request)
    {
        $validated = $request->validate([
            'id' => 'required|integer',
            'enabled' => 'required|boolean',
        ]);
        $channel = AiChannel::find($validated['id']);
        if (!$channel) {
            return $this->fail([404, '渠道不存在']);
        }
        $channel->enabled = (bool) $validated['enabled'];
        $channel->save();
        return $this->success($channel->toPublicArray());
    }

    /** 设为默认AI渠道（同时只允许一个默认） */
    public function setDefaultChannel(Request $request)
    {
        $validated = $request->validate(['id' => 'required|integer']);
        $channel = AiChannel::find($validated['id']);
        if (!$channel) {
            return $this->fail([404, '渠道不存在']);
        }
        DB::transaction(function () use ($channel) {
            AiChannel::where('is_default', true)->update(['is_default' => false]);
            $channel->is_default = true;
            $channel->save();
        });
        return $this->success($channel->toPublicArray());
    }

    /**
     * 连通测试：按序逐把校验主密钥与备用密钥（/auth/key 校验密钥有效性，
     * 该服务商无此端点时回退 /models 仅测连通），超时 10 秒。
     * 只返回第几把有效/无效、状态码与耗时，永不回显密钥明文。
     * 顶层字段保留主密钥结果，供旧版管理页兼容。
     */
    public function testChannel(Request $request)
    {
        $validated = $request->validate(['id' => 'required|integer']);
        $channel = AiChannel::find($validated['id']);
        if (!$channel) {
            return $this->fail([404, '渠道不存在']);
        }
        $keys = $channel->plainKeysInOrder();
        if ($keys === []) {
            return $this->fail([400, '该渠道未配置密钥，无法连通测试']);
        }
        $results = [];
        foreach ($keys as $index => $key) {
            $label = $index === 0 ? '主密钥' : ('备用密钥' . $index);
            $results[] = array_merge(['index' => $index, 'label' => $label], $this->probeChannelKey($channel, $key));
        }
        $first = $results[0];
        return $this->success(array_merge($first, [
            'keys' => $results,
            'ok' => collect($results)->contains(fn ($r) => $r['ok']),
            'tested_keys' => count($results),
        ]));
    }

    /** 单把密钥连通探测：只返回 ok/状态码/耗时/模型数，永不回显密钥 */
    private function probeChannelKey(AiChannel $channel, string $key): array
    {
        $started = microtime(true);
        $elapsed = fn () => (int) round((microtime(true) - $started) * 1000);
        try {
            $auth = Http::timeout(10)
                ->withHeaders(['Authorization' => 'Bearer ' . $key])
                ->get(rtrim($channel->base_url, '/') . '/auth/key');
        } catch (\Throwable $e) {
            return [
                'ok' => false,
                'key_valid' => null,
                'status' => null,
                'elapsed_ms' => $elapsed(),
                'models' => null,
                'error' => '连接失败：' . $e->getMessage(),
            ];
        }
        if ($auth->status() === 404) {
            // 服务商无 /auth/key：回退 /models，仅验证连通，不校验密钥
            try {
                $models = Http::timeout(10)
                    ->withHeaders(['Authorization' => 'Bearer ' . $key])
                    ->get(rtrim($channel->base_url, '/') . '/models');
            } catch (\Throwable $e) {
                return [
                    'ok' => false,
                    'key_valid' => null,
                    'status' => null,
                    'elapsed_ms' => $elapsed(),
                    'models' => null,
                    'error' => '连接失败：' . $e->getMessage(),
                ];
            }
            $data = $models->json('data');
            return [
                'ok' => $models->successful(),
                'key_valid' => null,
                'status' => $models->status(),
                'elapsed_ms' => $elapsed(),
                'models' => is_array($data) ? count($data) : null,
                'error' => $models->successful() ? '该渠道不支持密钥校验，仅验证连通' : ('上游返回 HTTP ' . $models->status()),
            ];
        }
        return [
            'ok' => $auth->successful(),
            'key_valid' => $auth->successful() ? true : ($auth->status() === 401 || $auth->status() === 403 ? false : null),
            'status' => $auth->status(),
            'elapsed_ms' => $elapsed(),
            'models' => null,
            'error' => $auth->successful() ? null : ($auth->status() === 401 || $auth->status() === 403 ? '密钥无效' : ('上游返回 HTTP ' . $auth->status())),
        ];
    }

    // ---------------- AI模型目录（增删改） ----------------

    /** 新建AI模型 */
    public function createModel(Request $request)
    {
        $validated = $request->validate([
            'model_id' => 'required|string|max:191|unique:v2_ai_model,model_id',
            'name' => 'required|string|max:191',
            'provider' => 'required|string|max:64',
            'kind' => 'sometimes|string|in:chat,embedding',
            'context_length' => 'nullable|integer|min:0',
            'prompt_price' => 'nullable|string|max:32',
            'completion_price' => 'nullable|string|max:32',
            'prompt_multiplier' => 'nullable|numeric|min:0|max:100',
            'completion_multiplier' => 'nullable|numeric|min:0|max:100',
            'capabilities' => 'nullable|array',
            'sort' => 'sometimes|integer',
            'enabled' => 'sometimes|boolean',
            'channel_id' => 'nullable|integer|exists:v2_ai_channel,id',
            'is_featured' => 'sometimes|boolean',
            'featured_sort' => 'sometimes|integer',
            'max_output_tokens' => 'nullable|integer|min:0',
            'default_temperature' => 'nullable|numeric|min:0|max:2',
            'default_top_p' => 'nullable|numeric|min:0|max:1',
            'tagline' => 'nullable|string|max:128',
        ]);
        $model = AiModel::create([
            'model_id' => $validated['model_id'],
            'name' => $validated['name'],
            'provider' => $validated['provider'],
            'kind' => $validated['kind'] ?? 'chat',
            'context_length' => $validated['context_length'] ?? null,
            'prompt_price' => $validated['prompt_price'] ?? null,
            'completion_price' => $validated['completion_price'] ?? null,
            'prompt_multiplier' => $validated['prompt_multiplier'] ?? 1,
            'completion_multiplier' => $validated['completion_multiplier'] ?? 1,
            'capabilities' => $validated['capabilities'] ?? null,
            'sort' => (int) ($validated['sort'] ?? 0),
            'enabled' => (bool) ($validated['enabled'] ?? true),
            'channel_id' => $validated['channel_id'] ?? null,
            'is_featured' => (bool) ($validated['is_featured'] ?? false),
            'featured_sort' => (int) ($validated['featured_sort'] ?? 0),
            'max_output_tokens' => $validated['max_output_tokens'] ?? null,
            'default_temperature' => $validated['default_temperature'] ?? null,
            'default_top_p' => $validated['default_top_p'] ?? null,
            'tagline' => $validated['tagline'] ?? null,
            // 管理员手填展示参数即锁定，目录同步不再覆盖
            'display_params_locked' => array_intersect_key($validated, array_flip(['max_output_tokens', 'default_temperature', 'default_top_p', 'tagline'])) !== [],
        ]);
        return $this->success($this->modelAdminArray($model));
    }

    /** 编辑AI模型（按 model_id 定位） */
    public function updateModel(Request $request)
    {
        $validated = $request->validate([
            'model_id' => 'required|string|max:191',
            'name' => 'sometimes|string|max:191',
            'provider' => 'sometimes|string|max:64',
            'kind' => 'sometimes|string|in:chat,embedding',
            'context_length' => 'nullable|integer|min:0',
            'prompt_price' => 'nullable|string|max:32',
            'completion_price' => 'nullable|string|max:32',
            'prompt_multiplier' => 'nullable|numeric|min:0|max:100',
            'completion_multiplier' => 'nullable|numeric|min:0|max:100',
            'capabilities' => 'nullable|array',
            'sort' => 'sometimes|integer',
            'enabled' => 'sometimes|boolean',
            'channel_id' => 'nullable|integer|exists:v2_ai_channel,id',
            'is_featured' => 'sometimes|boolean',
            'featured_sort' => 'sometimes|integer',
            'max_output_tokens' => 'nullable|integer|min:0',
            'default_temperature' => 'nullable|numeric|min:0|max:2',
            'default_top_p' => 'nullable|numeric|min:0|max:1',
            'tagline' => 'nullable|string|max:128',
            'display_params_locked' => 'sometimes|boolean',
        ]);
        $model = AiModel::where('model_id', $validated['model_id'])->first();
        if (!$model) {
            return $this->fail([404, '模型不存在']);
        }
        foreach (['name', 'provider', 'kind', 'context_length', 'prompt_price', 'completion_price', 'prompt_multiplier', 'completion_multiplier', 'capabilities', 'channel_id', 'max_output_tokens', 'default_temperature', 'default_top_p', 'tagline'] as $field) {
            if (array_key_exists($field, $validated)) {
                $model->$field = $validated[$field];
            }
        }
        if (array_key_exists('sort', $validated)) {
            $model->sort = (int) $validated['sort'];
        }
        if (array_key_exists('enabled', $validated)) {
            $model->enabled = (bool) $validated['enabled'];
        }
        if (array_key_exists('is_featured', $validated)) {
            $model->is_featured = (bool) $validated['is_featured'];
        }
        if (array_key_exists('featured_sort', $validated)) {
            $model->featured_sort = (int) $validated['featured_sort'];
        }
        // 管理员校正展示参数即锁定（同步不再覆盖）；显式传 display_params_locked 可解锁恢复同步
        if (array_key_exists('display_params_locked', $validated)) {
            $model->display_params_locked = (bool) $validated['display_params_locked'];
        } elseif (array_intersect_key($validated, array_flip(['max_output_tokens', 'default_temperature', 'default_top_p', 'tagline'])) !== []) {
            $model->display_params_locked = true;
        }
        $model->save();
        return $this->success($this->modelAdminArray($model));
    }

    /** 删除AI模型（同步可能重新拉回上游在售模型） */
    public function deleteModel(Request $request)
    {
        $validated = $request->validate(['model_id' => 'required|string|max:191']);
        $model = AiModel::where('model_id', $validated['model_id'])->first();
        if (!$model) {
            return $this->fail([404, '模型不存在']);
        }
        $model->delete();
        return $this->success(true);
    }

    // ---------------- 应用推荐管理 ----------------

    /** 应用推荐清单（管理端，含停用的） */
    public function appRecommendations()
    {
        $apps = AiAppRecommendation::orderBy('sort')->orderBy('id')->get()
            ->map(fn (AiAppRecommendation $app) => $app->toPublicArray())->values();
        return $this->success(['apps' => $apps]);
    }

    private function validateAppRecommendation(Request $request, bool $creating): array
    {
        return $request->validate([
            'id' => $creating ? 'sometimes|integer' : 'required|integer',
            'slug' => ($creating ? 'required' : 'sometimes') . '|string|max:64|regex:/^[a-z0-9][a-z0-9-]*$/',
            'name' => ($creating ? 'required' : 'sometimes') . '|string|max:64',
            'company' => ($creating ? 'required' : 'sometimes') . '|string|max:64',
            'tagline' => 'nullable|string|max:255',
            'icon_url' => 'nullable|url|max:512',
            'ios_url' => 'nullable|url|max:512',
            'android_url' => 'nullable|url|max:512',
            'windows_url' => 'nullable|url|max:512',
            'macos_url' => 'nullable|url|max:512',
            'web_url' => 'nullable|url|max:512',
            'region_note' => 'nullable|string|max:255',
            'scene_key' => 'nullable|string|max:64',
            'sort' => 'sometimes|integer',
            'enabled' => 'sometimes|boolean',
        ]);
    }

    public function createAppRecommendation(Request $request)
    {
        $validated = $this->validateAppRecommendation($request, true);
        if (AiAppRecommendation::where('slug', $validated['slug'])->exists()) {
            return $this->fail([400, '应用标识 slug 已存在']);
        }
        $app = AiAppRecommendation::create(array_merge(
            ['sort' => 0, 'enabled' => true],
            array_intersect_key($validated, array_flip([
                'slug', 'name', 'company', 'tagline', 'icon_url', 'ios_url', 'android_url',
                'windows_url', 'macos_url', 'web_url', 'region_note', 'scene_key', 'sort', 'enabled',
            ]))
        ));
        return $this->success($app->toPublicArray());
    }

    public function updateAppRecommendation(Request $request)
    {
        $validated = $this->validateAppRecommendation($request, false);
        $app = AiAppRecommendation::find($validated['id']);
        if (!$app) {
            return $this->fail([404, '应用不存在']);
        }
        if (isset($validated['slug']) && $validated['slug'] !== $app->slug
            && AiAppRecommendation::where('slug', $validated['slug'])->exists()) {
            return $this->fail([400, '应用标识 slug 已存在']);
        }
        foreach (['slug', 'name', 'company', 'tagline', 'icon_url', 'ios_url', 'android_url', 'windows_url', 'macos_url', 'web_url', 'region_note', 'scene_key'] as $field) {
            if (array_key_exists($field, $validated)) {
                $app->$field = $validated[$field];
            }
        }
        if (array_key_exists('sort', $validated)) {
            $app->sort = (int) $validated['sort'];
        }
        if (array_key_exists('enabled', $validated)) {
            $app->enabled = (bool) $validated['enabled'];
        }
        $app->save();
        return $this->success($app->toPublicArray());
    }

    public function toggleAppRecommendation(Request $request)
    {
        $validated = $request->validate([
            'id' => 'required|integer',
            'enabled' => 'required|boolean',
        ]);
        $app = AiAppRecommendation::find($validated['id']);
        if (!$app) {
            return $this->fail([404, '应用不存在']);
        }
        $app->enabled = (bool) $validated['enabled'];
        $app->save();
        return $this->success($app->toPublicArray());
    }

    public function deleteAppRecommendation(Request $request)
    {
        $validated = $request->validate(['id' => 'required|integer']);
        $app = AiAppRecommendation::find($validated['id']);
        if (!$app) {
            return $this->fail([404, '应用不存在']);
        }
        $app->delete();
        return $this->success(true);
    }

    // ---------------- AI虚拟密钥（管理员） ----------------

    /** 管理员虚拟密钥列表（分页，可按 user_id/状态过滤；永不返回 key_hash/明文） */
    public function adminKeys(Request $request)
    {
        $validated = $request->validate([
            'page' => 'sometimes|integer|min:1',
            'per_page' => 'sometimes|integer|min:1|max:100',
            'user_id' => 'sometimes|integer',
            'enabled' => 'sometimes|boolean',
        ]);
        $query = AiKey::query()->orderByDesc('id');
        if (!empty($validated['user_id'])) {
            $query->where('user_id', $validated['user_id']);
        }
        if (array_key_exists('enabled', $validated)) {
            $query->where('enabled', (bool) $validated['enabled']);
        }
        $paginator = $query->paginate($validated['per_page'] ?? 20, ['*'], 'page', $validated['page'] ?? 1);
        $items = collect($paginator->items());
        $emails = User::whereIn('id', $items->pluck('user_id'))
            ->pluck('email', 'id');
        // 本月用量（已结算）：按 ai_key_id 汇总请求数与费用
        $monthStats = AiUsage::where('status', 'settled')
            ->where('created_at', '>=', Carbon::now()->startOfMonth())
            ->whereIn('ai_key_id', $items->pluck('id'))
            ->selectRaw('ai_key_id, COUNT(*) as requests, SUM(cost_cents) as cost_cents')
            ->groupBy('ai_key_id')->get()->keyBy('ai_key_id');
        return $this->success([
            'data' => $items->map(function (AiKey $k) use ($emails, $monthStats) {
                $stat = $monthStats[$k->id] ?? null;
                return array_merge($k->toPublicArray(), [
                    'user_id' => $k->user_id,
                    'email' => $emails[$k->user_id] ?? null,
                    'name' => $k->name,
                    'month_requests' => (int) ($stat->requests ?? 0),
                    'month_cost_cents' => (int) ($stat->cost_cents ?? 0),
                ]);
            })->values(),
            'total' => $paginator->total(),
            'page' => $paginator->currentPage(),
            'per_page' => $paginator->perPage(),
            'last_page' => $paginator->lastPage(),
        ]);
    }

    /** 为指定用户新建虚拟密钥（明文只在本次响应返回一次） */
    public function createAdminKey(Request $request)
    {
        $validated = $request->validate([
            'user_id' => 'required|integer',
            'name' => 'required|string|max:64',
            'sub_quota_cents' => 'nullable|integer|min:0',
            'allowed_models' => 'nullable|array',
            'allowed_models.*' => 'string|max:128',
            'expires_at' => 'nullable|integer',
        ]);
        $user = User::find($validated['user_id']);
        if (!$user) {
            return $this->fail([404, '用户不存在']);
        }
        $plain = 'bh-sk-' . Str::random(48);
        $key = AiKey::create([
            'user_id' => $user->id,
            'name' => $validated['name'],
            'key_hash' => AiKey::hashKey($plain),
            'key_prefix' => substr($plain, 0, 12),
            'sub_quota_cents' => $validated['sub_quota_cents'] ?? null,
            'allowed_models' => $validated['allowed_models'] ?? null,
            'enabled' => true,
            'expires_at' => $validated['expires_at'] ?? null,
            'used_period' => date('Y-m'),
        ]);
        return $this->success(array_merge($key->toPublicArray(), [
            'user_id' => $key->user_id,
            'name' => $key->name,
            'api_key' => $plain,
        ]));
    }

    /** 管理员启用/停用虚拟密钥 */
    public function toggleAdminKey(Request $request)
    {
        $validated = $request->validate([
            'id' => 'required|integer',
            'enabled' => 'required|boolean',
        ]);
        $key = AiKey::find($validated['id']);
        if (!$key) {
            return $this->fail([404, '密钥不存在']);
        }
        $key->enabled = (bool) $validated['enabled'];
        $key->save();
        return $this->success(array_merge($key->toPublicArray(), [
            'user_id' => $key->user_id,
            'name' => $key->name,
        ]));
    }

    /** 管理员删除虚拟密钥 */
    public function deleteAdminKey(Request $request)
    {
        $validated = $request->validate(['id' => 'required|integer']);
        $key = AiKey::find($validated['id']);
        if (!$key) {
            return $this->fail([404, '密钥不存在']);
        }
        $key->delete();
        return $this->success(true);
    }

    // ---------------- AI用户额度列表与变动日志 ----------------

    /** AI用户额度列表（分页，可按 user_id 或邮箱搜索） */
    public function entitlementList(Request $request)
    {
        $validated = $request->validate([
            'page' => 'sometimes|integer|min:1',
            'per_page' => 'sometimes|integer|min:1|max:100',
            'q' => 'sometimes|string|max:191',
        ]);
        $query = AiEntitlement::query()->orderByDesc('id');
        $q = trim($validated['q'] ?? '');
        if ($q !== '') {
            if (ctype_digit($q)) {
                $query->where('user_id', (int) $q);
            } else {
                $ids = User::where('email', 'like', '%' . $q . '%')->limit(200)->pluck('id');
                $query->whereIn('user_id', $ids);
            }
        }
        $paginator = $query->paginate($validated['per_page'] ?? 20, ['*'], 'page', $validated['page'] ?? 1);
        $items = collect($paginator->items());
        $emails = User::whereIn('id', $items->pluck('user_id'))->pluck('email', 'id');
        $data = [];
        foreach ($items as $ent) {
            $user = User::find($ent->user_id);
            $overview = $user ? $this->entitlements->overview($user) : [];
            $data[] = array_merge($overview, [
                'user_id' => $ent->user_id,
                'email' => $emails[$ent->user_id] ?? null,
                'entitlement_id' => $ent->id,
            ]);
        }
        return $this->success([
            'data' => $data,
            'total' => $paginator->total(),
            'page' => $paginator->currentPage(),
            'per_page' => $paginator->perPage(),
            'last_page' => $paginator->lastPage(),
        ]);
    }

    /** AI用户权益启用/停用（写审计日志；停用后网关预留直接 402） */
    public function toggleEntitlement(Request $request)
    {
        $validated = $request->validate([
            'user_id' => 'required|integer',
            'enabled' => 'required|boolean',
        ]);
        $user = User::find($validated['user_id']);
        if (!$user) {
            return $this->fail([404, '用户不存在']);
        }
        try {
            $ent = $this->entitlements->toggle($user, (bool) $validated['enabled'], $request->user()?->id);
        } catch (\App\Services\Ai\AiQuotaException $e) {
            return $this->fail([$e->status, $e->getMessage()]);
        }
        return $this->success(array_merge($this->entitlements->overview($user), [
            'user_id' => $user->id,
            'email' => $user->email,
        ]));
    }

    /** AI用户额度重置本月已用（月额度 used_cents 清零，超额包不动；写审计日志） */
    public function resetEntitlementUsage(Request $request)
    {
        $validated = $request->validate(['user_id' => 'required|integer']);
        $user = User::find($validated['user_id']);
        if (!$user) {
            return $this->fail([404, '用户不存在']);
        }
        try {
            $ent = $this->entitlements->resetUsage($user, $request->user()?->id);
        } catch (\App\Services\Ai\AiQuotaException $e) {
            return $this->fail([$e->status, $e->getMessage()]);
        }
        return $this->success(array_merge($this->entitlements->overview($user), [
            'user_id' => $user->id,
            'email' => $user->email,
        ]));
    }

    /** AI额度变动日志（读 v2_ai_quota_log，含管理员调整审计） */
    public function quotaLogs(Request $request)
    {
        $validated = $request->validate([
            'page' => 'sometimes|integer|min:1',
            'per_page' => 'sometimes|integer|min:1|max:100',
            'user_id' => 'sometimes|integer',
            'reason' => 'sometimes|string|max:64',
        ]);
        $query = AiQuotaLog::query()->orderByDesc('id');
        if (!empty($validated['user_id'])) {
            $query->where('user_id', $validated['user_id']);
        }
        if (!empty($validated['reason'])) {
            $query->where('reason', 'like', '%' . $validated['reason'] . '%');
        }
        $paginator = $query->paginate($validated['per_page'] ?? 20, ['*'], 'page', $validated['page'] ?? 1);
        $items = collect($paginator->items());
        $emails = User::whereIn('id', $items->pluck('user_id')->merge($items->pluck('admin_id')->filter()))
            ->pluck('email', 'id');
        return $this->success([
            'data' => $items->map(fn (AiQuotaLog $l) => [
                'id' => $l->id,
                'user_id' => $l->user_id,
                'email' => $emails[$l->user_id] ?? null,
                'delta_cents' => $l->delta_cents,
                'reason' => $l->reason,
                'order_id' => $l->order_id,
                'admin_id' => $l->admin_id,
                'admin_email' => $l->admin_id ? ($emails[$l->admin_id] ?? null) : null,
                'created_at' => $l->created_at?->timestamp,
            ])->values(),
            'total' => $paginator->total(),
            'page' => $paginator->currentPage(),
            'per_page' => $paginator->perPage(),
            'last_page' => $paginator->lastPage(),
        ]);
    }

    // ---------------- AI兑换码 ----------------

    /** AI兑换码列表（分页，可按状态过滤） */
    public function redeemCodes(Request $request)
    {
        $validated = $request->validate([
            'page' => 'sometimes|integer|min:1',
            'per_page' => 'sometimes|integer|min:1|max:100',
            'status' => 'sometimes|string|in:active,redeemed,void',
        ]);
        $query = AiRedeemCode::query()->orderByDesc('id');
        if (!empty($validated['status'])) {
            $query->where('status', $validated['status']);
        }
        $paginator = $query->paginate($validated['per_page'] ?? 20, ['*'], 'page', $validated['page'] ?? 1);
        $items = collect($paginator->items());
        $emails = User::whereIn('id', $items->pluck('used_by')->filter())
            ->pluck('email', 'id');
        return $this->success([
            'data' => $items->map(fn (AiRedeemCode $c) => array_merge($c->toPublicArray(), [
                'used_by_email' => $c->used_by ? ($emails[$c->used_by] ?? null) : null,
            ]))->values(),
            'total' => $paginator->total(),
            'page' => $paginator->currentPage(),
            'per_page' => $paginator->perPage(),
            'last_page' => $paginator->lastPage(),
        ]);
    }

    /** 批量生成AI兑换码（数量可配，1–100 张/批） */
    public function generateRedeemCodes(Request $request)
    {
        $validated = $request->validate([
            'amount_cents' => 'required|integer|min:1|max:100000000',
            'count' => 'sometimes|integer|min:1|max:100',
            'expires_at' => 'nullable|integer',
        ]);
        $count = (int) ($validated['count'] ?? 1);
        $batch = 'B' . date('YmdHis') . Str::upper(Str::random(4));
        $created = [];
        DB::transaction(function () use ($validated, $count, $batch, $request, &$created) {
            for ($i = 0; $i < $count; $i++) {
                do {
                    $code = 'BH-AI-' . Str::upper(Str::random(12));
                } while (AiRedeemCode::where('code', $code)->exists());
                $created[] = AiRedeemCode::create([
                    'code' => $code,
                    'amount_cents' => (int) $validated['amount_cents'],
                    'status' => 'active',
                    'expires_at' => $validated['expires_at'] ?? null,
                    'batch' => $batch,
                    'created_by' => $request->user()?->id,
                ])->toPublicArray();
            }
        });
        return $this->success(['batch' => $batch, 'codes' => $created]);
    }

    /** 作废AI兑换码（仅未兑换的可作废） */
    public function voidRedeemCode(Request $request)
    {
        $validated = $request->validate(['id' => 'required|integer']);
        $code = AiRedeemCode::find($validated['id']);
        if (!$code) {
            return $this->fail([404, '兑换码不存在']);
        }
        if ($code->status !== 'active') {
            return $this->fail([400, '该兑换码已' . ($code->status === 'redeemed' ? '兑换' : '作废') . '，不可作废']);
        }
        $code->status = 'void';
        $code->save();
        return $this->success($code->toPublicArray());
    }
}
