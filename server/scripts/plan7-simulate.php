<?php
/** 方案七模拟验证（无 Laravel 环境可跑）：验签/汇率/折算/协议，未实付。 */
$root = dirname(__DIR__);
require $root . '/app/Services/Billing/PricingService.php';
require $root . '/app/Services/Billing/AnnualFeeConversionService.php';
require $root . '/app/Services/EntityService.php';
require $root . '/app/Services/LegalTextService.php';
// PaymentChannelService 依赖 Eloquent 模型类型提示，独立脚本只验纯函数部分需桩类
if (!class_exists('Illuminate\\Database\\Eloquent\\Model')) {
    eval('namespace Illuminate\\Database\\Eloquent; class Model { public $attributes = []; public function __set($k,$v){$this->attributes[$k]=$v;} public function __get($k){return $this->attributes[$k]??null;} public function __isset($k){return isset($this->attributes[$k]);} }');
}
require $root . '/app/Models/RechargeOrder.php';
require $root . '/app/Services/Payment/PaymentChannelService.php';

use App\Models\RechargeOrder;
use App\Services\Billing\AnnualFeeConversionService;
use App\Services\LegalTextService;
use App\Services\Payment\PaymentChannelService;

$fail = 0;
$check = function (string $name, bool $ok) use (&$fail) {
    echo ($ok ? 'PASS' : 'FAIL') . " $name\n"; if (!$ok) $fail++;
};
$order = new RechargeOrder();
$order->trade_no = 'SIM-PLAN7-1'; $order->amount = 10000; $order->currency = 'HKD';
$order->pay_amount_cents = PaymentChannelService::cnyToPayCents(10000, 'HKD');
foreach (['stripe', 'paddle', 'airwallex', 'qfpay', 'asiapay'] as $code) {
    foreach (['paid', 'refund', 'dispute'] as $event) {
        $sim = PaymentChannelService::simulateWebhook($code, $order, $event);
        $v = PaymentChannelService::verifyWebhook($code, $sim['raw_body'], $sim['headers'], 'simulated-test-secret');
        $check("$code/$event 模拟回调验签", $v !== null && $v['event'] === $event && $v['trade_no'] === 'SIM-PLAN7-1');
        $check("$code/$event 篡改拒绝", PaymentChannelService::verifyWebhook($code, $sim['raw_body'] . 'x', $sim['headers'], 'simulated-test-secret') === null);
    }
}
$check('汇率 ¥0.35→HK$0.39分向上取整', PaymentChannelService::cnyToPayCents(35, 'HKD') === 39);
$check('年费整年折算', AnnualFeeConversionService::creditCents(time() + 365 * 86400, time(), 59900) === 59900);
$doc = LegalTextService::document('terms', 'zh-Hant');
$check('协议繁体+香港法+品牌占位', $doc && str_contains($doc['body'], '香港法律') && str_contains($doc['body'], 'BestHubs'));
echo $fail === 0 ? "ALL PASS（模拟验证，未实付）\n" : "FAILURES: $fail\n";
exit($fail === 0 ? 0 : 1);
