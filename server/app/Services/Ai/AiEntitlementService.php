<?php

namespace App\Services\Ai;

use App\Models\AiEntitlement;
use App\Models\AiKey;
use App\Models\AiModel;
use App\Models\AiQuotaLog;
use App\Models\AiUsage;
use App\Models\Plan;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;

/**
 * AI 权益与人民币额度账本。
 * 套餐月额度按周期清零，超额包额度保留到次月底；消费先扣月额度、再扣超额包。
 */
class AiEntitlementService
{
    public function getOrCreate(User $user): AiEntitlement
    {
        return AiEntitlement::firstOrCreate(['user_id' => $user->id]);
    }

    /** 周期滚动：到期后若还有剩余周期，开启新周期并清零月已用（超额包不动） */
    public function rollCycle(AiEntitlement $ent): AiEntitlement
    {
        $now = time();
        $changed = false;
        while ($ent->period_end !== null && $ent->period_end <= $now && $ent->cycles_remaining > 0) {
            $ent->period_start = $ent->period_end;
            $ent->period_end = Carbon::createFromTimestamp($ent->period_end)->addMonth()->timestamp;
            $ent->cycles_remaining--;
            $ent->used_cents = 0;
            $changed = true;
        }
        if ($ent->addon_expires_at !== null && $ent->addon_expires_at <= $now && $ent->addon_cents > 0) {
            $ent->addon_cents = 0;
            $ent->addon_used_cents = 0;
            $ent->addon_expires_at = null;
            $changed = true;
        }
        if ($changed) {
            $ent->save();
        }
        return $ent;
    }

    public function availableCents(AiEntitlement $ent): int
    {
        $ent = $this->rollCycle($ent);
        $base = $ent->isCycleActive() ? max(0, $ent->quota_cents - $ent->used_cents) : 0;
        $addon = $ent->isAddonActive() ? max(0, $ent->addon_cents - $ent->addon_used_cents) : 0;
        return max(0, $base + $addon - $ent->reserved_cents);
    }

    /**
     * 开通/续费 AI 权益（AI 单项或组合套餐）。
     * 同套餐且周期未到期视为续费：追加周期数，当前周期额度不变；
     * 新购或换套餐：立即开启新周期并按新套餐额度清零月已用。
     */
    public function grantPlan(User $user, Plan $plan, int $months, ?int $orderId = null): AiEntitlement
    {
        return DB::transaction(function () use ($user, $plan, $months, $orderId) {
            $ent = AiEntitlement::where('user_id', $user->id)->lockForUpdate()->first()
                ?? new AiEntitlement(['user_id' => $user->id]);
            $this->rollCycle($ent);
            $months = max(1, $months);

            if ($ent->exists && $ent->plan_id === $plan->id && $ent->isCycleActive()) {
                $ent->cycles_remaining += $months;
            } else {
                $now = time();
                $ent->period_start = $now;
                $ent->period_end = Carbon::createFromTimestamp($now)->addMonth()->timestamp;
                $ent->cycles_remaining = $months - 1;
                $ent->used_cents = 0;
            }
            $ent->plan_id = $plan->id;
            $ent->quota_cents = (int) $plan->ai_quota_cents;
            $ent->key_limit = $plan->ai_key_limit;
            $ent->concurrency = $plan->ai_concurrency;
            $ent->rpm = $plan->ai_rpm;
            $ent->status = 'active';
            $ent->save();

            AiQuotaLog::create([
                'user_id' => $user->id,
                'delta_cents' => (int) $plan->ai_quota_cents * $months,
                'reason' => 'plan_grant:' . ($plan->sku ?? $plan->id),
                'order_id' => $orderId,
            ]);
            return $ent;
        });
    }

