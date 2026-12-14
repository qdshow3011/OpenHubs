<?php
namespace App\Services\Payment;

use App\Models\RechargeOrder;
use App\Services\BalanceService;
use App\Services\Billing\PricingService;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Schema;

/**
 * 方案七第1/6/7项：多通道支付抽象层（统一接口：下单/回调/查单/退款/对账）。
 *
 * 通道分层：Stripe 主通道、Paddle 备选、Airwallex 收款账户+收单备选、
 * QFPay 香港本地补充、AsiaPay 兜底、KEpay 境内过渡（下线开关）。
 * 香港公司与真实密钥未就绪：通道代码完整接入，密钥由后台自填、
 * Crypt 加密存储、永不回显、绝不进仓库；test_mode 或未填密钥时
 * 下单走模拟结账、回调走模拟签名验证，明示「未实付」，不伪造到账
 * （模拟回调只在后台模拟接口内验证验签与状态机，不入账）。
 * 账本口径：余额人民币分；外币下单按后台汇率折算，订单快照
 * channel/currency/pay_amount_cents/fx_rate，入账仍为人民币金额。
 */
class PaymentChannelService
{
    public const CHANNELS = [
        'stripe'    => ['name' => 'Stripe',    'role' => '主通道',       'currencies' => ['HKD', 'USD'], 'secrets' => ['secret_key', 'webhook_secret', 'publishable_key']],
        'paddle'    => ['name' => 'Paddle',    'role' => '备选（MoR）',  'currencies' => ['HKD', 'USD'], 'secrets' => ['api_key', 'webhook_secret']],
        'airwallex' => ['name' => 'Airwallex', 'role' => '收款账户/收单备选', 'currencies' => ['HKD', 'USD'], 'secrets' => ['client_id', 'api_key', 'webhook_secret']],
        'qfpay'     => ['name' => 'QFPay',     'role' => '香港本地补充', 'currencies' => ['HKD'],        'secrets' => ['app_code', 'api_key', 'webhook_secret', 'gateway_url']],
        'asiapay'   => ['name' => 'AsiaPay',   'role' => '兜底评估',     'currencies' => ['HKD', 'USD'], 'secrets' => ['merchant_id', 'secure_hash_secret', 'webhook_secret', 'gateway_url']],
        'kepay'     => ['name' => '过渡支付',   'role' => '过渡通道（可下线）', 'currencies' => ['CNY'],  'secrets' => []],
    ];

    /** 后台通道开关/排序/测试模式（admin_setting payment_channels） */
    public static function settings(): array
    {
        $defaults = [];
        $sort = 10;
        foreach (self::CHANNELS as $code => $meta) {
            $defaults[$code] = ['enabled' => $code === 'kepay', 'sort' => $sort, 'test_mode' => $code !== 'kepay'];
            $sort += 10;
        }
        try { $raw = function_exists('admin_setting') ? admin_setting('payment_channels', null) : null; } catch (\Throwable) { $raw = null; }
        $saved = is_string($raw) ? json_decode($raw, true) : (is_array($raw) ? $raw : null);
        if (is_array($saved)) {
            foreach ($saved as $code => $row) {
                if (isset($defaults[$code]) && is_array($row)) {
                    $defaults[$code] = array_merge($defaults[$code], array_intersect_key($row, $defaults[$code]));
                }
            }
        }
        return $defaults;
    }

    public static function saveSettings(array $input): array
    {
        $current = self::settings();
        foreach ($input as $code => $row) {
            if (!isset($current[$code]) || !is_array($row)) continue;
            if (array_key_exists('enabled', $row)) $current[$code]['enabled'] = (bool) $row['enabled'];
            if (array_key_exists('test_mode', $row)) $current[$code]['test_mode'] = (bool) $row['test_mode'];
            if (array_key_exists('sort', $row)) $current[$code]['sort'] = max(0, (int) $row['sort']);
        }
        admin_setting(['payment_channels' => json_encode($current)]);
        return $current;
    }

