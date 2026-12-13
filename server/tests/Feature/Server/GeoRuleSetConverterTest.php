<?php

namespace Tests\Feature\Server;

use App\Services\GeoRuleSetConverter;
use Symfony\Component\Yaml\Yaml;
use Tests\TestCase;

// v0.2.0 clients get geo rules as per-category .mrs rule sets from
// the BestHubs mirror; older and third-party clients keep GEOSITE.
class GeoRuleSetConverterTest extends TestCase
{
    public function test_version_gate(): void
    {
        $this->assertTrue(GeoRuleSetConverter::supportsClient('shtong/0.2.0 flclash', '0.2.0'));
        $this->assertTrue(GeoRuleSetConverter::supportsClient('shtong/0.3.1 flclash', '0.3.1'));
        $this->assertFalse(GeoRuleSetConverter::supportsClient('shtong flclash', null));
        $this->assertFalse(GeoRuleSetConverter::supportsClient('shtong/0.1.20 flclash', '0.1.20'));
        $this->assertFalse(GeoRuleSetConverter::supportsClient('clash-verge/2.0.0', '2.0.0'));
    }

    public function test_default_template_converts_cn_rules(): void
    {
        $config = Yaml::parseFile(base_path('resources/rules/default.clash.yaml'));
        $converted = GeoRuleSetConverter::convert($config);

        $tail = array_slice($converted['rules'], -3);
        $this->assertSame([
            'RULE-SET,bh-geosite-cn,DIRECT',
            'RULE-SET,bh-geoip-cn,DIRECT,no-resolve',
            'MATCH,$app_name',
        ], $tail);
        foreach ($converted['rules'] as $rule) {
            $this->assertStringStartsNotWith('GEOSITE,', $rule);
            $this->assertStringStartsNotWith('GEOIP,', $rule);
        }
        $provider = $converted['rule-providers']['bh-geosite-cn'];
        $this->assertSame('https://aaa.getbesthubs.com/ruleset/geo/geosite/cn.mrs', $provider['url']);
        $this->assertSame('domain', $provider['behavior']);
        $this->assertSame('mrs', $provider['format']);
        $this->assertSame(172800, $provider['interval']);
        $this->assertSame('ipcidr', $converted['rule-providers']['bh-geoip-cn']['behavior']);
        $this->assertFalse($converted['dns']['fallback-filter']['geoip']);
    }

    public function test_logical_and_policy_conversion(): void
    {
        $config = [
            'rules' => [
                'AND,((GEOSITE,google),(NETWORK,UDP)),PROXY',
                'SRC-GEOIP,CN,DIRECT',
                'MATCH,PROXY',
            ],
            'dns' => [
                'nameserver-policy' => ['geosite:cn' => 'https://doh.pub/dns-query'],
            ],
        ];
        $converted = GeoRuleSetConverter::convert($config);
        $this->assertSame(
            'AND,((RULE-SET,bh-geosite-google),(NETWORK,UDP)),PROXY',
            $converted['rules'][0]
        );
        $this->assertCount(2, $converted['rules']);
        $this->assertArrayHasKey(
            'rule-set:bh-geosite-cn',
            $converted['dns']['nameserver-policy']
        );
    }
}
