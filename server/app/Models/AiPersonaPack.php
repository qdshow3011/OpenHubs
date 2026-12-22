<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/**
 * 角色形象包（AI应用商店第一批）：商店内上架，余额购买，购买后可换
 * AI 助手形象/名字/语气。默认包（key=default）免费、人人拥有；
 * 付费包扣同一余额账本（WalletService type=persona_pack，赠送可抵）。
 * tone_prompt 在用户启用该形象后注入 AI 对话 system prompt 真实生效。
 */
class AiPersonaPack extends Model
{
    protected $table = 'v2_ai_persona_pack';
    protected $guarded = ['id'];
    protected $casts = [
        'price_cents' => 'integer',
        'sort' => 'integer',
        'enabled' => 'boolean',
    ];

    public const DEFAULT_KEY = 'default';

    /** 出厂种子包（幂等播种，只建不存在的，不覆盖后台已改价格/上下架） */
    public const DEFINITIONS = [
        'default' => [
            'name' => '默认形象',
            'description' => '简洁准确的默认 AI 助手',
            'icon' => 'sparkles',
            'price_cents' => 0,
            'assistant_name' => 'AI助手',
            'tone_prompt' => '',
            'sort' => 10,
        ],
        'consultant' => [
            'name' => '专业顾问',
            'description' => '沉稳严谨，像资深顾问一样先给结论再讲依据',
            'icon' => 'briefcase',
            'price_cents' => 990,
            'assistant_name' => '顾问',
            'tone_prompt' => '你现在的形象是专业顾问：语气沉稳严谨，回答先给结论、再列依据与风险，善用条目与数据说话；不确定处明确标注，不夸大、不煽情。',
            'sort' => 20,
        ],
        'companion' => [
            'name' => '亲切伙伴',
            'description' => '温暖亲切，像朋友一样陪你聊天办事',
            'icon' => 'heart',
            'price_cents' => 990,
            'assistant_name' => '小伙伴',
            'tone_prompt' => '你现在的形象是亲切伙伴：语气温暖自然，像朋友一样交流，适当共情与鼓励，但不油腻、不刷屏式卖萌；办事时依然条理清楚、结论明确。',
            'sort' => 30,
        ],
        'geek' => [
            'name' => '简洁极客',
            'description' => '极简直接，只给干货，不说废话',
            'icon' => 'terminal',
            'price_cents' => 1990,
            'assistant_name' => '极客',
            'tone_prompt' => '你现在的形象是简洁极客：回答极简直接，只给结论与必要步骤，能用列表不用段落，能一句说清不用三句；不寒暄、不铺垫、不重复问题。',
            'sort' => 40,
        ],
    ];

    public function isDefault(): bool
    {
        return (string) $this->key === self::DEFAULT_KEY;
    }

    /** 用户端下发结构（不含 tone_prompt 本体，只在服务端注入） */
    public function toPublicArray(bool $owned, bool $active): array
    {
        return [
            'key' => (string) $this->key,
            'name' => (string) $this->name,
            'description' => (string) ($this->description ?? ''),
            'icon' => (string) ($this->icon ?? 'sparkles'),
            'price_cents' => (int) $this->price_cents,
            'assistant_name' => (string) ($this->assistant_name ?? ''),
            'sort' => (int) $this->sort,
            'owned' => $owned,
            'active' => $active,
        ];
    }

    /** 后台下发结构（含 tone_prompt 供编辑） */
    public function toAdminArray(): array
    {
        return $this->toPublicArray(true, false) + [
            'id' => (int) $this->id,
            'tone_prompt' => (string) ($this->tone_prompt ?? ''),
            'enabled' => (bool) $this->enabled,
        ];
    }
}
