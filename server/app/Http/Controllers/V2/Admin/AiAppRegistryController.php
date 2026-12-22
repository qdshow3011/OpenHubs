<?php

namespace App\Http\Controllers\V2\Admin;

use App\Http\Controllers\Controller;
use App\Models\AiInternalApp;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Schema;

/**
 * 应用注册表管理（OpenHubs方案2第6项 应用仓库化）：
 * 每个应用是一段存放在管理后台的程序（program_type + program JSON）。
 * 后台可手工添加/编辑/删除应用程序；名字与注释（description）保存后
 * 即同步到客户端应用页（GET /api/v1/user/ai/apps）。
 * 内置七应用（+退役 search）不可删除、key 与程序类型不可改，
 * 名称/注释/图标/排序/启停可编辑；手工添加的应用为 chat 通用对话
 * 程序，program.system_prompt 驱动服务端真运行。
 */
class AiAppRegistryController extends Controller
{
    /** POST /ai/internal-apps/create 手工添加应用程序 */
    public function create(Request $request)
    {
        $validated = $request->validate([
            'key' => 'required|string|max:32|regex:/^[a-z][a-z0-9_-]*$/',
            'name' => 'required|string|max:64',
            'description' => 'nullable|string|max:255',
            'icon' => 'nullable|string|max:64',
            'placeholder' => 'nullable|string|max:255',
            'slogan' => 'nullable|string|max:255',
            'sort' => 'nullable|integer',
            'enabled' => 'nullable|boolean',
            'desktop_only' => 'nullable|boolean',
            'recommended' => 'nullable|boolean',
            'system_prompt' => 'nullable|string|max:8000',
            'welcome' => 'nullable|string|max:500',
            // AI应用商店：分类/精选（存 config）
            'category' => 'nullable|string|' + 'in:work,culture,health,travel,shopping,home,fun',
            'featured' => 'nullable|boolean',
        ]);
        AiInternalApp::seedDefaults();
        if (AiInternalApp::where('key', $validated['key'])->exists()) {
            return $this->fail([400, '应用标识 key 已存在，请换一个']);
        }
        $maxSort = (int) AiInternalApp::max('sort');
        $app = new AiInternalApp();
        $app->forceFill([
            'key' => $validated['key'],
            'name' => $validated['name'],
            'description' => $validated['description'] ?? '',
            'icon' => $validated['icon'] ?? 'grid',
            'placeholder' => $validated['placeholder'] ?? '输入内容',
            'slogan' => $validated['slogan'] ?? '',
            'sort' => $validated['sort'] ?? ($maxSort + 10),
            'enabled' => $validated['enabled'] ?? true,
            'desktop_only' => $validated['desktop_only'] ?? false,
            'recommended' => $validated['recommended'] ?? false,
            'recommend_sort' => 0,
            'default_model' => null,
            'default_mode' => 'auto_free',
            'allowed_models' => null,
            'config' => [
                'category' => $validated['category'] ?? 'work',
                'featured' => (bool) ($validated['featured'] ?? false),
            ],
            'launched_at' => now(),
        ]);
        if (Schema::hasColumn('v2_ai_internal_app', 'program_type')) {
            $app->program_type = 'chat';
            $app->program = [
                'system_prompt' => (string) ($validated['system_prompt'] ?? ''),
                'welcome' => (string) ($validated['welcome'] ?? ''),
            ];
        }
        $app->save();
        $this->audit($request, 'ai.internal_app.create', ['key' => $app->key, 'name' => $app->name]);
        return $this->success(
            app(\App\Services\Ai\AiInternalAppService::class)->appPayload($app->fresh())
            + ['program' => $app->programArray()]
        );
    }