    /** AI 超额包：加入超额池，保留到次月底 */
    public function grantAddon(User $user, int $cents, ?int $orderId = null, string $reason = 'ai_addon', ?int $adminId = null): AiEntitlement
    {
        return DB::transaction(function () use ($user, $cents, $orderId, $reason, $adminId) {
            $ent = AiEntitlement::where('user_id', $user->id)->lockForUpdate()->first()
                ?? new AiEntitlement(['user_id' => $user->id]);
            $this->rollCycle($ent);
            $expires = Carbon::now()->addMonth()->endOfMonth()->timestamp;
            $ent->addon_cents += $cents;
            $ent->addon_expires_at = max($ent->addon_expires_at ?? 0, $expires);
            $ent->save();
            AiQuotaLog::create([
                'user_id' => $user->id,
                'delta_cents' => $cents,
                'reason' => $reason,
                'order_id' => $orderId,
                'admin_id' => $adminId,
            ]);
            return $ent;
        });
    }

    /** 管理员启用/停用 AI 权益（写审计日志；停用后 reserve() 直接 402） */
    public function toggle(User $user, bool $enabled, ?int $adminId = null): AiEntitlement
    {
        return DB::transaction(function () use ($user, $enabled, $adminId) {
            $ent = AiEntitlement::where('user_id', $user->id)->lockForUpdate()->first();
            if (!$ent) {
                throw new AiQuotaException('用户尚未开通 AI 权益', 404, 'entitlement_not_found');
            }
            $ent->status = $enabled ? 'active' : 'disabled';
            $ent->save();
            AiQuotaLog::create([
                'user_id' => $user->id,
                'delta_cents' => 0,
                'reason' => $enabled ? 'admin_enable_ai' : 'admin_disable_ai',
                'admin_id' => $adminId,
            ]);
            return $ent;
        });
    }

    /** 管理员重置本月已用（月额度 used_cents 清零，超额包不动；审计日志记重置前已用） */
    public function resetUsage(User $user, ?int $adminId = null): AiEntitlement
    {
        return DB::transaction(function () use ($user, $adminId) {
            $ent = AiEntitlement::where('user_id', $user->id)->lockForUpdate()->first();
            if (!$ent) {
                throw new AiQuotaException('用户尚未开通 AI 权益', 404, 'entitlement_not_found');
            }
            $this->rollCycle($ent);
            $prev = (int) $ent->used_cents;
            $ent->used_cents = 0;
            $ent->save();
            AiQuotaLog::create([
                'user_id' => $user->id,
                'delta_cents' => 0,
                'reason' => 'admin_reset_usage:' . $prev,
                'admin_id' => $adminId,
            ]);
            return $ent;
        });
    }

    /** 管理员增减额度：正数进超额池，负数先扣超额池剩余、再扣月额度剩余 */
    public function adjust(User $user, int $deltaCents, ?int $adminId = null): AiEntitlement
    {
        if ($deltaCents >= 0) {
            return $this->grantAddon($user, $deltaCents, null, 'admin_adjust', $adminId);
        }
        return DB::transaction(function () use ($user, $deltaCents, $adminId) {
            $ent = AiEntitlement::where('user_id', $user->id)->lockForUpdate()->first()
                ?? new AiEntitlement(['user_id' => $user->id]);
            $this->rollCycle($ent);
            $need = -$deltaCents;
            $addonRemain = $ent->isAddonActive() ? max(0, $ent->addon_cents - $ent->addon_used_cents) : 0;
            $fromAddon = min($need, $addonRemain);
            $ent->addon_used_cents += $fromAddon;
            $need -= $fromAddon;
            if ($need > 0 && $ent->isCycleActive()) {
                $ent->used_cents = min($ent->quota_cents, $ent->used_cents + $need);
            }
            $ent->save();
            AiQuotaLog::create([
                'user_id' => $user->id,
                'delta_cents' => $deltaCents,
                'reason' => 'admin_adjust',
                'admin_id' => $adminId,
            ]);
            return $ent;
        });
    }

