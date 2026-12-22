<?php

namespace App\Http\Controllers\V1\User;

use App\Http\Controllers\Controller;
use App\Models\AiAppHistory;
use App\Models\AiInternalApp;
use App\Models\User;
use App\Services\Ai\AiInternalAppRunner;
use App\Services\Ai\AiInternalAppService;
use App\Services\Ai\AiQuotaException;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Schema;

/**
 * 内部应用接口（AI应用修改方案+方案11）：八个内部应用列表、运行、历史。
 * 计费走 AiGatewayService 账本，失败不扣费，错误一律人话。
 */
class AiAppsController extends Controller
{
    public function __construct(
        private AiInternalAppService $catalog,
        private AiInternalAppRunner $runner,
    ) {
    }

    /** GET /api/v1/user/ai/apps */
    public function index(Request $request)
    {
        $user = User::find($request->user()->id);
        return $this->success($this->catalog->userPayload($user));
    }

    /** POST /api/v1/user/ai/apps/{key}/run */
    public function run(Request $request, string $key)
    {
        $app = AiInternalApp::findByKey($key);
        if (!$app) {
            return $this->fail([404, '应用不存在', 'app_not_found']);
        }
        // 方案12：联网搜索已取消并融入AI对话，旧直达跳转提示（不报死链、不进空白页）
        if (in_array($key, AiInternalApp::RETIRED_KEYS, true)) {
            return $this->success([
                'redirect' => 'ai_chat',
                'notice' => AiInternalApp::RETIRED_NOTICE,
                'app_key' => $key,
            ]);
        }
        $validated = $request->validate([
            'model' => 'nullable|string|max:191',
            'input' => 'nullable|string|max:100000',
            'options' => 'nullable|array',
            'session_id' => 'nullable|string|max:128',
        ]);
        $user = User::find($request->user()->id);
        try {
            $outcome = $this->runner->run(
                $user,
                $app,
                $validated['model'] ?? null,
                (string) ($validated['input'] ?? ''),
                (array) ($validated['options'] ?? [])
            );
        } catch (AiQuotaException $e) {
            return $this->fail([$e->status, $e->getMessage(), $e->errorCode]);
        }
        $historyId = null;
        if (Schema::hasTable('v2_ai_app_history')) {
            $history = AiAppHistory::create([
                'user_id' => $user->id,
                'app_key' => $app->key,
                'title' => mb_substr(trim((string) ($validated['input'] ?? '')) ?: $app->name, 0, 120),
                'model' => $outcome['model'],
                'cost_cents' => $outcome['cost_cents'],
                'result' => AiAppHistory::truncateResult($outcome['result']),
            ]);
            $historyId = (int) $history->id;
        }
        // 方案12计数：完成一次有效操作计1，同一次进入(session_id)只计1
        $usageStat = app(\App\Services\Ai\AiAppUsageService::class)->record(
            (int)$user->id, $app->key,
            $validated['session_id'] ?? ($validated['options']['session_id'] ?? null));
        return $this->success([
            'app_key' => $app->key,
            'model' => $outcome['model'],
            'cost_cents' => $outcome['cost_cents'],
            'history_id' => $historyId,
            'result' => $outcome['result'],
            'usage' => $usageStat,
        ]);
    }

    /** GET /api/v1/user/ai/apps/{key}/history */
    public function history(Request $request, string $key)
    {
        if (!AiInternalApp::findByKey($key)) {
            return $this->fail([404, '应用不存在', 'app_not_found']);
        }
        if (in_array($key, AiInternalApp::RETIRED_KEYS, true)) {
            // 原联网搜索历史已迁入AI历史会话，此处只给跳转口径
            try { app(\App\Services\Ai\AiSearchHistoryMigrationService::class)->migrate((int)$request->user()->id); } catch (\Throwable) {}
            return $this->success([
                'items' => [],
                'redirect' => 'ai_chat_history',
                'notice' => AiInternalApp::RETIRED_NOTICE,
            ]);
        }
        $items = [];
        if (Schema::hasTable('v2_ai_app_history')) {
            $perPage = min(100, max(1, (int) $request->input('per_page', 50)));
            $items = AiAppHistory::where('user_id', $request->user()->id)
                ->where('app_key', $key)
                ->orderByDesc('id')
                ->limit($key === 'learn' ? $perPage * 3 : $perPage)
                ->get()
                ->filter(function (AiAppHistory $h) use ($key) {
                    // 方案 1.9 历史迁移：拍照识题只展示识题记录（新记录 kind=photo；
                    // 旧记录含 recognized 题干者迁移保留，其余类型不再展示、数据留档不删）
                    if ($key !== 'learn') {
                        return true;
                    }
                    $extra = is_array($h->result['extra'] ?? null) ? $h->result['extra'] : [];
                    return ($extra['kind'] ?? null) === 'photo' || !empty($extra['recognized']);
                })
                ->take($perPage)
                ->map(fn (AiAppHistory $h) => $h->toPublicArray())
                ->values()->all();
        }
        return $this->success(['items' => $items]);
    }

