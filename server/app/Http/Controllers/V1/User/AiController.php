<?php

namespace App\Http\Controllers\V1\User;

use App\Http\Controllers\Controller;
use App\Models\AiAppRecommendation;
use App\Models\AiAssistant;
use App\Models\AiChatSetting;
use App\Models\AiMemory;
use App\Models\AiKey;
use App\Models\AiModel;
use App\Models\AiRedeemCode;
use App\Models\AiUsage;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use App\Services\Ai\AiEntitlementService;
use App\Services\Ai\AiGatewayService;
use App\Services\Ai\AiQuotaException;
use App\Services\Ai\AiSceneModelService;
use App\Services\Ai\SuggestedQuestionsService;
use App\Services\Ai\AiUsageSummaryService;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class AiController extends Controller
{
    public function __construct(
        private AiEntitlementService $entitlements,
        private AiGatewayService $gateway,
    ) {
    }

    public function overview(Request $request)
    {
        $user = User::find($request->user()->id);
        $models = AiModel::where('enabled', true)->orderBy('sort')->orderBy('model_id')->get()
            ->map(fn (AiModel $m) => $m->toPublicArray())->all();
        // 方案3第9项：本人密钥清单返回完整密钥（加密存储解密，鉴权本人）
        $keys = AiKey::where('user_id', $user->id)->orderByDesc('id')->get()
            ->map(function (AiKey $k) {
                $this->entitlements->rollKeyPeriod($k);
                return $k->toOwnerArray();
            })->all();
        $monthStart = Carbon::now()->startOfMonth();
        $settled = AiUsage::where('v2_ai_usage.user_id', $user->id)
            ->where('v2_ai_usage.status', 'settled')->where('v2_ai_usage.created_at', '>=', $monthStart);
        $monthCost = (int) (clone $settled)->sum('cost_cents');
        $monthRequests = (clone $settled)->count();
        $byModel = (clone $settled)->selectRaw('model_id as model, SUM(cost_cents) as cost_cny_cents, COUNT(*) as request_count')
            ->groupBy('model_id')->orderByDesc('cost_cny_cents')->get()
            ->map(fn ($row) => ['model' => $row->model, 'cost_cny_cents' => (int) $row->cost_cny_cents, 'request_count' => (int) $row->request_count])->all();
        $byKey = (clone $settled)->leftJoin('v2_ai_key', 'v2_ai_key.id', '=', 'v2_ai_usage.ai_key_id')
            ->selectRaw("COALESCE(v2_ai_key.name, '内置聊天') as key_name, SUM(v2_ai_usage.cost_cents) as cost_cny_cents, COUNT(*) as request_count")
            ->groupBy('key_name')->orderByDesc('cost_cny_cents')->get()
            ->map(fn ($row) => ['key_name' => $row->key_name, 'cost_cny_cents' => (int) $row->cost_cny_cents, 'request_count' => (int) $row->request_count])->all();
        $usageSummary = [
            'month_cost_cents' => $monthCost,
            'month_cost_cny_cents' => $monthCost,
            'month_requests' => $monthRequests,
            'request_count' => $monthRequests,
            'month_prompt_tokens' => (int) (clone $settled)->sum('prompt_tokens'),
            'month_completion_tokens' => (int) (clone $settled)->sum('completion_tokens'),
            'by_model' => $byModel,
            'by_key' => $byKey,
        ];
        $entitlement = $this->entitlements->overview($user);
        return $this->success([
            'entitlement' => $entitlement['active'] ? $entitlement : null,
            // 余额制：余额/试用/榜单/价格同源下发（方案 1/3/4/9 节）
            'billing' => [
                'billing_mode' => \App\Services\Billing\PricingService::get('billing_mode'),
                'balance_cents' => (int) $user->balance,
                'trial' => \App\Services\Billing\TrialService::statusArray($user),
                'pricing' => \App\Services\Billing\PricingService::all(),
                'ranking' => \App\Services\Ai\ModelRankingService::current(),
            ],
            'models' => $models,
            // v0.1.20 模型配置页：七家精选分组（含参数展示值），客户端/个人中心共用
            'featured_models' => AiModel::featuredGroups(),
            // v0.1.20 应用推荐清单（只读下发，管理后台维护）
            'app_recommendations' => AiAppRecommendation::enabledList(),
            // 对话开关：图片输入开/关、默认对话模型（后台 AI系统配置）
            'chat_settings' => [
                'image_input_enabled' => (bool) config('ai.chat_image_input_enabled', true),
                'default_model' => config('ai.chat_default_model'),
            ],
            'scene_models' => app(AiSceneModelService::class)->resolved(),
            // v0.2.0 阶段2：应用助手（预设+自建）、跨会话记忆、对话设置、工具开关与定价
            'assistants' => Schema::hasTable('v2_ai_assistant') ? AiAssistant::listForUser($user->id) : [],
            'memories' => Schema::hasTable('v2_ai_memory')
                ? AiMemory::where('user_id', $user->id)->orderByDesc('id')->get()->map(fn (AiMemory $m) => $m->toPublicArray())->all()
                : [],
            'chat_setting' => Schema::hasTable('v2_ai_chat_setting')
                ? AiChatSetting::forUser($user->id)->toPublicArray()
                : ['memory_enabled' => true, 'custom_instruction' => null],
            'tools' => [
                'web_search_enabled' => (bool) config('ai.web_search_enabled', true),
                'web_search_price_cents' => (int) config('ai.web_search_price_cents', 16),
                'image_generation_enabled' => (bool) config('ai.image_generation_enabled', true),
                'image_model' => (string) config('ai.image_model', ''),
                'image_price_cents' => (int) config('ai.image_price_cents', 35),
            ],
            'keys' => $keys,
            'usage_summary' => $usageSummary,
            'ai_base_url' => config('ai.base_url'),
        ]);
    }

    /** 密钥清单（配置页密钥管理；方案3：本人完整密钥随时可查，同 listKeys） */
    public function keys(Request $request)
    {
        return $this->listKeys($request);
    }

    public function createKey(Request $request)
    {
        $validated = $request->validate([
            'name' => 'required|string|max:64',
            'sub_quota_cents' => 'nullable|integer|min:0',
            'monthly_subquota_cny_cents' => 'nullable|integer|min:0',
            'allowed_models' => 'nullable|array',
            'allowed_models.*' => 'string|max:128',
            'expires_at' => 'nullable|integer',
        ]);
        $user = User::find($request->user()->id);
        $overview = $this->entitlements->overview($user);
        if (!$overview['active']) {
            return $this->fail([402, ($overview['status'] ?? null) === 'trial_only'
                ? '试用期仅 VPN，充值（最低 100 元）后可用 AI' : '余额不足，请充值（最低 100 元）后使用 AI',
                'insufficient_balance']);
        }
        if ($overview['key_limit'] !== null
            && AiKey::where('user_id', $user->id)->count() >= $overview['key_limit']) {
            return $this->fail([400, '应用密钥数量已达上限', 'key_limit_reached']);
        }
        $plain = 'bh-sk-' . Str::random(48);
        $key = new AiKey([
            'user_id' => $user->id,
            'name' => $validated['name'],
            'key_hash' => AiKey::hashKey($plain),
            'key_prefix' => substr($plain, 0, 12),
            'sub_quota_cents' => $validated['sub_quota_cents'] ?? $validated['monthly_subquota_cny_cents'] ?? null,
            'allowed_models' => $validated['allowed_models'] ?? null,
            'enabled' => true,
            'expires_at' => $validated['expires_at'] ?? null,
            'used_period' => date('Y-m'),
        ]);
        $key->storePlainKey($plain);
        $key->save();
        // 方案3第9项：密钥永久呈现，清单随时可查完整密钥
        return $this->success(array_merge($key->toOwnerArray(), ['api_key' => $plain, 'secret' => $plain, 'key' => $key->toOwnerArray()]));
    }

    /** 本人密钥清单（含完整密钥，方案3第9项） */
    public function listKeys(Request $request)
    {
        $keys = AiKey::where('user_id', $request->user()->id)->orderByDesc('id')->get()
            ->map(function (AiKey $k) {
                $this->entitlements->rollKeyPeriod($k);
                return $k->toOwnerArray();
            })->all();
        return $this->success(['keys' => $keys]);
    }

    /** 编辑本人密钥：应用名称 / 可用模型 / 启用停用 */
    public function updateKey(Request $request, int $id)
    {
        $validated = $request->validate([
            'name' => 'nullable|string|max:64',
            'allowed_models' => 'nullable|array',
            'allowed_models.*' => 'string|max:128',
            'enabled' => 'nullable|boolean',
            'expires_at' => 'nullable|integer',
        ]);
        $key = AiKey::where('user_id', $request->user()->id)->find($id);
        if (!$key) {
            return $this->fail([404, '密钥不存在']);
        }
        foreach (['name', 'allowed_models', 'enabled', 'expires_at'] as $field) {
            if (array_key_exists($field, $validated)) {
                $key->{$field} = $validated[$field];
            }
        }
        $key->save();
        return $this->success($key->toOwnerArray());
    }

    public function disableKey(Request $request, int $id)
    {
        return $this->setKeyEnabled($request, $id, false);
    }

    public function enableKey(Request $request, int $id)
    {
        return $this->setKeyEnabled($request, $id, true);
    }

    public function deleteKey(Request $request, int $id)
    {
        $key = AiKey::where('user_id', $request->user()->id)->find($id);
        if (!$key) {
            return $this->fail([404, '密钥不存在']);
        }
        $key->delete();
        return $this->success(true);
    }

    private function setKeyEnabled(Request $request, int $id, bool $enabled)
    {
        $key = AiKey::where('user_id', $request->user()->id)->find($id);
        if (!$key) {
            return $this->fail([404, '密钥不存在']);
        }
        $key->enabled = $enabled;
        $key->save();
        return $this->success($key->toOwnerArray());
    }

    /**
     * 用户兑换 AI 额度兑换码：校验未用/未过期，事务入账到超额包额度、
     * 写 AiQuotaLog（reason ai_redeem:<code>）、标记兑换码已用。
     * 同一兑换码并发兑换由行锁保证只成功一次。
     */
    public function redeem(Request $request)
    {
        $validated = $request->validate(['code' => 'required|string|max:64']);
        $user = User::find($request->user()->id);
        $code = trim($validated['code']);
        $result = DB::transaction(function () use ($user, $code) {
            $redeem = AiRedeemCode::where('code', $code)->lockForUpdate()->first();
            if (!$redeem) {
                return $this->fail([404, '兑换码不存在']);
            }
            if ($redeem->status === 'redeemed') {
                return $this->fail([400, '该兑换码已被兑换']);
            }
            if ($redeem->status === 'void') {
                return $this->fail([400, '该兑换码已作废']);
            }
            if ($redeem->expires_at !== null && $redeem->expires_at <= time()) {
                return $this->fail([400, '该兑换码已过期']);
            }
            if (\App\Services\Billing\PricingService::isBalanceMode()) {
                // 余额制：兑换码直接入统一余额
                \App\Services\Billing\WalletService::apply((int) $user->id, (int) $redeem->amount_cents,
                    \App\Services\Billing\WalletService::TYPE_REDEEM, 'ai_redeem:' . $redeem->code, 'AI 兑换码入余额');
            } else {
                $this->entitlements->grantAddon($user, (int) $redeem->amount_cents, null, 'ai_redeem:' . $redeem->code);
            }
            $redeem->status = 'redeemed';
            $redeem->used_by = $user->id;
            $redeem->used_at = time();
            $redeem->save();
            return $this->success([
                'amount_cents' => (int) $redeem->amount_cents,
                'code' => $redeem->code,
                'overview' => $this->entitlements->overview($user),
            ]);
        });
        return $result;
    }

    /** 个人用户只查自己的已兑换记录：兑换码、金额、兑换时间 */
    public function myRedeemCodes(Request $request)
    {
        $perPage = min(100, max(1, (int) $request->input('per_page', 20)));
        $page = AiRedeemCode::where('used_by', $request->user()->id)->where('status', 'redeemed')
            ->orderByDesc('used_at')->paginate($perPage);
        return $this->success([
            'data' => collect($page->items())->map(fn (AiRedeemCode $c) => [
                'code' => $c->code,
                'amount_cents' => (int) $c->amount_cents,
                'used_at' => $c->used_at,
            ])->all(),
            'total' => $page->total(),
            'current_page' => $page->currentPage(),
            'last_page' => $page->lastPage(),
        ]);
    }

    public function usage(Request $request)
    {
        $perPage = min(100, max(1, (int) $request->input('per_page', 20)));
        $page = AiUsage::where('user_id', $request->user()->id)
            ->orderByDesc('id')->paginate($perPage);
        return $this->success([
            'data' => collect($page->items())->map(fn (AiUsage $u) => $u->toPublicArray())->all(),
            'total' => $page->total(),
            'current_page' => $page->currentPage(),
            'last_page' => $page->lastPage(),
        ]);
    }

    /** 应用推荐清单（只读）：启用的应用按排序下发，含各平台官方下载地址与地区标注 */
    public function appRecommendations()
    {
        return $this->success(['apps' => AiAppRecommendation::enabledList()]);
    }

    /**
     * 方案五第14项：新建会话「为你推荐」问题。约 4 条轮换下发；
     * seed 由客户端每次新建时传随机数，不传则按当天轮换；
     * count 可选 1-8。鉴权同其他 user 接口（路由组 user 中间件）。
     */
    public function suggestedQuestions(Request $request, SuggestedQuestionsService $service)
    {
        $validated = $request->validate([
            'seed' => 'sometimes|nullable|integer',
            'count' => 'sometimes|nullable|integer|min:1|max:' . SuggestedQuestionsService::MAX_COUNT,
        ]);
        return $this->success($service->pick(
            isset($validated['seed']) ? (int) $validated['seed'] : null,
            isset($validated['count']) ? (int) $validated['count'] : SuggestedQuestionsService::DEFAULT_COUNT,
        ));
    }

    /**
     * AI用量聚合（图表页）：按日（默认近30天，可传 days=7/30/本月天数，1-90）、
     * 按模型、按来源（客户端对话/虚拟密钥），含额度总览、超额包、
     * 近7日均耗预测、本月vs上月同期。只查登录用户自己的已结算用量。
     */
    public function usageSummary(Request $request)
    {
        $user = User::find($request->user()->id);
        $days = (int) $request->input('days', 30);
        return $this->success(app(AiUsageSummaryService::class)->summary($user, $days));
    }

    /**
     * 内置聊天：登录态调用，复用网关预留/结算，与其他 App 共用额度池。
     * v0.2.0 阶段2 扩展：assistant_id（预设/自建助手系统提示与默认参数）、
     * web_search（OpenRouter web 插件，插件费走同一账本）、temporary
     * （临时对话不注入记忆）；非临时对话按设置注入跨会话记忆与自定义指令。
     */
    public function chat(Request $request)
    {
        $user = User::find($request->user()->id);
        $payload = $request->only(['model', 'messages', 'stream', 'temperature', 'top_p', 'max_tokens', 'tools', 'tool_choice', 'reasoning']);
        $options = [];
        // 应用助手：系统提示置顶，默认模型/参数仅在请求未指定时生效
        $assistant = Schema::hasTable('v2_ai_assistant')
            ? AiAssistant::resolveForUser($user->id, $request->input('assistant_id'))
            : null;
        if ($assistant) {
            if (empty($payload['model']) && !empty($assistant['model_id'])) {
                $payload['model'] = $assistant['model_id'];
            }
            foreach (['temperature', 'top_p', 'max_tokens'] as $field) {
                if (!isset($payload[$field]) && ($assistant[$field] ?? null) !== null) {
                    $payload[$field] = $assistant[$field];
                }
            }
        }
        // 未指定模型时用后台配置的默认对话模型（自动配置兜底）
        if (empty($payload['model']) && config('ai.chat_default_model')) {
            $payload['model'] = config('ai.chat_default_model');
        }
        // 图片输入开关关闭时明确拒绝带图消息，不静默丢图
        if (!config('ai.chat_image_input_enabled', true) && $this->messagesContainImage($payload['messages'] ?? [])) {
            return response()->json(['error' => ['message' => '图片输入已关闭', 'code' => 'image_input_disabled']], 403);
        }
        // system 注入：助手提示 + 自定义指令 + 跨会话记忆（临时对话跳过后两项）
        $systemParts = [];
        if ($assistant && trim((string) $assistant['system_prompt']) !== '') {
            $systemParts[] = trim((string) $assistant['system_prompt']);
        }
        if (!$request->boolean('temporary') && Schema::hasTable('v2_ai_chat_setting')) {
            $setting = AiChatSetting::forUser($user->id);
            if (trim((string) $setting->custom_instruction) !== '') {
                $systemParts[] = trim((string) $setting->custom_instruction);
            }
            if ($setting->memory_enabled && Schema::hasTable('v2_ai_memory')) {
                $memories = AiMemory::where('user_id', $user->id)->orderBy('id')->limit(100)->pluck('content')->all();
                if ($memories !== []) {
                    $systemParts[] = "以下是用户长期记忆，回答时自然运用，不要逐条复述：\n- " . implode("\n- ", $memories);
                }
            }
        }
        if ($systemParts !== [] && is_array($payload['messages'] ?? null)) {
            array_unshift($payload['messages'], ['role' => 'system', 'content' => implode("\n\n", $systemParts)]);
        }
        // 联网搜索：OpenRouter web 插件；插件费预留并在无实报时固定结算
        if ($request->boolean('web_search')) {
            if (!config('ai.web_search_enabled', true)) {
                return response()->json(['error' => ['message' => '联网搜索已关闭', 'code' => 'web_search_disabled']], 403);
            }
            $payload['plugins'] = [['id' => 'web', 'max_results' => 5]];
            $price = (int) config('ai.web_search_price_cents', 16);
            $options = [
                'reserve_extra_cents' => $price,
                'flat_fee_cents' => $price,
                'endpoint_label' => 'chat+web_search',
            ];
        }
        try {
            return $this->gateway->handle('chat', $payload, $user, null, [], $options);
        } catch (AiQuotaException $e) {
            return response()->json(['error' => ['message' => $e->getMessage(), 'code' => $e->errorCode]], $e->status);
        }
    }

    /** 图片生成：prompt -> 图片 data URI 列表，计费走 AI 额度账本 */
    public function generateImage(Request $request)
    {
        $validated = $request->validate([
            'prompt' => 'required|string|max:4000',
            'model' => 'nullable|string|max:128',
        ]);
        $user = User::find($request->user()->id);
        try {
            return $this->success($this->gateway->handleImage($user, trim($validated['prompt']), $validated['model'] ?? null));
        } catch (AiQuotaException $e) {
            return response()->json(['error' => ['message' => $e->getMessage(), 'code' => $e->errorCode]], $e->status);
        }
    }

    // ---- 应用助手（自建）CRUD ----
    public function assistants(Request $request)
    {
        return $this->success(['assistants' => AiAssistant::listForUser($request->user()->id)]);
    }

    public function createAssistant(Request $request)
    {
        $validated = $this->validateAssistant($request);
        if (AiAssistant::where('user_id', $request->user()->id)->count() >= 50) {
            return $this->fail([400, '自建助手数量已达上限（50）']);
        }
        $assistant = AiAssistant::create(array_merge($validated, ['user_id' => $request->user()->id]));
        return $this->success($assistant->toPublicArray());
    }

    public function updateAssistant(Request $request, int $id)
    {
        $assistant = AiAssistant::where('user_id', $request->user()->id)->find($id);
        if (!$assistant) {
            return $this->fail([404, '助手不存在']);
        }
        $assistant->fill($this->validateAssistant($request))->save();
        return $this->success($assistant->toPublicArray());
    }

    public function deleteAssistant(Request $request, int $id)
    {
        $assistant = AiAssistant::where('user_id', $request->user()->id)->find($id);
        if (!$assistant) {
            return $this->fail([404, '助手不存在']);
        }
        $assistant->delete();
        return $this->success(true);
    }

    private function validateAssistant(Request $request): array
    {
        return $request->validate([
            'name' => 'required|string|max:64',
            'description' => 'nullable|string|max:255',
            'system_prompt' => 'required|string|max:8000',
            'model_id' => 'nullable|string|max:128',
            'temperature' => 'nullable|numeric|min:0|max:2',
            'top_p' => 'nullable|numeric|min:0|max:1',
            'max_tokens' => 'nullable|integer|min:0|max:131072',
        ]);
    }

    // ---- 跨会话记忆 CRUD ----
    public function memories(Request $request)
    {
        $list = AiMemory::where('user_id', $request->user()->id)->orderByDesc('id')->get()
            ->map(fn (AiMemory $m) => $m->toPublicArray())->all();
        return $this->success(['memories' => $list]);
    }

    public function createMemory(Request $request)
    {
        $validated = $request->validate(['content' => 'required|string|max:500']);
        if (AiMemory::where('user_id', $request->user()->id)->count() >= 200) {
            return $this->fail([400, '记忆条目已达上限（200），请先删除旧条目']);
        }
        $memory = AiMemory::create([
            'user_id' => $request->user()->id,
            'content' => trim($validated['content']),
            'source' => 'manual',
        ]);
        return $this->success($memory->toPublicArray());
    }

    public function deleteMemory(Request $request, int $id)
    {
        $memory = AiMemory::where('user_id', $request->user()->id)->find($id);
        if (!$memory) {
            return $this->fail([404, '记忆不存在']);
        }
        $memory->delete();
        return $this->success(true);
    }

    public function clearMemories(Request $request)
    {
        AiMemory::where('user_id', $request->user()->id)->delete();
        return $this->success(true);
    }

    /** 对话设置：记忆开关与自定义指令 */
    public function updateChatSettings(Request $request)
    {
        $validated = $request->validate([
            'memory_enabled' => 'nullable|boolean',
            'custom_instruction' => 'nullable|string|max:2000',
        ]);
        $setting = AiChatSetting::forUser($request->user()->id);
        if (array_key_exists('memory_enabled', $validated)) {
            $setting->memory_enabled = (bool) $validated['memory_enabled'];
        }
        if (array_key_exists('custom_instruction', $validated)) {
            $setting->custom_instruction = $validated['custom_instruction'];
        }
        $setting->save();
        return $this->success($setting->toPublicArray());
    }

    private function messagesContainImage($messages): bool
    {
        if (!is_array($messages)) {
            return false;
        }
        foreach ($messages as $message) {
            $content = is_array($message) ? ($message['content'] ?? null) : null;
            if (!is_array($content)) {
                continue;
            }
            foreach ($content as $part) {
                if (is_array($part) && in_array($part['type'] ?? '', ['image_url', 'input_image', 'image'], true)) {
                    return true;
                }
            }
        }
        return false;
    }
}