    /** 保守预留估算（人民币分）：输入按字符粗估 token，输出按 max_tokens 或默认上限 */
    public function estimateReserveCents(?AiModel $model, string $endpoint, array $payload): int
    {
        $promptPrice = $model ? (float) ($model->prompt_price ?? 0) : 0.0;
        $completionPrice = $model ? (float) ($model->completion_price ?? 0) : 0.0;
        if ($promptPrice <= 0 && $completionPrice <= 0) {
            return (int) config('ai.default_reserve_cents', 50);
        }
        $inputChars = strlen(json_encode($payload, JSON_UNESCAPED_UNICODE) ?: '');
        $inputTokens = max(1, (int) ceil($inputChars / 3));
        $maxOut = $payload['max_tokens']
            ?? $payload['max_completion_tokens']
            ?? $payload['max_output_tokens']
            ?? (int) config('ai.default_max_output_tokens', 2048);
        $maxOut = max(0, min((int) $maxOut, 32768));
        if ($endpoint === 'embeddings') {
            $maxOut = 0;
        }
        if (\App\Services\Billing\PricingService::isBalanceMode()) {
            // 余额制：基础价 × 倍率(默认1.8) × 汇率（方案第3节）
            return max(1, \App\Services\Billing\PricingService::tokenCostCents(
                $inputTokens, $maxOut, $model->prompt_price, $model->completion_price));
        }
        // 计费倍率：输入/输出单价各乘本模型倍率（默认 1.0）
        $credits = $inputTokens * $promptPrice * (float) ($model->prompt_multiplier ?? 1)
            + $maxOut * $completionPrice * (float) ($model->completion_multiplier ?? 1);
        $cents = (int) ceil($credits * (float) config('ai.cny_per_credit', 7.60) * 100);
        return max(1, $cents);
    }

    /**
     * 请求前预留。额度/子额度不足抛 402，并发/RPM/月总上限抛 429。
     */
    public function reserve(User $user, ?AiKey $key, string $modelId, string $endpoint, int $reserveCents): AiUsage
    {
        if (\App\Services\Billing\PricingService::isBalanceMode()) {
            return $this->reserveFromBalance($user, $key, $modelId, $endpoint, $reserveCents);
        }
        return DB::transaction(function () use ($user, $key, $modelId, $endpoint, $reserveCents) {
            $ent = AiEntitlement::where('user_id', $user->id)->lockForUpdate()->first();
            if (!$ent) {
                throw new AiQuotaException('尚未开通 AI 大模型权益', 402);
            }
            $this->rollCycle($ent);
            if ($ent->status === 'disabled') {
                throw new AiQuotaException('AI 权益已停用，请联系管理员', 402, 'entitlement_disabled');
            }

            $cap = (int) config('ai.monthly_cap_cents', 0);
            if ($cap > 0) {
                $monthUsed = (int) AiUsage::where('status', 'settled')
                    ->where('created_at', '>=', Carbon::now()->startOfMonth())
                    ->sum('cost_cents');
                if ($monthUsed + $reserveCents > $cap) {
                    throw new AiQuotaException('AI 服务本月总成本已达上限', 429, 'monthly_cap_reached');
                }
            }

            if ($ent->concurrency) {
                $inFlight = AiUsage::where('user_id', $user->id)->where('status', 'reserved')->count();
                if ($inFlight >= $ent->concurrency) {
                    throw new AiQuotaException('AI 并发请求数已达上限', 429, 'concurrency_limit');
                }
            }
            if ($ent->rpm) {
                $recent = AiUsage::where('user_id', $user->id)
                    ->where('created_at', '>=', Carbon::now()->subMinute())->count();
                if ($recent >= $ent->rpm) {
                    throw new AiQuotaException('AI 请求频率已达上限', 429, 'rate_limit');
                }
            }

            if ($this->availableCents($ent) < $reserveCents) {
                throw new AiQuotaException('AI 额度不足，请购买超额包或升级套餐', 402);
            }

            $lockedKey = null;
            if ($key) {
                $lockedKey = AiKey::whereKey($key->id)->lockForUpdate()->first();
                $this->rollKeyPeriod($lockedKey);
                if ($lockedKey->sub_quota_cents !== null) {
                    $keyAvail = $lockedKey->sub_quota_cents - $lockedKey->used_cents - $lockedKey->reserved_cents;
                    if ($keyAvail < $reserveCents) {
                        throw new AiQuotaException('该应用密钥子额度不足', 402, 'key_quota_insufficient');
                    }
                }
                $lockedKey->reserved_cents += $reserveCents;
                $lockedKey->last_used_at = time();
                $lockedKey->save();
            }

            $ent->reserved_cents += $reserveCents;
            $ent->save();

            return AiUsage::create([
                'user_id' => $user->id,
                'ai_key_id' => $lockedKey?->id,
                'model_id' => $modelId,
                'endpoint' => $endpoint,
                'reserved_cents' => $reserveCents,
                'status' => 'reserved',
            ]);
        });
    }