    /** POST /ai/apps/{key}/usage：进入并完成有效操作上报计数（同session只计1） */
    public function recordUsage(Request $request, string $key)
    {
        $app = AiInternalApp::findByKey($key);
        if (!$app || in_array($key, AiInternalApp::RETIRED_KEYS, true)) {
            return $this->fail([404, '应用不存在', 'app_not_found']);
        }
        $validated = $request->validate(['session_id' => 'nullable|string|max:128']);
        $stat = app(\App\Services\Ai\AiAppUsageService::class)
            ->record((int)$request->user()->id, $key, $validated['session_id'] ?? null);
        return $this->success(['app_key' => $key] + $stat);
    }

    /** POST /ai/apps/usage/merge：未登录本机计数登录后合并到账号 */
    public function mergeUsage(Request $request)
    {
        $validated = $request->validate([
            'items' => 'required|array|max:32',
            'items.*.key' => 'nullable|string|max:32',
            'items.*.app_key' => 'nullable|string|max:32',
            'items.*.count' => 'nullable|integer|min:0|max:100000',
            'items.*.use_count' => 'nullable|integer|min:0|max:100000',
            'items.*.last_used_at' => 'nullable|string|max:64',
        ]);
        $merged = app(\App\Services\Ai\AiAppUsageService::class)
            ->merge((int)$request->user()->id, $validated['items']);
        $user = User::find($request->user()->id);
        return $this->success([
            'merged' => $merged === [] ? new \stdClass() : $merged,
            'apps' => $this->catalog->userPayload($user)['apps'],
            'recommendations' => $this->catalog->recommendations($user),
        ]);
    }

    /** GET /api/v1/user/ai/persona-packs 形象包列表（含 owned/active/余额） */
    public function personaPacks(Request $request)
    {
        $user = User::find($request->user()->id);
        return $this->success(app(\App\Services\Ai\AiPersonaService::class)->listForUser($user));
    }

    /** POST /api/v1/user/ai/persona-packs/{key}/buy 余额购买（已拥有不重复扣费） */
    public function buyPersonaPack(Request $request, string $key)
    {
        $user = User::find($request->user()->id);
        try {
            return $this->success(app(\App\Services\Ai\AiPersonaService::class)->buy($user, $key));
        } catch (AiQuotaException $e) {
            return $this->fail([$e->status, $e->getMessage(), $e->errorCode]);
        }
    }

    /** POST /api/v1/user/ai/persona-packs/{key}/activate 启用形象（未拥有拒绝） */
    public function activatePersonaPack(Request $request, string $key)
    {
        $user = User::find($request->user()->id);
        try {
            return $this->success(app(\App\Services\Ai\AiPersonaService::class)->activate($user, $key));
        } catch (AiQuotaException $e) {
            return $this->fail([$e->status, $e->getMessage(), $e->errorCode]);
        }
    }

    /** POST /api/v1/user/ai/apps/history/{id}/delete（只删记录，不退费） */
    public function deleteHistory(Request $request, int $id)
    {
        if (Schema::hasTable('v2_ai_app_history')) {
            $history = AiAppHistory::where('user_id', $request->user()->id)->find($id);
            if (!$history) {
                return $this->fail([404, '历史记录不存在', 'history_not_found']);
            }
            $history->delete();
        }
        return $this->success(true);
    }
}
