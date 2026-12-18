import 'package:shtong/common/app_flavor.dart';
import 'package:shtong/common/zh_hant_text.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/models/models.dart';

import 'logic.dart';

/// Scene selection (scheme 5 section 9): 普通跨境 / 办公社交 / AI应用.
/// 智能分流 and 全局代理 left the scene list for the home 路由规则 row,
/// which drives the core [Mode] directly; routing no longer follows the
/// scene. [work] is the 办公社交 scene (its panel group stays 开发办公）,
/// [social] collapses onto it, and [streaming], [smart] and [global]
/// survive only as legacy storage keys. AI 应用 keeps its level-2 split
/// ([AiApp]) and optional [AiTask] preference.
enum OverseasScenario { general, streaming, social, work, smart, global, ai }

/// The scenes the UI offers, in display order.
const sceneChoices = isPureVpnFlavor
    ? [OverseasScenario.general, OverseasScenario.work]
    : [OverseasScenario.general, OverseasScenario.work, OverseasScenario.ai];

/// Level-2 under AI 应用: which AI to use.
enum AiApp { general, chatgpt, claude, muse, gemini }

extension AiAppInfo on AiApp {
  String get storageKey => name;

  /// Vendor prefix of this app's models; null for 通用 AI (no vendor pin).
  String? get provider => switch (this) {
    AiApp.chatgpt => 'openai',
    AiApp.claude => 'anthropic',
    AiApp.muse => 'meta-llama',
    AiApp.gemini => 'google',
    AiApp.general => null,
  };

  /// Panel-generated proxy group for this app.
  String get groupName => switch (this) {
    AiApp.general => 'AI应用',
    AiApp.chatgpt => 'ChatGPT',
    AiApp.claude => 'Claude',
    AiApp.muse => 'Muse',
    AiApp.gemini => 'Gemini',
  };

  static AiApp fromStorageKey(String? key) {
    for (final app in AiApp.values) {
      if (app.name == key) return app;
    }
    return AiApp.general;
  }
}

/// Optional task preference inside an AI app; [none] means the app's
/// default best model. A task fine-tunes within the app, never switches it.
enum AiTask { none, chat, coding, translate, longform, writing, review }

extension AiTaskInfo on AiTask {
  String get storageKey => name;

  static AiTask fromStorageKey(String? key) {
    for (final task in AiTask.values) {
      if (task.name == key) return task;
    }
    return AiTask.none;
  }
}

extension OverseasScenarioInfo on OverseasScenario {
  String get storageKey => name;

  bool get isAi => canonical == OverseasScenario.ai;

  /// Legacy scenes collapse onto their successor scene. A stored 智能分流
  /// or 全局代理 scene lands on 普通跨境； the routing it implied already
  /// persists as the core mode, so nothing about routing changes.
  OverseasScenario get canonical => switch (this) {
    OverseasScenario.streaming => OverseasScenario.general,
    OverseasScenario.social => OverseasScenario.work,
    OverseasScenario.smart => OverseasScenario.general,
    OverseasScenario.global => OverseasScenario.general,
    _ => this,
  };

  /// Panel-generated proxy group for this scene; null for the general scene,
  /// which uses the main selector group. The AI group depends on [app].
  String? groupNameFor(AiApp app) => switch (this) {
    OverseasScenario.general => null,
    OverseasScenario.smart => null,
    OverseasScenario.global => 'GLOBAL',
    OverseasScenario.ai => app.groupName,
    OverseasScenario.streaming => '流媒体',
    OverseasScenario.social => '社交通讯',
    OverseasScenario.work => '开发办公',
  };

  static OverseasScenario fromStorageKey(String? key) {
    // Stored flat AI scenes from before the simplification land on AI 应用;
    // the app itself is recovered by AiAppNotifier from the same key.
    if (isPureVpnFlavor && key == 'ai') return OverseasScenario.general;
    if (key == 'chatgpt' ||
        key == 'claude' ||
        key == 'muse' ||
        key == 'gemini') {
      return isPureVpnFlavor ? OverseasScenario.general : OverseasScenario.ai;
    }
    for (final scenario in OverseasScenario.values) {
      if (scenario.name == key) return scenario.canonical;
    }
    return OverseasScenario.general;
  }
}