    /** 密钥：后台自填、加密存储、留空不修改、永不回显 */
    public static function secrets(string $code): array
    {
        try { $raw = function_exists('admin_setting') ? admin_setting('payment_channel_secrets_' . $code, null) : null; } catch (\Throwable) { $raw = null; }
        if (!is_string($raw) || $raw === '') return [];
        try {
            $data = json_decode(Crypt::decryptString($raw), true);
            return is_array($data) ? $data : [];
        } catch (\Throwable) {
            return [];
        }
    }

    public static function saveSecrets(string $code, array $input): void
    {
        if (!isset(self::CHANNELS[$code])) throw new \InvalidArgumentException('未知通道');
        $current = self::secrets($code);
        foreach (self::CHANNELS[$code]['secrets'] as $field) {
            $value = trim((string) ($input[$field] ?? ''));
            if ($value === '') continue; // 留空保留已存密钥
            if (strlen($value) > 4096) throw new \InvalidArgumentException($field . ' 过长');
            $current[$field] = $value;
        }
        admin_setting(['payment_channel_secrets_' . $code => Crypt::encryptString(json_encode($current))]);
    }

    public static function configured(string $code): bool
    {
        $required = array_filter(self::CHANNELS[$code]['secrets'] ?? [], fn ($f) => $f !== 'publishable_key' && $f !== 'gateway_url');
        if ($required === []) return true;
        $secrets = self::secrets($code);
        foreach ($required as $field) {
            if (empty($secrets[$field])) return false;
        }
        return true;
    }

    /** 用户可见通道列表（启用+排序，无密钥；未就绪明示测试/未实付） */
    public static function publicChannels(): array
    {
        $settings = self::settings();
        $out = [];
        foreach (self::CHANNELS as $code => $meta) {
            $s = $settings[$code];
            if (!$s['enabled']) continue;
            $configured = self::configured($code);
            $out[] = [
                'code' => $code, 'name' => $meta['name'], 'role' => $meta['role'],
                'currencies' => $meta['currencies'], 'sort' => (int) $s['sort'],
                'test_mode' => (bool) $s['test_mode'], 'configured' => $configured,
                'live' => $configured && !$s['test_mode'],
                'notice' => ($configured && !$s['test_mode']) ? null : '测试模式，未实付',
            ];
        }
        usort($out, fn ($a, $b) => $a['sort'] <=> $b['sort']);
        return $out;
    }

    /** 后台通道总览（密钥只报已填/未填，不回显） */
    public static function adminChannels(): array
    {
        $settings = self::settings();
        $out = [];
        foreach (self::CHANNELS as $code => $meta) {
            $secrets = self::secrets($code);
            $fields = [];
            foreach ($meta['secrets'] as $field) $fields[$field] = !empty($secrets[$field]);
            $out[] = ['code' => $code, 'name' => $meta['name'], 'role' => $meta['role'],
                'currencies' => $meta['currencies'], 'secret_fields' => $fields,
                'configured' => self::configured($code)] + $settings[$code];
        }
        usort($out, fn ($a, $b) => $a['sort'] <=> $b['sort']);
        return $out;
    }

    /** 汇率：1 单位外币 = ? 人民币（后台可调） */
    public static function fxRate(string $currency): float
    {
        return match (strtoupper($currency)) {
            'HKD' => max(0.0001, (float) PricingService::get('hkd_cny_rate')),
            'USD' => max(0.0001, (float) PricingService::get('usd_cny_rate')),
            default => 1.0,
        };
    }

    /** 人民币分 → 支付币种分（向上取整，保证入账不亏） */
    public static function cnyToPayCents(int $cnyCents, string $currency): int
    {
        if (strtoupper($currency) === 'CNY') return $cnyCents;
        return max(1, (int) ceil($cnyCents / self::fxRate($currency)));
    }

