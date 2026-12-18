<?php

namespace Tests\Unit\Services;

use App\Services\ClashDnsHardening;
use PHPUnit\Framework\TestCase;
use Symfony\Component\Yaml\Yaml;

// Foreign policy/fallback resolvers must be dialed through the main
// group (direct from the mainland they time out); domestic
// resolution stays direct so CN apps keep domestic CDN answers.
class ClashDnsHardeningTest extends TestCase
{
    private function templateConfig(): array
    {
        $config = Yaml::parseFile(__DIR__ . '/../../../resources/rules/default.clash.yaml');
        // Simulate a pre-fix database template: strip the fragments
        // and the extra nameserver sections the file now carries.
        foreach ($config['dns']['nameserver-policy'] as $domain => $server) {
            $config['dns']['nameserver-policy'][$domain] = strstr($server, '#', true);
        }
        $config['dns']['fallback'] = array_map(
            fn ($server) => strstr($server, '#', true),
            $config['dns']['fallback']
        );
        unset(
            $config['dns']['proxy-server-nameserver'],
            $config['dns']['direct-nameserver'],
            $config['dns']['direct-nameserver-follow-policy'],
            $config['dns']['fallback-lazy-query']
        );
        array_splice($config['rules'], 30, 0, ['IP-CIDR,198.18.0.0/16,DIRECT,no-resolve']);

        return $config;
    }

    public function test_foreign_resolvers_go_through_main_group(): void
    {
        $config = ClashDnsHardening::apply($this->templateConfig(), 'OpenHubs');

        $this->assertSame(
            'https://dns.cloudflare.com/dns-query#OpenHubs',
            $config['dns']['nameserver-policy']['+.google.com']
        );
        $this->assertSame([
            'https://dns.cloudflare.com/dns-query#OpenHubs',
            'https://dns.google/dns-query#OpenHubs',
            'tls://1.1.1.1:853#OpenHubs',
            'tls://8.8.8.8:853#OpenHubs',
        ], $config['dns']['fallback']);
        $this->assertTrue($config['dns']['fallback-lazy-query']);
        $this->assertSame(
            ['https://doh.pub/dns-query', 'https://dns.alidns.com/dns-query'],
            $config['dns']['proxy-server-nameserver']
        );
        $this->assertSame(
            $config['dns']['proxy-server-nameserver'],
            $config['dns']['direct-nameserver']
        );
        $this->assertFalse($config['dns']['direct-nameserver-follow-policy']);
        // Domestic main nameservers are never proxied.
        foreach ($config['dns']['nameserver'] as $server) {
            $this->assertStringNotContainsString('#', $server);
        }
        $this->assertNotContains(
            'IP-CIDR,198.18.0.0/16,DIRECT,no-resolve',
            $config['rules']
        );
        // Smart routing tail is untouched.
        $this->assertSame(
            ['GEOSITE,CN,DIRECT', 'GEOIP,CN,DIRECT,no-resolve', 'MATCH,$app_name'],
            array_slice($config['rules'], -3)
        );
    }

    public function test_idempotent_and_domestic_policy_untouched(): void
    {
        $config = $this->templateConfig();
        $config['dns']['nameserver-policy']['+.example.cn'] = 'https://doh.pub/dns-query';
        $once = ClashDnsHardening::apply($config, 'OpenHubs');
        $twice = ClashDnsHardening::apply($once, 'OpenHubs');

        $this->assertSame($once, $twice);
        $this->assertSame(
            'https://doh.pub/dns-query',
            $twice['dns']['nameserver-policy']['+.example.cn']
        );
    }

    public function test_no_fragment_without_match_group(): void
    {
        $config = $this->templateConfig();
        $config['rules'] = ['MATCH,DIRECT'];
        $applied = ClashDnsHardening::apply($config, 'OpenHubs');

        $this->assertSame(
            'https://dns.cloudflare.com/dns-query',
            $applied['dns']['nameserver-policy']['+.google.com']
        );
    }
}
