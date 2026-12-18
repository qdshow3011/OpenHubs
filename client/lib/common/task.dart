import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shtong/common/common.dart';
import 'package:shtong/common/mitm_module.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/models/models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';

Future<T> decodeJSONTask<T>(String data) async {
  return compute<String, T>(_decodeJSON, data);
}

Future<T> _decodeJSON<T>(String content) async {
  return json.decode(content);
}

Future<String> encodeYamlTask<T>(T data) async {
  return compute<T, String>(_encodeYaml, data);
}

Future<String> _encodeYaml<T>(T content) async {
  return yaml.encode(content);
}

/// Throws [FormatException] when the file is not UTF-8.
Future<String?> readTextFileTask(String path) {
  return compute(_readTextFile, path);
}

String? _readTextFile(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    return null;
  }
  return utf8.decode(file.readAsBytesSync());
}

Future<List<Group>> toGroupsTask(ComputeGroupsState data) async {
  return compute<ComputeGroupsState, List<Group>>(buildGroups, data);
}

@visibleForTesting
Future<List<Group>> buildGroups(ComputeGroupsState state) async {
  final proxiesData = state.proxiesData;
  final all = proxiesData.all;
  final sortType = state.sortType;
  final delayMap = state.delayMap;
  final selectedMap = state.selectedMap;
  final defaultTestUrl = state.defaultTestUrl;
  final proxies = proxiesData.proxies;
  if (proxies.isEmpty) return [];
  final groups = <Group>[];
  for (final groupName in all) {
    final raw = proxies[groupName];
    if (raw is! Map) continue;
    if (!GroupTypeExtension.valueList.contains(raw['type'])) continue;
    final memberNames = raw['all'];
    final group = Map<String, dynamic>.from(raw);
    group['all'] = memberNames is List
        ? memberNames.map((name) => proxies[name]).nonNulls.toList()
        : const [];
    groups.add(Group.fromJson(group));
  }
  return computeSort(
    groups: groups,
    sortType: sortType,
    delayMap: delayMap,
    selectedMap: selectedMap,
    defaultTestUrl: defaultTestUrl,
  );
}

Future<ClashConfig> clashConfigTask(Map<String, dynamic> data) async {
  return compute<Map<String, dynamic>, ClashConfig>(_buildClashConfig, data);
}

ClashConfig _buildClashConfig(Map<String, dynamic> configMap) {
  return ClashConfig.fromJson(configMap);
}

typedef ConfigCounts = ({int groups, int proxies, int rules});

typedef RealProfile = ({String yaml, String md5, ConfigCounts counts});

/// Counts what the Core was handed, not what the profile file declares.
ConfigCounts configCountsOf(Map<Object?, Object?> config) {
  int lengthOf(Object? value) => value is List ? value.length : 0;
  return (
    groups: lengthOf(config['proxy-groups']),
    proxies: lengthOf(config['proxies']),
    rules: lengthOf(config['rules']),
  );
}

String? lastMatchTarget(List<String> rules) =>
    matchTargetOf(rules.map(Rule.parse));

String? matchTargetOf(Iterable<Rule> rules) {
  for (final rule in rules.toList().reversed) {
    if (rule.ruleAction == RuleAction.MATCH) {
      final target = rule.ruleTarget;
      if (target != null && target.isNotEmpty) {
        return target;
      }
    }
  }
  return null;
}

Set<String> outboundNamesOf(Map<dynamic, dynamic> config) => {
  for (final key in const ['proxies', 'proxy-groups'])
    if (config[key] case final List<dynamic> items)
      for (final item in items)
        if (item case {'name': final String name}) name,
};

/// mihomo sends DIRECT what no rule matches, MATCH included.
String Function(String exit) exitTargetResolver({
  required Map<String, String> targets,
  required Set<String> outbounds,
  required String? fallback,
}) {
  bool usable(String? target) =>
      target != null &&
      (RuleTarget.ruleTargets.contains(target) || outbounds.contains(target));
  return (exit) {
    final mapped = targets[exit];
    if (usable(mapped)) {
      return mapped!;
    }
    if (outbounds.contains(exit)) {
      return exit;
    }
    return fallback ?? RuleTarget.DIRECT.value;
  };
}