    /**
     * 统一下单。返回 [type:1=跳转URL, data, channel, currency,
     * pay_amount_cents, fx_rate, simulated, notice]。
     */
    public static function createCheckout(RechargeOrder $order, string $code, string $currency, string $returnUrl): array
    {
        if (!isset(self::CHANNELS[$code])) throw new \InvalidArgumentException('未知支付通道');
        $currency = strtoupper($currency);
        if (!in_array($currency, self::CHANNELS[$code]['currencies'], true)) {
            throw new \InvalidArgumentException('该通道不支持币种 ' . $currency);
        }
        $settings = self::settings()[$code];
        if (!$settings['enabled']) throw new \InvalidArgumentException('该支付通道未启用');
        $payCents = self::cnyToPayCents((int) $order->amount, $currency);
        $fx = self::fxRate($currency);
        if (Schema::hasColumn('v2_recharge_order', 'channel')) {
            $order->channel = $code;
            $order->currency = $currency;
            $order->pay_amount_cents = $payCents;
            $order->fx_rate = $fx;
            $order->save();
        }
        $base = ['type' => 1, 'channel' => $code, 'currency' => $currency,
            'pay_amount_cents' => $payCents, 'fx_rate' => $fx, 'trade_no' => $order->trade_no];
        if ($settings['test_mode'] || !self::configured($code)) {
            // 主体/密钥未就绪：模拟结账，明示未实付，不产生真实扣款与到账
            return $base + ['simulated' => true, 'notice' => '测试模式模拟结账，未实付（香港主体与通道密钥就绪后切换正式模式）',
                'data' => $returnUrl . (str_contains($returnUrl, '?') ? '&' : '?')
                    . 'simulated_checkout=1&channel=' . $code . '&trade_no=' . urlencode($order->trade_no)];
        }
        $url = match ($code) {
            'stripe' => self::stripeCheckout($order, $currency, $payCents, $returnUrl),
            'paddle' => self::paddleCheckout($order, $currency, $payCents, $returnUrl),
            'airwallex' => self::airwallexCheckout($order, $currency, $payCents, $returnUrl),
            'qfpay', 'asiapay' => self::signedRedirectCheckout($code, $order, $currency, $payCents, $returnUrl),
            default => throw new \InvalidArgumentException('该通道走既有支付方式下单'),
        };
        return $base + ['simulated' => false, 'notice' => null, 'data' => $url];
    }

    private static function stripeCheckout(RechargeOrder $order, string $currency, int $payCents, string $returnUrl): string
    {
        $secret = self::secrets('stripe')['secret_key'];
        $resp = Http::withToken($secret)->asForm()->timeout(15)->post('https://api.stripe.com/v1/checkout/sessions', [
            'mode' => 'payment',
            'success_url' => $returnUrl, 'cancel_url' => $returnUrl,
            'client_reference_id' => $order->trade_no,
            'metadata[trade_no]' => $order->trade_no,
            'line_items[0][quantity]' => 1,
            'line_items[0][price_data][currency]' => strtolower($currency),
            'line_items[0][price_data][unit_amount]' => $payCents,
            'line_items[0][price_data][product_data][name]' => 'BestHubs balance top-up',
        ]);
        $url = $resp->json('url');
        if (!$resp->successful() || !$url) throw new \RuntimeException('Stripe 下单失败：' . ($resp->json('error.message') ?? $resp->status()));
        if (Schema::hasColumn('v2_recharge_order', 'channel_trade_no')) {
            $order->channel_trade_no = $resp->json('id'); $order->save();
        }
        return $url;
    }

    private static function paddleCheckout(RechargeOrder $order, string $currency, int $payCents, string $returnUrl): string
    {
        $secrets = self::secrets('paddle');
        $host = self::settings()['paddle']['test_mode'] ? 'https://sandbox-api.paddle.com' : 'https://api.paddle.com';
        $resp = Http::withToken($secrets['api_key'])->timeout(15)->post($host . '/transactions', [
            'items' => [['quantity' => 1, 'price' => [
                'description' => 'BestHubs balance top-up',
                'unit_price' => ['amount' => (string) $payCents, 'currency_code' => $currency],
                'product' => ['name' => 'BestHubs', 'tax_category' => 'saas'],
            ]]],
            'custom_data' => ['trade_no' => $order->trade_no],
            'checkout' => ['url' => $returnUrl],
        ]);
        $url = $resp->json('data.checkout.url');
        if (!$resp->successful() || !$url) throw new \RuntimeException('Paddle 下单失败：' . ($resp->json('error.detail') ?? $resp->status()));
        if (Schema::hasColumn('v2_recharge_order', 'channel_trade_no')) {
            $order->channel_trade_no = $resp->json('data.id'); $order->save();
        }
        return $url;
    }

