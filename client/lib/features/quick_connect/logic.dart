import 'dart:async';

import 'package:shtong/common/zh_hant_text.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/models/models.dart';

enum HomeConnectionState { connected, connecting, disconnected }

HomeConnectionState homeConnectionStateOf({
  required bool isStart,
  required CoreStatus coreStatus,
}) {
  return switch (coreStatus) {
    CoreStatus.connecting => HomeConnectionState.connecting,
    CoreStatus.connected when isStart => HomeConnectionState.connected,
    _ => HomeConnectionState.disconnected,
  };
}

Future<CoreStatus> waitCoreSettled(
  CoreStatus Function() readStatus, {
  Duration timeout = const Duration(seconds: 90),
  Duration pollInterval = const Duration(milliseconds: 200),
}) async {
  final deadline = DateTime.now().add(timeout);
  var status = readStatus();
  while (status == CoreStatus.connecting && DateTime.now().isBefore(deadline)) {
    await Future<void>.delayed(pollInterval);
    status = readStatus();
  }
  return status;
}

/// The account states the home card can explain without another account
/// system: it reads the existing Xboard session and subscription only.
enum AccountSummaryKind { loading, signedOut, signedIn }

class AccountSummary {
  const AccountSummary({
    required this.kind,
    this.balanceCents,
    this.accountStatus = '',
    this.busy = false,
  });

  final AccountSummaryKind kind;
  final int? balanceCents;
  final String accountStatus;
  final bool busy;

  bool get canImport => kind == AccountSummaryKind.signedIn;
}

AccountSummary accountSummaryOf({
  required bool initialized,
  required bool authed,
  required bool busy,
  XboardSubscribe? subscribe,
  XboardBootstrap? bootstrap,
  int? balanceCents,
}) {
  if (!initialized) {
    return AccountSummary(kind: AccountSummaryKind.loading, busy: busy);
  }
  if (!authed) {
    return AccountSummary(kind: AccountSummaryKind.signedOut, busy: busy);
  }
  return AccountSummary(
    kind: AccountSummaryKind.signedIn,
    balanceCents: balanceCents ?? bootstrap?.balanceCents,
    accountStatus: bootstrap?.accountStatus ?? '',
    busy: busy,
  );
}

/// The group/node pair the home card names. In global mode the GLOBAL group
/// is the answer; in smart routing the first visible selector is the closest
/// plain-language equivalent, and direct mode has no node by definition.
({String group, String node})? currentSelectionOf({
  required Mode mode,
  required List<Group> groups,
  required Map<String, String> selectedMap,
}) {
  if (mode == Mode.direct) return null;
  final candidates = mode == Mode.global
      ? [
          ...groups.where((group) => group.name == GroupName.GLOBAL.name),
          ...groups.where((group) => group.name != GroupName.GLOBAL.name),
        ]
      : groups.where((group) => group.hidden != true);
  for (final group in candidates) {
    final node = group.getCurrentSelectedName(selectedMap[group.name] ?? '');
    if (node.isNotEmpty) return (group: group.name, node: node);
  }
  return null;
}

/// Global mode with GLOBAL pointing at DIRECT/REJECT: scene picks write
/// to their groups but traffic bypasses them entirely. Warning only;
/// the selection is never changed automatically.
bool globalModeDirect({
  required Mode mode,
  required List<Group> groups,
  required Map<String, String> selectedMap,
}) {
  if (mode != Mode.global) return false;
  for (final group in groups) {
    if (group.name != GroupName.GLOBAL.name) continue;
    final selected = group.getCurrentSelectedName(
      selectedMap[group.name] ?? '',
    );
    return selected == 'DIRECT' || selected == 'REJECT';
  }
  return false;
}

/// Local node marks. Names only: no subscription URL, credential, or panel
/// data is persisted with a favorite or a recent pick.
class ProxyMarks {
  const ProxyMarks({this.favorites = const {}, this.recent = const []});

  factory ProxyMarks.fromLists({
    List<String>? favorites,
    List<String>? recent,
  }) {
    return ProxyMarks(
      favorites: _clean(favorites).toSet(),
      recent: _clean(recent).take(recentLimit).toList(),
    );
  }

  static const recentLimit = 12;

  final Set<String> favorites;
  final List<String> recent;

  bool get isEmpty => favorites.isEmpty && recent.isEmpty;

