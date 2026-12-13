<?php
namespace App\Http\Controllers\V1\User;
use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\Billing\AnnualFeeService;
use Illuminate\Http\Request;

/** 软件年费（方案四第17项）：状态/价格/订单查询，余额支付开通续费（一口价单一档位）。 */
class AnnualFeeController extends Controller {
    public function info(Request $request) {
        $user = User::findOrFail($request->user()->id);
        return $this->success([
            'annual_fee' => AnnualFeeService::statusArray($user),
            'balance_cents' => (int) $user->balance,
            'orders' => AnnualFeeService::ordersFor($user->id,
                max(1, (int) $request->input('page', 1)),
                min(50, max(1, (int) $request->input('per_page', 20)))),
        ]);
    }

    /**
     * 余额支付年费：一口价单一档位，无需选档（旧 plan 参数兼容忽略），
     * years=1-10；余额不足明确报错、不透支。
     */
    public function purchase(Request $request) {
        $request->validate([
            'plan' => 'nullable|string',
            'years' => 'nullable|integer|min:1|max:10',
        ]);
        try {
            $result = AnnualFeeService::purchaseWithBalance(
                $request->user()->id,
                (int) $request->input('years', 1));
        } catch (\InvalidArgumentException | \RuntimeException $e) {
            return $this->fail([400, $e->getMessage()]);
        }
        $order = $result['order'];
        return $this->success([
            'trade_no' => $order->trade_no,
            'plan' => $order->plan,
            'years' => (int) $order->years,
            'amount_cents' => (int) $order->amount_cents,
            'expires_after' => $order->expires_after ? (int) $order->expires_after : null,
            'balance_cents' => $result['balance_cents'],
            'annual_fee' => $result['annual_fee'],
        ]);
    }
}
