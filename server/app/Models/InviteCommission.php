<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/** 邀请返佣逐笔记录（方案3第12项）：被邀请人每笔充值一条。 */
class InviteCommission extends Model {
    protected $table = 'v2_invite_commission';
    protected $dateFormat = 'U';
    protected $guarded = ['id'];
    protected $casts = ['created_at' => 'timestamp', 'updated_at' => 'timestamp', 'rate_percent' => 'float'];
    public const STATUS_PAID = 'paid';
    public const STATUS_CLAWED_BACK = 'clawed_back';
    public const STATUS_REJECTED = 'rejected';
    public const STATUS_FROZEN = 'frozen';
    public function inviter(): BelongsTo { return $this->belongsTo(User::class, 'inviter_id'); }
    public function invitee(): BelongsTo { return $this->belongsTo(User::class, 'invitee_id'); }
}