    private static function airwallexToken(): string
    {
        $secrets = self::secrets('airwallex');
        $host = self::settings()['airwallex']['test_mode'] ? 'https://api-demo.airwallex.com' : 'https://api.airwallex.com';
        $resp = Http::withHeaders(['x-client-id' => $secrets['client_id'], 'x-api-key' => $secrets['api_key']])
            ->timeout(15)->post($host . '/api/v1/authentication/login');
        $token = $resp->json('token');
        if (!$resp->successful() || !$token) throw new \RuntimeException('Airwallex 鉴权失败');
        return $token;
    }

    private static function airwallexCheckout(RechargeOrder $order, string $currency, int $payCents, string $returnUrl): string
    {
        $host = self::settings()['airwallex']['test_mode'] ? 'https://api-demo.airwallex.com' : 'https://api.airwallex.com';
        $resp = Http::withToken(self::airwallexToken())->timeout(15)->post($host . '/api/v1/pa/payment_intents/create', [
            'request_id' => $order->trade_no,
            'amount' => round($payCents / 100, 2), 'currency' => $currency,
            'merchant_order_id' => $order->trade_no,
            'descriptor' => 'BestHubs',
            'return_url' => $returnUrl,
        ]);
        $id = $resp->json('id'); $clientSecret = $resp->json('client_secret');
        if (!$resp->successful() || !$id) throw new \RuntimeException('Airwallex 下单失败：' . ($resp->json('message') ?? $resp->status()));
        if (Schema::hasColumn('v2_recharge_order', 'channel_trade_no')) {
            $order->channel_trade_no = $id; $order->save();
        }
        return 'https://checkout.airwallex.com/#/standalone/checkout?intent_id=' . urlencode($id)
            . '&client_secret=' . urlencode((string) $clientSecret) . '&currency=' . $currency;
    }

    /** QFPay/AsiaPay 接入位：签名跳转骨架，签约后按官方文档核对字段与网关。 */
    private static function signedRedirectCheckout(string $code, RechargeOrder $order, string $currency, int $payCents, string $returnUrl): string
    {
        $secrets = self::secrets($code);
        $gateway = trim((string) ($secrets['gateway_url'] ?? ''));
        if ($gateway === '' || !preg_match('#^https://#i', $gateway)) {
            throw new \RuntimeException(self::CHANNELS[$code]['name'] . ' 网关地址未配置（接入位骨架，签约后后台填入）');
        }
        $params = ['merchant_order_id' => $order->trade_no, 'amount' => number_format($payCents / 100, 2, '.', ''),
            'currency' => $currency, 'return_url' => $returnUrl,
            'notify_url' => url('/api/v1/guest/payment/webhook/' . $code)];
        ksort($params);
        $signKey = $secrets['api_key'] ?? $secrets['secure_hash_secret'] ?? '';
        $params['signature'] = hash_hmac('sha256', http_build_query($params), (string) $signKey);
        return $gateway . (str_contains($gateway, '?') ? '&' : '?') . http_build_query($params);
    }

    /**
     * 回调验签（统一接口）。返回
     * [event: paid|refund|dispute, trade_no, channel_trade_no, pay_cents, currency] 或 null。
     */
    public static function verifyWebhook(string $code, string $rawBody, array $headers, ?string $secretOverride = null): ?array
    {
        $secret = $secretOverride ?? (self::secrets($code)['webhook_secret'] ?? '');
        if ($secret === '') return null;
        $headers = array_change_key_case($headers, CASE_LOWER);
        $data = json_decode($rawBody, true);
        if (!is_array($data)) return null;
        return match ($code) {
            'stripe' => self::verifyStripe($rawBody, $headers, $secret, $data),
            'paddle' => self::verifyPaddle($rawBody, $headers, $secret, $data),
            'airwallex', 'qfpay', 'asiapay' => self::verifyHmacBody($code, $rawBody, $headers, $secret, $data),
            default => null,
        };
    }

