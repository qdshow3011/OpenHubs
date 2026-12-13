<?php

namespace Tests\Unit\Plugins;

use App\Exceptions\ApiException;
use PHPUnit\Framework\TestCase;
use Plugin\WechatPay\library\WechatPayCrypto;
use Plugin\WechatPay\Plugin;

require_once __DIR__ . '/../../../plugins-core/WechatPay/library/WechatPayCrypto.php';
require_once __DIR__ . '/../../../plugins-core/WechatPay/Plugin.php';

class WechatPayTest extends TestCase
{
    private string $privateKey = '';
    private string $publicKey = '';

    protected function setUp(): void
    {
        $key = openssl_pkey_new([
            'private_key_bits' => 2048,
            'private_key_type' => OPENSSL_KEYTYPE_RSA,
        ]);
        openssl_pkey_export($key, $this->privateKey);
        $this->publicKey = openssl_pkey_get_details($key)['key'];
    }

    public function test_builds_verifiable_authorization_signature(): void
    {
        $body = '{"appid":"wx-test","amount":{"total":100,"currency":"CNY"}}';
        $authorization = WechatPayCrypto::buildAuthorization(
            '1900000001',
            'SERIAL123',
            $this->privateKey,
            'POST',
            '/v3/pay/transactions/native',
            $body,
            1700000000,
            'nonce123'
        );

        $this->assertNotNull($authorization);
        $this->assertStringStartsWith('WECHATPAY2-SHA256-RSA2048 ', $authorization);
        preg_match('/signature="([^"]+)"/', $authorization, $matches);
        $message = WechatPayCrypto::buildRequestMessage(
            'POST',
            '/v3/pay/transactions/native',
            1700000000,
            'nonce123',
            $body
        );
        $this->assertSame(1, openssl_verify(
            $message,
            base64_decode($matches[1]),
            $this->publicKey,
            OPENSSL_ALGO_SHA256
        ));
    }

    public function test_verifies_callback_signature_and_rejects_stale_timestamp(): void
    {
        $timestamp = '1700000000';
        $nonce = 'callback-nonce';
        $body = '{"event_type":"TRANSACTION.SUCCESS"}';
        $signature = WechatPayCrypto::sign($timestamp . "\n" . $nonce . "\n" . $body . "\n", $this->privateKey);

        $this->assertTrue(WechatPayCrypto::verifyCallbackSignature(
            $timestamp,
            $nonce,
            $body,
            $signature,
            $this->publicKey,
            1700000100
        ));
        $this->assertFalse(WechatPayCrypto::verifyCallbackSignature(
            $timestamp,
            $nonce,
            $body,
            $signature,
            $this->publicKey,
            1700001000
        ));
        $this->assertFalse(WechatPayCrypto::verifyCallbackSignature(
            $timestamp,
            $nonce,
            $body . 'tampered',
            $signature,
            $this->publicKey,
            1700000100
        ));
    }

    public function test_decrypts_resource_and_validates_transaction(): void
    {
        $apiV3Key = str_repeat('a', 32);
        $transaction = [
            'appid' => 'wx-test',
            'mchid' => '1900000001',
            'out_trade_no' => 'ORDER123',
            'transaction_id' => '4200000001',
            'trade_state' => 'SUCCESS',
            'amount' => ['total' => 100, 'currency' => 'CNY'],
        ];
        $tag = '';
        $ciphertext = openssl_encrypt(
            json_encode($transaction),
            'aes-256-gcm',
            $apiV3Key,
            OPENSSL_RAW_DATA,
            '123456789012',
            $tag,
            'transaction'
        );
        $resource = [
            'algorithm' => 'AEAD_AES_256_GCM',
            'ciphertext' => base64_encode($ciphertext . $tag),
            'nonce' => '123456789012',
            'associated_data' => 'transaction',
        ];

        $decoded = WechatPayCrypto::decryptResource($resource, $apiV3Key);
        $this->assertSame($transaction, $decoded);
        $config = ['app_id' => 'wx-test', 'mch_id' => '1900000001'];
        $this->assertTrue(WechatPayCrypto::validateTransaction($decoded, $config, 100));
        $this->assertFalse(WechatPayCrypto::validateTransaction($decoded, $config, 101));

        $decoded['trade_state'] = 'NOTPAY';
        $this->assertFalse(WechatPayCrypto::validateTransaction($decoded, $config, 100));
    }

    public function test_missing_config_is_rejected(): void
    {
        $plugin = new Plugin('wechat_pay');
        $plugin->setConfig([]);
        $this->expectException(ApiException::class);
        $plugin->pay([
            'trade_no' => 'ORDER123',
            'total_amount' => 100,
            'notify_url' => 'https://example.com/notify',
        ]);
    }
}