  bool isFavorite(String name) => favorites.contains(name);

  bool isRecent(String name) => recent.contains(name);

  ProxyMarks toggleFavorite(String name) {
    final next = {...favorites};
    if (!next.remove(name)) next.add(name);
    return ProxyMarks(favorites: next, recent: recent);
  }

  ProxyMarks recordRecent(String name) {
    if (name.isEmpty) return this;
    return ProxyMarks(
      favorites: favorites,
      recent: [
        name,
        ...recent.where((item) => item != name),
      ].take(recentLimit).toList(),
    );
  }

  static List<String> _clean(List<String>? names) {
    final seen = <String>{};
    return [
      for (final name in names ?? const <String>[])
        if (name.isNotEmpty && seen.add(name)) name,
    ];
  }
}

/// Favorites first, then recent picks in recency order, then the order the
/// caller already produced. With delay sorting that existing order is the
/// delay order, so marked nodes rise without losing the delay ranking inside
/// each band. The sort is stable by construction.
List<Proxy> prioritizeMarkedProxies(List<Proxy> proxies, ProxyMarks marks) {
  if (marks.isEmpty || proxies.length < 2) return proxies;
  final recentRank = {
    for (final (index, name) in marks.recent.indexed) name: index,
  };
  final indexed = proxies.indexed.toList();
  int band(Proxy proxy) {
    if (marks.isFavorite(proxy.name)) return 0;
    if (recentRank.containsKey(proxy.name)) return 1;
    return 2;
  }

  indexed.sort((a, b) {
    final bandCompare = band(a.$2).compareTo(band(b.$2));
    if (bandCompare != 0) return bandCompare;
    if (band(a.$2) == 1) {
      final recentCompare = recentRank[a.$2.name]!.compareTo(
        recentRank[b.$2.name]!,
      );
      if (recentCompare != 0) return recentCompare;
    }
    return a.$1.compareTo(b.$1);
  });
  return [for (final (_, proxy) in indexed) proxy];
}

enum DiagnosticStatus { ready, attention, unknown }

enum DiagnosticKind {
  panel,
  subscription,
  nodeDelay,
  dns,
  takeover,
  localPorts,
}

class DiagnosticItem {
  const DiagnosticItem({
    required this.kind,
    required this.status,
    required this.valueKey,
    this.nextKey,
    this.delayMs,
  });

  final DiagnosticKind kind;
  final DiagnosticStatus status;

  /// A stable key the view maps to localized text; logic stays locale-free.
  final String valueKey;
  final String? nextKey;
  final int? delayMs;
}

class DiagnosticSummary {
  const DiagnosticSummary(this.items);

  final List<DiagnosticItem> items;

  bool get allReady =>
      items.every((item) => item.status == DiagnosticStatus.ready);

  String? get firstNextKey {
    for (final item in items) {
      if (item.status != DiagnosticStatus.ready && item.nextKey != null) {
        return item.nextKey;
      }
    }
    return null;
  }
}