    private static function verifyStripe(string $raw, array $headers, string $secret, array $data): ?array
    {
        $sigHeader = (string) ($headers['stripe-signature'] ?? '');
        $parts = [];
        foreach (explode(',', $sigHeader) as $piece) {
            [$k, $v] = array_pad(explode('=', trim($piece), 2), 2, '');
            $parts[$k] = $v;
        }
        if (empty($parts['t']) || empty($parts['v1'])) return null;
        if (abs(time() - (int) $parts['t']) > 300) return null;
        $expected = hash_hmac('sha256', $parts['t'] . '.' . $raw, $secret);
        if (!hash_equals($expected, $parts['v1'])) return null;
        $obj = $data['data']['object'] ?? [];
        $type = (string) ($data['type'] ?? '');
        $event = match ($type) {
            'checkout.session.completed', 'payment_intent.succeeded' => 'paid',
            'charge.refunded' => 'refund',
            'charge.dispute.created' => 'dispute',
            default => null,
        };
        if ($event === null) return null;
        return ['event' => $event,
            'trade_no' => (string) ($obj['metadata']['trade_no'] ?? $obj['client_reference_id'] ?? ''),
            'channel_trade_no' => (string) ($obj['id'] ?? ''),
            'pay_cents' => (int) ($obj['amount_total'] ?? $obj['amount'] ?? $obj['amount_refunded'] ?? 0),
            'currency' => strtoupper((string) ($obj['currency'] ?? ''))];
    }

    private static function verifyPaddle(string $raw, array $headers, string $secret, array $data): ?array
    {
        $sigHeader = (string) ($headers['paddle-signature'] ?? '');
        $parts = [];
        foreach (explode(';', $sigHeader) as $piece) {
            [$k, $v] = array_pad(explode('=', trim($piece), 2), 2, '');
            $parts[$k] = $v;
        }
        if (empty($parts['ts']) || empty($parts['h1'])) return null;
        if (abs(time() - (int) $parts['ts']) > 300) return null;
        if (!hash_equals(hash_hmac('sha256', $parts['ts'] . ':' . $raw, $secret), $parts['h1'])) return null;
        $obj = $data['data'] ?? [];
        $type = (string) ($data['event_type'] ?? '');
        $action = (string) ($obj['action'] ?? '');
        $event = match (true) {
            $type === 'transaction.completed' => 'paid',
            str_starts_with($type, 'adjustment.') && $action === 'refund' => 'refund',
            str_starts_with($type, 'adjustment.') && in_array($action, ['chargeback', 'chargeback_warning'], true) => 'dispute',
            default => null,
        };
        if ($event === null) return null;
        $totals = $obj['details']['totals'] ?? $obj['totals'] ?? [];
        return ['event' => $event,
            'trade_no' => (string) ($obj['custom_data']['trade_no'] ?? ''),
            'channel_trade_no' => (string) ($obj['id'] ?? $obj['transaction_id'] ?? ''),
            'pay_cents' => (int) ($totals['grand_total'] ?? $totals['total'] ?? 0),
            'currency' => strtoupper((string) ($obj['currency_code'] ?? $totals['currency_code'] ?? ''))];
    }

    private static function verifyHmacBody(string $code, string $raw, array $headers, string $secret, array $data): ?array
    {
        $sig = (string) ($headers['x-signature'] ?? $headers['signature'] ?? '');
        if ($sig === '' || !hash_equals(hash_hmac('sha256', $raw, $secret), strtolower($sig))) return null;
        $name = (string) ($data['name'] ?? $data['event'] ?? $data['event_type'] ?? '');
        $event = match (true) {
            str_contains($name, 'dispute') || str_contains($name, 'chargeback') => 'dispute',
            str_contains($name, 'refund') => 'refund',
            str_contains($name, 'succeeded') || str_contains($name, 'completed') || $name === 'paid' => 'paid',
            default => null,
        };
        if ($event === null) return null;
        $obj = $data['data'] ?? $data;
        $amount = $obj['amount'] ?? $obj['pay_amount_cents'] ?? 0;
        return ['event' => $event,
            'trade_no' => (string) ($obj['merchant_order_id'] ?? $obj['trade_no'] ?? ''),
            'channel_trade_no' => (string) ($obj['id'] ?? $obj['channel_trade_no'] ?? ''),
            'pay_cents' => is_numeric($amount) && str_contains((string) $amount, '.') ? (int) round(((float) $amount) * 100) : (int) $amount,
            'currency' => strtoupper((string) ($obj['currency'] ?? ''))];
    }