    /** 成功结算：释放预留，按实际成本扣减（先月额度、后超额包） */
    public function settle(AiUsage $usage, int $actualCents, array $tokens = [], ?string $requestId = null): AiUsage
    {
        return DB::transaction(function () use ($usage, $actualCents, $tokens, $requestId) {
            $usage = AiUsage::whereKey($usage->id)->lockForUpdate()->first();
            if (!$usage || $usage->status !== 'reserved') {
                return $usage;
            }
            $ent = AiEntitlement::where('user_id', $usage->user_id)->lockForUpdate()->first();
            if (\App\Services\Billing\PricingService::isBalanceMode()) {
                if ($ent) {
                    $ent->reserved_cents = max(0, $ent->reserved_cents - $usage->reserved_cents);
                    $ent->save();
                }
                if ($actualCents > 0) {
                    \App\Services\Billing\WalletService::apply((int) $usage->user_id, -$actualCents,
                        \App\Services\Billing\WalletService::TYPE_TOKEN,
                        'ai_usage:' . $usage->id,
                        'Token 消耗（' . $usage->model_id . '）',
                        ['model_id' => $usage->model_id, 'endpoint' => $usage->endpoint,
                         'prompt_tokens' => (int) ($tokens['prompt_tokens'] ?? 0),
                         'completion_tokens' => (int) ($tokens['completion_tokens'] ?? 0)]);
                }
            } elseif ($ent) {
                $ent->reserved_cents = max(0, $ent->reserved_cents - $usage->reserved_cents);
                $remain = $actualCents;
                if ($ent->isCycleActive()) {
                    $baseRemain = max(0, $ent->quota_cents - $ent->used_cents);
                    $fromBase = min($remain, $baseRemain);
                    $ent->used_cents += $fromBase;
                    $remain -= $fromBase;
                }
                if ($remain > 0) {
                    // 超额池不足时也记账（实际成本已发生），可用额度钳制为 0
                    $ent->addon_used_cents += $remain;
                }
                $ent->save();
            }
            if ($usage->ai_key_id) {
                $key = AiKey::whereKey($usage->ai_key_id)->lockForUpdate()->first();
                if ($key) {
                    $this->rollKeyPeriod($key);
                    $key->reserved_cents = max(0, $key->reserved_cents - $usage->reserved_cents);
                    $key->used_cents += $actualCents;
                    $key->save();
                }
            }
            $usage->fill([
                'prompt_tokens' => (int) ($tokens['prompt_tokens'] ?? 0),
                'completion_tokens' => (int) ($tokens['completion_tokens'] ?? 0),
                'reasoning_tokens' => (int) ($tokens['reasoning_tokens'] ?? 0),
                'cached_tokens' => (int) ($tokens['cached_tokens'] ?? 0),
                'cost_cents' => $actualCents,
                'status' => 'settled',
                'request_id' => $requestId,
            ])->save();
            return $usage;
        });
    }