Map<String, dynamic> inboundConfigOf(
  PatchClashConfig config, {
  required List<String> authentication,
}) => {
  'mixed-port': config.mixedPort,
  'port': config.port,
  'socks-port': config.socksPort,
  'redir-port': config.redirPort,
  'tproxy-port': config.tproxyPort,
  'allow-lan': config.allowLan,
  // A profile's skip-auth-prefixes could exempt loopback from authentication.
  'authentication': authentication,
  'skip-auth-prefixes': const <String>[],
};

/// The panel/AI control plane must reach its own server without the
/// selected node: findProxy DIRECT only bypasses the mixed port, not
/// the TUN, so the assembled rules carry the panel direct rule first
/// instead of relying on the subscription's own first DOMAIN rule.
const _panelDirectRule = 'DOMAIN-SUFFIX,getbesthubs.com,DIRECT';

@visibleForTesting
List<String> withPanelDirectRules(List<String> rules, {String? panelHost}) {
  final wanted = [_panelDirectRule, ?_panelHostRule(panelHost)];
  final wantedKeys = {for (final rule in wanted) rule.toLowerCase()};
  return [
    ...wanted,
    for (final rule in rules)
      if (!wantedKeys.contains(rule.trim().toLowerCase())) rule,
  ];
}

String? _panelHostRule(String? panelHost) {
  final host = panelHost?.trim().toLowerCase() ?? '';
  if (host.isEmpty ||
      host == 'getbesthubs.com' ||
      host.endsWith('.getbesthubs.com')) {
    return null;
  }
  if (RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(host)) {
    return 'IP-CIDR,$host/32,DIRECT,no-resolve';
  }
  if (host.contains(':')) {
    return RegExp(r'^[0-9a-f:]+$').hasMatch(host)
        ? 'IP-CIDR6,$host/128,DIRECT,no-resolve'
        : null;
  }
  return RegExp(r'^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$').hasMatch(host)
      ? 'DOMAIN,$host,DIRECT'
      : null;
}

/// Foreign DoH/DoT endpoints the subscription template points its
/// nameserver-policy and fallback at. Dialed direct from the mainland
/// they are blocked or time out (mihomo gives a nameserver exchange
/// 5s), so every real resolution that needs them -- a DIRECT dial
/// whose main answer was empty/private, a node domain, a policy
/// domain -- stalls or fails while other apps look broken. The
/// fragment form routes the DNS connection itself through the named
/// group; the domestic main nameservers stay direct, so domestic
/// resolution (and the CDN answers it returns) is unchanged.
const _blockedDirectDnsHosts = {
  'dns.cloudflare.com',
  'cloudflare-dns.com',
  'dns.google',
  'dns.quad9.net',
  '1.1.1.1',
  '1.0.0.1',
  '8.8.8.8',
  '8.8.4.4',
  '9.9.9.9',
};

const _domesticDnsServers = [
  'https://doh.pub/dns-query',
  'https://dns.alidns.com/dns-query',
];

String? _dnsServerHost(String server) {
  final uri = Uri.tryParse(server.contains('://') ? server : 'udp://$server');
  final host = uri?.host.toLowerCase();
  return host == null || host.isEmpty ? null : host;
}

Object? _proxiedDnsServers(Object? servers, String group) {
  String fix(String server) {
    if (server.contains('#')) return server;
    return _blockedDirectDnsHosts.contains(_dnsServerHost(server))
        ? '$server#$group'
        : server;
  }

  return switch (servers) {
    final String server => fix(server),
    final List list => [
      for (final server in list) server is String ? fix(server) : server,
    ],
    _ => servers,
  };
}