const aiExcludedRegionCodes = {'HK', 'MO', 'CN'};

const _preferredRegionCodes = [
  'US',
  'JP',
  'SG',
  'TW',
  'KR',
  'GB',
  'DE',
  'FR',
  'NL',
  'CA',
  'AU',
];

const _regionCodeKeywords = <String, List<String>>{
  'HK': ['hk', 'hong kong', 'hongkong', '香港'],
  'MO': ['mo', 'macao', 'macau', '澳门', '澳門'],
  'CN': ['cn', 'china', '中国', '中國', '大陆', '大陸', '内地', '內地'],
  'TW': ['tw', 'taiwan', 'taipei', '台湾', '台灣', '台北', '高雄', '台中'],
  'JP': [
    'jp',
    'japan',
    'tokyo',
    'osaka',
    '日本',
    '东京',
    '東京',
    '大阪',
    '名古屋',
    '福冈',
    '横滨',
  ],
  'KR': ['kr', 'korea', 'seoul', '韩国', '韓國', '首尔', '首爾', '釜山'],
  'SG': ['sg', 'singapore', '新加坡', '狮城', '獅城'],
  'US': [
    'us',
    'usa',
    'united states',
    'america',
    'los angeles',
    '洛杉矶',
    '洛杉磯',
    'san jose',
    '圣何塞',
    '聖何塞',
    'seattle',
    '西雅图',
    '西雅圖',
    'dallas',
    '达拉斯',
    '達拉斯',
    'silicon valley',
    '硅谷',
    '矽谷',
    'new york',
    '纽约',
    '紐約',
    'chicago',
    '芝加哥',
    'phoenix',
    '凤凰城',
    'denver',
    '丹佛',
    'miami',
    '迈阿密',
    'boston',
    '波士顿',
    'houston',
    '休斯顿',
    'atlanta',
    '亚特兰大',
    'ashburn',
    '阿什本',
    '美国',
    '美國',
  ],
  'CA': ['ca', 'canada', 'toronto', '加拿大', '多伦多', '多倫多', '温哥华', '蒙特利尔'],
  'GB': [
    'gb',
    'uk',
    'united kingdom',
    'london',
    '英国',
    '英國',
    '伦敦',
    '倫敦',
    '曼彻斯特',
  ],
  'DE': ['de', 'germany', 'frankfurt', '德国', '德國', '法兰克福', '法蘭克福'],
  'FR': ['fr', 'france', 'paris', '法国', '法國', '巴黎'],
  'NL': ['nl', 'netherlands', 'amsterdam', '荷兰', '荷蘭', '阿姆斯特丹'],
  'AU': [
    'au',
    'australia',
    'sydney',
    '澳大利亚',
    '澳大利亞',
    '悉尼',
    '墨尔本',
    '布里斯班',
    '珀斯',
  ],
  'IN': ['in', 'india', 'mumbai', '印度', '孟买', '孟買', '德里', '班加罗尔'],
  'TH': ['th', 'thailand', 'bangkok', '泰国', '泰國', '曼谷'],
  'VN': ['vn', 'vietnam', '越南'],
  'PH': ['ph', 'philippines', 'manila', '菲律宾', '菲律賓', '马尼拉', '馬尼拉'],
  'MY': ['my', 'malaysia', 'kuala lumpur', '马来西亚', '馬來西亞', '吉隆坡'],
  'ID': ['id', 'indonesia', 'jakarta', '印度尼西亚', '印度尼西亞', '雅加达', '雅加達'],
  'RU': ['ru', 'russia', 'moscow', '俄罗斯', '俄羅斯', '莫斯科'],
  'TR': ['tr', 'turkey', 'istanbul', '土耳其', '伊斯坦布尔', '伊斯坦布爾'],
  'BR': ['br', 'brazil', '巴西'],
  'AE': ['ae', 'uae', 'dubai', '阿联酋', '阿聯酋', '迪拜'],
  'CH': ['ch', 'switzerland', 'zurich', '瑞士', '苏黎世'],
  'SE': ['se', 'sweden', 'stockholm', '瑞典', '斯德哥尔摩'],
  'NO': ['no', 'norway', 'oslo', '挪威', '奥斯陆'],
  'DK': ['dk', 'denmark', 'copenhagen', '丹麦', '哥本哈根'],
  'FI': ['fi', 'finland', 'helsinki', '芬兰', '赫尔辛基'],
  'ES': ['es', 'spain', 'madrid', '西班牙', '马德里'],
  'IT': ['it', 'italy', 'milan', '意大利', '米兰', '罗马'],
  'PT': ['pt', 'portugal', 'lisbon', '葡萄牙', '里斯本'],
  'PL': ['pl', 'poland', 'warsaw', '波兰', '华沙'],
  'CZ': ['cz', 'czech', 'prague', '捷克', '布拉格'],
  'AT': ['at', 'austria', 'vienna', '奥地利', '维也纳'],
  'BE': ['be', 'belgium', 'brussels', '比利时', '布鲁塞尔'],
  'IE': ['ie', 'ireland', 'dublin', '爱尔兰', '都柏林'],
  'NZ': ['nz', 'new zealand', 'auckland', '新西兰', '奥克兰'],
  'ZA': ['za', 'south africa', 'johannesburg', '南非', '约翰内斯堡'],
  'MX': ['mx', 'mexico', '墨西哥'],
  'AR': ['ar', 'argentina', '阿根廷'],
  'CL': ['cl', 'chile', 'santiago', '智利', '圣地亚哥'],
  'IL': ['il', 'israel', 'tel aviv', '以色列', '特拉维夫'],
  'SA': ['sa', 'saudi', 'riyadh', '沙特', '利雅得'],
  'QA': ['qa', 'qatar', 'doha', '卡塔尔', '多哈'],
  'PK': ['pk', 'pakistan', 'karachi', '巴基斯坦', '卡拉奇'],
  'BD': ['bd', 'bangladesh', 'dhaka', '孟加拉', '达卡'],
  'KH': ['kh', 'cambodia', 'phnom penh', '柬埔寨', '金边'],
  'MM': ['mm', 'myanmar', 'yangon', '缅甸', '仰光'],
  'LA': ['la', 'laos', 'vientiane', '老挝', '万象'],
  'MN': ['mn', 'mongolia', 'ulaanbaatar', '蒙古', '乌兰巴托'],
  'KZ': ['kz', 'kazakhstan', 'almaty', '哈萨克斯坦', '阿拉木图'],
  'UA': ['ua', 'ukraine', 'kyiv', '乌克兰', '基辅'],
  'RO': ['ro', 'romania', 'bucharest', '罗马尼亚', '布加勒斯特'],
  'HU': ['hu', 'hungary', 'budapest', '匈牙利', '布达佩斯'],
  'GR': ['gr', 'greece', 'athens', '希腊', '雅典'],
  'EG': ['eg', 'egypt', 'cairo', '埃及', '开罗'],
  'NG': ['ng', 'nigeria', 'lagos', '尼日利亚', '拉各斯'],
  'KE': ['ke', 'kenya', 'nairobi', '肯尼亚', '内罗毕'],
};

