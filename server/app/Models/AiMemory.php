<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/** 跨会话记忆条目（v0.2.0 阶段2）：对话时注入 system，用户可增删清空。 */
class AiMemory extends Model
{
    protected $table = 'v2_ai_memory';
    protected $guarded = ['id'];

    public function toPublicArray(): array
    {
        return [
            'id' => $this->id,
            'content' => $this->content,
            'source' => $this->source,
            'created_at' => $this->created_at?->timestamp,
        ];
    }
}