/// Repairs the DNS section of a profile built from the subscription
/// template, including one cached before the server template was
/// fixed. Only profiles whose main nameservers are the domestic pair
/// are touched, so a hand-written profile keeps its own DNS design.
/// In direct mode nothing is proxied, DNS included.
@visibleForTesting
void hardenProfileDns(
  Map<String, dynamic> dns, {
  required String? matchTarget,
  required bool directMode,
}) {
  final nameserver = dns['nameserver'];
  final domesticMain =
      nameserver is List &&
      nameserver.any(
        (server) =>
            server is String &&
            const {
              'doh.pub',
              'dns.alidns.com',
            }.contains(_dnsServerHost(server)),
      );
  if (!domesticMain) return;
  // Node domains and DIRECT dials resolve through the domestic pair
  // alone instead of waiting on the foreign fallback when the main
  // answer is empty or private.
  dns['proxy-server-nameserver'] ??= _domesticDnsServers;
  if (dns['direct-nameserver'] == null) {
    dns['direct-nameserver'] = _domesticDnsServers;
    dns['direct-nameserver-follow-policy'] = false;
  }
  if (dns['fallback'] != null) {
    // Without lazy query every resolution also fires the foreign
    // fallback through the node, for an answer that is then thrown
    // away whenever the domestic answer is usable.
    dns['fallback-lazy-query'] = true;
  }
  final group = matchTarget?.trim() ?? '';
  if (directMode) {
    // A server-generated profile may already carry the fragment;
    // direct mode must not depend on a node for DNS either.
    Object? strip(Object? servers) => switch (servers) {
      final String server =>
        _blockedDirectDnsHosts.contains(_dnsServerHost(server))
            ? server.split('#').first
            : server,
      final List list => [
        for (final server in list)
          server is String &&
                  _blockedDirectDnsHosts.contains(_dnsServerHost(server))
              ? server.split('#').first
              : server,
      ],
      _ => servers,
    };
    final policy = dns['nameserver-policy'];
    if (policy is Map) {
      dns['nameserver-policy'] = {
        for (final entry in policy.entries) entry.key: strip(entry.value),
      };
    }
    if (dns['fallback'] != null) dns['fallback'] = strip(dns['fallback']);
    return;
  }
  if (group.isEmpty ||
      group == 'DIRECT' ||
      group == 'REJECT' ||
      group.contains('#') ||
      group.contains(',')) {
    return;
  }
  final policy = dns['nameserver-policy'];
  if (policy is Map) {
    dns['nameserver-policy'] = {
      for (final entry in policy.entries)
        entry.key: _proxiedDnsServers(entry.value, group),
    };
  }
  if (dns['fallback'] != null) {
    dns['fallback'] = _proxiedDnsServers(dns['fallback'], group);
  }
}

/// The fake-ip range must never be a DIRECT rule: a connection to a
/// fake address is matched by its restored domain, and one whose
/// mapping is gone fails in the core either way -- sending the range
/// direct only risks leaking a literal benchmarking-range address
/// onto the wire instead of through the rules.
@visibleForTesting
List<String> withoutFakeIpDirectRule(List<String> rules, String? fakeIpRange) {
  final range = (fakeIpRange ?? '198.18.0.1/16').trim();
  final parts = range.split('/');
  if (parts.length != 2) return rules;
  final octets = parts[0].split('.').map(int.tryParse).toList();
  final prefix = int.tryParse(parts[1]);
  if (octets.length != 4 || octets.any((o) => o == null) || prefix == null) {
    return rules;
  }
  final address =
      (octets[0]! << 24) | (octets[1]! << 16) | (octets[2]! << 8) | octets[3]!;
  final mask = prefix == 0 ? 0 : (0xFFFFFFFF << (32 - prefix)) & 0xFFFFFFFF;
  final network = address & mask;
  final cidr =
      '${network >> 24}.${(network >> 16) & 0xFF}.${(network >> 8) & 0xFF}'
      '.${network & 0xFF}/$prefix';
  return [
    for (final rule in rules)
      if (rule.trim().toUpperCase() != 'IP-CIDR,$cidr,DIRECT,NO-RESOLVE' &&
          rule.trim().toUpperCase() != 'IP-CIDR,$cidr,DIRECT')
        rule,
  ];
}

Future<RealProfile> makeRealProfileTask(MakeRealProfileState data) async {
  return compute<MakeRealProfileState, RealProfile>(_makeRealProfileTask, data);
}

