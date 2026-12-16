<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/** 软件年费订单（方案四第17项）：开通/续费年限，余额支付或存量赠送。 */
class AnnualFeeOrder extends Model {
    protected $table = 'v2_annual_fee_order';
    protected $dateFormat = 'U';
    protected $guarded = ['id'];
    protected $casts = ['created_at' => 'timestamp', 'updated_at' => 'timestamp'];
    public const STATUS_PENDING = 'pending';
    public const STATUS_PAID = 'paid';
    public const STATUS_CANCELLED = 'cancelled';
    /** 单一档位（一口价 ¥599/年，不分个人/专业） */
    public const PLAN_STANDARD = 'standard';
    /** @deprecated 双档时期存量值，仅作历史订单兼容 */
    public const PLAN_PERSONAL = 'personal';
    /** @deprecated 双档时期存量值，仅作历史订单兼容 */
    public const PLAN_PRO = 'pro';
    public function user(): BelongsTo { return $this->belongsTo(User::class, 'user_id'); }
}
