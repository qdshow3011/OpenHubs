<?php
namespace App\Http\Controllers\V1\User;
use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\Billing\AnnualFeeService;
use Illuminate\Http\Request;

/** 历史年费（方案七第4项已停售）：仅状态/订单查询，存量权益走折算命令平移余额。 */
class AnnualFeeController extends Controller {
    public function info(Request $request) {
        $user = User::findOrFail($request->user()->id);
        return $this->success([
            'deprecated' => true,
            'notice' => '收费已返回余额充值制：VPN 流量 ¥0.35/GB×倍率、Token 按量扣余额；存量年费权益将折算余额。',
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
        // 方案七第4项：年费停售，不再接受新购/续费
        return $this->fail([410, '软件年费已停售，收费已返回余额充值制（流量 ¥0.35/GB×倍率、Token 按量扣余额）']);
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
