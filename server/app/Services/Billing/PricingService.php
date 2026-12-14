<?php

namespace App\Services\Billing;

use App\Models\PriceChangeLog;
use Illuminate\Support\Facades\Log;

/**
 * 价格参数后台可调（方案第 3/6/7/8/9 节）。
 * 全部存 admin_setting，改完即时生效、不回溯已发生扣费；
 * 每次变更写 v2_price_change_log 并合并发布当日调价公告。
 */
class PricingService
{
    /** 参数 => [默认值, 公告展示名, 单位说明] */
    public const PARAMS = [
        // billing_mode: plan（旧套餐）/ balance（充值余额制，迁移脚本执行后翻转）
        'billing_mode' => ['plan', '计费模式', ''],
        'traffic_price_cents_per_gb' => [35, '标准节点流量单价', '分/GB（¥0.35/GB），高倍率节点乘节点倍率'],
        'token_price_multiplier' => [1.8, 'Token 单价倍率', 'OpenRouter 基础价 × 倍率'],
        'usd_cny_rate' => [7.2, '美元汇率', '人民币/美元'],
        // 方案七第4项：港币汇算（¥0.35/GB ≈ HK$0.38/GB，后台可调）
        'hkd_cny_rate' => [0.92, '港币汇率', '人民币/港币'],
        'recharge_min_cents' => [10000, '最低充值金额', '分（¥100）'],
        'recharge_tiers_cents' => [[10000, 20000, 50000, 100000], '充值档位', '分'],
        'balance_warn_cents' => [500, '余额预警阈值', '分（¥5），低于强提示阈值 ¥1'],
        'balance_strong_warn_cents' => [100, '余额强提示阈值', '分（¥1）'],
        'device_limit' => [8, '设备数上限', '台'],
        // 方案3第12项：邀请按被邀请人每笔充值返佣，默认 8%，后台可调、
        // 调整经调价公告即时生效、只影响调整后的新充值（逐笔记录比例快照）。
        // 旧固定奖励参数 invite_reward_cents / invite_first_recharge_min_cents 已废止。
        'invite_commission_rate_percent' => [8.0, '邀请返佣比例', '%（被邀请人每笔余额充值返佣）'],
        'trial_traffic_gb' => [10, '免费试用流量', 'GB'],
        'trial_days' => [7, '免费试用天数', '天'],
        'balance_default_group_id' => [0, '余额制默认权限组', '0=自动取套餐最常用组'],
        // 方案七第4项：年费口径作废、停售；参数保留仅作存量权益折算单价。
        'annual_fee_cents' => [59900, '历史年费单价（已停售）', '分/年（仅存量折算）'],
        // 方案七第4项：收费返回余额充值制，VPN 流量 ¥0.35/GB×倍率扣余额，
        // Token 按量扣余额。开关默认开，后台可关（只统计不扣费）。
        'traffic_billing_enabled' => [1, '连接流量扣费开关', '1=按量扣费（现行）/0=只统计不扣费'],
    ];

    public static function isBalanceMode(): bool
    {
        return self::get('billing_mode') === 'balance';
    }

    public static function get(string $param): mixed
    {
        $default = self::PARAMS[$param][0] ?? null;
        try {
            $value = admin_setting('pricing_' . $param, null);
        } catch (\Throwable) {
            $value = null;
        }
        if ($value === null || $value === '') {
            return $default;
        }
        if (is_array($default)) {
            $decoded = is_string($value) ? json_decode($value, true) : $value;
            return is_array($decoded) && $decoded !== [] ? array_map('intval', $decoded) : $default;
        }
        if (is_int($default)) {
            return (int) $value;
        }
        if (is_float($default)) {
            return (float) $value;
        }
        return (string) $value;
    }

    /** 全部价格参数（客户端同步 / 后台展示同源） */
    public static function all(): array
    {
        $out = [];
        foreach (array_keys(self::PARAMS) as $param) {
            $out[$param] = self::get($param);
        }
        $out['traffic_price_yuan_per_gb'] = round($out['traffic_price_cents_per_gb'] / 100, 4);
        $out['recharge_tiers_yuan'] = array_map(fn ($c) => $c / 100, $out['recharge_tiers_cents']);
        $out['recharge_min_yuan'] = $out['recharge_min_cents'] / 100;
        $out['annual_fee_yuan'] = $out['annual_fee_cents'] / 100;
        // 方案七：港币汇算展示（流量单价/充值档位），以后台汇率为准
        $hkdRate = max(0.0001, (float) $out['hkd_cny_rate']);
        $out['traffic_price_hkd_per_gb'] = round($out['traffic_price_yuan_per_gb'] / $hkdRate, 2);
        $out['recharge_tiers_hkd'] = array_map(fn ($y) => round($y / $hkdRate, 2), $out['recharge_tiers_yuan']);
        $out['billing_model'] = 'balance';
        return $out;
    }

