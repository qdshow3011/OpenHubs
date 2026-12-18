<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\Schema;

class AiKey extends Model
{
    protected $table = 'v2_ai_key';
    protected $guarded = ['id'];
    protected $hidden = ['key_hash', 'key_encrypted'];
    protected $casts = [
        'allowed_models' => 'array',
        'enabled' => 'boolean',
        'sub_quota_cents' => 'integer',
        'used_cents' => 'integer',
        'reserved_cents' => 'integer',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public static function hashKey(string $plain): string
    {
        return hash('sha256', $plain);
    }

    /** 方案3第9项：密钥加密存储供本人永久呈现（旧密钥只有哈希、不可还原） */
    public function storePlainKey(string $plain): void
    {
        if (Schema::hasColumn('v2_ai_key', 'key_encrypted')) {
            $this->key_encrypted = Crypt::encryptString($plain);
        }
    }

    public function plainKey(): ?string
    {
        if (empty($this->key_encrypted)) {
            return null;
        }
        try {
            return Crypt::decryptString($this->key_encrypted);
        } catch (\Throwable) {
            return null;
        }
    }

    /** 本人视角：含完整密钥（鉴权本人后才可调用，绝不记日志） */
    public function toOwnerArray(): array
    {
        $plain = $this->plainKey();
        return array_merge($this->toPublicArray(), [
            'api_key' => $plain,
            'secret' => $plain,
            // false = 存量旧密钥只存哈希无法还原，须新建/轮换后永久呈现
            'key_recoverable' => $plain !== null,
        ]);
    }

    public function toPublicArray(): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'key_prefix' => $this->key_prefix,
            'sub_quota_cents' => $this->sub_quota_cents,
            'monthly_subquota_cny_cents' => $this->sub_quota_cents,
            'used_cents' => $this->used_cents,
            'used_cny_cents' => $this->used_cents,
            'remaining_cny_cents' => $this->sub_quota_cents === null ? null : max(0, $this->sub_quota_cents - $this->used_cents - $this->reserved_cents),
            'allowed_models' => $this->allowed_models,
            'enabled' => (bool) $this->enabled,
            'expires_at' => $this->expires_at,
            'last_used_at' => $this->last_used_at,
            'created_at' => $this->created_at?->timestamp,
        ];
    }
}
