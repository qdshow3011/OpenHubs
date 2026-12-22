<?php

namespace App\Http\Controllers\V2\Admin;

use App\Http\Controllers\Controller;
use App\Models\AiPersonaPack;
use App\Services\Ai\AiPersonaService;
use Illuminate\Http\Request;

/**
 * 角色形象包后台管理（AI应用商店第一批）：增删改、价格、上下架、排序。
 * 默认包（key=default）不可删除、不可改价（恒免费），可改名称/语气。
 */
class AiPersonaPackController extends Controller
{
    /** GET /ai/persona-packs 全部形象包（含已下架） */
    public function index(Request $request)
    {
        $service = app(AiPersonaService::class);
        if (!$service->tablesReady()) {
            return $this->fail([503, '形象包数据表未就绪，请先运行迁移']);
        }
        $service->seedDefaults();
        $packs = AiPersonaPack::orderBy('sort')->orderBy('id')->get()
            ->map(fn (AiPersonaPack $pack) => $pack->toAdminArray())->all();
        return $this->success(['packs' => $packs]);
    }

    /** POST /ai/persona-packs/create */
    public function create(Request $request)
    {
        $validated = $request->validate([
            'key' => 'required|string|max:32|regex:/^[a-z][a-z0-9_-]*$/',
            'name' => 'required|string|max:64',
            'description' => 'nullable|string|max:255',
            'icon' => 'nullable|string|max:64',
            'price_cents' => 'nullable|integer|min:0|max:1000000',
            'assistant_name' => 'nullable|string|max:64',
            'tone_prompt' => 'nullable|string|max:4000',
            'sort' => 'nullable|integer',
            'enabled' => 'nullable|boolean',
        ]);
        $service = app(AiPersonaService::class);
        if (!$service->tablesReady()) {
            return $this->fail([503, '形象包数据表未就绪，请先运行迁移']);
        }
        $service->seedDefaults();
        if (AiPersonaPack::where('key', $validated['key'])->exists()) {
            return $this->fail([400, '形象包标识 key 已存在，请换一个']);
        }
        $pack = AiPersonaPack::create([
            'key' => $validated['key'],
            'name' => $validated['name'],
            'description' => $validated['description'] ?? '',
            'icon' => $validated['icon'] ?? 'sparkles',
            'price_cents' => $validated['price_cents'] ?? 0,
            'assistant_name' => $validated['assistant_name'] ?? $validated['name'],
            'tone_prompt' => $validated['tone_prompt'] ?? '',
            'sort' => $validated['sort'] ?? ((int) AiPersonaPack::max('sort') + 10),
            'enabled' => $validated['enabled'] ?? true,
        ]);
        $this->audit($request, 'ai.persona_pack.create', ['key' => $pack->key]);
        return $this->success($pack->toAdminArray());
    }

    /** POST /ai/persona-packs/update（key 定位；价格/上下架/排序/语气可改） */
    public function update(Request $request)
    {
        $validated = $request->validate([
            'key' => 'required|string|max:32',
            'name' => 'sometimes|string|max:64',
            'description' => 'sometimes|nullable|string|max:255',
            'icon' => 'sometimes|nullable|string|max:64',
            'price_cents' => 'sometimes|integer|min:0|max:1000000',
            'assistant_name' => 'sometimes|nullable|string|max:64',
            'tone_prompt' => 'sometimes|nullable|string|max:4000',
            'sort' => 'sometimes|integer',
            'enabled' => 'sometimes|boolean',
        ]);
        $service = app(AiPersonaService::class);
        if (!$service->tablesReady()) {
            return $this->fail([503, '形象包数据表未就绪，请先运行迁移']);
        }
        $service->seedDefaults();
        $pack = AiPersonaPack::where('key', $validated['key'])->first();
        if (!$pack) {
            return $this->fail([404, '形象包不存在']);
        }
        if ($pack->isDefault() && array_key_exists('price_cents', $validated)
            && (int) $validated['price_cents'] !== 0) {
            return $this->fail([400, '默认形象恒免费，不能改价']);
        }
        if ($pack->isDefault() && ($validated['enabled'] ?? true) === false) {
            return $this->fail([400, '默认形象不能下架']);
        }
        foreach (['name', 'description', 'icon', 'price_cents', 'assistant_name',
                     'tone_prompt', 'sort', 'enabled'] as $field) {
            if (array_key_exists($field, $validated)) {
                $pack->$field = $validated[$field];
            }
        }
        $pack->save();
        $this->audit($request, 'ai.persona_pack.update', ['key' => $pack->key]);
        return $this->success($pack->fresh()->toAdminArray());
    }

    /** POST /ai/persona-packs/delete（默认包不可删；已购用户记录保留） */
    public function delete(Request $request)
    {
        $validated = $request->validate(['key' => 'required|string|max:32']);
        $pack = AiPersonaPack::where('key', $validated['key'])->first();
        if (!$pack) {
            return $this->fail([404, '形象包不存在']);
        }
        if ($pack->isDefault()) {
            return $this->fail([400, '默认形象不可删除']);
        }
        $key = $pack->key;
        $pack->delete();
        $this->audit($request, 'ai.persona_pack.delete', ['key' => $key]);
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
