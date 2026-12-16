<?php

namespace App\Models;

use App\Utils\Helper;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Casts\Attribute;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Laravel\Sanctum\HasApiTokens;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

/**
 * App\Models\User
 *
 * @property int $id 用户ID
 * @property string $email 邮箱
 * @property string $password 密码
 * @property string|null $password_algo 加密方式
 * @property string|null $password_salt 加密盐
 * @property string $token 邀请码
 * @property string $uuid
 * @property int|null $invite_user_id 邀请人
 * @property int|null $plan_id 订阅ID
 * @property int|null $group_id 首选权限组ID（兼容字段，= group_ids[0]）
 * @property array|null $group_ids 所选权限组ID数组（多选并集下发；null=未选择按 group_id 兜底，[]=不选任何组、无节点）
 * @property int|null $transfer_enable 流量(KB)
 * @property int|null $speed_limit 限速Mbps
 * @property int|null $u 上行流量
 * @property int|null $d 下行流量
 * @property int|null $banned 是否封禁
 * @property int|null $remind_expire 到期提醒
 * @property int|null $remind_traffic 流量提醒
 * @property int|null $expired_at 过期时间
 * @property int|null $balance 余额
 * @property int|null $commission_balance 佣金余额
 * @property float $commission_rate 返佣比例
 * @property int|null $commission_type 返佣类型
 * @property int|null $device_limit 设备限制数量
 * @property int|null $discount 折扣
 * @property int|null $last_login_at 最后登录时间
 * @property int|null $parent_id 父账户ID
 * @property int|null $is_admin 是否管理员
 * @property int|null $next_reset_at 下次流量重置时间
 * @property int|null $last_reset_at 上次流量重置时间
 * @property int|null $telegram_id Telegram ID
 * @property int $reset_count 流量重置次数
 * @property int $created_at
 * @property int $updated_at
 * @property bool $commission_auto_check 是否自动计算佣金
 *
 * @property-read User|null $invite_user 邀请人信息
 * @property-read \App\Models\Plan|null $plan 用户订阅计划
 * @property-read ServerGroup|null $group 权限组
 * @property-read \Illuminate\Database\Eloquent\Collection<int, InviteCode> $codes 邀请码列表
 * @property-read \Illuminate\Database\Eloquent\Collection<int, Order> $orders 订单列表
 * @property-read \Illuminate\Database\Eloquent\Collection<int, StatUser> $stat 统计信息
 * @property-read \Illuminate\Database\Eloquent\Collection<int, Ticket> $tickets 工单列表
 * @property-read \Illuminate\Database\Eloquent\Collection<int, TrafficResetLog> $trafficResetLogs 流量重置记录
 * @property-read User|null $parent 父账户
 * @property-read string $subscribe_url 订阅链接（动态生成）
 */
class User extends Authenticatable
{
    use HasApiTokens;
    protected $table = 'v2_user';
    protected $dateFormat = 'U';
    protected $guarded = ['id'];
    protected $casts = [
        'created_at' => 'timestamp',
        'updated_at' => 'timestamp',
        'banned' => 'boolean',
        'is_admin' => 'boolean',
        'is_staff' => 'boolean',
        'remind_expire' => 'boolean',
        'remind_traffic' => 'boolean',
        'commission_auto_check' => 'boolean',
        'group_ids' => 'array',
        'commission_rate' => 'float',
        'next_reset_at' => 'timestamp',
        'last_reset_at' => 'timestamp',
    ];
    protected $hidden = ['password'];

    public const COMMISSION_TYPE_SYSTEM = 0;
    public const COMMISSION_TYPE_PERIOD = 1;
    public const COMMISSION_TYPE_ONETIME = 2;
    protected function email(): Attribute
    {
        return Attribute::make(
            set: fn (string $value) => self::normalizeEmail($value),
        );
    }

    /**
     * Normalize an email consistently for storage, lookup and cache keys.
     */
    public static function normalizeEmail(string $email): string
    {
        $email = trim($email);
        $email = \Normalizer::normalize($email, \Normalizer::FORM_C) ?: $email;

        $at = strrpos($email, '@');
        if ($at === false) {
            return mb_strtolower($email, 'UTF-8');
        }

        $local = mb_strtolower(substr($email, 0, $at), 'UTF-8');
        $local = \Normalizer::normalize($local, \Normalizer::FORM_C) ?: $local;
        $domain = substr($email, $at + 1);
        $asciiDomain = idn_to_ascii(
            $domain,
            IDNA_USE_STD3_RULES | IDNA_CHECK_BIDI | IDNA_CHECK_CONTEXTJ | IDNA_NONTRANSITIONAL_TO_ASCII,
            INTL_IDNA_VARIANT_UTS46
        );

        return $local . '@' . ($asciiDomain === false
            ? mb_strtolower($domain, 'UTF-8')
            : strtolower($asciiDomain));
    }

    /**
     * Query by the canonical email identity.
     */
    public function scopeByEmail(Builder $query, string $email): Builder
    {
        return $query->where('email', self::normalizeEmail($email));
    }