Future<RealProfile> _makeRealProfileTask(MakeRealProfileState data) async {
  final rawConfig = Map.from(data.rawConfig);
  final realPatchConfig = data.realPatchConfig;
  final profilesPath = data.profilesPath;
  final profileId = data.profileId;
  final overrides = data.overrides;
  final addedRules = data.addedRules;
  final appendSystemDns = data.appendSystemDns;
  final defaultUA = data.defaultUA;
  String getProvidersFilePathInner(String type, String key) {
    return join(
      profilesPath,
      providersDirectoryName,
      profileId.toString(),
      type,
      key.toMd5(),
    );
  }

  void confineProviders(String section, String type) {
    final providers = rawConfig[section];
    if (providers is! Map) {
      return;
    }
    for (final name in providers.keys) {
      final provider = providers[name];
      if (provider is! Map || provider['type'] == 'inline') {
        continue;
      }
      // Two providers may share a URL and differ only by header.
      final url = provider['url'];
      final hasUrl = url is String && url.isNotEmpty;
      final path = getProvidersFilePathInner(
        type,
        hasUrl ? '$name@$url' : '$section/$name',
      );
      if (hasUrl) {
        _migrateLegacyProviderFile(
          legacyPath: getProvidersFilePathInner(type, url),
          newPath: path,
        );
      }
      provider['path'] = path;
    }
  }

  rawConfig['external-controller'] =
      data.safeMode || realPatchConfig.secret.isEmpty
      ? ''
      : realPatchConfig.externalController.value;
  rawConfig['secret'] = realPatchConfig.secret;
  // mihomo serves the unix and pipe controllers without a secret, and the unix
  // one unlinks whatever sits at its path before opening it to everyone.
  rawConfig['external-controller-tls'] = '';
  rawConfig['external-controller-unix'] = '';
  rawConfig['external-controller-pipe'] = '';
  final iptables = rawConfig['iptables'];
  if (iptables is Map) {
    final inboundInterface = iptables['inbound-interface'];
    if (inboundInterface is String && inboundInterface.contains(' ')) {
      rawConfig['iptables'] = {'enable': false};
    }
  }
  rawConfig['external-ui'] = '';
  switch (realPatchConfig.interfaceNameMode) {
    case InterfaceNameMode.clear:
      rawConfig['interface-name'] = '';
    case InterfaceNameMode.follow:
      break;
    case InterfaceNameMode.custom:
      rawConfig['interface-name'] = realPatchConfig.interfaceName;
  }
  rawConfig['external-ui-url'] = '';
  rawConfig.addAll(realPatchConfig.generalOverrideJson);
  rawConfig['log-level'] = realPatchConfig.logLevel.name;
  rawConfig['keep-alive-interval'] = realPatchConfig.keepAliveInterval;
  rawConfig['keep-alive-idle'] = realPatchConfig.keepAliveIdle;
  rawConfig['disable-keep-alive'] = realPatchConfig.disableKeepAlive;
  rawConfig['routing-mark'] = realPatchConfig.routingMark;
  rawConfig.addAll(
    inboundConfigOf(realPatchConfig, authentication: data.authentication),
  );
  rawConfig['find-process-mode'] = realPatchConfig.findProcessMode.name;
  rawConfig['mode'] = realPatchConfig.mode.name;
  // auto-route is always on, so without auto-detect-interface the core sends
  // its own outbound back into the TUN unless interface-name binds it, and
  // interface-name wins over the detected interface anyway. A profile's own
  // dns-hijack may leave queries to other resolvers unhijacked, so only a
  // picked key replaces any:53.
  final tun = {
    if (rawConfig['tun'] is Map) ...rawConfig['tun'] as Map,
    'dns-hijack': defaultDnsHijack,
    ...overrides.tun.overrideJson(overrides.tunOverrideKeys),
    ...realPatchConfig.tun.coreJson,
    'auto-detect-interface': true,
  };
  if (data.bypassPrivateRoute) {
    tun['route-exclude-address'] = [
      if (tun['route-exclude-address'] case final List routes) ...routes,
      ...privateRouteAddress,
    ];
  }
  if (data.defaultTunDnsMode case final mode?
      when tun['dns-mode'] == null || tun['dns-mode'] == '') {
    tun['dns-mode'] = mode;
  }
  rawConfig['tun'] = tun;
  rawConfig['geo-auto-update'] = realPatchConfig.geoAutoUpdate;
  rawConfig['geo-update-interval'] = realPatchConfig.geoUpdateInterval;
  final snifferOverride = overrides.sniffer.overrideJson(
    overrides.snifferOverrideKeys,
  );
  if (snifferOverride.isNotEmpty) {
    rawConfig['sniffer'] = mergeSnifferOverride(
      rawConfig['sniffer'] is Map
          ? Map<String, dynamic>.from(rawConfig['sniffer'] as Map)
          : <String, dynamic>{},
      snifferOverride,
    );
  }
  if (rawConfig['sniffer']?['sniff'] != null) {
    for (final value in (rawConfig['sniffer']?['sniff'] as Map).values) {
      if (value['ports'] != null && value['ports'] is List) {
        value['ports'] =
            value['ports']?.map((item) => item.toString()).toList() ?? [];
      }
    }
  }
  final mitm = mergeMitmModules(realPatchConfig.mitm.hostname, [
    for (final module in data.mitmModules)
      parseMitmModule(
        module.content,
        values: module.arguments,
        resources: module.resources,
      ),
  ]);
  rawConfig['mitm'] = realPatchConfig.mitm.coreJson(mitm.mitm);
  if (rawConfig['profile'] == null) {
    rawConfig['profile'] = {};
  }
  void injectUnconfinedProviders(
    String section,
    Map<String, dynamic> injected,
  ) {
    if (injected.isEmpty) {
      return;
    }
    final providers = rawConfig[section];
    rawConfig[section] = {
      ...injected,
      if (providers is Map) ...providers.cast<String, dynamic>(),
    };
  }

  final attachedRuleSets = {
    for (final MapEntry(:key, :value) in mitm.ruleProviders.entries)
      if (value['type'] == 'file') key: value,
  };
  if (mitm.ruleProviders.length > attachedRuleSets.length) {
    final providers = rawConfig['rule-providers'];
    rawConfig['rule-providers'] = {
      if (providers is Map) ...providers.cast<String, dynamic>(),
      for (final MapEntry(:key, :value) in mitm.ruleProviders.entries)
        if (!attachedRuleSets.containsKey(key)) key: value,
    };
  }
  confineProviders('proxy-providers', proxiesProviderDirectoryName);
  confineProviders('rule-providers', rulesProviderDirectoryName);
  injectUnconfinedProviders('proxy-providers', data.injectedProxyProviders);
  injectUnconfinedProviders('rule-providers', {
    ...data.injectedRuleProviders,
    ...attachedRuleSets,
  });
  rawConfig['profile']['store-selected'] = false;
  rawConfig['geox-url'] = realPatchConfig.geoXUrl.raw;
  rawConfig['global-ua'] = realPatchConfig.globalUa ?? defaultUA;
  if (rawConfig['hosts'] == null) {
    rawConfig['hosts'] = {};
  }
  for (final host in realPatchConfig.hosts.entries) {
    rawConfig['hosts'][host.key] = host.value.splitByMultipleSeparators;
  }
  (rawConfig['hosts'] as Map).addAll(mitm.network.hosts);
  var rawDns = rawConfig['dns'] is Map
      ? Map<String, dynamic>.from(rawConfig['dns'] as Map)
      : <String, dynamic>{};
  final isEnableDns = rawDns['enable'] == true;
  const systemDns = 'system://';
  if (!isEnableDns) {
    rawDns = mergeDnsOverride(
      rawDns,
      baselineDns.overrideJson(baselineDnsOverrideKeys),
    );
  }
  rawDns = mergeDnsOverride(
    rawDns,
    overrides.dns.overrideJson(overrides.dnsOverrideKeys),
  );
  mitm.network.applyToDns(rawDns);
  hardenProfileDns(
    rawDns,
    matchTarget: lastMatchTarget([
      if (rawConfig['rules'] is List)
        for (final rule in rawConfig['rules'] as List)
          if (rule is String) rule,
    ]),
    directMode: realPatchConfig.mode == Mode.direct,
  );
  rawConfig['dns'] = rawDns;
  final ntpOverride = overrides.ntp.overrideJson(overrides.ntpOverrideKeys);
  if (ntpOverride.isNotEmpty) {
    final rawNtp = rawConfig['ntp'] is Map
        ? Map<String, dynamic>.from(rawConfig['ntp'] as Map)
        : <String, dynamic>{};
    rawConfig['ntp'] = {...rawNtp, ...ntpOverride};
  }
  if (appendSystemDns) {
    final List<String> nameserver = List<String>.from(
      rawConfig['dns']['nameserver'] ?? [],
    );
    if (!nameserver.contains(systemDns)) {
      rawConfig['dns']['nameserver'] = [...nameserver, systemDns];
    }
  }
  if (data.safeMode) {
    rawConfig['listeners'] = [];
    rawConfig['tunnels'] = [];
    rawConfig['ss-config'] = '';
    rawConfig['vmess-config'] = '';
    rawConfig['tuic-server'] = {'enable': false};
    rawConfig['iptables'] = {'enable': false};
    rawConfig['dns']['listen'] = '';
    final rawNtp = rawConfig['ntp'];
    if (rawNtp is Map) {
      rawConfig['ntp'] = {
        ...Map<String, dynamic>.from(rawNtp),
        NtpOverrideKey.writeToSystem.path: false,
      };
    }
  }
  List<String> rules = [];
  if (data.rules.isEmpty) {
    if (rawConfig['rules'] != null) {
      rules = List<String>.from(rawConfig['rules']);
    }
    if (addedRules.isNotEmpty) {
      final exitTarget = exitTargetResolver(
        targets: data.exitTargets,
        outbounds: data.outboundNames ?? outboundNamesOf(rawConfig),
        fallback: data.defaultExitTarget ?? lastMatchTarget(rules),
      );
      final finalAddedRules = [
        for (final rule in addedRules)
          (rule.customExit && rule.ruleTarget != null
                  ? rule.copyWith(ruleTarget: exitTarget(rule.ruleTarget!))
                  : rule)
              .rawValue,
      ];
      rules = [...finalAddedRules, ...rules];
    }
  } else {
    rules = data.rules.map((item) => item.rawValue).toList();
  }
  if (data.proxyGroups.isNotEmpty) {
    rawConfig['proxy-groups'] = data.proxyGroups
        .map((item) => item.definition)
        .toList();
  }
  final mitmRules = mitm.exits.isEmpty
      ? mitm.rules
      : mitmRulesWithExits(
          mitm.rules,
          mitm.exits,
          exitTargetResolver(
            targets: data.exitTargets,
            outbounds: data.outboundNames ?? outboundNamesOf(rawConfig),
            fallback: data.defaultExitTarget ?? lastMatchTarget(rules),
          ),
        );
  rawConfig['rules'] = withPanelDirectRules(
    withoutFakeIpDirectRule([
      ...mitmRules,
      ...rules,
    ], rawDns['fake-ip-range']?.toString()),
    panelHost: data.panelHost,
  );
  final yaml = await _encodeYaml(Map<String, dynamic>.from(rawConfig));
  return (yaml: yaml, md5: yaml.toMd5(), counts: configCountsOf(rawConfig));
}