    /** POST /ai/internal-apps/registry-update 编辑名称/注释/程序定义/启停排序 */
    public function update(Request $request)
    {
        $validated = $request->validate([
            'key' => 'required|string|max:32',
            'name' => 'sometimes|string|max:64',
            'description' => 'sometimes|nullable|string|max:255',
            'icon' => 'sometimes|nullable|string|max:64',
            'placeholder' => 'sometimes|nullable|string|max:255',
            'slogan' => 'sometimes|nullable|string|max:255',
            'sort' => 'sometimes|integer',
            'enabled' => 'sometimes|boolean',
            'desktop_only' => 'sometimes|boolean',
            'recommended' => 'sometimes|boolean',
            'system_prompt' => 'sometimes|nullable|string|max:8000',
            'welcome' => 'sometimes|nullable|string|max:500',
            // AI应用商店：分类/精选（存 config）
            'category' => 'sometimes|string|' + 'in:work,culture,health,travel,shopping,home,fun',
            'featured' => 'sometimes|boolean',
        ]);
        AiInternalApp::seedDefaults();
        $app = AiInternalApp::where('key', $validated['key'])->first();
        if (!$app) {
            return $this->fail([404, '应用不存在']);
        }
        if (in_array($app->key, AiInternalApp::RETIRED_KEYS, true)
            && (($validated['enabled'] ?? false) === true || ($validated['recommended'] ?? false) === true)) {
            return $this->fail([400, '联网搜索已融入 AI 应用，不能再上架为独立应用']);
        }
        foreach (['name', 'description', 'icon', 'placeholder', 'slogan', 'sort',
                     'enabled', 'desktop_only', 'recommended'] as $field) {
            if (array_key_exists($field, $validated)) {
                $app->$field = $validated[$field];
            }
        }
        // 程序本体编辑：仅 chat 应用可改 system_prompt/welcome；
        // 内置应用程序指向客户端专属页，后台不改程序本体。
        if ((array_key_exists('system_prompt', $validated) || array_key_exists('welcome', $validated))
            && $app->programType() === 'chat'
            && Schema::hasColumn('v2_ai_internal_app', 'program')) {
            $program = $app->programArray();
            if (array_key_exists('system_prompt', $validated)) {
                $program['system_prompt'] = (string) ($validated['system_prompt'] ?? '');
            }
            if (array_key_exists('welcome', $validated)) {
                $program['welcome'] = (string) ($validated['welcome'] ?? '');
            }
            $app->program = $program;
        }
        // AI应用商店：分类/精选写入 config（合并，不动 config 其他键）
        if (array_key_exists('category', $validated) || array_key_exists('featured', $validated)) {
            $config = is_array($app->config) ? $app->config : [];
            if (array_key_exists('category', $validated)) {
                $config['category'] = $validated['category'];
            }
            if (array_key_exists('featured', $validated)) {
                $config['featured'] = (bool) $validated['featured'];
            }
            $app->config = $config;
        }
        $app->save();
        $this->audit($request, 'ai.internal_app.registry_update', ['key' => $app->key]);
        return $this->success(
            app(\App\Services\Ai\AiInternalAppService::class)->appPayload($app->fresh())
            + ['program' => $app->programArray()]
        );
    }

    /** POST /ai/internal-apps/delete 删除手工添加的应用（内置不可删） */
    public function delete(Request $request)
    {
        $validated = $request->validate([
            'key' => 'required|string|max:32',
        ]);
        $app = AiInternalApp::where('key', $validated['key'])->first();
        if (!$app) {
            return $this->fail([404, '应用不存在']);
        }
        if ($app->isBuiltin()) {
            return $this->fail([400, '内置应用不可删除，可改为停用（enabled=false）']);
        }
        $key = $app->key;
        $app->delete();
        $this->audit($request, 'ai.internal_app.delete', ['key' => $key]);
        return $this->success(true);
    }

    private function audit(Request $request, string $action, array $detail): void
    {
        try {
            app(\App\Services\Ai\AiAuditService::class)->audit($request, $action, $detail);
        } catch (\Throwable) {
        }
    }
}