String? _flagRegionCode(String value) {
  final letters = <int>[];
  for (final rune in value.runes) {
    if (rune >= 0x1F1E6 && rune <= 0x1F1FF) letters.add(rune);
  }
  if (letters.length < 2) return null;
  final code = String.fromCharCodes([
    0x41 + letters[0] - 0x1F1E6,
    0x41 + letters[1] - 0x1F1E6,
  ]);
  return code;
}

bool _matchesRegionCode(String code, String haystack) {
  final lower = haystack.toLowerCase();
  for (final keyword in _regionCodeKeywords[code]!) {
    if (keyword.length <= 3 && RegExp(r'^[a-z]+$').hasMatch(keyword)) {
      if (lower.split(RegExp(r'[^a-z]+')).contains(keyword)) return true;
    } else if (lower.contains(keyword)) {
      return true;
    }
  }
  return false;
}

/// Normalised region code from the panel region field, tags, then the node
/// name (flags included). Null means unknown; AI scenes never pick unknown.
String? regionCodeOf({
  String region = '',
  List<String> tags = const [],
  String name = '',
}) {
  final haystacks = [region, ...tags, name];
  for (final haystack in haystacks) {
    final flag = _flagRegionCode(haystack);
    if (flag != null) return flag;
  }
  final bare = region.trim().toUpperCase();
  if (RegExp(r'^[A-Z]{2}$').hasMatch(bare)) return bare;
  if (region.trim().isNotEmpty) {
    for (final code in _regionCodeKeywords.keys) {
      if (_matchesRegionCode(code, region)) return code;
    }
  }
  for (final code in _regionCodeKeywords.keys) {
    for (final haystack in haystacks) {
      if (_matchesRegionCode(code, haystack)) return code;
    }
  }
  return null;
}