    /** 失败释放预留，不扣额度 */
    public function release(AiUsage $usage, string $status = 'released'): void
    {
        DB::transaction(function () use ($usage, $status) {
            $usage = AiUsage::whereKey($usage->id)->lockForUpdate()->first();
            if (!$usage || $usage->status !== 'reserved') {
                return;
            }
            $ent = AiEntitlement::where('user_id', $usage->user_id)->lockForUpdate()->first();
            if ($ent) {
                $ent->reserved_cents = max(0, $ent->reserved_cents - $usage->reserved_cents);
                $ent->save();
            }
            if ($usage->ai_key_id) {
                $key = AiKey::whereKey($usage->ai_key_id)->lockForUpdate()->first();
                if ($key) {
                    $key->reserved_cents = max(0, $key->reserved_cents - $usage->reserved_cents);
                    $key->save();
                }
            }
            $usage->status = $status;
            $usage->save();
        });
    }

    public function rollKeyPeriod(AiKey $key): void
    {
        $period = date('Y-m');
        if ($key->used_period !== $period) {
            $key->used_period = $period;
            $key->used_cents = 0;
        }
    }

    public function overview(User $user): array
    {
        if (\App\Services\Billing\PricingService::isBalanceMode()) {
            $user->refresh();
            $ent = AiEntitlement::where('user_id', $user->id)->first();
            $reserved = $ent ? (int) $ent->reserved_cents : 0;
            $available = max(0, (int) $user->balance - $reserved);
            $trialOnly = \App\Services\Billing\TrialService::isTrialOnly($user);
            return [
                'active' => (int) $user->balance > 0 && !$trialOnly,
                'billing_mode' => 'balance',
                'status' => $trialOnly ? 'trial_only' : ((int) $user->balance > 0 ? 'active' : 'insufficient_balance'),
                'plan_id' => null,
                'balance_cents' => (int) $user->balance,
                'quota_cents' => (int) $user->balance,
                'used_cents' => 0,
                'addon_cents' => 0,
                'addon_used_cents' => 0,
                'available_cents' => $available,
                'plan_name' => '充值余额制',
                'quota_cny_cents' => (int) $user->balance,
                'used_cny_cents' => 0,
                'reserved_cny_cents' => $reserved,
                'extra_quota_cny_cents' => 0,
                'remaining_cny_cents' => $available,
                'expires_at' => null,
                'period_end' => null,
                'addon_expires_at' => null,
                'key_limit' => $ent?->key_limit,
                'concurrency' => $ent?->concurrency,
                'rpm' => $ent?->rpm,
                'trial' => \App\Services\Billing\TrialService::statusArray($user),
            ];
        }
        $ent = AiEntitlement::where('user_id', $user->id)->first();
        if (!$ent) {
            return [
                'active' => false,
                'status' => null,
                'plan_id' => null,
                'quota_cents' => 0,
                'used_cents' => 0,
                'addon_cents' => 0,
                'addon_used_cents' => 0,
                'available_cents' => 0,
                'plan_name' => '',
                'quota_cny_cents' => 0,
                'used_cny_cents' => 0,
                'reserved_cny_cents' => 0,
                'extra_quota_cny_cents' => 0,
                'remaining_cny_cents' => 0,
                'expires_at' => null,
                'period_end' => null,
                'addon_expires_at' => null,
                'key_limit' => null,
                'concurrency' => null,
                'rpm' => null,
            ];
        }
        $ent = $this->rollCycle($ent);
        return [
            'active' => $ent->status !== 'disabled' && ($ent->isCycleActive() || $ent->isAddonActive()),
            'status' => $ent->status ?? 'active',
            'plan_id' => $ent->plan_id,
            'quota_cents' => $ent->isCycleActive() ? $ent->quota_cents : 0,
            'used_cents' => $ent->used_cents,
            'addon_cents' => $ent->isAddonActive() ? $ent->addon_cents : 0,
            'addon_used_cents' => $ent->addon_used_cents,
            'available_cents' => $this->availableCents($ent),
            'plan_name' => optional(\App\Models\Plan::find($ent->plan_id))->name ?? '',
            'quota_cny_cents' => $ent->isCycleActive() ? $ent->quota_cents : 0,
            'used_cny_cents' => $ent->used_cents + $ent->addon_used_cents,
            'reserved_cny_cents' => $ent->reserved_cents,
            'extra_quota_cny_cents' => $ent->isAddonActive() ? $ent->addon_cents : 0,
            'remaining_cny_cents' => $this->availableCents($ent),
            'expires_at' => max((int) ($ent->period_end ?? 0), (int) ($ent->addon_expires_at ?? 0)) ?: null,
            'period_end' => $ent->period_end,
            'addon_expires_at' => $ent->addon_expires_at,
            'key_limit' => $ent->key_limit,
            'concurrency' => $ent->concurrency,
            'rpm' => $ent->rpm,
        ];
    }