typedef ShakingStoreArgs = ({
  Iterable<int> profileIds,
  Iterable<int> scriptIds,
  Iterable<String> providerFileNames,
});

Future<List<String>> shakingProfileTask(ShakingStoreArgs data) async {
  return compute<
    ({ShakingStoreArgs args, RootIsolateToken token}),
    List<String>
  >(_shakingProfileTask, (args: data, token: RootIsolateToken.instance!));
}

Future<List<String>> _shakingProfileTask(
  ({ShakingStoreArgs args, RootIsolateToken token}) data,
) async {
  BackgroundIsolateBinaryMessenger.ensureInitialized(data.token);
  return shakeOrphanFiles(
    profileIds: data.args.profileIds,
    scriptIds: data.args.scriptIds,
    providerFileNames: data.args.providerFileNames,
    profilesDirPath: await appPath.profilesPath,
    providersDirPath: await appPath.getProvidersRootPath(),
    providerCacheDirPath: await appPath.providerCacheRootPath,
    scriptsDirPath: await appPath.scriptsDirPath,
  );
}

@visibleForTesting
List<String> shakeOrphanFiles({
  required Iterable<int> profileIds,
  required Iterable<int> scriptIds,
  required Iterable<String> providerFileNames,
  required String profilesDirPath,
  required String providersDirPath,
  required String providerCacheDirPath,
  required String scriptsDirPath,
}) {
  final List<String> targets = [];
  void scanDirectory(
    Directory dir,
    bool Function(String baseName) isLive, {
    bool includeDirectories = false,
  }) {
    if (!dir.existsSync()) return;
    final entities = dir.listSync(recursive: false, followLinks: false);

    for (final entity in entities) {
      final selected =
          entity is File || (includeDirectories && entity is Directory);
      if (!selected) {
        continue;
      }
      if (!isLive(basenameWithoutExtension(entity.path))) {
        targets.add(entity.path);
      }
    }
  }

  bool Function(String) isLiveId(Iterable<int> ids) =>
      (baseName) => ids.contains(int.tryParse(baseName));

  scanDirectory(Directory(profilesDirPath), isLiveId(profileIds));
  scanDirectory(
    Directory(providersDirPath),
    isLiveId(profileIds),
    includeDirectories: true,
  );
  scanDirectory(
    Directory(join(providerCacheDirPath, rulesProviderDirectoryName)),
    providerFileNames.toSet().contains,
  );
  scanDirectory(Directory(scriptsDirPath), isLiveId(scriptIds));
  return targets;
}