String? regionCodeOfNode(CatalogNode node) =>
    regionCodeOf(region: node.region, tags: node.tags, name: node.name);

bool scenarioEligible(CatalogNode node, OverseasScenario scenario) {
  if (!node.usable) return false;
  final code = regionCodeOfNode(node);
  if (scenario.isAi) {
    return code != null && !aiExcludedRegionCodes.contains(code);
  }
  return code != 'CN';
}

/// Why nodes were left out of a scene pick, for an honest failure line
/// instead of a bare "no eligible node".
class SceneEligibilityBreakdown {
  const SceneEligibilityBreakdown({
    required this.total,
    required this.eligible,
    required this.excludedRegion,
    required this.unknownRegion,
    required this.unusable,
  });

  final int total;
  final int eligible;
  final int excludedRegion;
  final int unknownRegion;
  final int unusable;

  String describe() => localizeZh(
    '共 $total 个节点：合格 $eligible 个、港澳/大陆排除 $excludedRegion 个、'
    '地区未知 $unknownRegion 个、不可用 $unusable 个',
  );
}

SceneEligibilityBreakdown sceneEligibilityBreakdown(
  List<CatalogNode> nodes,
  OverseasScenario scenario,
) {
  var eligible = 0;
  var excluded = 0;
  var unknown = 0;
  var unusable = 0;
  for (final node in nodes) {
    if (!node.usable) {
      unusable++;
      continue;
    }
    final code = regionCodeOfNode(node);
    if (code == null) {
      unknown++;
      if (!scenario.isAi) eligible++;
    } else if (scenario.isAi
        ? aiExcludedRegionCodes.contains(code)
        : code == 'CN') {
      excluded++;
    } else {
      eligible++;
    }
  }
  return SceneEligibilityBreakdown(
    total: nodes.length,
    eligible: eligible,
    excludedRegion: excluded,
    unknownRegion: unknown,
    unusable: unusable,
  );
}

int _regionPreference(String? code) {
  final index = _preferredRegionCodes.indexOf(code ?? '');
  return index < 0 ? _preferredRegionCodes.length : index;
}

/// Best eligible node for a scene: online first, then favorites/recent,
/// measured delay, preferred region, rate, panel order. Nodes that failed
/// a live verification this session ([demoted]) sink below all others.
CatalogNode? selectScenarioNode(
  List<CatalogNode> nodes,
  OverseasScenario scenario, {
  Set<String> demoted = const {},
}) {
  final ranked = rankScenarioNodes(nodes, scenario, demoted: demoted);
  return ranked.firstOrNull;
}