    /** 模拟回调：生成带正确签名的模拟事件（验证验签/状态机，未实付、不入账由调用方决定） */
    public static function simulateWebhook(string $code, RechargeOrder $order, string $event = 'paid'): array
    {
        $secret = self::secrets($code)['webhook_secret'] ?? 'simulated-test-secret';
        $currency = strtoupper((string) ($order->currency ?? 'HKD'));
        $payCents = (int) ($order->pay_amount_cents ?? self::cnyToPayCents((int) $order->amount, $currency));
        $payload = match ($code) {
            'stripe' => ['type' => ['paid' => 'checkout.session.completed', 'refund' => 'charge.refunded', 'dispute' => 'charge.dispute.created'][$event],
                'data' => ['object' => ['id' => 'cs_simulated_' . $order->trade_no, 'amount_total' => $payCents,
                    'currency' => strtolower($currency), 'metadata' => ['trade_no' => $order->trade_no]]]],
            'paddle' => ['event_type' => $event === 'paid' ? 'transaction.completed' : 'adjustment.created',
                'data' => ['id' => 'txn_simulated_' . $order->trade_no, 'action' => $event === 'paid' ? null : ($event === 'refund' ? 'refund' : 'chargeback'),
                    'custom_data' => ['trade_no' => $order->trade_no], 'currency_code' => $currency,
                    'details' => ['totals' => ['grand_total' => (string) $payCents]]]],
            default => ['name' => ['paid' => 'payment_intent.succeeded', 'refund' => 'refund.succeeded', 'dispute' => 'dispute.created'][$event],
                'data' => ['id' => 'simulated_' . $order->trade_no, 'merchant_order_id' => $order->trade_no,
                    'amount' => $payCents, 'currency' => $currency]],
        };
        $raw = json_encode($payload, JSON_UNESCAPED_UNICODE);
        $t = time();
        $headers = match ($code) {
            'stripe' => ['stripe-signature' => 't=' . $t . ',v1=' . hash_hmac('sha256', $t . '.' . $raw, $secret)],
            'paddle' => ['paddle-signature' => 'ts=' . $t . ';h1=' . hash_hmac('sha256', $t . ':' . $raw, $secret)],
            default => ['x-signature' => hash_hmac('sha256', $raw, $secret)],
        };
        return ['raw_body' => $raw, 'headers' => $headers, 'secret_used' => $secret === 'simulated-test-secret' ? 'simulated' : 'configured',
            'notice' => '模拟回调，未实付'];
    }

    /** 回调入账/退款/拒付登记（真实回调专用；金额币种逐项核对，幂等） */
    public static function handleVerified(array $result): bool
    {
        $order = RechargeOrder::where('trade_no', $result['trade_no'])->first();
        if (!$order) return false;
        if (!empty($order->currency) && $result['currency'] !== '' && strtoupper((string) $order->currency) !== $result['currency']) {
            Log::warning('payment webhook currency mismatch', $result);
            return false;
        }
        if (!empty($order->pay_amount_cents) && $result['event'] === 'paid'
            && (int) $order->pay_amount_cents !== (int) $result['pay_cents']) {
            Log::warning('payment webhook amount mismatch', $result);
            return false;
        }
        if (Schema::hasColumn('v2_recharge_order', 'channel_trade_no') && $result['channel_trade_no'] !== '') {
            $order->channel_trade_no = $result['channel_trade_no'];
            $order->save();
        }
        return match ($result['event']) {
            'paid' => BalanceService::creditRecharge($order->trade_no, $result['channel_trade_no'] ?: null),
            'refund' => BalanceService::markRefunded($order->trade_no),
            'dispute' => self::markDisputed($order),
            default => false,
        };
    }

    public static function markDisputed(RechargeOrder $order): bool
    {
        if (Schema::hasColumn('v2_recharge_order', 'disputed_at') && empty($order->disputed_at)) {
            $order->disputed_at = time();
            $order->save();
        }
        Log::warning('recharge dispute/chargeback', ['trade_no' => $order->trade_no]);
        return true;
    }