// Best-effort: a legacy url shared by two providers, or any rename failure,
// just leaves the file to be re-downloaded under the new path.
void _migrateLegacyProviderFile({
  required String legacyPath,
  required String newPath,
}) {
  if (legacyPath == newPath || File(newPath).existsSync()) {
    return;
  }
  try {
    final legacyFile = File(legacyPath);
    if (legacyFile.existsSync()) {
      Directory(dirname(newPath)).createSync(recursive: true);
      legacyFile.renameSync(newPath);
    }
  } catch (_) {}
}

Future<String> encodeLogsTask(List<Log> data) async {
  return compute<List<Log>, String>(_encodeLogsTask, data);
}

Future<String> _encodeLogsTask(List<Log> data) async {
  final logsRaw = data.map((item) => item.toString());
  final logsRawString = logsRaw.join('\n');
  return logsRawString;
}

Future<MigrationData> oldToNowTask(Map<String, Object?> data) async {
  final homeDir = await appPath.homeDirPath;
  return compute<
    ({Map<String, Object?> configMap, String sourcePath, String targetPath}),
    MigrationData
  >(_oldToNowTask, (configMap: data, sourcePath: homeDir, targetPath: homeDir));
}

Future<MigrationData> _oldToNowTask(
  ({Map<String, Object?> configMap, String sourcePath, String targetPath}) data,
) {
  return migrateLegacyConfig(
    configMap: data.configMap,
    sourcePath: data.sourcePath,
    targetPath: data.targetPath,
  );
}

