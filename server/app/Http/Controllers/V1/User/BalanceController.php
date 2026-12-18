<?php
namespace App\Http\Controllers\V1\User;
use App\Http\Controllers\Controller;
use App\Models\BalanceLog;
use App\Models\Payment;
use App\Models\RechargeOrder;
use App\Models\User;
use App\Services\PaymentService;
use App\Utils\Helper;
use Illuminate\Http\Request;
class BalanceController extends Controller {

    // 扫码类支付（type=0，如支付宝当面付）附带二维码 SVG（base64），网页端直接展示；
    // data 保持原二维码链接不变，客户端不受影响。
    private function payResponse(array $result, string $tradeNo) {
        $payload = ['type' => $result['type'], 'data' => $result['data'], 'trade_no' => $tradeNo];
        if ((int)$result['type'] === 0 && is_string($result['data']) && $result['data'] !== '') {
            try {
                $renderer = new \BaconQrCode\Renderer\ImageRenderer(
                    new \BaconQrCode\Renderer\RendererStyle\RendererStyle(440),
                    new \BaconQrCode\Renderer\Image\SvgImageBackEnd()
                );
                $svg = (new \BaconQrCode\Writer($renderer))->writeString($result['data']);
                $payload['qr_svg'] = base64_encode($svg);
            } catch (\Throwable $e) {
                // 二维码生成失败不阻断支付，网页端回退展示链接文本
            }
        }
        return response($payload);
    }
    /** 充值支付方式：既有支付方式 + 方案七多通道（Stripe 主/Paddle 备选等，后台开关排序） */
    public function paymentMethods() {
        $methods = Payment::select([
            'id', 'name', 'payment', 'icon', 'handling_fee_fixed', 'handling_fee_percent'
        ])->where('enable', 1)->orderBy('sort', 'ASC')->get();
        return $this->success([
            'methods' => $methods,
            'channels' => \App\Services\Payment\PaymentChannelService::publicChannels(),
            'entity' => \App\Services\EntityService::info(),
            'pricing' => \App\Services\Billing\PricingService::all(),
        ]);
    }
    public function info(Request $request) {
        $user = User::findOrFail($request->user()->id);
        $page = max(1, (int)$request->input('page', 1));
        $perPage = min(50, max(1, (int)$request->input('per_page', 50)));
        $query = BalanceLog::where('user_id', $user->id);
        $total = (clone $query)->count();
        $logs = $query->orderByDesc('id')->forPage($page, $perPage)->get()
            ->map(fn($l) => [
                'id' => $l->id, 'amount' => (int)$l->amount, 'balance_after' => (int)$l->balance_after,
                'type' => $l->type, 'type_label' => \App\Services\Billing\WalletService::typeLabel($l->type),
                'source_label' => \App\Services\Billing\WalletService::typeLabel($l->type),
                'trade_no' => $l->trade_no, 'remark' => $l->remark,
                'created_at' => $l->created_at ? (is_numeric($l->created_at) ? (int)$l->created_at : $l->created_at->timestamp) : null,
            ]);
        $stats = [
            'total_recharge' => (int)BalanceLog::where('user_id', $user->id)->where('type', 'recharge')->where('amount', '>', 0)->sum('amount'),
            'total_spend' => (int)abs(BalanceLog::where('user_id', $user->id)->where('amount', '<', 0)->sum('amount')),
        ];
        return $this->success(['balance' => (int)$user->balance, 'logs' => $logs, 'logs_total' => $total,
            'page' => $page, 'per_page' => $perPage, 'stats' => $stats,
            'billing_mode' => \App\Services\Billing\PricingService::get('billing_mode'),
            'entity' => \App\Services\EntityService::info(),
            'channels' => \App\Services\Payment\PaymentChannelService::publicChannels(),
            'pricing' => \App\Services\Billing\PricingService::all(),
            'trial' => \App\Services\Billing\TrialService::statusArray($user),
            'annual_fee' => \App\Services\Billing\AnnualFeeService::statusArray($user),
            'warn_level' => \App\Services\Billing\WalletService::warnLevel($user),
            'today_spend' => \App\Services\Billing\WalletService::todaySpend($user->id)]);
    }
    public function rechargeOrders(Request $request) {
        $page = max(1, (int)$request->input('page', 1));
        $perPage = min(50, max(1, (int)$request->input('per_page', 10)));
        $query = RechargeOrder::where('user_id', $request->user()->id);
        $total = (clone $query)->count();
        $payments = Payment::pluck('name', 'id');
        $entity = \App\Services\EntityService::info();
        $orders = $query->orderByDesc('id')->forPage($page, $perPage)->get()->map(fn($o) => [
            'trade_no' => $o->trade_no, 'amount' => (int)$o->amount, 'status' => (int)$o->status,
            // 收据抬头（方案七第2项）：境外主体，未就绪只露品牌
            'receipt_issuer' => $entity['display_name'],
            'channel' => $o->channel ?? null, 'currency' => $o->currency ?? 'CNY',
            'pay_amount_cents' => $o->pay_amount_cents ?? null, 'fx_rate' => $o->fx_rate ?? null,
            'payment_id' => $o->payment_id, 'payment_name' => $payments[$o->payment_id] ?? null,
            'paid_at' => $o->paid_at ? (int)$o->paid_at : null,
            'created_at' => $o->created_at ? (is_numeric($o->created_at) ? (int)$o->created_at : $o->created_at->timestamp) : null,
        ]);
        return $this->success(['orders' => $orders, 'total' => $total, 'page' => $page, 'per_page' => $perPage]);
    }
    public function continueRecharge(Request $request) {
        $order = RechargeOrder::where('trade_no', $request->input('trade_no'))
            ->where('user_id', $request->user()->id)->first();
        if (!$order) return $this->fail([400, __('Order does not exist')]);
        if ((int)$order->status !== RechargeOrder::STATUS_PENDING) return $this->fail([400, '该充值单已处理，不能继续支付']);
        $method = (int)$request->input('method', $order->payment_id);
        $payment = Payment::find($method);
        if (!$payment || !$payment->enable) return $this->fail([400, __('Payment method is not available')]);
        if ($order->payment_id !== $payment->id) { $order->payment_id = $payment->id; $order->save(); }
        $service = new PaymentService($payment->payment, $payment->id);
        $result = $service->pay(['trade_no' => $order->trade_no, 'total_amount' => $order->amount,
            'user_id' => $order->user_id, 'stripe_token' => null]);
        return $this->payResponse($result, $order->trade_no);
    }
    public function cancelRecharge(Request $request) {
        $order = RechargeOrder::where('trade_no', $request->input('trade_no'))
            ->where('user_id', $request->user()->id)->first();
        if (!$order) return $this->fail([400, __('Order does not exist')]);
        if ((int)$order->status !== RechargeOrder::STATUS_PENDING) return $this->fail([400, '该充值单已处理，不能取消']);
        $order->status = RechargeOrder::STATUS_CANCELLED;
        $order->save();
        return $this->success(true);
    }
    public function recharge(Request $request) {
        // 最低充值后台可调（默认 ¥100，方案 6.2）；档位 100/200/500/1000 亦可自定义
        $minCents = \App\Services\Billing\PricingService::isBalanceMode()
            ? (int) \App\Services\Billing\PricingService::get('recharge_min_cents') : 100;
        $request->validate([
            'amount' => 'required|integer|min:' . $minCents . '|max:10000000',
            'method' => 'nullable|integer',
            'channel' => 'nullable|string|max:24',
            'currency' => 'nullable|string|max:8',
        ]);
        // 方案七多通道下单：channel=stripe/paddle/airwallex/qfpay/asiapay，币种 HKD/USD，
        // 入账折算人民币余额；测试模式模拟结账明示未实付。
        if ($request->input('channel')) {
            $order = RechargeOrder::create([
                'user_id' => $request->user()->id,
                'trade_no' => Helper::generateOrderNo(),
                'amount' => (int)$request->input('amount'),
                'payment_id' => null,
                'status' => RechargeOrder::STATUS_PENDING,
            ]);
            try {
                $result = \App\Services\Payment\PaymentChannelService::createCheckout(
                    $order, (string)$request->input('channel'),
                    strtoupper((string)$request->input('currency', 'HKD')),
                    source_base_url('/dashboard#/recharge'));
            } catch (\InvalidArgumentException | \RuntimeException $e) {
                $order->status = RechargeOrder::STATUS_CANCELLED; $order->save();
                return $this->fail([400, $e->getMessage()]);
            }
            return response(['type' => $result['type'], 'data' => $result['data'],
                'trade_no' => $order->trade_no, 'channel' => $result['channel'],
                'currency' => $result['currency'], 'pay_amount_cents' => $result['pay_amount_cents'],
                'fx_rate' => $result['fx_rate'], 'simulated' => $result['simulated'],
                'notice' => $result['notice']]);
        }
        $payment = Payment::find($request->input('method'));
        if (!$payment || !$payment->enable) return $this->fail([400, __('Payment method is not available')]);
        $order = RechargeOrder::create([
            'user_id' => $request->user()->id,
            'trade_no' => Helper::generateOrderNo(),
            'amount' => (int)$request->input('amount'),
            'payment_id' => $payment->id,
            'status' => RechargeOrder::STATUS_PENDING,
        ]);
        $service = new PaymentService($payment->payment, $payment->id);
        $result = $service->pay([
            'trade_no' => $order->trade_no,
            'total_amount' => $order->amount,
            'user_id' => $order->user_id,
            'stripe_token' => null,
            // 充值回跳到注入页“我的充值”，用 /dashboard#/recharge 形态，
            // 这样回跳参数（trade_status/out_trade_no）落在 hash 查询串里，
            // 个人中心壳页面可解析确认到账；不要用旧的 /#/order/ 形态。
            'return_url' => source_base_url('/dashboard#/recharge'),
        ]);
        return $this->payResponse($result, $order->trade_no);
    }
    public function check(Request $request) {
        $order = RechargeOrder::where('trade_no', $request->input('trade_no'))
            ->where('user_id', $request->user()->id)->first();
        if (!$order) return $this->fail([400, __('Order does not exist')]);
        // 待支付单：主动触发 KEpay 查单补记。之前只读本地状态，支付宝异步通知/
        // 同步回跳一旦验签失败就永远是待支付——2026-12-11 两笔已付款 1 元单因此
        // 始终不入账（根因为 KEpay 存的“支付宝公钥”是应用公钥，验签永败）。
        // KEpay 侧查单成功会直接回调入账；这里 60 秒内同一单只触发一次，避免轮询打爆支付宝。
        if ((int)$order->status === RechargeOrder::STATUS_PENDING) {
            if (!empty($order->channel) && $order->channel !== 'kepay') {
                \App\Services\Payment\PaymentChannelService::query($order->channel, $order);
            } else {
                $this->syncRechargeFromKepay($order);
            }
            $order->refresh();
        }
        return $this->success((int)$order->status);
    }