/// Ranked eligible nodes for a scene, best first; the verification gate
/// walks this list until one node actually connects.
List<CatalogNode> rankScenarioNodes(
  List<CatalogNode> nodes,
  OverseasScenario scenario, {
  Set<String> demoted = const {},
}) {
  var eligible = [
    for (final node in nodes)
      if (scenarioEligible(node, scenario)) node,
  ];
  if (eligible.isEmpty && scenario.isAi) {
    // Region recognition already ran (flag, panel field, name); when it
    // still cannot place any node, unknown-region nodes become last
    // resort candidates and the live probe decides, instead of the
    // whole list being written off as ineligible.
    eligible = [
      for (final node in nodes)
        if (node.usable && regionCodeOfNode(node) == null) node,
    ];
  }
  if (eligible.isEmpty) return const [];
  final indexed = eligible.indexed.toList();
  int delayRank(CatalogNode node) {
    final delay = node.delayMs;
    if (delay == null) return 1 << 30;
    if (delay < 0) return 1 << 29;
    return delay;
  }

  indexed.sort((a, b) {
    int compare() {
      final demote = (demoted.contains(a.$2.name) ? 1 : 0).compareTo(
        demoted.contains(b.$2.name) ? 1 : 0,
      );
      if (demote != 0) return demote;
      final online = (b.$2.online == true ? 1 : 0).compareTo(
        a.$2.online == true ? 1 : 0,
      );
      if (online != 0) return online;
      final favorite = (b.$2.favorite ? 1 : 0).compareTo(a.$2.favorite ? 1 : 0);
      if (favorite != 0) return favorite;
      final recent = (b.$2.recent ? 1 : 0).compareTo(a.$2.recent ? 1 : 0);
      if (recent != 0) return recent;
      final delay = delayRank(a.$2).compareTo(delayRank(b.$2));
      if (delay != 0) return delay;
      final region = _regionPreference(
        regionCodeOfNode(a.$2),
      ).compareTo(_regionPreference(regionCodeOfNode(b.$2)));
      if (region != 0) return region;
      final rate = (a.$2.rate ?? double.infinity).compareTo(
        b.$2.rate ?? double.infinity,
      );
      if (rate != 0) return rate;
      final sort = a.$2.sort.compareTo(b.$2.sort);
      if (sort != 0) return sort;
      return a.$1.compareTo(b.$1);
    }

    return compare();
  });
  return [for (final entry in indexed) entry.$2];
}

/// The group a scene selection writes to: the panel-generated scene group
/// when the subscription carries it, otherwise the main visible selector
/// (older subscriptions still get an eligible node picked for them).
Group? scenarioGroupFor(
  List<Group> groups,
  OverseasScenario scenario, {
  AiApp app = AiApp.general,
}) {
  final groupName = scenario.groupNameFor(app);
  if (groupName != null) {
    for (final group in groups) {
      if (group.name == groupName) return group;
    }
  }
  final sceneGroupNames = {
    for (final item in OverseasScenario.values)
      item.groupNameFor(AiApp.general),
    for (final aiApp in AiApp.values) aiApp.groupName,
  }.whereType<String>().toSet();
  for (final group in groups) {
    if (group.hidden == true ||
        group.name == 'GLOBAL' ||
        sceneGroupNames.contains(group.name) ||
        group.type != GroupType.Selector) {
      continue;
    }
    return group;
  }
  for (final group in groups) {
    if (group.name != 'GLOBAL' && !sceneGroupNames.contains(group.name)) {
      return group;
    }
  }
  return null;
}

/// Whether the node currently selected for [scenario] is still eligible
/// after a subscription update; false also when it vanished.
bool scenarioSelectionStillEligible({
  required List<CatalogNode> nodes,
  required OverseasScenario scenario,
  required String? selectedNodeName,
}) {
  if (selectedNodeName == null || selectedNodeName.isEmpty) return false;
  for (final node in nodes) {
    if (node.name == selectedNodeName) {
      return scenarioEligible(node, scenario);
    }
  }
  return false;
}
