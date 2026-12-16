<?php
namespace Tests\Unit;

use App\Models\RechargeOrder;
use App\Services\Billing\AnnualFeeConversionService;
use App\Services\LegalTextService;
use App\Services\Payment\PaymentChannelService;
use PHPUnit\Framework\TestCase;

/** 方案七第1/4/6/7项：模拟回调验签、汇率折算、年费折算、协议占位（未实付）。 */
class Plan7PaymentChannelTest extends TestCase
{
    private function order(): RechargeOrder
    {
        $order = new RechargeOrder();
        $order->trade_no = 'TEST-PLAN7-1';
        $order->amount = 10000; // ¥100
        $order->currency = 'HKD';
        $order->pay_amount_cents = PaymentChannelService::cnyToPayCents(10000, 'HKD');
        return $order;
    }

    public function testSimulatedWebhooksVerifyForAllChannels(): void
    {
        foreach (['stripe', 'paddle', 'airwallex', 'qfpay', 'asiapay'] as $code) {
            foreach (['paid', 'refund', 'dispute'] as $event) {
                $sim = PaymentChannelService::simulateWebhook($code, $this->order(), $event);
                $secret = PaymentChannelService::secrets($code)['webhook_secret'] ?? 'simulated-test-secret';
                $verified = PaymentChannelService::verifyWebhook($code, $sim['raw_body'], $sim['headers'], $secret);
                $this->assertNotNull($verified, "$code/$event 模拟回调应验签通过");
                $this->assertSame($event, $verified['event']);
                $this->assertSame('TEST-PLAN7-1', $verified['trade_no']);
                // 篡改签名必须失败
                $bad = PaymentChannelService::verifyWebhook($code, $sim['raw_body'] . 'x', $sim['headers'], $secret);
                $this->assertNull($bad, "$code 篡改回调应验签失败");
            }
        }
    }

    public function testFxConversion(): void
    {
        // ¥0.35/GB ≈ HK$0.38/GB（默认汇率 0.92）
        $this->assertSame(39, PaymentChannelService::cnyToPayCents(35, 'HKD'));
        $this->assertSame(10000, PaymentChannelService::cnyToPayCents(10000, 'CNY'));
    }

    public function testAnnualFeeConversionProrated(): void
    {
        $now = 1700000000;
        $this->assertSame(59900, AnnualFeeConversionService::creditCents($now + 365 * 86400, $now, 59900));
        $this->assertSame(0, AnnualFeeConversionService::creditCents($now - 1, $now, 59900));
        $half = AnnualFeeConversionService::creditCents($now + 182 * 86400, $now, 59900);
        $this->assertGreaterThan(29000, $half);
        $this->assertLessThan(31000, $half);
    }

    public function testLegalPlaceholderBrandOnly(): void
    {
        $doc = LegalTextService::document('terms', 'zh-Hant');
        $this->assertNotNull($doc);
        $this->assertStringContainsString('BestHubs', $doc['body']);
        $this->assertStringContainsString('香港法律', $doc['body']);
    }
}