    /** 查单兜底（统一接口）：真实配置时向通道查询，模拟模式明示未实付 */
    public static function query(string $code, RechargeOrder $order): array
    {
        if (!self::configured($code) || self::settings()[$code]['test_mode']) {
            return ['status' => (int) $order->status, 'simulated' => true, 'notice' => '测试模式，未实付'];
        }
        try {
            $paid = match ($code) {
                'stripe' => Http::withToken(self::secrets('stripe')['secret_key'])->timeout(10)
                    ->get('https://api.stripe.com/v1/checkout/sessions/' . $order->channel_trade_no)
                    ->json('payment_status') === 'paid',
                'paddle' => Http::withToken(self::secrets('paddle')['api_key'])->timeout(10)
                    ->get((self::settings()['paddle']['test_mode'] ? 'https://sandbox-api.paddle.com' : 'https://api.paddle.com')
                        . '/transactions/' . $order->channel_trade_no)->json('data.status') === 'completed',
                default => false,
            };
        } catch (\Throwable $e) {
            Log::warning('payment query failed', ['channel' => $code, 'error' => $e->getMessage()]);
            $paid = false;
        }
        if ($paid) BalanceService::creditRecharge($order->trade_no, (string) $order->channel_trade_no ?: null);
        $order->refresh();
        return ['status' => (int) $order->status, 'simulated' => false, 'notice' => null];
    }

    /** 退款（统一接口）：真实配置时调通道退款并登记扣回，模拟模式只报状态 */
    public static function refund(string $code, RechargeOrder $order): array
    {
        if (!self::configured($code) || self::settings()[$code]['test_mode']) {
            return ['refunded' => false, 'simulated' => true, 'notice' => '测试模式，未实付，未执行退款'];
        }
        $ok = false;
        try {
            if ($code === 'stripe') {
                $session = Http::withToken(self::secrets('stripe')['secret_key'])->timeout(10)
                    ->get('https://api.stripe.com/v1/checkout/sessions/' . $order->channel_trade_no)->json();
                $intent = $session['payment_intent'] ?? null;
                $ok = $intent && Http::withToken(self::secrets('stripe')['secret_key'])->asForm()->timeout(15)
                    ->post('https://api.stripe.com/v1/refunds', ['payment_intent' => $intent])->successful();
            }
            // Paddle/Airwallex/QFPay/AsiaPay 退款走各自 adjustment/refund 接口，
            // 主体签约后按官方文档补齐；当前明确报错不假装成功。
            if (!$ok && $code !== 'stripe') {
                return ['refunded' => false, 'simulated' => false, 'notice' => self::CHANNELS[$code]['name'] . ' 退款接口待签约后联调'];
            }
        } catch (\Throwable $e) {
            Log::warning('payment refund failed', ['channel' => $code, 'error' => $e->getMessage()]);
        }
        if ($ok) BalanceService::markRefunded($order->trade_no);
        return ['refunded' => $ok, 'simulated' => false, 'notice' => $ok ? null : '退款请求失败'];
    }

    /** 对账汇总（统一接口）：按通道/币种分笔数与金额 */
    public static function reconciliation(int $fromTs, int $toTs): array
    {
        $query = RechargeOrder::where('status', RechargeOrder::STATUS_PAID)
            ->whereBetween('paid_at', [$fromTs, $toTs]);
        $rows = [];
        foreach ($query->get() as $order) {
            $key = ($order->channel ?? 'kepay') . '|' . strtoupper((string) ($order->currency ?? 'CNY'));
            $rows[$key] ??= ['channel' => $order->channel ?? 'kepay',
                'currency' => strtoupper((string) ($order->currency ?? 'CNY')),
                'count' => 0, 'cny_cents' => 0, 'pay_cents' => 0];
            $rows[$key]['count']++;
            $rows[$key]['cny_cents'] += (int) $order->amount;
            $rows[$key]['pay_cents'] += (int) ($order->pay_amount_cents ?? $order->amount);
        }
        return array_values($rows);
    }
}