    /**
     * 后台改价：逐项比对，变更写日志 + 当日合并调价公告。
     * billing_mode 翻转不发调价公告（由迁移流程单独通知）。
     *
     * @return array<int, array{param:string, old:mixed, new:mixed}>
     */
    public static function update(array $values, ?int $adminId = null): array
    {
        $changes = [];
        foreach ($values as $param => $value) {
            if (!isset(self::PARAMS[$param])) {
                continue;
            }
            $old = self::get($param);
            $new = self::normalize($param, $value);
            if ($new === $old) {
                continue;
            }
            admin_setting(['pricing_' . $param => is_array($new) ? json_encode($new) : $new]);
            PriceChangeLog::create([
                'param' => $param,
                'old_value' => is_array($old) ? json_encode($old) : (string) $old,
                'new_value' => is_array($new) ? json_encode($new) : (string) $new,
                'admin_id' => $adminId,
            ]);
            $changes[] = ['param' => $param, 'old' => $old, 'new' => $new];
        }
        $announce = array_values(array_filter($changes, fn ($c) => $c['param'] !== 'billing_mode'));
        if ($announce !== []) {
            try {
                NoticeService::publishPriceChange($announce);
            } catch (\Throwable $e) {
                Log::warning('price change notice failed', ['error' => $e->getMessage()]);
            }
        }
        return $changes;
    }

    private static function normalize(string $param, mixed $value): mixed
    {
        $default = self::PARAMS[$param][0];
        if (is_array($default)) {
            $arr = is_string($value) ? (json_decode($value, true) ?: []) : (array) $value;
            $arr = array_values(array_filter(array_map('intval', $arr), fn ($v) => $v > 0));
            sort($arr);
            return $arr !== [] ? $arr : $default;
        }
        if (is_int($default)) {
            return max(0, (int) $value);
        }
        if (is_float($default)) {
            $v = max(0.0, (float) $value);
            return $param === 'invite_commission_rate_percent' ? min(100.0, $v) : $v;
        }
        return (string) $value;
    }

    /** Token 人民币单价（元/百万 token）：基础价（美元/token）× 倍率 × 汇率 × 1e6 */
    public static function tokenPriceCnyPer1m(?string $basePriceUsdPerToken): float
    {
        $base = (float) ($basePriceUsdPerToken ?? 0);
        return round($base * (float) self::get('token_price_multiplier') * (float) self::get('usd_cny_rate') * 1000000, 4);
    }

    /** Token 实际费用（分）：不足一分按一分（有消耗时），精确口径见方案 3.2 */
    public static function tokenCostCents(int $promptTokens, int $completionTokens, ?string $promptBase, ?string $completionBase): int
    {
        $usd = $promptTokens * (float) ($promptBase ?? 0) + $completionTokens * (float) ($completionBase ?? 0);
        $cents = (int) ceil($usd * (float) self::get('token_price_multiplier') * (float) self::get('usd_cny_rate') * 100);
        if ($cents <= 0 && ($promptTokens > 0 || $completionTokens > 0)) {
            $cents = 1;
        }
        return max(0, $cents);
    }

    /** 上游实报成本（美元）转人民币分：× 倍率 × 汇率 */
    public static function usdCostToCents(float $usd): int
    {
        return max(0, (int) ceil($usd * (float) self::get('token_price_multiplier') * (float) self::get('usd_cny_rate') * 100));
    }

    /** 流量费用（分）：billableBytes 已乘节点倍率；最低计费单位 0.01GB 由结算层处理 */
    public static function trafficCostCents(int $billableBytes): int
    {
        if ($billableBytes <= 0) {
            return 0;
        }
        $gb = $billableBytes / 1073741824;
        return (int) ceil($gb * (int) self::get('traffic_price_cents_per_gb'));
    }
}
