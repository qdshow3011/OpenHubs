<?php

namespace App\Services;

// Converts GEOSITE/GEOIP rules in a ClashMeta subscription config to
// per-category .mrs RULE-SET providers served from the BestHubs
// mirror of MetaCubeX/meta-rules-dat. Building a GEOSITE matcher
// parses the whole GEOSITE.dat, which never finishes inside the iOS
// packet tunnel extension's memory limit; a single-category .mrs
// loads only what the config references. Only clients that declare
// shtong >= 0.2.0 get the converted config; older clients and
// third-party Clash clients keep the original geo rules (the iOS
// 0.1.20 core strips them locally as its fallback).
class GeoRuleSetConverter
{
    public const MIRROR_BASE = 'https://aaa.getbesthubs.com/ruleset';
    public const INTERVAL_SECONDS = 172800;
    public const MIN_CLIENT_VERSION = '0.2.0';

    public static function supportsClient(?string $userAgent, ?string $clientVersion): bool
    {
        if (!$userAgent || !str_contains(strtolower($userAgent), 'shtong/')) {
            return false;
        }
        return $clientVersion !== null
            && version_compare($clientVersion, self::MIN_CLIENT_VERSION, '>=');
    }

    public static function convert(array $config): array
    {
        $providers = is_array($config['rule-providers'] ?? null)
            ? $config['rule-providers']
            : [];

        $register = function (string $kind, string $category) use (&$providers): ?string {
            $category = strtolower(trim($category));
            if (!preg_match('/^[a-z0-9][a-z0-9@!_-]*$/', $category)) {
                return null;
            }
            $name = 'bh-' . $kind . '-'
                . str_replace(['@', '!'], ['-', 'not-'], $category);
            if (!isset($providers[$name])) {
                $providers[$name] = [
                    'type' => 'http',
                    'behavior' => $kind === 'geoip' ? 'ipcidr' : 'domain',
                    'format' => 'mrs',
                    'interval' => self::INTERVAL_SECONDS,
                    'path' => "./ruleset/{$kind}-{$category}.mrs",
                    'url' => self::MIRROR_BASE . "/geo/{$kind}/{$category}.mrs",
                    'proxy' => 'DIRECT',
                ];
            }
            return $name;
        };

        $convertRules = function (array $rules) use ($register): array {
            $kept = [];
            foreach ($rules as $rule) {
                if (!is_string($rule)) {
                    $kept[] = $rule;
                    continue;
                }
                $converted = self::convertRule($rule, $register);
                if ($converted !== null) {
                    $kept[] = $converted;
                }
            }
            return $kept;
        };

        if (is_array($config['rules'] ?? null)) {
            $config['rules'] = $convertRules($config['rules']);
        }
        if (is_array($config['sub-rules'] ?? null)) {
            foreach ($config['sub-rules'] as $name => $rules) {
                if (is_array($rules)) {
                    $config['sub-rules'][$name] = $convertRules($rules);
                }
            }
        }

        foreach (['nameserver-policy', 'proxy-server-nameserver-policy'] as $key) {
            if (!is_array($config['dns'][$key] ?? null)) {
                continue;
            }
            $policy = [];
            foreach ($config['dns'][$key] as $domain => $servers) {
                if (is_string($domain)
                    && str_starts_with(strtolower($domain), 'geosite:')) {
                    $name = $register('geosite', substr($domain, 8));
                    if ($name !== null) {
                        $policy['rule-set:' . $name] = $servers;
                    }
                    continue;
                }
                $policy[$domain] = $servers;
            }
            $config['dns'][$key] = $policy;
        }
        if (isset($config['dns']['fallback-filter'])) {
            $config['dns']['fallback-filter']['geoip'] = false;
            unset($config['dns']['fallback-filter']['geosite']);
        }
        $config['geodata-mode'] = false;
        $config['geo-auto-update'] = false;
        if ($providers !== []) {
            $config['rule-providers'] = $providers;
        }
        return $config;
    }

    private static function convertRule(string $rule, callable $register): ?string
    {
        $parts = explode(',', $rule);
        $kind = strtoupper(trim($parts[0] ?? ''));
        if ($kind === 'GEOSITE' || $kind === 'GEOIP') {
            if (count($parts) < 3) {
                return null;
            }
            $name = $register(strtolower($kind), $parts[1]);
            if ($name === null) {
                return null;
            }
            $parts[0] = 'RULE-SET';
            $parts[1] = $name;
            return implode(',', $parts);
        }
        if (in_array($kind, ['SRC-GEOIP', 'IP-ASN', 'SRC-IP-ASN'], true)) {
            return null;
        }
        if (in_array($kind, ['AND', 'OR', 'NOT'], true)) {
            $failed = false;
            $converted = preg_replace_callback(
                '/\((GEOSITE|GEOIP),([^),]+)\)/i',
                function (array $m) use ($register, &$failed): string {
                    $name = $register(strtolower($m[1]), $m[2]);
                    if ($name === null) {
                        $failed = true;
                        return $m[0];
                    }
                    return '(RULE-SET,' . $name . ')';
                },
                $rule
            );
            $upper = strtoupper($converted);
            if ($failed || str_contains($upper, 'SRC-GEOIP')
                || str_contains($upper, 'IP-ASN')) {
                return null;
            }
            return $converted;
        }
        return $rule;
    }
}
