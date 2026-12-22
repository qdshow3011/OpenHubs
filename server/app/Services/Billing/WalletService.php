<?php

namespace App\Services\Billing;

use App\Models\BalanceLog;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * 统一人民币余额账本（方案七余额充值制）：充值 / 流量 / Token 用量 / 邀请赠送账户余额
 * 同一余额、同一流水表 v2_balance_log，按 type 筛选即统一账单。
 * 金额一律人民币分。扣费允许记负额（宽限流量、邀请奖励扣回），
 * 后续充值先抵负额——余额字段本身即净额，无需另设欠额字段。
 */
class WalletService
{
    public const TYPE_RECHARGE = 'recharge';
    public const TYPE_TRAFFIC = 'traffic';
    public const TYPE_TOKEN = 'token';
    public const TYPE_INVITE_REWARD = 'invite_reward';
    public const TYPE_INVITE_CLAWBACK = 'invite_clawback';
    public const TYPE_MIGRATION = 'migration';
    public const TYPE_ADMIN_ADJUST = 'admin_adjust';
    public const TYPE_REDEEM = 'redeem';
    public const TYPE_REFUND = 'refund';
    public const TYPE_ANNUAL_FEE = 'annual_fee';
    public const TYPE_ANNUAL_CONVERSION = 'annual_conversion';
    public const TYPE_GIFT = 'gift';
    public const TYPE_GIFT_EXPIRE = 'gift_expire';
    public const TYPE_GIFT_CLAWBACK = 'gift_clawback';
    public const TYPE_PERSONA_PACK = 'persona_pack';

    /** 账单来源文案（方案3第12项：邀请赠送账户余额来源明示） */
    public const TYPE_LABELS = [
        self::TYPE_RECHARGE => '充值',
        self::TYPE_TRAFFIC => '流量',
        self::TYPE_TOKEN => 'Token 用量',
        self::TYPE_INVITE_REWARD => '邀请赠送账户余额',
        self::TYPE_INVITE_CLAWBACK => '邀请赠送账户余额扣回',
        self::TYPE_MIGRATION => '存量迁移',
        self::TYPE_ADMIN_ADJUST => '后台调整',
        self::TYPE_REDEEM => '兑换码',
        self::TYPE_REFUND => '充值退款',
        self::TYPE_ANNUAL_FEE => '历史年费',
        self::TYPE_ANNUAL_CONVERSION => '年费权益折算',
        self::TYPE_GIFT => '赠送账户余额',
        self::TYPE_GIFT_EXPIRE => '赠送账户余额到期清零',
        self::TYPE_GIFT_CLAWBACK => '赠送账户余额冲回',
        self::TYPE_PERSONA_PACK => '形象包',
    ];

    public static function typeLabel(?string $type): string
    {
        return self::TYPE_LABELS[$type] ?? (string) $type;
    }

    /** 入账/扣费统一入口。$amountCents 正入账、负扣费；返回变动后余额。 */
    /** 真实消费类型：抵赠送 + 邀请二期/长尾进度（方案第九节） */
    public const SPEND_TYPES = [self::TYPE_TRAFFIC, self::TYPE_TOKEN, self::TYPE_PERSONA_PACK];

    public static function apply(int $userId, int $amountCents, string $type, ?string $tradeNo = null, ?string $remark = null, ?array $meta = null): int
    {
        $balance = DB::transaction(function () use ($userId, $amountCents, $type, $tradeNo, $remark, $meta) {
            $user = User::lockForUpdate()->findOrFail($userId);
            $user->balance = (int) $user->balance + $amountCents;
            $user->save();
            if ($amountCents !== 0 && Schema::hasTable('v2_balance_log')) {
                BalanceLog::create([
                    'user_id' => $userId,
                    'amount' => $amountCents,
                    'balance_after' => (int) $user->balance,
                    'type' => $type,
                    'trade_no' => $tradeNo,
                    'remark' => $remark,
                    'meta' => $meta !== null && Schema::hasColumn('v2_balance_log', 'meta')
                        ? json_encode($meta, JSON_UNESCAPED_UNICODE) : null,
                ]);
            }
            return (int) $user->balance;
        });
        if ($amountCents < 0 && in_array($type, self::SPEND_TYPES, true)) {
            try {
                InviteRewardService::onConsume($userId, -$amountCents, $type, $tradeNo);
            } catch (\Throwable $e) {
                \Illuminate\Support\Facades\Log::warning('gift consume hook failed', ['error' => $e->getMessage()]);
            }
        }
        return $balance;
    }

    public static function balanceOf(int $userId): int
    {
        return (int) User::whereKey($userId)->value('balance');
    }

    /** 统一账单：按类型筛选（traffic/token/recharge/invite_reward...），分页 */
    public static function bill(int $userId, ?string $type = null, int $page = 1, int $perPage = 50): array
    {
        $query = BalanceLog::where('user_id', $userId);
        if ($type !== null && $type !== '' && $type !== 'all') {
            // 邀请奖励含扣回，合并筛选
            if ($type === 'invite') {
                $query->whereIn('type', [self::TYPE_INVITE_REWARD, self::TYPE_INVITE_CLAWBACK]);
            } else {
                $query->where('type', $type);
            }
        }
        $total = (clone $query)->count();
        $logs = $query->orderByDesc('id')->forPage(max(1, $page), min(100, max(1, $perPage)))->get()
            ->map(fn ($l) => [
                'id' => $l->id,
                'amount_cents' => (int) $l->amount,
                'balance_after_cents' => (int) $l->balance_after,
                'type' => $l->type,
                'type_label' => self::typeLabel($l->type),
                'source_label' => self::typeLabel($l->type),
                'trade_no' => $l->trade_no,
                'remark' => $l->remark,
                'meta' => isset($l->meta) && is_string($l->meta) ? json_decode($l->meta, true) : null,
                'created_at' => $l->created_at ? (is_numeric($l->created_at) ? (int) $l->created_at : $l->created_at->timestamp) : null,
            ])->values()->all();
        return ['logs' => $logs, 'total' => $total, 'page' => max(1, $page), 'per_page' => min(100, max(1, $perPage))];
    }

    /** 今日流量/Token 费用（分，首页展示） */
    public static function todaySpend(int $userId): array
    {
        $start = strtotime(date('Y-m-d'));
        $sum = fn (string $type) => (int) abs(BalanceLog::where('user_id', $userId)
            ->where('type', $type)->where('amount', '<', 0)
            ->where('created_at', '>=', $start)->sum('amount'));
        return [
            'traffic_cents' => $sum(self::TYPE_TRAFFIC),
            'token_cents' => $sum(self::TYPE_TOKEN),
        ];
    }

    /** 余额预警级别：ok / warn（<¥5 或用户自设）/ strong（<¥1） */
    public static function warnLevel(User $user): string
    {
        $balance = (int) $user->balance;
        if ($balance < (int) PricingService::get('balance_strong_warn_cents')) {
            return 'strong';
        }
        $warn = $user->balance_warn_cents !== null
            ? (int) $user->balance_warn_cents
            : (int) PricingService::get('balance_warn_cents');
        return $balance < $warn ? 'warn' : 'ok';
    }
}