    // 获取邀请人信息
    public function invite_user(): BelongsTo
    {
        return $this->belongsTo(self::class, 'invite_user_id', 'id');
    }

    /**
     * 获取用户订阅计划
     * @return \Illuminate\Database\Eloquent\Relations\BelongsTo
     */
    public function plan(): BelongsTo
    {
        return $this->belongsTo(Plan::class, 'plan_id', 'id');
    }

    public function group(): BelongsTo
    {
        return $this->belongsTo(ServerGroup::class, 'group_id', 'id');
    }

    /** 归一化组ID数组：去重、转 int、丢弃非正数，保持顺序。 */
    public static function normalizeGroupIds(mixed $ids): array
    {
        if (!is_array($ids)) {
            return [];
        }
        $out = [];
        foreach ($ids as $id) {
            if (is_numeric($id) && (int) $id > 0 && !in_array((int) $id, $out, true)) {
                $out[] = (int) $id;
            }
        }
        return $out;
    }

    /**
     * 用户实际生效的权限组（订阅/节点下发按此并集过滤）。
     * group_ids 为数组（含空数组）时以它为准：[] = 不选任何组、无节点；
     * group_ids 为 null（旧数据/未做过选择）时兜底旧单选 group_id。
     *
     * @return int[]
     */
    public function groupIds(): array
    {
        $raw = $this->attributes['group_ids'] ?? null;
        if ($raw !== null) {
            return self::normalizeGroupIds(is_array($raw) ? $raw : json_decode((string) $raw, true));
        }
        return $this->group_id ? [(int) $this->group_id] : [];
    }

    /** 保存多选选择并同步首选组 group_id（首个所选组；不选任何组时为 null）。 */
    public function setGroupIds(array $ids): void
    {
        $ids = self::normalizeGroupIds($ids);
        $this->group_ids = $ids;
        $this->group_id = $ids[0] ?? null;
    }

    /** 确保某组在选择内（套餐开通/续费时用，不覆盖用户已选的其他组）；该组成为首选。 */
    public function ensureGroupId(?int $groupId): void
    {
        if (!$groupId) {
            return;
        }
        $ids = $this->groupIds();
        if (!in_array($groupId, $ids, true)) {
            $ids[] = $groupId;
        }
        $this->group_ids = $ids;
        $this->group_id = $groupId;
    }

    /** 所选权限组模型列表（按选择顺序）。 */
    public function groups(): \Illuminate\Database\Eloquent\Collection
    {
        $ids = $this->groupIds();
        if (!$ids) {
            return new \Illuminate\Database\Eloquent\Collection();
        }
        return ServerGroup::whereIn('id', $ids)->get()
            ->sortBy(fn ($g) => array_search((int) $g->id, $ids, true))->values();
    }

    // 获取用户邀请码列表
    public function codes(): HasMany
    {
        return $this->hasMany(InviteCode::class, 'user_id', 'id');
    }

    public function orders(): HasMany
    {
        return $this->hasMany(Order::class, 'user_id', 'id');
    }

    public function stat(): HasMany
    {
        return $this->hasMany(StatUser::class, 'user_id', 'id');
    }

    // 关联工单列表
    public function tickets(): HasMany
    {
        return $this->hasMany(Ticket::class, 'user_id', 'id');
    }

    public function parent(): BelongsTo
    {
        return $this->belongsTo(self::class, 'parent_id', 'id');
    }

    /**
     * 关联流量重置记录
     */
    public function trafficResetLogs(): HasMany
    {
        return $this->hasMany(TrafficResetLog::class, 'user_id', 'id');
    }

    /**
     * 检查用户是否处于活跃状态
     */
    public function isActive(): bool
    {
        return !$this->banned && 
               ($this->expired_at === null || $this->expired_at > time()) &&
               $this->plan_id !== null;
    }

    /** 
     * 检查用户是否可用节点流量且充足
     */
    public function isAvailable(): bool
    {     
        return $this->isActive() && $this->getRemainingTraffic() > 0;   
    }

    /**
     * 检查是否需要重置流量
     */
    public function shouldResetTraffic(): bool
    {
        return $this->isActive() &&
               $this->next_reset_at !== null &&
               $this->next_reset_at <= time();
    }

    /**
     * 获取总使用流量
     */
    public function getTotalUsedTraffic(): int
    {
        return ($this->u ?? 0) + ($this->d ?? 0);
    }

    /**
     * 获取剩余流量
     */
    public function getRemainingTraffic(): int
    {
        $used = $this->getTotalUsedTraffic();
        $total = $this->transfer_enable ?? 0;
        return max(0, $total - $used);
    }

    /**
     * 获取流量使用百分比
     */
    public function getTrafficUsagePercentage(): float
    {
        $total = $this->transfer_enable ?? 0;
        if ($total <= 0) {
            return 0;
        }
        
        $used = $this->getTotalUsedTraffic();
        return min(100, ($used / $total) * 100);
    }
}
