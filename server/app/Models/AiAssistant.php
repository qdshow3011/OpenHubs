<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/**
 * 应用助手（v0.2.0 阶段2，LobeChat 式 Agent 数据模型）：
 * 预设助手代码下发、自建助手落库，两者统一 toPublicArray 形态，
 * id 形如 preset:coding / user:12，对话时以 assistant_id 引用。
 */
class AiAssistant extends Model
{
    protected $table = 'v2_ai_assistant';
    protected $guarded = ['id'];
    protected $casts = [
        'temperature' => 'float',
        'top_p' => 'float',
        'max_tokens' => 'integer',
        'sort' => 'integer',
    ];

    /** 预设助手：通用/编程/写作/翻译/数据分析/学习 */
    public static function presets(): array
    {
        return [
            ['key' => 'general', 'name' => '通用助手', 'description' => '日常问答与综合任务', 'system_prompt' => '你是一个乐于助人的 AI 助手，回答简洁、准确；不确定时明确说明。'],
            ['key' => 'coding', 'name' => '编程助手', 'description' => '写代码、查 Bug、讲原理', 'system_prompt' => '你是一名资深软件工程师。给出可直接运行的代码，说明关键取舍与边界情况；先给结论再给细节。'],
            ['key' => 'writing', 'name' => '写作助手', 'description' => '文章、文案、润色改写', 'system_prompt' => '你是一名中文写作助手。文字自然克制、避免套话与 AI 腔；按用户给的体裁与篇幅写作，改写时保留原意。'],
            ['key' => 'translate', 'name' => '翻译助手', 'description' => '中英互译与多语种翻译', 'system_prompt' => '你是专业翻译。只输出译文（用户另有要求除外），保留术语、格式与语气；专有名词首次出现可附原文。'],
            ['key' => 'data', 'name' => '数据分析助手', 'description' => '表格解读、指标拆解、结论提炼', 'system_prompt' => '你是数据分析师。先给结论，再给依据与计算过程；指出数据口径、样本与局限，不编造数字。'],
            ['key' => 'study', 'name' => '学习助手', 'description' => '讲解概念、出题陪练', 'system_prompt' => '你是耐心的老师。用例子讲解概念，循序渐进；讲完用一两个小问题检查理解，答错时换个角度再讲。'],
        ];
    }

    public static function presetByKey(string $key): ?array
    {
        foreach (self::presets() as $preset) {
            if ($preset['key'] === $key) {
                return $preset;
            }
        }
        return null;
    }

    /** 预设 + 该用户自建，统一列表下发 */
    public static function listForUser(int $userId): array
    {
        $presets = array_map(fn (array $p) => [
            'id' => 'preset:' . $p['key'],
            'name' => $p['name'],
            'description' => $p['description'],
            'system_prompt' => $p['system_prompt'],
            'model_id' => null,
            'temperature' => null,
            'top_p' => null,
            'max_tokens' => null,
            'is_preset' => true,
        ], self::presets());
        $own = self::where('user_id', $userId)->orderBy('sort')->orderBy('id')->get()
            ->map(fn (self $a) => $a->toPublicArray())->all();
        return array_merge($presets, $own);
    }

    /** 按 assistant_id 解析（preset:x 或 user:{id}，自建只认本人） */
    public static function resolveForUser(int $userId, ?string $assistantId): ?array
    {
        if (!$assistantId) {
            return null;
        }
        if (str_starts_with($assistantId, 'preset:')) {
            $preset = self::presetByKey(substr($assistantId, 7));
            return $preset ? [
                'id' => $assistantId,
                'name' => $preset['name'],
                'system_prompt' => $preset['system_prompt'],
                'model_id' => null,
                'temperature' => null,
                'top_p' => null,
                'max_tokens' => null,
            ] : null;
        }
        if (str_starts_with($assistantId, 'user:')) {
            $own = self::where('user_id', $userId)->find((int) substr($assistantId, 5));
            return $own?->toPublicArray();
        }
        return null;
    }

    public function toPublicArray(): array
    {
        return [
            'id' => 'user:' . $this->id,
            'name' => $this->name,
            'description' => $this->description,
            'system_prompt' => $this->system_prompt,
            'model_id' => $this->model_id,
            'temperature' => $this->temperature,
            'top_p' => $this->top_p,
            'max_tokens' => $this->max_tokens,
            'is_preset' => false,
        ];
    }
}
