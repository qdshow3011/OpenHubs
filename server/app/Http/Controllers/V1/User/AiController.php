<?php

namespace App\Http\Controllers\V1\User;

use App\Http\Controllers\Controller;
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
            // 更新建议第3项：大模型三分类（顶级/开源/免费），客户端下发
            // 顶级4/开源3/免费3 共 10 个（一公司一模型），后台顶级20/开源10/免费10、12h同步
            'model_categories' => app(\App\Services\Ai\AiModelCategoryService::class)->clientPayload(),
            // v0.1.20 模型配置页：七家精选分组（含参数展示值），客户端/个人中心共用
            'featured_models' => AiModel::featuredGroups(),
            // AI应用修改方案：应用列表只放内部应用（外部条目已归档清除）；
            // app_store/app_recommendations 旧字段兼容下发内部应用列表（action_type=internal）
            'app_store' => app(\App\Services\Ai\AiInternalAppService::class)->legacyList($user),
            'app_recommendations' => app(\App\Services\Ai\AiInternalAppService::class)->legacyList($user),
            'internal_apps' => app(\App\Services\Ai\AiInternalAppService::class)->userPayload($user)['apps'],
            // 方案11「为你推荐」：最新应用宣传语，整卡点击直达对应应用
            'recommendations' => app(\App\Services\Ai\AiInternalAppService::class)->recommendations($user),
            // 对话开关：图片输入开/关、默认对话模型（后台 AI系统配置）
            // 方案11 默认模型不写死：按后台口径从可用免费模型自动选（顺延/无免费明示）
            'chat_settings' => (function () {
                $default = app(\App\Services\Ai\AiInternalAppService::class)->mainChatDefaultModelInfo();
                return [
                    'image_input_enabled' => (bool) config('ai.chat_image_input_enabled', true),
                    'default_model' => $default['model'],
                    'default_model_source' => $default['source'],
                    'default_model_notice' => $default['notice'],
                    'default_model_rule' => $default['rule'],
                ];
            })(),
            'scene_models' => app(AiSceneModelService::class)->resolved(),
            // v0.2.0 阶段2：应用助手（预设+自建）、跨会话记忆、对话设置、工具开关与定价
            'assistants' => Schema::hasTable('v2_ai_assistant') ? AiAssistant::listForUser($user->id) : [],
            'memories' => Schema::hasTable('v2_ai_memory')
                ? AiMemory::where('user_id', $user->id)->orderByDesc('id')->get()->map(fn (AiMemory $m) => $m->toPublicArray())->all()
                : [],
            'chat_setting' => Schema::hasTable('v2_ai_chat_setting')
                ? AiChatSetting::forUser($user->id)->toPublicArray()
                : ['memory_enabled' => true, 'custom_instruction' => null, 'web_search_enabled' => true, 'auto_vpn_enabled' => true],
            'tools' => [
                'web_search_enabled' => (bool) config('ai.web_search_enabled', true),
                'web_search_price_cents' => (int) config('ai.web_search_price_cents', 16),
                // 方案12：联网融入对话（默认开、按账号记住）、单次来源上限、自动联网尝试次数
                'web_search_default_enabled' => (bool) config('ai.web_search_default_enabled', true),
                'web_search_max_results' => (int) config('ai.web_search_max_results', 5),
                'auto_vpn_max_attempts' => (int) config('ai.auto_vpn_max_attempts', 3),
                'web_search_notice' => '联网费用与模型费用分开列示；未实际检索、检索失败、取消或无结果不收联网费',
                'image_generation_enabled' => (bool) config('ai.image_generation_enabled', true),
                'image_model' => (string) config('ai.image_model', ''),
                'image_price_cents' => (int) \App\Services\Billing\PricingService::get('image_price_cents'),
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

    /** 应用列表（AI应用修改方案）：只下发内部应用，外部条目已归档清除 */
    public function appRecommendations(Request $request)
    {
        $user = User::find($request->user()->id);
        return $this->success(['apps' => app(\App\Services\Ai\AiInternalAppService::class)->legacyList($user)]);
    }

    /** 「为你推荐」（方案 1.11）：最新应用宣传语，后台可配宣传语/是否推荐/排序 */
    public function recommendations(Request $request)
    {
        $user = User::find($request->user()->id);
        return $this->success([
            'recommendations' => app(\App\Services\Ai\AiInternalAppService::class)->recommendations($user),
        ]);
    }

    /** 应用列表同步（客户端「更多」）：内部应用按后台排序下发 */
    public function appStore(Request $request)
    {
        $user = User::find($request->user()->id);
        $apps = app(\App\Services\Ai\AiInternalAppService::class)->legacyList($user);
        return $this->success([
            'apps' => $apps,
            'updated_at' => \Illuminate\Support\Facades\Schema::hasTable('v2_ai_internal_app')
                ? (\App\Models\AiInternalApp::max('updated_at')
                    ? \Carbon\Carbon::parse(\App\Models\AiInternalApp::max('updated_at'))->timestamp
                    : null)
                : null,
        ]);
    }

    /** 大模型三分类：顶级4/开源3/免费3 共 10 个（一公司一模型），含首字延迟 */
    public function modelCategories()
    {
        return $this->success(app(\App\Services\Ai\AiModelCategoryService::class)->clientPayload());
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
        // 方案12历史追问：带 chat_history_id 时注入该会话上下文（含原联网搜索迁移记录）
        if ($request->filled('chat_history_id') && Schema::hasTable('v2_ai_chat_history')) {
            $hist = \App\Models\AiChatHistory::where('user_id', $user->id)
                ->find((int)$request->input('chat_history_id'));
            if ($hist && is_array($payload['messages'] ?? null)) {
                $prior = [];
                foreach ((array)($hist->messages ?? []) as $m) {
                    if (is_array($m) && in_array($m['role'] ?? '', ['user','assistant'], true)
                        && is_string($m['content'] ?? null) && $m['content'] !== '') {
                        $prior[] = ['role'=>$m['role'],'content'=>mb_substr($m['content'],0,4000)];
                    }
                }
                if (!empty($hist->sources)) {
                    $prior[] = ['role'=>'system','content'=>'该历史会话原来源：'
                        . json_encode($hist->sources, JSON_UNESCAPED_UNICODE)];
                }
                $payload['messages'] = array_merge($prior, $payload['messages']);
            }
        }
        // 图片输入开关关闭时明确拒绝带图消息，不静默丢图
        if (!config('ai.chat_image_input_enabled', true) && $this->messagesContainImage($payload['messages'] ?? [])) {
            return response()->json(['error' => ['message' => '图片输入已关闭', 'code' => 'image_input_disabled']], 403);
        }
        // system 注入：助手提示 + 自定义指令 + 跨会话记忆（临时对话跳过后两项）
        $systemParts = [];
        // AI应用商店形象包：已启用形象的名字/语气注入 system（默认形象不注入）
        $personaPrompt = app(\App\Services\Ai\AiPersonaService::class)->activeSystemPrompt((int) $user->id);
        if ($personaPrompt !== null) {
            $systemParts[] = $personaPrompt;
        }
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
        // 方案12：联网融入AI对话。开关默认开、按账号记住（chat_setting）；
        // 需外部信息自动检索、纯创作不检索；明示要求优先；图片提问联网。
        $setting = Schema::hasTable('v2_ai_chat_setting') ? AiChatSetting::forUser($user->id) : null;
        $switchOn = $setting ? (bool)($setting->web_search_enabled ?? true)
            : (bool) config('ai.web_search_default_enabled', true);
        $explicitParam = $request->has('web_search') ? $request->boolean('web_search') : null;
        [$doSearch, $webReason] = \App\Services\Ai\AiWebChatService::decide(
            is_array($payload['messages'] ?? null) ? $payload['messages'] : [], $switchOn, $explicitParam);
        $lastUser = \App\Services\Ai\AiWebChatService::lastUser(
            is_array($payload['messages'] ?? null) ? $payload['messages'] : []);
        if ($doSearch) {
            if (!config('ai.web_search_enabled', true)) {
                if (in_array($webReason, ['user_requested', 'explicit_param'], true)) {
                    return response()->json(['error' => ['message' => '联网功能暂时不可用，可关闭联网后继续提问', 'code' => 'web_search_disabled']], 403);
                }
                $doSearch = false; $webReason = 'web_unavailable';
            } else {
                $price = (int) config('ai.web_search_price_cents', 16);
                // 余额不足以支付联网费：发送前提示，可充值或关联网继续（不卡死对话）
                if ($price > 0 && (int)$user->balance < $price
                    && \App\Services\Billing\PricingService::isBalanceMode()) {
                    return response()->json(['error' => [
                        'message' => '余额不足以支付本次联网费用（' . $price . ' 分），请充值，或关闭联网后继续提问',
                        'code' => 'web_search_insufficient_balance',
                        'web_price_cents' => $price, 'balance_cents' => (int)$user->balance,
                    ]], 402);
                }
                $payload['plugins'] = [['id' => 'web',
                    'max_results' => max(1, min(20, (int) config('ai.web_search_max_results', 5)))]];
                if (is_array($payload['messages'] ?? null)) {
                    array_unshift($payload['messages'], ['role' => 'system',
                        'content' => \App\Services\Ai\AiWebChatService::systemPrompt($lastUser['image'])]);
                }
                $options = [
                    'reserve_extra_cents' => $price,
                    'web_search' => true,
                    'web_fee_cents' => $price,
                    'web_reason' => $webReason,
                    'endpoint_label' => 'chat+web_search',
                ];
            }
        }
        if (!$doSearch) {
            $options = ['web_reason' => $webReason,
                'web_notice' => in_array($webReason, ['switch_off', 'user_no_web', 'explicit_off'], true)
                    && \App\Services\Ai\AiWebChatService::needsExternal($lastUser['text'], $lastUser['image'])
                    ? '未联网，以下可能不是最新情况' : null];
            if ($options['web_notice'] && is_array($payload['messages'] ?? null)) {
                array_unshift($payload['messages'], ['role' => 'system',
                    'content' => '本次未联网检索。回答涉及最新信息时须在开头明示「未联网，以下可能不是最新情况」，不要把记忆写成查证结论。']);
            }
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
            'web_search_enabled' => 'nullable|boolean',
            'auto_vpn_enabled' => 'nullable|boolean',
        ]);
        $setting = AiChatSetting::forUser($request->user()->id);
        if (array_key_exists('memory_enabled', $validated)) {
            $setting->memory_enabled = (bool) $validated['memory_enabled'];
        }
        if (array_key_exists('custom_instruction', $validated)) {
            $setting->custom_instruction = $validated['custom_instruction'];
        }
        if (array_key_exists('web_search_enabled', $validated) && $validated['web_search_enabled'] !== null) {
            $setting->web_search_enabled = (bool) $validated['web_search_enabled'];
        }
        if (array_key_exists('auto_vpn_enabled', $validated) && $validated['auto_vpn_enabled'] !== null) {
            $setting->auto_vpn_enabled = (bool) $validated['auto_vpn_enabled'];
        }
        $setting->save();
        return $this->success($setting->toPublicArray());
    }

    /** AI历史会话（含原联网搜索迁移记录，标 source_label=原联网搜索） */
    public function chatHistory(Request $request)
    {
        // 懒迁移兜底：迁移后新增的旧记录/失败记录在此重试，不静默丢失
        try { app(\App\Services\Ai\AiSearchHistoryMigrationService::class)->migrate((int)$request->user()->id); } catch (\Throwable) {}
        $items = [];
        if (Schema::hasTable('v2_ai_chat_history')) {
            $perPage = min(100, max(1, (int)$request->input('per_page', 50)));
            $items = \App\Models\AiChatHistory::where('user_id', $request->user()->id)
                ->orderByDesc('id')->limit($perPage)->get()
                ->map(fn ($h) => $h->toPublicArray())->all();
        }
        return $this->success(['items' => $items]);
    }

    public function deleteChatHistory(Request $request, int $id)
    {
        if (Schema::hasTable('v2_ai_chat_history')) {
            $hist = \App\Models\AiChatHistory::where('user_id', $request->user()->id)->find($id);
            if (!$hist) return $this->fail([404, '历史会话不存在', 'history_not_found']);
            $hist->delete();
        }
        return $this->success(true);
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