/// A read-only summary of state the app already knows. It deliberately does
/// not probe the panel or a node from here: routed probes and delay tests
/// keep their existing owners, and this only explains their last result.
DiagnosticSummary summarizeDiagnostics({
  required bool panelUrlSet,
  required bool authed,
  required bool hasSubscriptionProfile,
  required bool running,
  required int? currentDelayMs,
  required bool dnsEnabled,
  required bool systemProxyEnabled,
  required bool tunEnabled,
  required int mixedPort,
  required int socksPort,
}) {
  final panel = !panelUrlSet
      ? const DiagnosticItem(
          kind: DiagnosticKind.panel,
          status: DiagnosticStatus.attention,
          valueKey: 'panelMissingUrl',
          nextKey: 'login',
        )
      : authed
      ? const DiagnosticItem(
          kind: DiagnosticKind.panel,
          status: DiagnosticStatus.ready,
          valueKey: 'panelReady',
        )
      : const DiagnosticItem(
          kind: DiagnosticKind.panel,
          status: DiagnosticStatus.attention,
          valueKey: 'panelLogin',
          nextKey: 'login',
        );
  final subscription = hasSubscriptionProfile
      ? const DiagnosticItem(
          kind: DiagnosticKind.subscription,
          status: DiagnosticStatus.ready,
          valueKey: 'subscriptionReady',
        )
      : const DiagnosticItem(
          kind: DiagnosticKind.subscription,
          status: DiagnosticStatus.attention,
          valueKey: 'subscriptionMissing',
          nextKey: 'import',
        );
  final delay = switch (currentDelayMs) {
    final value? when value > 0 => DiagnosticItem(
      kind: DiagnosticKind.nodeDelay,
      status: DiagnosticStatus.ready,
      valueKey: 'delayValue',
      delayMs: value,
    ),
    final value? when value < 0 => const DiagnosticItem(
      kind: DiagnosticKind.nodeDelay,
      status: DiagnosticStatus.attention,
      valueKey: 'delayTimeout',
      nextKey: 'delayTest',
    ),
    _ => DiagnosticItem(
      kind: DiagnosticKind.nodeDelay,
      status: DiagnosticStatus.unknown,
      valueKey: 'delayUnknown',
      nextKey: running ? 'delayTest' : 'start',
    ),
  };
  final dns = dnsEnabled
      ? const DiagnosticItem(
          kind: DiagnosticKind.dns,
          status: DiagnosticStatus.ready,
          valueKey: 'dnsOn',
        )
      : const DiagnosticItem(
          kind: DiagnosticKind.dns,
          status: DiagnosticStatus.unknown,
          valueKey: 'dnsOff',
          nextKey: 'dns',
        );
  final takeover = systemProxyEnabled || tunEnabled
      ? const DiagnosticItem(
          kind: DiagnosticKind.takeover,
          status: DiagnosticStatus.ready,
          valueKey: 'takeoverValue',
        )
      : const DiagnosticItem(
          kind: DiagnosticKind.takeover,
          status: DiagnosticStatus.unknown,
          valueKey: 'takeoverValue',
          nextKey: 'takeover',
        );
  final ports = mixedPort > 0
      ? const DiagnosticItem(
          kind: DiagnosticKind.localPorts,
          status: DiagnosticStatus.ready,
          valueKey: 'portsValue',
        )
      : const DiagnosticItem(
          kind: DiagnosticKind.localPorts,
          status: DiagnosticStatus.attention,
          valueKey: 'portsValue',
          nextKey: 'start',
        );
  return DiagnosticSummary([panel, subscription, delay, dns, takeover, ports]);
}

/// Panel node metadata matched to a subscription proxy by exact name. A
/// renamed upstream node simply has no badge instead of a guessed one.
XboardNode? xboardNodeFor(String proxyName, List<XboardNode> nodes) {
  for (final node in nodes) {
    if (node.name == proxyName) return node;
  }
  return null;
}

