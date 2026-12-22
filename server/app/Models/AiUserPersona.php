<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/** 用户已拥有的形象包（user_id+pack_key 唯一）；active=当前启用（同一用户至多一行） */
class AiUserPersona extends Model
{
    protected $table = 'v2_ai_user_persona';
    protected $guarded = ['id'];
    protected $casts = [
        'user_id' => 'integer',
        'active' => 'boolean',
    ];
}
