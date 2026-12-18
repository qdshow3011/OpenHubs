<?php

namespace App\Services;

/**
 * Keeps other apps working while the VPN is on, on the DNS side.
 *
 * The template points nameserver-policy (google/openai/...) and the
 * fallback at foreign DoH/DoT endpoints. Mihomo dials nameservers
 * direct unless the server carries a "#group" fragment, and direct
 * from the mainland those endpoints are blocked or time out (a
 * nameserver exchange gets 5s), so every real resolution that needs
 * them stalls or fails. The fragment routes the DNS connection
 * itself through the main group; the domestic main nameservers stay
 * direct, so domestic resolution and its CDN answers are unchanged.
 *
 * This runs on the generated config rather than only in the template
 * file because the live template is stored in the database
 * (SubscribeTemplate) and can drift from resources/rules.
 */
class ClashDnsHardening
{
    /** Foreign resolvers that must not be dialed direct. */
    private const BLOCKED_DIRECT_HOSTS = [
        'dns.cloudflare.com',
        'cloudflare-dns.com',
        'dns.google',
        'dns.quad9.net',
        '1.1.1.1',
        '1.0.0.1',
        '8.8.8.8',
        '8.8.4.4',
        '9.9.9.9',
    ];

    private const DOMESTIC_SERVERS = [
        'https://doh.pub/dns-query',
        'https://dns.alidns.com/dns-query',
    ];

    /**
     * @param  array  $config  ClashMeta config before YAML dump; group
     *                         names may still carry the $app_name
     *                         placeholder.
     * @param  string  $appName  Replacement for $app_name.
     */
    public static function apply(array $config, string $appName): array
    {
        if (isset($config['rules']) && is_array($config['rules'])) {
            $config['rules'] = self::withoutFakeIpDirectRule(
                $config['rules'],
                $config['dns']['fake-ip-range'] ?? null
            );
        }
        if (!isset($config['dns']) || !is_array($config['dns'])) {
            return $config;
        }
        $dns = $config['dns'];

        // Node domains and DIRECT dials resolve through the domestic
        // pair alone instead of waiting on the foreign fallback when
        // the main answer is empty or private.
        if (empty($dns['proxy-server-nameserver'])) {
            $dns['proxy-server-nameserver'] = self::DOMESTIC_SERVERS;
        }
        if (empty($dns['direct-nameserver'])) {
            $dns['direct-nameserver'] = self::DOMESTIC_SERVERS;
            $dns['direct-nameserver-follow-policy'] = false;
        }
        if (!empty($dns['fallback'])) {
            // Without lazy query every resolution also fires the
            // foreign fallback through the node, for an answer that
            // is thrown away whenever the domestic answer is usable.
            $dns['fallback-lazy-query'] = true;
        }

        $group = self::matchGroup($config, $appName);
        if ($group !== null) {
            if (isset($dns['nameserver-policy']) && is_array($dns['nameserver-policy'])) {
                foreach ($dns['nameserver-policy'] as $domain => $servers) {
                    $dns['nameserver-policy'][$domain] = self::proxied($servers, $group);
                }
            }
            if (isset($dns['fallback'])) {
                $dns['fallback'] = self::proxied($dns['fallback'], $group);
            }
        }
        $config['dns'] = $dns;

        return $config;
    }

    /** The group MATCH sends traffic to, if it exists as a group. */
    private static function matchGroup(array $config, string $appName): ?string
    {
        $target = null;
        foreach ($config['rules'] ?? [] as $rule) {
            if (is_string($rule) && str_starts_with(strtoupper(trim($rule)), 'MATCH,')) {
                $target = trim(substr(trim($rule), strlen('MATCH,')));
            }
        }
        if ($target === null || $target === '') {
            return null;
        }
        $target = str_replace('$app_name', $appName, $target);
        if (in_array(strtoupper($target), ['DIRECT', 'REJECT'], true)
            || str_contains($target, '#') || str_contains($target, ',')) {
            return null;
        }
        foreach ($config['proxy-groups'] ?? [] as $group) {
            if (!is_array($group) || !isset($group['name'])) {
                continue;
            }
            if (str_replace('$app_name', $appName, (string) $group['name']) === $target) {
                return $target;
            }
        }

        return null;
    }

    private static function proxied(mixed $servers, string $group): mixed
    {
        $fix = function (mixed $server) use ($group) {
            if (!is_string($server) || str_contains($server, '#')) {
                return $server;
            }
            $host = self::serverHost($server);

            return $host !== null && in_array($host, self::BLOCKED_DIRECT_HOSTS, true)
                ? $server . '#' . $group
                : $server;
        };
        if (is_array($servers)) {
            return array_map($fix, $servers);
        }

        return $fix($servers);
    }

    private static function serverHost(string $server): ?string
    {
        $url = str_contains($server, '://') ? $server : 'udp://' . $server;
        $host = parse_url($url, PHP_URL_HOST);

        return is_string($host) && $host !== '' ? strtolower($host) : null;
    }

    /**
     * The fake-ip range must never be a DIRECT rule: a connection to
     * a fake address is matched by its restored domain, and one whose
     * mapping is gone fails in the core either way.
     */
    private static function withoutFakeIpDirectRule(array $rules, mixed $fakeIpRange): array
    {
        $range = is_string($fakeIpRange) && trim($fakeIpRange) !== ''
            ? trim($fakeIpRange)
            : '198.18.0.1/16';
        if (!preg_match('#^(\d+\.\d+\.\d+\.\d+)/(\d+)$#', $range, $m)) {
            return $rules;
        }
        $prefix = (int) $m[2];
        if ($prefix < 0 || $prefix > 32) {
            return $rules;
        }
        $mask = $prefix === 0 ? 0 : (0xFFFFFFFF << (32 - $prefix)) & 0xFFFFFFFF;
        $cidr = long2ip(ip2long($m[1]) & $mask) . '/' . $prefix;

        return array_values(array_filter($rules, function ($rule) use ($cidr) {
            if (!is_string($rule)) {
                return true;
            }
            $normalized = strtoupper(trim($rule));

            return $normalized !== 'IP-CIDR,' . $cidr . ',DIRECT,NO-RESOLVE'
                && $normalized !== 'IP-CIDR,' . $cidr . ',DIRECT';
        }));
    }
}
