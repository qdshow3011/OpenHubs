<?php

namespace App\Http\Controllers\V1\User;

use App\Http\Controllers\Controller;
use App\Models\AiAppRecommendation;
use App\Models\AiKey;
use App\Models\AiModel;
use App\Models\AiRedeemCode;
use App\Models\AiUsage;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use App\Services\Ai\AiEntitlementService;
use App\Services\Ai\AiGatewayService;
use App\Services\Ai\AiQuotaException;
use App\Services\Ai\AiSceneModelService;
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
        $keys = AiKey::where('user_id', $user->id)->orderByDesc('id')->get()
            ->map(function (AiKey $k) {
                $this->entitlements->rollKeyPeriod($k);
                return $k->toPublicArray();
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
            'keys' => $keys,
            'usage_summary' => $usageSummary,
            'ai_base_url' => config('ai.base_url'),
        ]);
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
            return $this->fail([402, '尚未开通 AI 大模型权益']);
        }
        if ($overview['key_limit'] !== null
            && AiKey::where('user_id', $user->id)->count() >= $overview['key_limit']) {
            return $this->fail([400, '应用密钥数量已达套餐上限']);
        }
        $plain = 'bh-sk-' . Str::random(48);
        $key = AiKey::create([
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
        // 明文密钥只显示一次
        return $this->success(array_merge($key->toPublicArray(), ['api_key' => $plain, 'secret' => $plain, 'key' => $key->toPublicArray()]));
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
        return $this->success($key->toPublicArray());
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
            $this->entitlements->grantAddon($user, (int) $redeem->amount_cents, null, 'ai_redeem:' . $redeem->code);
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

    /** 内置聊天：登录态调用，复用网关预留/结算，与其他 App 共用额度池 */
    public function chat(Request $request)
    {
        $user = User::find($request->user()->id);
        $payload = $request->only(['model', 'messages', 'stream', 'temperature', 'top_p', 'max_tokens', 'tools', 'tool_choice', 'reasoning']);
        // 未指定模型时用后台配置的默认对话模型（自动配置兜底）
        if (empty($payload['model']) && config('ai.chat_default_model')) {
            $payload['model'] = config('ai.chat_default_model');
        }
        // 图片输入开关关闭时明确拒绝带图消息，不静默丢图
        if (!config('ai.chat_image_input_enabled', true) && $this->messagesContainImage($payload['messages'] ?? [])) {
            return response()->json(['error' => ['message' => '图片输入已关闭', 'code' => 'image_input_disabled']], 403);
        }
        try {
            return $this->gateway->handle('chat', $payload, $user, null);
        } catch (AiQuotaException $e) {
            return response()->json(['error' => ['message' => $e->getMessage(), 'code' => $e->errorCode]], $e->status);
        }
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
