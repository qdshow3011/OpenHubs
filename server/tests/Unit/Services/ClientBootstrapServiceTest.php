<?php

namespace Tests\Unit\Services;

use App\Services\ClientBootstrapService;
use PHPUnit\Framework\TestCase;

class ClientBootstrapServiceTest extends TestCase
{
    public function test_account_status_messages(): void
    {
        // v0.2.2 状态只看余额/试用/停用，不再有 expired/no_plan
        $this->assertStringContainsString('按量扣费', ClientBootstrapService::statusMessage('active'));
        $this->assertStringContainsString('充值', ClientBootstrapService::statusMessage('insufficient_balance'));
        $this->assertStringContainsString('停用', ClientBootstrapService::statusMessage('banned'));
    }

    public function test_region_parsing_prefers_field_then_tag_then_name(): void
    {
        $this->assertSame('SG', ClientBootstrapService::parseRegion('SG', ['region:JP'], '香港 01'));
        $this->assertSame('JP', ClientBootstrapService::parseRegion(null, ['region:JP'], '香港 01'));
        $this->assertSame('HK', ClientBootstrapService::parseRegion(null, [], '香港 01'));
        $this->assertSame('US', ClientBootstrapService::parseRegion(null, ['US West'], 'Node 1'));
        // Short codes must stand alone.
        $this->assertNull(ClientBootstrapService::parseRegion(null, [], 'BUSINESS Node'));
        $this->assertNull(ClientBootstrapService::parseRegion(null, [], 'Node 1'));
    }
}