String formatProxyRate(double rate) {
  if (rate == rate.roundToDouble()) return rate.toStringAsFixed(0);
  return rate
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

enum NodeSort { recommended, delay, rate }

enum NodeEmptyReason { none, signedOut, notSynced, noNodes }

/// Account health under balance billing (v0.2.2): no plan/expiry/traffic
/// states remain; trial and insufficient-balance accounts still receive
/// every node, so they can sync the node list.
enum SubscriptionHealth {
  ok,
  signedOut,
  banned,
  trial,
  insufficientBalance,
  deviceLimitReached,
  syncFailed,
}

extension SubscriptionHealthX on SubscriptionHealth {
  bool get canSyncNodes => switch (this) {
    SubscriptionHealth.ok ||
    SubscriptionHealth.trial ||
    SubscriptionHealth.insufficientBalance => true,
    _ => false,
  };
}

/// One row of the merged node list: subscription proxies carry the group
/// they can be picked in, panel-only nodes carry metadata but no group.
class CatalogNode {
  const CatalogNode({
    required this.name,
    this.type = '',
    this.groupName,
    this.groupType,
    this.rate,
    this.tags = const [],
    this.online,
    this.maintenance = false,
    this.sort = 0,
    this.region = '',
    this.delayMs,
    this.favorite = false,
    this.recent = false,
    this.selected = false,
  });

  final String name;
  final String type;
  final String? groupName;
  final GroupType? groupType;
  final double? rate;
  final List<String> tags;
  final bool? online;
  final bool maintenance;
  final int sort;
  final String region;
  final int? delayMs;
  final bool favorite;
  final bool recent;
  final bool selected;

  bool get inSubscription => groupName != null;

  /// Online is a ranking signal only: upstream nodes have no agent
  /// reporting it, so a false/absent flag must not make every node
  /// ineligible (the one-click pick then reports no eligible node).
  bool get usable => inSubscription && !maintenance;

  /// Region as shown; [region] itself stays the canonical matching key
  /// for region codes, grouping and search.
  String get regionLabel => localizeZh(region);
}

const _regionKeywords = <String, List<String>>{
  '香港': ['香港', 'hong kong', 'hongkong', 'hk'],
  '澳门': ['澳门', '澳門', 'macao', 'macau', 'mo'],
  '台湾': ['台湾', '台灣', 'taiwan', 'taipei', '台北', '高雄', '台中', 'tw'],
  '日本': ['日本', 'japan', 'tokyo', '东京', '東京', 'osaka', '大阪', '名古屋', '福冈', 'jp'],
  '新加坡': ['新加坡', 'singapore', '狮城', 'sg'],
  '美国': [
    '美国',
    'united states',
    'america',
    'los angeles',
    '洛杉矶',
    'san jose',
    '圣何塞',
    'seattle',
    '西雅图',
    'dallas',
    '达拉斯',
    'silicon valley',
    '硅谷',
    'new york',
    '纽约',
    '芝加哥',
    'chicago',
    '凤凰城',
    '丹佛',
    '迈阿密',
    '波士顿',
    '华盛顿',
    '休斯顿',
    '亚特兰大',
    'us',
  ],
  '韩国': ['韩国', '韓國', 'korea', 'seoul', '首尔', '首爾', '釜山', 'kr'],
  '英国': [
    '英国',
    '英國',
    'united kingdom',
    'london',
    '伦敦',
    '倫敦',
    '曼彻斯特',
    'uk',
    'gb',
  ],
  '德国': ['德国', '德國', 'germany', 'frankfurt', '法兰克福', '柏林', '慕尼黑', 'de'],
  '法国': ['法国', '法國', 'france', 'paris', '巴黎', '马赛', 'fr'],
  '荷兰': ['荷兰', 'netherlands', 'amsterdam', '阿姆斯特丹', 'nl'],
  '澳大利亚': [
    '澳大利亚',
    '澳大利亞',
    'australia',
    'sydney',
    '悉尼',
    '墨尔本',
    '布里斯班',
    '珀斯',
    'au',
  ],
  '加拿大': ['加拿大', 'canada', 'toronto', '多伦多', '温哥华', '蒙特利尔', 'ca'],
  '印度': ['印度', 'india', 'mumbai', '孟买', '德里', '班加罗尔', 'in'],
  '泰国': ['泰国', 'thailand', 'bangkok', '曼谷', 'th'],
  '越南': ['越南', 'vietnam', 'vn'],
  '菲律宾': ['菲律宾', 'philippines', 'manila', '马尼拉', 'ph'],
  '马来西亚': ['马来西亚', 'malaysia', 'kuala lumpur', '吉隆坡', 'my'],
  '印度尼西亚': ['印度尼西亚', 'indonesia', 'jakarta', '雅加达', 'id'],
  '俄罗斯': ['俄罗斯', 'russia', 'moscow', '莫斯科', 'ru'],
  '土耳其': ['土耳其', 'turkey', 'istanbul', '伊斯坦布尔', 'tr'],
  '巴西': ['巴西', 'brazil', 'br'],
  '阿联酋': ['阿联酋', 'dubai', '迪拜', 'ae'],
  '瑞士': ['瑞士', 'switzerland', 'zurich', '苏黎世', 'ch'],
  '瑞典': ['瑞典', 'sweden', 'stockholm', '斯德哥尔摩', 'se'],
  '西班牙': ['西班牙', 'spain', 'madrid', '马德里', 'es'],
  '意大利': ['意大利', 'italy', 'milan', '米兰', 'it'],
  '新西兰': ['新西兰', 'new zealand', 'auckland', '奥克兰', 'nz'],
  '中国': ['中国', '中國', 'china', '大陆', '大陸', '内地', 'cn'],
};

/// Region from the panel field first, then tags, then the node name.
/// Short codes only match as whole tokens so "AUS" never reads as US.
const _flagRegionLabels = <String, String>{
  'HK': '香港',
  'MO': '澳门',
  'TW': '台湾',
  'JP': '日本',
  'KR': '韩国',
  'SG': '新加坡',
  'US': '美国',
  'CA': '加拿大',
  'GB': '英国',
  'DE': '德国',
  'FR': '法国',
  'NL': '荷兰',
  'AU': '澳大利亚',
  'IN': '印度',
  'TH': '泰国',
  'VN': '越南',
  'PH': '菲律宾',
  'MY': '马来西亚',
  'ID': '印度尼西亚',
  'RU': '俄罗斯',
  'TR': '土耳其',
  'BR': '巴西',
  'AE': '阿联酋',
  'CN': '中国',
  'CH': '瑞士',
  'SE': '瑞典',
  'NO': '挪威',
  'DK': '丹麦',
  'FI': '芬兰',
  'ES': '西班牙',
  'IT': '意大利',
  'PT': '葡萄牙',
  'PL': '波兰',
  'CZ': '捷克',
  'AT': '奥地利',
  'BE': '比利时',
  'IE': '爱尔兰',
  'NZ': '新西兰',
  'ZA': '南非',
  'MX': '墨西哥',
  'AR': '阿根廷',
  'CL': '智利',
  'CO': '哥伦比亚',
  'IL': '以色列',
  'SA': '沙特',
  'QA': '卡塔尔',
  'PK': '巴基斯坦',
  'BD': '孟加拉',
  'KH': '柬埔寨',
  'MM': '缅甸',
  'LA': '老挝',
  'MN': '蒙古',
  'KZ': '哈萨克斯坦',
  'UA': '乌克兰',
  'RO': '罗马尼亚',
  'HU': '匈牙利',
  'GR': '希腊',
  'EG': '埃及',
  'NG': '尼日利亚',
  'KE': '肯尼亚',
};

String? flagRegionCodeOf(String value) {
  final letters = <int>[];
  for (final rune in value.runes) {
    if (rune >= 0x1F1E6 && rune <= 0x1F1FF) letters.add(rune);
  }
  if (letters.length < 2) return null;
  return String.fromCharCodes([
    0x41 + letters[0] - 0x1F1E6,
    0x41 + letters[1] - 0x1F1E6,
  ]);
}

String regionOfNode({
  String region = '',
  List<String> tags = const [],
  String name = '',
}) {
  if (region.trim().isNotEmpty) return region.trim();
  final haystacks = [...tags, name];
  for (final haystack in haystacks) {
    final flag = flagRegionCodeOf(haystack);
    if (flag != null) return _flagRegionLabels[flag] ?? flag;
  }
  for (final entry in _regionKeywords.entries) {
    for (final keyword in entry.value) {
      for (final haystack in haystacks) {
        final lower = haystack.toLowerCase();
        if (keyword.length <= 2 && RegExp(r'^[a-z]+$').hasMatch(keyword)) {
          final tokens = lower.split(RegExp(r'[^a-z]+'));
          if (tokens.contains(keyword)) return entry.key;
        } else if (lower.contains(keyword)) {
          return entry.key;
        }
      }
    }
  }
  return '其他';
}

List<CatalogNode> buildNodeCatalog({
  required List<Group> groups,
  required Map<String, String> selectedMap,
  required List<XboardNode> panelNodes,
  Map<String, int?> delays = const {},
  ProxyMarks marks = const ProxyMarks(),
}) {
  final panelByName = {for (final node in panelNodes) node.name: node};
  final seen = <String>{};
  final catalog = <CatalogNode>[];
  CatalogNode row(String name, String type, Group? group) {
    final panel = panelByName[name];
    return CatalogNode(
      name: name,
      type: type.isNotEmpty ? type : (panel?.type ?? ''),
      groupName: group?.name,
      groupType: group?.type,
      rate: panel?.rate,
      tags: panel?.tags ?? const [],
      online: panel?.isOnline,
      maintenance: panel?.maintenance ?? false,
      sort: panel?.sort ?? 0,
      region: regionOfNode(
        region: panel?.region ?? '',
        tags: panel?.tags ?? const [],
        name: name,
      ),
      delayMs: delays[name],
      favorite: marks.isFavorite(name),
      recent: marks.isRecent(name),
      selected:
          group != null &&
          group.getCurrentSelectedName(selectedMap[group.name] ?? '') == name,
    );
  }

  // A node belongs to the first group that claims it, so selector
  // groups must claim before computed ones: a url-test group's current
  // node is its first member until a health check runs, and picking a
  // node there never moves the selection the catalog shows.
  final orderedGroups = [
    ...groups.where(
      (group) =>
          group.hidden != true &&
          group.name != 'GLOBAL' &&
          group.type == GroupType.Selector,
    ),
    ...groups.where(
      (group) =>
          group.hidden != true &&
          group.name != 'GLOBAL' &&
          group.type != GroupType.Selector,
    ),
    ...groups.where((group) => group.hidden == true || group.name == 'GLOBAL'),
  ];
  for (final group in orderedGroups) {
    for (final proxy in group.all) {
      if (!seen.add(proxy.name)) continue;
      if (const {
        'DIRECT',
        'REJECT',
        'REJECT-DROP',
        'PASS',
        'COMPATIBLE',
      }.contains(proxy.name)) {
        continue;
      }
      if (GroupTypeExtension.getGroupType(proxy.type) != null) continue;
      catalog.add(row(proxy.name, proxy.type, group));
    }
  }
  for (final node in panelNodes) {
    if (node.name.isEmpty || !seen.add(node.name)) continue;
    catalog.add(row(node.name, node.type, null));
  }
  return catalog;
}

List<CatalogNode> filterCatalog(List<CatalogNode> nodes, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return nodes;
  return [
    for (final node in nodes)
      if (node.name.toLowerCase().contains(needle) ||
          node.region.toLowerCase().contains(needle) ||
          localizeZh(node.region).toLowerCase().contains(needle) ||
          node.type.toLowerCase().contains(needle) ||
          node.tags.any((tag) => tag.toLowerCase().contains(needle)))
        node,
  ];
}

int _delayRank(CatalogNode node) {
  final delay = node.delayMs;
  if (delay == null) return 1 << 30;
  if (delay < 0) return 1 << 29;
  return delay;
}

List<CatalogNode> sortCatalog(List<CatalogNode> nodes, NodeSort sort) {
  final indexed = nodes.indexed.toList();
  int compare(CatalogNode a, CatalogNode b) {
    final usable = (b.usable ? 1 : 0).compareTo(a.usable ? 1 : 0);
    if (usable != 0) return usable;
    return switch (sort) {
      NodeSort.delay => _delayRank(a).compareTo(_delayRank(b)),
      NodeSort.rate => (a.rate ?? double.infinity).compareTo(
        b.rate ?? double.infinity,
      ),
      NodeSort.recommended => _recommendedCompare(a, b),
    };
  }

  indexed.sort((a, b) {
    final result = compare(a.$2, b.$2);
    return result != 0 ? result : a.$1.compareTo(b.$1);
  });
  return [for (final (_, node) in indexed) node];
}

int _recommendedCompare(CatalogNode a, CatalogNode b) {
  final favorite = (b.favorite ? 1 : 0).compareTo(a.favorite ? 1 : 0);
  if (favorite != 0) return favorite;
  final recent = (b.recent ? 1 : 0).compareTo(a.recent ? 1 : 0);
  if (recent != 0) return recent;
  final delay = _delayRank(a).compareTo(_delayRank(b));
  if (delay != 0) return delay;
  final sort = a.sort.compareTo(b.sort);
  if (sort != 0) return sort;
  return (a.rate ?? double.infinity).compareTo(b.rate ?? double.infinity);
}

/// Home node order (plan6 item 5): one flat list, pure delay ascending
/// with no region, favorite or scene banding; timed-out nodes sink below
/// measured ones, unmeasured nodes last, and the input order breaks ties
/// so the list never jumps between rebuilds.
List<CatalogNode> sortHomeNodes(List<CatalogNode> nodes) {
  final indexed = nodes.indexed.toList();
  indexed.sort((a, b) {
    final delay = _delayRank(a.$2).compareTo(_delayRank(b.$2));
    if (delay != 0) return delay;
    return a.$1.compareTo(b.$1);
  });
  return [for (final (_, node) in indexed) node];
}

/// 方案九第1项： the selected node is pinned at the position it held
/// when it was selected. [sorted] is the delay-ascending list; the
/// pinned node is lifted out and re-inserted at [pinnedIndex]
/// (clamped), and every other node keeps its delay order around it,
/// so a connectivity test or a node sync never moves the selection.
List<CatalogNode> pinSelectedHomeNode(
  List<CatalogNode> sorted, {
  required String? selectedName,
  required int? pinnedIndex,
}) {
  if (selectedName == null || pinnedIndex == null || sorted.length < 2) {
    return sorted;
  }
  final current = sorted.indexWhere((node) => node.name == selectedName);
  if (current < 0) return sorted;
  final target = pinnedIndex.clamp(0, sorted.length - 1);
  if (current == target) return sorted;
  final rest = [...sorted]..removeAt(current);
  rest.insert(target, sorted[current]);
  return rest;
}

/// The single checked node on home (plan3 item 1): the preferred name
/// (scene memory / current selection) when it is in the list, else the
/// first catalog-selected node; never more than one name.
String? effectiveSelectedNodeName(
  List<CatalogNode> nodes, {
  String? preferred,
}) {
  if (preferred != null && nodes.any((node) => node.name == preferred)) {
    return preferred;
  }
  for (final node in nodes) {
    if (node.selected) return node.name;
  }
  return null;
}

/// Region groups in first-appearance order of the already sorted list.
Map<String, List<CatalogNode>> groupCatalogByRegion(List<CatalogNode> nodes) {
  final grouped = <String, List<CatalogNode>>{};
  for (final node in nodes) {
    grouped.putIfAbsent(node.region, () => []).add(node);
  }
  return grouped;
}

/// The auto-pick: fastest measured usable node, cheapest rate on a tie,
/// then panel order. Unmeasured nodes only win when nothing was measured.
CatalogNode? autoSelectNode(List<CatalogNode> nodes) {
  final usable = [
    for (final node in nodes)
      if (node.usable) node,
  ];
  if (usable.isEmpty) return null;
  final measured = [
    for (final node in usable)
      if (node.delayMs != null && node.delayMs! > 0) node,
  ];
  final pool = measured.isEmpty ? usable : measured;
  return sortCatalog(
    pool,
    measured.isEmpty ? NodeSort.recommended : NodeSort.delay,
  ).first;
}

NodeEmptyReason nodeEmptyReason({
  required bool authed,
  required bool hasSubscriptionProfile,
  required int catalogCount,
}) {
  if (catalogCount > 0) return NodeEmptyReason.none;
  if (!authed) return NodeEmptyReason.signedOut;
  if (!hasSubscriptionProfile) return NodeEmptyReason.notSynced;
  return NodeEmptyReason.noNodes;
}

SubscriptionHealth subscriptionHealth({
  required bool authed,
  XboardSubscribe? subscribe,
  XboardBootstrap? bootstrap,
  int? deviceCount,
  bool syncFailed = false,
  bool banned = false,
  DateTime? now,
}) {
  if (!authed) return SubscriptionHealth.signedOut;
  final status = (bootstrap?.accountStatus.isNotEmpty ?? false)
      ? bootstrap!.accountStatus.toLowerCase()
      : (bootstrap?.subscriptionStatus.toLowerCase() ?? '');
  if (banned || status == 'banned' || status == 'disabled') {
    return SubscriptionHealth.banned;
  }
  final limit = bootstrap?.deviceLimit ?? subscribe?.deviceLimit;
  if (status == 'device_limit' ||
      (limit != null &&
          limit > 0 &&
          deviceCount != null &&
          deviceCount > limit)) {
    return SubscriptionHealth.deviceLimitReached;
  }
  if (status == 'insufficient_balance') {
    return SubscriptionHealth.insufficientBalance;
  }
  if (status == 'trial') return SubscriptionHealth.trial;
  if (syncFailed) return SubscriptionHealth.syncFailed;
  return SubscriptionHealth.ok;
}

/// Runs [run] up to [attempts] times, waiting [backoff] between tries.
/// The last failure is rethrown so callers can show it in plain language.
Future<T> retrying<T>(
  Future<T> Function() run, {
  int attempts = 2,
  Duration backoff = const Duration(milliseconds: 600),
  Future<void> Function(Duration)? wait,
}) async {
  var attempt = 0;
  while (true) {
    attempt++;
    try {
      return await run();
    } catch (_) {
      if (attempt >= attempts) rethrow;
      await (wait ?? Future<void>.delayed)(backoff * attempt);
    }
  }
}