    private function syncRechargeFromKepay(RechargeOrder $order): void {
        try {
            $payment = Payment::find($order->payment_id);
            if (!$payment || $payment->payment !== 'EPay' || !$payment->enable) return;
            $config = $payment->makeVisible('config')->config ?? [];
            if (!is_array($config) || empty($config['url']) || empty($config['pid']) || empty($config['key'])) return;
            $cacheKey = 'kepay_sync_' . $order->id;
            try {
                if (\Illuminate\Support\Facades\Cache::has($cacheKey)) return;
                \Illuminate\Support\Facades\Cache::put($cacheKey, 1, 60);
            } catch (\Throwable) {
                // 缓存不可用时仍尝试一次同步，不阻断
            }
            $params = ['pid' => (string)$config['pid'], 'act' => 'sync', 'out_trade_no' => $order->trade_no];
            $signParams = $params;
            ksort($signParams, SORT_STRING);
            $parts = [];
            foreach ($signParams as $k => $v) {
                if ($v === '' || $v === null) continue;
                $parts[] = $k . '=' . $v;
            }
            $params['sign'] = md5(implode('&', $parts) . (string)$config['key']);
            $params['sign_type'] = 'MD5';
            $url = rtrim((string)$config['url'], '/') . '/api.php?' . http_build_query($params);
            $ch = curl_init($url);
            curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 10, CURLOPT_FOLLOWLOCATION => false]);
            curl_exec($ch);
            curl_close($ch);
        } catch (\Throwable) {
            // 同步失败不抛错：页面轮询/下次打开会再试，状态仍以本地库为准
        }
    }

    /** 统一账单（方案 6.4）：type=traffic/token/recharge/invite/all */
    public function bill(Request $request) {
        $result = \App\Services\Billing\WalletService::bill(
            $request->user()->id,
            $request->input('type'),
            max(1, (int)$request->input('page', 1)),
            min(100, max(1, (int)$request->input('per_page', 50)))
        );
        $user = User::findOrFail($request->user()->id);
        $result['balance'] = (int)$user->balance;
        $result['today_spend'] = \App\Services\Billing\WalletService::todaySpend($user->id);
        return $this->success($result);
    }
    /** 价格参数（客户端/个人中心同步，方案第 7 节） */
    public function pricing(Request $request) {
        return $this->success(\App\Services\Billing\PricingService::all());
    }
    /** 余额预警阈值用户可调（方案 6.2） */
    public function setWarnThreshold(Request $request) {
        $request->validate(['warn_cents' => 'required|integer|min:0|max:1000000']);
        $user = User::findOrFail($request->user()->id);
        $user->balance_warn_cents = (int)$request->input('warn_cents');
        $user->save();
        return $this->success(['warn_cents' => $user->balance_warn_cents,
            'warn_level' => \App\Services\Billing\WalletService::warnLevel($user)]);
    }
}
