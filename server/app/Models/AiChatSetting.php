<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/** 用户对话设置：跨会话记忆开关与自定义指令（v0.2.0 阶段2）。 */
class AiChatSetting extends Model
{
    protected $table = 'v2_ai_chat_setting';
    protected $guarded = ['id'];
    protected $casts = ['memory_enabled' => 'boolean'];
    protected $attributes = ['memory_enabled' => true];

    public static function forUser(int $userId): self
    {
        return self::firstOrCreate(['user_id' => $userId]);
    }

    public function toPublicArray(): array
    {
        return [
            'memory_enabled' => (bool) $this->memory_enabled,
            'custom_instruction' => $this->custom_instruction,
        ];
    }
}
