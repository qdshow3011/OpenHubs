<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
class InviteReward extends Model {
    protected $table = 'v2_invite_reward';
    protected $dateFormat = 'U';
    protected $guarded = ['id'];
    protected $casts = ['created_at' => 'timestamp', 'updated_at' => 'timestamp'];
    public const STATUS_PENDING = 'pending';
    public const STATUS_PAID = 'paid';
    public const STATUS_FROZEN = 'frozen';
    public const STATUS_CLAWED_BACK = 'clawed_back';
    public const STATUS_REJECTED = 'rejected';
    public function inviter(): BelongsTo { return $this->belongsTo(User::class, 'inviter_id'); }
    public function invitee(): BelongsTo { return $this->belongsTo(User::class, 'invitee_id'); }
}