    /**
     * 余额制预留（方案 3.2/6.4/9.1）：试用期 Token 锁定；
     * 余额（减已预留）不足拒绝；预留记在 entitlement 行上防并发透支，
     * 结算时从统一余额扣费。密钥子额度逻辑与套餐制共用。
     */
    private function reserveFromBalance(User $user, ?AiKey $key, string $modelId, string $endpoint, int $reserveCents): AiUsage
    {
        return DB::transaction(function () use ($user, $key, $modelId, $endpoint, $reserveCents) {
            $lockedUser = User::lockForUpdate()->findOrFail($user->id);
            if (\App\Services\Billing\TrialService::isTrialOnly($lockedUser)) {
                throw new AiQuotaException('试用期仅 VPN，充值后开通 AI', 402, 'trial_vpn_only');
            }
            $ent = AiEntitlement::where('user_id', $user->id)->lockForUpdate()->first()
                ?? AiEntitlement::create(['user_id' => $user->id]);
            if ($ent->status === 'disabled') {
                throw new AiQuotaException('AI 权益已停用，请联系管理员', 402, 'entitlement_disabled');
            }
            $cap = (int) config('ai.monthly_cap_cents', 0);
            if ($cap > 0) {
                $monthUsed = (int) AiUsage::where('status', 'settled')
                    ->where('created_at', '>=', Carbon::now()->startOfMonth())
                    ->sum('cost_cents');
                if ($monthUsed + $reserveCents > $cap) {
                    throw new AiQuotaException('AI 服务本月总成本已达上限', 429, 'monthly_cap_reached');
                }
            }
            if ($ent->concurrency) {
                $inFlight = AiUsage::where('user_id', $user->id)->where('status', 'reserved')->count();
                if ($inFlight >= $ent->concurrency) {
                    throw new AiQuotaException('AI 并发请求数已达上限', 429, 'concurrency_limit');
                }
            }
            if ($ent->rpm) {
                $recent = AiUsage::where('user_id', $user->id)
                    ->where('created_at', '>=', Carbon::now()->subMinute())->count();
                if ($recent >= $ent->rpm) {
                    throw new AiQuotaException('AI 请求频率已达上限', 429, 'rate_limit');
                }
            }
            if ((int) $lockedUser->balance - (int) $ent->reserved_cents < $reserveCents) {
                throw new AiQuotaException('余额不足，请充值', 402, 'insufficient_balance');
            }
            $lockedKey = null;
            if ($key) {
                $lockedKey = AiKey::whereKey($key->id)->lockForUpdate()->first();
                $this->rollKeyPeriod($lockedKey);
                if ($lockedKey->sub_quota_cents !== null) {
                    $keyAvail = $lockedKey->sub_quota_cents - $lockedKey->used_cents - $lockedKey->reserved_cents;
                    if ($keyAvail < $reserveCents) {
                        throw new AiQuotaException('该应用密钥子额度不足', 402, 'key_quota_insufficient');
                    }
                }
                $lockedKey->reserved_cents += $reserveCents;
                $lockedKey->last_used_at = time();
                $lockedKey->save();
            }
            $ent->reserved_cents += $reserveCents;
            $ent->save();
            return AiUsage::create([
                'user_id' => $user->id,
                'ai_key_id' => $lockedKey?->id,
                'model_id' => $modelId,
                'endpoint' => $endpoint,
                'reserved_cents' => $reserveCents,
                'status' => 'reserved',
            ]);
        });
    }
}