Future<MigrationData> migrateLegacyConfig({
  required Map<String, Object?> configMap,
  required String sourcePath,
  required String targetPath,
}) async {
  final accessControlMap = configMap['accessControl'];
  final isAccessControl = configMap['isAccessControl'];
  if (accessControlMap != null) {
    (accessControlMap as Map)['enable'] = isAccessControl;
    if (configMap['vpnProps'] != null) {
      final vpnPropsRaw = configMap['vpnProps'] as Map;
      vpnPropsRaw['accessControl'] = accessControlMap;
    }
  }
  if (configMap['vpnProps'] != null) {
    final vpnPropsRaw = configMap['vpnProps'] as Map;
    vpnPropsRaw['accessControlProps'] = vpnPropsRaw['accessControl'];
  }
  configMap['davProps'] = configMap['dav'];
  final appSettingProps =
      configMap['appSetting'] as Map<String, dynamic>? ?? {};
  appSettingProps['restoreStrategy'] = appSettingProps['recoveryStrategy'];
  configMap['appSettingProps'] = appSettingProps;
  configMap['proxiesStyleProps'] = configMap['proxiesStyle'];
  List rawScripts = configMap['scripts'] as List<dynamic>? ?? [];
  if (rawScripts.isEmpty) {
    final scriptPropsJson = configMap['scriptProps'] as Map<String, dynamic>?;
    if (scriptPropsJson != null) {
      rawScripts = scriptPropsJson['scripts'] as List<dynamic>? ?? [];
    }
  }
  final Map<String, int> idMap = {};
  final List<Script> scripts = [];
  for (final rawScript in rawScripts) {
    final id = rawScript['id'] as String?;
    final content = rawScript['content'] as String?;
    final label = rawScript['label'] as String?;
    if (id == null || content == null || label == null) {
      continue;
    }
    final newId = idMap.updateCacheValue(rawScript['id'], () => snowflake.id);
    final path = BackupEntries.resolve(targetPath, BackupEntries.script(newId));
    final file = File(path);
    await file.safeWriteAsString(content);
    scripts.add(
      Script(id: newId, label: label, lastUpdateTime: DateTime.now()),
    );
  }
  final List rawRules = configMap['rules'] as List<dynamic>? ?? [];
  final List<Rule> rules = [];
  final List<DisabledRule> disabledRules = [];
  for (final rawRule in rawRules) {
    final id = idMap.updateCacheValue(rawRule['id'], () => snowflake.id);
    rawRule['id'] = id;
    final value = rawRule['value'] ?? '';
    rules.add(Rule.parse(value, id: id));
  }
  final globalRuleIds = [for (final rule in rules) rule.id];
  final List rawProfiles = configMap['profiles'] as List<dynamic>? ?? [];
  final List<Profile> profiles = [];
  for (final rawProfile in rawProfiles) {
    final rawId = rawProfile['id'] as String?;
    if (rawId == null) {
      continue;
    }
    final profileId = idMap.updateCacheValue(rawId, () => snowflake.id);
    rawProfile['id'] = profileId;
    final overwrite = rawProfile['overwrite'] as Map?;
    if (overwrite != null) {
      final isScript = overwrite['type'] == 'script';
      final standardOverwrite = overwrite['standardOverwrite'] as Map?;
      if (standardOverwrite != null) {
        final addedRules = standardOverwrite['addedRules'] as List? ?? [];
        for (final addRule in addedRules) {
          final id = idMap.updateCacheValue(addRule['id'], () => snowflake.id);
          final value = addRule['value'] ?? '';
          rules.add(Rule.parse(value, id: id).copyWith(profileId: profileId));
        }
        final disabledRuleIds = standardOverwrite['disabledRuleIds'] as List?;
        if (disabledRuleIds != null && !isScript) {
          for (final disabledRuleId in disabledRuleIds) {
            final newDisabledRuleId = idMap[disabledRuleId];
            if (newDisabledRuleId != null) {
              disabledRules.add(
                DisabledRule(profileId: profileId, ruleId: newDisabledRuleId),
              );
            }
          }
        }
      }
      // A script profile used to skip the global rules it now runs with.
      if (isScript) {
        for (final ruleId in globalRuleIds) {
          disabledRules.add(DisabledRule(profileId: profileId, ruleId: ruleId));
        }
        final scriptId =
            (overwrite['scriptOverwrite'] as Map?)?['scriptId'] as String?;
        if (scriptId != null) {
          rawProfile['scriptId'] = idMap[scriptId];
        }
      }
    }
    final rawUrl = rawProfile['url'];
    rawProfile['type'] = rawUrl is String && rawUrl.isNotEmpty ? 'url' : 'file';

    final sourceFile = File(
      BackupEntries.resolve(sourcePath, BackupEntries.profile(rawId)),
    );
    final targetFilePath = BackupEntries.resolve(
      targetPath,
      BackupEntries.profile(profileId),
    );
    await sourceFile.safeCopy(targetFilePath);
    profiles.add(Profile.fromJson(rawProfile));
  }
  final currentProfileId = configMap['currentProfileId'];
  configMap['currentProfileId'] = currentProfileId != null
      ? idMap[currentProfileId]
      : null;
  return MigrationData(
    configMap: configMap,
    profiles: profiles,
    rules: rules,
    scripts: scripts,
    disabledRules: disabledRules,
  );
}
