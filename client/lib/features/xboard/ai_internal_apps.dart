import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:archive/archive.dart';

import 'ai_app_usage.dart';
import 'ai_common.dart';
import 'models.dart';

/// 对话气泡通则（方案 1.2）: user bubbles are light blue with dark
/// text on every AI page; links, quotes and code keep enough contrast
/// on that ground, and AI replies sit on the plain light page.
abstract final class AiBubbleColors {
  static const userBackground = Color(0xffdbeafe);
  static const userText = Color(0xff17233b);
  static const link = Color(0xff0b4ea2);
  static const quote = Color(0xff475569);
  static const codeText = Color(0xff1e293b);
  static const codeBackground = Color(0xffc9dcf5);
  static const replyText = Color(0xff1c1c1e);
}

/// The six internal apps in shelf order （方案十二第4项： the old
/// 联网搜索 app is gone, its ability lives in the AI chat). The
/// server list renames/reorders these; it can never add an external
/// entry because unknown keys — `search` included — are dropped.
const aiInternalAppKeys = [
  'image',
  'translate',
  'learn',
  'ppt',
  'data',
  'skydive',
  'writing',
  'docqa',
  'resume',
  'contract',
  'code',
  'travel',
  'recipe',
  'adcopy',
];

/// AI应用商店分类（slug -> 中文），后台 config.category 下发优先，
/// 客户端出厂归类兜底。
const aiStoreCategories = <String, String>{
  'home': '家居生活',
  'work': '工作学习',
  'culture': '文化',
  'health': '健康',
  'travel': '旅行',
  'shopping': '购物',
  'fun': '娱乐',
};

const aiStoreAppCategories = <String, String>{
  'image': 'culture',
  'translate': 'culture',
  'learn': 'work',
  'ppt': 'work',
  'data': 'work',
  'skydive': 'work',
  'writing': 'work',
  'docqa': 'work',
  'resume': 'work',
  'contract': 'work',
  'code': 'work',
  'travel': 'travel',
  'recipe': 'home',
  'adcopy': 'shopping',
};

/// Retired app keys: never resurrect from a server registry row,
/// even if the panel still sends one (search, words).
const aiRetiredAppKeys = {'search', 'words'};

/// 方案十二第2项宣传语（后台可改，服务端下发优先）。
const aiInternalAppSlogans = <String, String>{
  'image': '一句话，生成你想要的图',
  'translate': '说中文，通天下',
  'learn': '拍下题目，讲清每一步',
  'ppt': '给个主题，还你一份 PPT',
  'data': '上传表格，结论自己说话',
  'skydive': '开口吩咐，电脑自己干活',
  'writing': '一句话，成文成稿',
  'docqa': '长文太长，先问它',
  'resume': '简历过关，面试不慌',
  'contract': '签之前，先看清风险',
  'code': '写代码，有个搭档',
  'travel': '行程安排，明明白白',
  'recipe': '冰箱里有什么，就吃什么',
  'adcopy': '卖点一句话说清',
};

List<XboardAiInternalApp> aiBuiltInInternalApps() => [
  for (final app in _aiBuiltInApps)
    app.copyWith(
      slogan: aiInternalAppSlogans[app.key] ?? '',
      keywords: aiInternalAppKeywords[app.key] ?? const [],
      category: aiStoreAppCategories[app.key] ?? 'work',
      categoryLabel:
          aiStoreCategories[aiStoreAppCategories[app.key]] ?? '工作学习',
      featured: app.key == 'image',
    ),
];

const _aiBuiltInApps = <XboardAiInternalApp>[
  XboardAiInternalApp(
    key: 'image',
    name: '图像生成',
    description: '输入描述生成图片，也可上传参考图改图',
    icon: 'photos',
    sort: 1,
    placeholder: '输入图像描述',
  ),
  XboardAiInternalApp(
    key: 'translate',
    name: '翻译助手',
    description: '文本、图片、语音翻译，支持语气与术语',
    icon: 'language',
    sort: 3,
    placeholder: '输入要翻译的文字',
  ),
  XboardAiInternalApp(
    key: 'learn',
    name: '拍照识题',
    description: '拍下题目，识别题干后分步讲解',
    icon: 'camera',
    sort: 4,
    placeholder: '补充说明或追问（先拍照识题）',
  ),
  XboardAiInternalApp(
    key: 'ppt',
    name: 'PPT助手',
    description: '主题、大纲或文档生成演示文稿，可导出',
    icon: 'layers',
    sort: 5,
    placeholder: '输入 PPT 主题，或粘贴大纲',
  ),
  XboardAiInternalApp(
    key: 'data',
    name: '数据分析助手',
    description: '上传表格自然语言提问，图表与结论可核查',
    icon: 'data',
    sort: 6,
    placeholder: '输入分析问题，如：按月份统计销售额',
  ),
  XboardAiInternalApp(
    key: 'skydive',
    name: 'Skydive',
    description: '电脑操作 Agent（桌面端专属）',
    icon: 'devices',
    sort: 7,
    desktopOnly: true,
    placeholder: '说出或输入指令，如：打开浏览器搜索今天的天气',
  ),
  XboardAiInternalApp(
    key: 'writing',
    name: '写作助手',
    description: '文案、公文、邮件、文章，一键成稿可改语气',
    icon: 'writing',
    sort: 11,
    placeholder: '说清要写什么，如：给客户写一封延期交付的致歉邮件',
    programType: 'chat',
    isBuiltin: false,
    programWelcome: '告诉我写什么、给谁看、什么语气，我来成稿。',
  ),
  XboardAiInternalApp(
    key: 'docqa',
    name: '长文总结/文档问答',
    description: '粘贴长文或文档内容，总结要点并答疑',
    icon: 'doc',
    sort: 12,
    placeholder: '粘贴长文，或先提问再贴内容',
    programType: 'chat',
    isBuiltin: false,
    programWelcome: '把长文粘贴进来，我先总结要点，你再追问细节。',
  ),
  XboardAiInternalApp(
    key: 'resume',
    name: '简历面试',
    description: '简历优化、岗位匹配、模拟面试问答',
    icon: 'resume',
    sort: 13,
    placeholder: '粘贴简历，或说目标岗位开始模拟面试',
    programType: 'chat',
    isBuiltin: false,
    programWelcome: '粘贴你的简历，或告诉我目标岗位，我们开始。',
  ),
  XboardAiInternalApp(
    key: 'contract',
    name: '合同审查',
    description: '粘贴合同条款，标出风险点与修改建议',
    icon: 'contract',
    sort: 14,
    placeholder: '粘贴合同全文或关键条款',
    programType: 'chat',
    isBuiltin: false,
    programWelcome: '粘贴合同，我逐条标风险。提示：不构成法律意见。',
  ),
  XboardAiInternalApp(
    key: 'code',
    name: '代码助手',
    description: '写代码、改 bug、讲思路、补注释',
    icon: 'code',
    sort: 15,
    placeholder: '描述需求，或粘贴报错与代码',
    programType: 'chat',
    isBuiltin: false,
    programWelcome: '说需求或贴代码，我写给你看并讲清思路。',
  ),
  XboardAiInternalApp(
    key: 'travel',
    name: '旅行规划',
    description: '按天排路线、预算与注意事项',
    icon: 'travel',
    sort: 16,
    placeholder: '如：京都 4 天，2 人，预算 8000，爱吃爱逛',
    programType: 'chat',
    isBuiltin: false,
    programWelcome: '告诉我目的地、天数、人数和预算，我排行程。',
  ),
  XboardAiInternalApp(
    key: 'recipe',
    name: '菜谱',
    description: '按现有食材出菜谱，步骤与用量写清',
    icon: 'recipe',
    sort: 17,
    placeholder: '如：冰箱有鸡蛋番茄豆腐，做两菜一汤',
    programType: 'chat',
    isBuiltin: false,
    programWelcome: '告诉我现有食材和口味，我出菜谱。',
  ),
  XboardAiInternalApp(
    key: 'adcopy',
    name: '广告文案',
    description: '产品卖点、标题、短文案多版本',
    icon: 'adcopy',
    sort: 18,
    placeholder: '如：给一款降噪耳机写 5 条小红书标题',
    programType: 'chat',
    isBuiltin: false,
    programWelcome: '说清产品和投放渠道，我出多版本文案。',
  ),
];

/// Server registry over the built-ins （方案2第6项 应用仓库化）:
/// the panel is the app warehouse — built-ins merge as before, and
/// apps the admin added by hand (unknown keys, program_type=chat)
/// join the shelf with their synced name/注释/program. Disabled
/// entries drop out; retired keys (aiRetiredAppKeys) never resurrect.
/// An empty or unreachable server list is the built-ins alone, so
/// the page never blanks.
List<XboardAiInternalApp> aiMergeInternalApps(
  List<XboardAiInternalApp> server,
) {
  final builtIn = {for (final app in aiBuiltInInternalApps()) app.key: app};
  final merged = <String, XboardAiInternalApp>{...builtIn};
  for (final app in server) {
    final base = builtIn[app.key];
    if (base == null) {
      // Only admin-added chat programs join; stray/external entries
      // without a stored program still never render.
      if (!app.enabled ||
          app.key.isEmpty ||
          aiRetiredAppKeys.contains(app.key) ||
          !app.isGenericChat) {
        continue;
      }
      merged[app.key] = app;
      continue;
    }
    if (!app.enabled) {
      merged.remove(app.key);
      continue;
    }
    merged[app.key] = XboardAiInternalApp(
      key: app.key,
      // 方案十一 1.9: 旧名称已改名拍照识题，旧服务端名称不复活。
      name: app.key == 'learn'
          ? base.name
          : (app.name.isEmpty ? base.name : app.name),
      description: app.description.isEmpty ? base.description : app.description,
      icon: app.icon.isEmpty ? base.icon : app.icon,
      sort: app.sort == 0 ? base.sort : app.sort,
      enabled: true,
      desktopOnly: app.desktopOnly || base.desktopOnly,
      // 方案第8项： image wording is fixed client-side so a panel
      // still sending the old sentence cannot resurrect it.
      placeholder: app.key == 'image'
          ? base.placeholder
          : (app.placeholder.isEmpty ? base.placeholder : app.placeholder),
      defaultModel: app.defaultModel,
      models: app.models,
      config: app.config,
      slogan: app.slogan.isEmpty ? base.slogan : app.slogan,
      recommended: app.recommended,
      recommendSort: app.recommendSort,
      defaultMode: app.defaultMode,
      defaultModelSource: app.defaultModelSource,
      defaultModelNotice: app.defaultModelNotice,
      freeModelAvailable: app.freeModelAvailable,
      releasedAt: app.releasedAt > 0 ? app.releasedAt : base.releasedAt,
      keywords: [
        ...base.keywords,
        for (final keyword in app.keywords)
          if (!base.keywords.contains(keyword)) keyword,
      ],
      requiresVpn: app.requiresVpn ?? base.requiresVpn,
      vpnScene: app.vpnScene.isEmpty ? base.vpnScene : app.vpnScene,
      usageCount: app.usageCount,
      lastUsedAt: app.lastUsedAt,
      programType: app.programType,
      isBuiltin: app.isBuiltin,
      programWelcome: app.programWelcome.isEmpty
          ? base.programWelcome
          : app.programWelcome,
      category: app.category.isEmpty ? base.category : app.category,
      categoryLabel: app.categoryLabel.isEmpty
          ? (aiStoreCategories[app.category] ?? base.categoryLabel)
          : app.categoryLabel,
      featured: app.featured || base.featured,
    );
  }
  final apps = merged.values.toList()
    ..sort((a, b) {
      final bySort = a.sort.compareTo(b.sort);
      if (bySort != 0) return bySort;
      final ai = aiInternalAppKeys.indexOf(a.key);
      final bi = aiInternalAppKeys.indexOf(b.key);
      return (ai < 0 ? 1 << 20 : ai).compareTo(bi < 0 ? 1 << 20 : bi);
    });
  return apps;
}

/// Normalizes a panel category spelling to the three client groups
/// （方案十）: 顶级 / 开源 / 免费.
String aiAppModelCategory(String raw) => aiModelCategoryKey(raw);

String aiAppCategoryLabel(String category) => switch (category) {
  'free' => '免费模型',
  'open' => '开源模型',
  _ => '顶级模型',
};

/// The ten-model pool for one app: 顶级 4 / 开源 3 / 免费 3,
/// allowed models first inside each group; models the app cannot
/// run stay in the pool greyed out, never hidden. The app's own
/// synced rows win; on an older panel the pool is built from the
/// overview categories (or the classified catalog) and allowed is
/// derived from the app's capability need. A short category stays
/// short — no backfill from another category.
List<XboardAiAppModel> aiAppModelPool(
  XboardAiInternalApp app,
  XboardAiOverview overview,
) {
  var rows = [
    for (final model in app.models)
      if (model.id.isNotEmpty)
        model.copyWith(
          supportsImage:
              model.supportsImage ||
              (overview.modelById(model.id)?.supportsVision ?? false),
          // 拍照识题只认支持图片的模型（方案十一 1.9）。
          allowed: app.key == 'learn'
              ? model.allowed &&
                    (model.supportsImage ||
                        (overview.modelById(model.id)?.supportsVision ?? false))
              : model.allowed,
        ),
  ];
  if (rows.isEmpty) rows = _poolFromOverview(app, overview);
  final buckets = <String, List<XboardAiAppModel>>{
    'top': [],
    'open': [],
    'free': [],
  };
  final seen = <String>{};
  for (final row in rows) {
    if (!seen.add(row.id)) continue;
    final category = aiModelCategoryKey(row.category);
    buckets[category]!.add(row.copyWith(category: category));
  }
  return [
    ..._allowedFirst(buckets['top']!).take(aiTopModelCap),
    ..._allowedFirst(buckets['open']!).take(aiOpenModelCap),
    ..._allowedFirst(buckets['free']!).take(aiFreeModelCap),
  ];
}

List<XboardAiAppModel> _allowedFirst(List<XboardAiAppModel> rows) {
  final indexed = rows.indexed.toList()
    ..sort((a, b) {
      final allowed = (a.$2.allowed ? 0 : 1).compareTo(b.$2.allowed ? 0 : 1);
      return allowed != 0 ? allowed : a.$1.compareTo(b.$1);
    });
  return [for (final (_, row) in indexed) row];
}

List<XboardAiAppModel> _poolFromOverview(
  XboardAiInternalApp app,
  XboardAiOverview overview,
) {
  bool allowedOf(XboardAiModel model) {
    return switch (app.key) {
      'image' =>
        model.category.toLowerCase().contains('image') ||
            model.capabilities.any(
              (item) => item.toLowerCase().contains('image'),
            ),
      'skydive' => model.supportsVision && model.supportsTools,
      'learn' => model.supportsVision && !model.isEmbedding,
      _ => !model.isEmbedding,
    };
  }

  String hintOf(XboardAiModel model) {
    final cny = aiModelCnyPrice(model, overview.pricing);
    if (cny != null) return '¥${cny.toStringAsFixed(2)}/百万Token';
    if (model.priceTier == 'free') return '免费';
    return '';
  }

  XboardAiAppModel rowOf(XboardAiModel model, String category) {
    final catalog = overview.modelById(model.id) ?? model;
    return XboardAiAppModel(
      id: catalog.id,
      name: catalog.name.isEmpty ? catalog.id : catalog.name,
      category: category,
      allowed: allowedOf(catalog),
      priceHint: hintOf(catalog),
      supportsImage: catalog.supportsVision,
    );
  }

  final rows = <XboardAiAppModel>[];
  if (overview.modelCategories.isNotEmpty) {
    for (final entry in overview.modelCategories.entries) {
      final category = aiModelCategoryKey(entry.key);
      for (final model in entry.value) {
        rows.add(rowOf(model, category));
      }
    }
    return rows;
  }
  for (final model in overview.models) {
    final category = switch (aiModelGroupOf(model)) {
      AiModelGroup.free => 'free',
      AiModelGroup.open => 'open',
      AiModelGroup.top => 'top',
    };
    rows.add(rowOf(model, category));
  }
  return rows;
}

/// Which pooled model an app page starts on （方案十一 1.10): the
/// remembered manual pick while it stays usable, else — when the
/// panel explicitly specifies a default (`default_mode: specified`)
/// — that model, else the first usable free model in rank order
/// (顺延 as free models rotate), else the cheapest usable model.
/// [requireImage] narrows usable to image-capable models.
/// [replacedFrom] names a rotated-out manual/panel pick so the page
/// can提示； [noFree] is true when the fallback is a paid model
/// because no usable free model exists (page must明示扣费）.
({XboardAiAppModel? model, String? replacedFrom, bool noFree})
aiAppDefaultResolution(
  XboardAiInternalApp app,
  List<XboardAiAppModel> pool, {
  String? storedId,
  bool requireImage = false,
}) {
  bool usable(XboardAiAppModel model) =>
      model.allowed && (!requireImage || model.supportsImage);
  XboardAiAppModel? usableById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final model in pool) {
      if (model.id == id && usable(model)) return model;
    }
    return null;
  }

  final stored = usableById(storedId);
  if (stored != null) {
    return (model: stored, replacedFrom: null, noFree: false);
  }
  final mode = app.defaultMode.isNotEmpty
      ? app.defaultMode
      : '${app.config['default_mode'] ?? ''}';
  final panel = usableById(app.defaultModel);
  if (panel != null &&
      (mode == 'specified' ||
          mode == 'manual' ||
          app.defaultModelSource.isNotEmpty)) {
    return (
      model: panel,
      replacedFrom: (storedId != null && storedId.isNotEmpty) ? storedId : null,
      noFree: app.defaultModelSource == 'cheapest',
    );
  }
  final free = pool.where((m) => usable(m) && m.category == 'free').firstOrNull;
  if (free != null) {
    return (
      model: free,
      replacedFrom: (storedId != null && storedId.isNotEmpty) ? storedId : null,
      noFree: false,
    );
  }
  final usablePool = pool.where(usable).toList()
    ..sort((a, b) {
      final centsA = aiPriceHintCents(a.priceHint) ?? 1 << 30;
      final centsB = aiPriceHintCents(b.priceHint) ?? 1 << 30;
      return centsA.compareTo(centsB);
    });
  return (
    model: usablePool.firstOrNull,
    replacedFrom: (storedId != null && storedId.isNotEmpty) ? storedId : null,
    noFree: usablePool.isNotEmpty,
  );
}

XboardAiAppModel? aiAppDefaultModel(
  XboardAiInternalApp app,
  List<XboardAiAppModel> pool, {
  String? storedId,
  bool requireImage = false,
}) => aiAppDefaultResolution(
  app,
  pool,
  storedId: storedId,
  requireImage: requireImage,
).model;

/// A cents figure hiding in a price hint (`¥0.35`, `35分/次`), for
/// pre-run estimates; null when the hint carries no usable number.
int? aiPriceHintCents(String hint) {
  final yuan = RegExp(r'¥\s*([0-9]+(?:\.[0-9]+)?)').firstMatch(hint);
  if (yuan != null) {
    return (double.parse(yuan.group(1)!) * 100).round();
  }
  final fen = RegExp(r'([0-9]+)\s*分').firstMatch(hint);
  if (fen != null) return int.parse(fen.group(1)!);
  return null;
}

/// Panel/transport failures in plain language; raw HTML, stacks and
/// long English bodies never reach the page.
String aiAppHumanError(Object error) {
  final raw = error.toString();
  final lower = raw.toLowerCase();
  if (lower.contains('coach_daily_limit')) {
    return '今日免费 AI 陪练次数已用完，升级 Pro 后不限次。';
  }
  if (raw.contains('余额不足') ||
      lower.contains('insufficient') ||
      lower.contains('balance')) {
    return '余额不足，请充值后再试，本次未扣费。';
  }
  if (raw.contains('试用') || lower.contains('trial')) {
    return '试用期暂不可用，充值后即可使用。';
  }
  if (lower.contains('timeout') ||
      lower.contains('timed out') ||
      raw.contains('超时')) {
    return '请求超时，请稍后重试；失败不扣费。';
  }
  if (lower.contains('socket') ||
      lower.contains('connection') ||
      lower.contains('network') ||
      lower.contains('dioexception')) {
    return '网络连接失败，请检查网络后重试；失败不扣费。';
  }
  if (raw.contains('内容') &&
      (raw.contains('拒绝') || raw.contains('违规') || raw.contains('安全'))) {
    return '该内容无法处理，请调整后重试。';
  }
  final cleaned = raw
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final chinese = RegExp(r'[一-鿿]').hasMatch(cleaned);
  if (chinese && cleaned.length <= 80 && !cleaned.contains('Exception')) {
    return cleaned;
  }
  return '服务暂时不可用，请稍后重试；失败不扣费。';
}

/// One parsed table for the data app: header row plus string cells,
/// exactly as read; typing is derived, never destructive.
class AiDataTable {
  const AiDataTable({
    required this.headers,
    required this.rows,
    this.name = '',
  });

  final List<String> headers;
  final List<List<String>> rows;
  final String name;

  int get columnCount => headers.length;
  int get rowCount => rows.length;

  String cell(int row, int column) {
    if (row < 0 || row >= rows.length) return '';
    final cells = rows[row];
    return column < cells.length ? cells[column].trim() : '';
  }

  AiDataTable copyWith({List<String>? headers, List<List<String>>? rows}) {
    return AiDataTable(
      headers: headers ?? this.headers,
      rows: rows ?? this.rows,
      name: name,
    );
  }
}

/// Delimited text (CSV/TSV/semicolon paste) with quoted cells.
/// The delimiter is sniffed from the first line.
AiDataTable aiParseDelimited(String text, {String name = ''}) {
  final source = text.replaceFirst('﻿', '');
  final firstLine = source.split('\n').firstOrNull ?? '';
  var delimiter = ',';
  var best = -1;
  for (final candidate in const ['\t', ',', ';', '|']) {
    final count = candidate.allMatches(firstLine).length;
    if (count > best) {
      best = count;
      delimiter = candidate;
    }
  }
  final records = <List<String>>[];
  var row = <String>[];
  var cell = StringBuffer();
  var quoted = false;
  var i = 0;
  void endCell() {
    row.add(cell.toString());
    cell = StringBuffer();
  }

  void endRow() {
    endCell();
    if (row.any((value) => value.trim().isNotEmpty)) records.add(row);
    row = <String>[];
  }

  while (i < source.length) {
    final char = source[i];
    if (quoted) {
      if (char == '"') {
        if (i + 1 < source.length && source[i + 1] == '"') {
          cell.write('"');
          i += 2;
          continue;
        }
        quoted = false;
        i++;
        continue;
      }
      cell.write(char);
      i++;
      continue;
    }
    if (char == '"' && cell.isEmpty) {
      quoted = true;
      i++;
    } else if (char == delimiter) {
      endCell();
      i++;
    } else if (char == '\n') {
      endRow();
      i++;
    } else if (char != '\r') {
      cell.write(char);
      i++;
    } else {
      i++;
    }
  }
  if (cell.isNotEmpty || row.isNotEmpty) endRow();
  if (records.isEmpty) {
    return AiDataTable(headers: const [], rows: const [], name: name);
  }
  final width = records.fold(0, (max, r) => r.length > max ? r.length : max);
  List<String> padded(List<String> values) => [
    for (var c = 0; c < width; c++) c < values.length ? values[c].trim() : '',
  ];
  final headers = [
    for (final (index, header) in padded(records.first).indexed)
      header.isEmpty ? '列${index + 1}' : header,
  ];
  return AiDataTable(
    headers: headers,
    rows: [for (final record in records.skip(1)) padded(record)],
    name: name,
  );
}

double? aiParseNumber(String raw) {
  final cleaned = raw
      .trim()
      .replaceAll(',', '')
      .replaceAll('¥', '')
      .replaceAll('￥', '')
      .replaceAll('%', '')
      .replaceAll('元', '');
  if (cleaned.isEmpty) return null;
  return double.tryParse(cleaned);
}

bool aiLooksLikeDate(String raw) {
  final value = raw.trim();
  return RegExp(r'^\d{4}[-/年]\d{1,2}([-/月]\d{1,2}日?)?').hasMatch(value);
}

/// 数值 / 日期 / 文本 per column from a sample of its cells.
String aiColumnType(AiDataTable table, int column) {
  var numbers = 0;
  var dates = 0;
  var filled = 0;
  for (var r = 0; r < table.rowCount && filled < 60; r++) {
    final value = table.cell(r, column);
    if (value.isEmpty) continue;
    filled++;
    if (aiParseNumber(value) != null) numbers++;
    if (aiLooksLikeDate(value)) dates++;
  }
  if (filled == 0) return '文本';
  if (dates / filled >= 0.7) return '日期';
  if (numbers / filled >= 0.7) return '数值';
  return '文本';
}

class AiDataQuality {
  const AiDataQuality({
    required this.emptyCells,
    required this.duplicateRows,
    required this.notes,
  });

  final int emptyCells;
  final int duplicateRows;
  final List<String> notes;
}

AiDataQuality aiDataQuality(AiDataTable table) {
  var empty = 0;
  final seen = <String>{};
  var duplicates = 0;
  for (final row in table.rows) {
    empty += row.where((cell) => cell.trim().isEmpty).length;
    if (!seen.add(row.join(''))) duplicates++;
  }
  return AiDataQuality(
    emptyCells: empty,
    duplicateRows: duplicates,
    notes: [
      if (empty > 0) '空值 $empty 个，计算时跳过',
      if (duplicates > 0) '完全重复行 $duplicates 行，保留参与计算',
      if (empty == 0 && duplicates == 0) '未发现空值或完全重复行',
    ],
  );
}

/// Columns that look like identity/contact secrets; the page warns
/// and asks before any analysis runs over them.
List<String> aiSensitiveColumns(AiDataTable table) {
  const words = [
    '身份证',
    '银行卡',
    '密码',
    '手机号',
    '手机',
    '电话',
    '邮箱',
    '住址',
    '地址',
    'id_card',
    'password',
    'phone',
    'email',
  ];
  return [
    for (final header in table.headers)
      if (words.any((word) => header.toLowerCase().contains(word))) header,
  ];
}

class AiDataAnalysis {
  const AiDataAnalysis({
    required this.title,
    required this.caliber,
    required this.conclusion,
    required this.labels,
    required this.values,
    required this.unit,
  });

  final String title;

  /// 计算口径： fields, grouping, formula, skipped rows.
  final String caliber;
  final String conclusion;
  final List<String> labels;
  final List<double> values;
  final String unit;

  Map<String, Object?> summaryJson() => {
    'title': title,
    'caliber': caliber,
    'conclusion': conclusion,
    'labels': labels,
    'values': values,
    'unit': unit,
  };
}

String aiFormatNumber(double value) {
  if (value == value.roundToDouble() && value.abs() < 1e15) {
    return value.round().toString();
  }
  return value.toStringAsFixed(2);
}

/// Local, reproducible analysis of one natural-language question:
/// grouping/top-N when a category or date column is named (or a
/// trend is asked), otherwise a numeric summary. Every number comes
/// from the table itself; the caliber line says exactly how.
AiDataAnalysis aiAnalyzeTable(
  AiDataTable table,
  String question, {
  Map<int, String> typeOverrides = const {},
}) {
  final types = [
    for (var c = 0; c < table.columnCount; c++)
      typeOverrides[c] ?? aiColumnType(table, c),
  ];
  int? mentionedColumn(String type) {
    for (var c = 0; c < table.columnCount; c++) {
      if (types[c] == type && question.contains(table.headers[c])) return c;
    }
    return null;
  }

  int? firstColumn(String type) {
    for (var c = 0; c < table.columnCount; c++) {
      if (types[c] == type) return c;
    }
    return null;
  }

  final valueColumn = mentionedColumn('数值') ?? firstColumn('数值');
  final wantsAverage = RegExp('平均|均值|客单价').hasMatch(question);
  final wantsCount = RegExp('计数|数量|多少条|订单数|个数').hasMatch(question);
  final topMatch = RegExp(
    r'(?:top|前)\s*(\d+)',
    caseSensitive: false,
  ).firstMatch(question);
  final topN = topMatch == null
      ? 10
      : (int.tryParse(topMatch.group(1)!) ?? 10).clamp(1, 50);
  final wantsTrend = RegExp('趋势|按月|月份|按日|按周|按季|时间|走势').hasMatch(question);
  var groupColumn = mentionedColumn('文本') ?? mentionedColumn('日期');
  if (groupColumn == null && wantsTrend) groupColumn = firstColumn('日期');
  if (groupColumn == null &&
      RegExp('分组|按.+统计|哪个|排名|最好|最高').hasMatch(question)) {
    groupColumn = firstColumn('文本') ?? firstColumn('日期');
  }
  if (groupColumn != null && groupColumn == valueColumn) groupColumn = null;

  double? valueAt(int row) =>
      valueColumn == null ? null : aiParseNumber(table.cell(row, valueColumn));

  if (groupColumn != null && (valueColumn != null || wantsCount)) {
    final sums = <String, double>{};
    final counts = <String, int>{};
    var skipped = 0;
    for (var r = 0; r < table.rowCount; r++) {
      var key = table.cell(r, groupColumn);
      if (key.isEmpty) {
        skipped++;
        continue;
      }
      if (types[groupColumn] == '日期' && wantsTrend) {
        final month = RegExp(r'^(\d{4})[-/年](\d{1,2})').firstMatch(key);
        if (month != null && RegExp('按月|月份').hasMatch(question)) {
          key = '${month.group(1)}-${month.group(2)!.padLeft(2, '0')}';
        }
      }
      final value = wantsCount ? 1.0 : valueAt(r);
      if (value == null) {
        skipped++;
        continue;
      }
      sums[key] = (sums[key] ?? 0) + value;
      counts[key] = (counts[key] ?? 0) + 1;
    }
    final entries = sums.entries.toList();
    if (types[groupColumn] == '日期' && wantsTrend) {
      entries.sort((a, b) => a.key.compareTo(b.key));
    } else {
      entries.sort((a, b) => b.value.compareTo(a.value));
    }
    final shown = entries.take(topN).toList();
    double shownValue(MapEntry<String, double> entry) =>
        wantsAverage ? entry.value / (counts[entry.key] ?? 1) : entry.value;
    final metric = wantsCount
        ? '计数'
        : wantsAverage
        ? '${table.headers[valueColumn!]}平均值'
        : '${table.headers[valueColumn!]}合计';
    final top = shown.isEmpty ? null : shown.first;
    return AiDataAnalysis(
      title: '按${table.headers[groupColumn]}统计$metric',
      caliber:
          '数据表「${table.name.isEmpty ? '粘贴数据' : table.name}」共 '
          '${table.rowCount} 行；按「${table.headers[groupColumn]}」分组，'
          '$metric${wantsAverage ? ' = 合计 ÷ 该组行数' : ''}；'
          '跳过空值/非数值行 $skipped 行；展示前 ${shown.length} 组。',
      conclusion: top == null
          ? '没有可计算的数据行。'
          : '${top.key} 最高，$metric为 ${aiFormatNumber(shownValue(top))}；'
                '共 ${entries.length} 组参与计算。',
      labels: [for (final entry in shown) entry.key],
      values: [for (final entry in shown) shownValue(entry)],
      unit: metric,
    );
  }

  if (valueColumn == null) {
    return AiDataAnalysis(
      title: '无法计算',
      caliber: '表中未识别到数值列（共 ${table.columnCount} 列）。',
      conclusion: '请把要统计的列改为数值类型，或换一份带数值列的数据。',
      labels: const [],
      values: const [],
      unit: '',
    );
  }
  final values = <double>[];
  var skipped = 0;
  for (var r = 0; r < table.rowCount; r++) {
    final value = valueAt(r);
    if (value == null) {
      skipped++;
    } else {
      values.add(value);
    }
  }
  if (values.isEmpty) {
    return AiDataAnalysis(
      title: '${table.headers[valueColumn]}汇总',
      caliber: '「${table.headers[valueColumn]}」列没有可解析的数值。',
      conclusion: '没有可计算的数据行。',
      labels: const [],
      values: const [],
      unit: table.headers[valueColumn],
    );
  }
  final sorted = [...values]..sort();
  final sum = values.fold(0.0, (a, b) => a + b);
  final average = sum / values.length;
  final median = sorted.length.isOdd
      ? sorted[sorted.length ~/ 2]
      : (sorted[sorted.length ~/ 2 - 1] + sorted[sorted.length ~/ 2]) / 2;
  return AiDataAnalysis(
    title: '${table.headers[valueColumn]}汇总',
    caliber:
        '数据表「${table.name.isEmpty ? '粘贴数据' : table.name}」共 '
        '${table.rowCount} 行；对「${table.headers[valueColumn]}」列求和/平均/中位/'
        '最大/最小，跳过空值/非数值行 $skipped 行。',
    conclusion:
        '合计 ${aiFormatNumber(sum)}，平均 ${aiFormatNumber(average)}，'
        '中位 ${aiFormatNumber(median)}，最大 ${aiFormatNumber(sorted.last)}，'
        '最小 ${aiFormatNumber(sorted.first)}，共 ${values.length} 个数值。',
    labels: const ['合计', '平均', '中位', '最大', '最小'],
    values: [sum, average, median, sorted.last, sorted.first],
    unit: table.headers[valueColumn],
  );
}

/// Cleaned CSV export: trimmed cells, quoted where needed.
String aiTableToCsv(AiDataTable table) {
  String escape(String value) {
    final trimmed = value.trim();
    if (trimmed.contains(',') ||
        trimmed.contains('"') ||
        trimmed.contains('\n')) {
      return '"${trimmed.replaceAll('"', '""')}"';
    }
    return trimmed;
  }

  return [
    table.headers.map(escape).join(','),
    for (final row in table.rows) row.map(escape).join(','),
  ].join('\n');
}

String _xmlUnescape(String value) => value
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&amp;', '&');

String _xmlEscape(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

Map<String, String> _zipTextFiles(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  return {
    for (final file in archive.files)
      if (file.isFile)
        file.name: utf8.decode(file.content, allowMalformed: true),
  };
}

/// XLSX sheets as tables (shared strings + inline strings + numbers;
/// formulas read their cached value). Best effort by design: a sheet
/// that cannot be read is skipped, never fabricated.
Map<String, AiDataTable> aiParseXlsx(List<int> bytes, {String name = ''}) {
  final files = _zipTextFiles(bytes);
  final shared = <String>[];
  final sharedXml = files['xl/sharedStrings.xml'];
  if (sharedXml != null) {
    for (final item in RegExp(
      r'<si>(.*?)</si>',
      dotAll: true,
    ).allMatches(sharedXml)) {
      shared.add(
        [
          for (final text in RegExp(
            r'<t[^>]*>(.*?)</t>',
            dotAll: true,
          ).allMatches(item.group(1)!))
            _xmlUnescape(text.group(1)!),
        ].join(),
      );
    }
  }
  final sheetNames = <String>[];
  final workbook = files['xl/workbook.xml'] ?? '';
  for (final sheet in RegExp(
    r'<sheet[^>]*name="([^"]*)"',
  ).allMatches(workbook)) {
    sheetNames.add(_xmlUnescape(sheet.group(1)!));
  }
  final sheetPaths =
      files.keys
          .where(
            (path) => RegExp(r'^xl/worksheets/sheet\d+\.xml$').hasMatch(path),
          )
          .toList()
        ..sort();
  final result = <String, AiDataTable>{};
  for (final (index, path) in sheetPaths.indexed) {
    final xml = files[path]!;
    final records = <List<String>>[];
    for (final rowMatch in RegExp(
      r'<row[^>]*>(.*?)</row>',
      dotAll: true,
    ).allMatches(xml)) {
      final cells = <int, String>{};
      var maxColumn = -1;
      for (final cellMatch in RegExp(
        r'<c\s+([^>]*)>(.*?)</c>|<c\s+([^>]*)/>',
        dotAll: true,
      ).allMatches(rowMatch.group(1)!)) {
        final attrs = cellMatch.group(1) ?? cellMatch.group(3) ?? '';
        final body = cellMatch.group(2) ?? '';
        final ref = RegExp(r'r="([A-Z]+)\d+"').firstMatch(attrs);
        var column = cells.length;
        if (ref != null) {
          column = 0;
          for (final unit in ref.group(1)!.codeUnits) {
            column = column * 26 + (unit - 64);
          }
          column -= 1;
        }
        final type = RegExp(r't="([^"]*)"').firstMatch(attrs)?.group(1) ?? '';
        var value = '';
        if (type == 'inlineStr') {
          value = [
            for (final text in RegExp(
              r'<t[^>]*>(.*?)</t>',
              dotAll: true,
            ).allMatches(body))
              _xmlUnescape(text.group(1)!),
          ].join();
        } else {
          final raw = RegExp(
            r'<v>(.*?)</v>',
            dotAll: true,
          ).firstMatch(body)?.group(1);
          if (raw != null) {
            value = type == 's'
                ? (shared.elementAtOrNull(int.tryParse(raw) ?? -1) ?? '')
                : _xmlUnescape(raw);
          }
        }
        cells[column] = value;
        if (column > maxColumn) maxColumn = column;
      }
      records.add([for (var c = 0; c <= maxColumn; c++) cells[c] ?? '']);
    }
    final sheetName = index < sheetNames.length
        ? sheetNames[index]
        : 'Sheet${index + 1}';
    if (records.isEmpty) continue;
    final width = records.fold(0, (max, r) => r.length > max ? r.length : max);
    List<String> padded(List<String> values) => [
      for (var c = 0; c < width; c++) c < values.length ? values[c].trim() : '',
    ];
    result[sheetName] = AiDataTable(
      headers: [
        for (final (i, header) in padded(records.first).indexed)
          header.isEmpty ? '列${i + 1}' : header,
      ],
      rows: [for (final record in records.skip(1)) padded(record)],
      name: name.isEmpty ? sheetName : '$name · $sheetName',
    );
  }
  return result;
}

/// DOCX body text (paragraphs joined by newlines); null when the
/// file is not a readable Word document.
String? aiParseDocxText(List<int> bytes) {
  try {
    final files = _zipTextFiles(bytes);
    final xml = files['word/document.xml'];
    if (xml == null) return null;
    final paragraphs = <String>[];
    for (final paragraph in RegExp(
      r'<w:p[ >].*?</w:p>',
      dotAll: true,
    ).allMatches(xml)) {
      final text = [
        for (final run in RegExp(
          r'<w:t[^>]*>(.*?)</w:t>',
          dotAll: true,
        ).allMatches(paragraph.group(0)!))
          _xmlUnescape(run.group(1)!),
      ].join();
      if (text.trim().isNotEmpty) paragraphs.add(text.trim());
    }
    return paragraphs.isEmpty ? null : paragraphs.join('\n');
  } catch (_) {
    return null;
  }
}

/// PPTX export: a minimal OOXML package with editable text boxes
/// and a notes page per slide. [accentHex] is the template color
/// (RRGGBB) used for the title band.
Uint8List aiBuildPptx(
  List<XboardAiAppSlide> slides, {
  bool wide = true,
  String accentHex = '0B4EA2',
  String title = 'OpenHubs PPT',
}) {
  final width = wide ? 12192000 : 9144000;
  const height = 6858000;
  final archive = Archive();
  void add(String path, String content) {
    archive.addFile(ArchiveFile.string(path, content));
  }

  String rels(List<(String, String, String)> items) =>
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '${items.map((item) => '<Relationship Id="${item.$1}" Type="${item.$2}" Target="${item.$3}"/>').join()}'
      '</Relationships>';
  const relBase =
      'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  add(
    '[Content_Types].xml',
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/ppt/presentation.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.presentation.main+xml"/>'
        '<Override PartName="/ppt/slideMasters/slideMaster1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideMaster+xml"/>'
        '<Override PartName="/ppt/slideLayouts/slideLayout1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideLayout+xml"/>'
        '<Override PartName="/ppt/notesMasters/notesMaster1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.notesMaster+xml"/>'
        '<Override PartName="/ppt/theme/theme1.xml" ContentType="application/vnd.openxmlformats-officedocument.theme+xml"/>'
        '${[
          for (var i = 1; i <= slides.length; i++) ...['<Override PartName="/ppt/slides/slide$i.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slide+xml"/>', '<Override PartName="/ppt/notesSlides/notesSlide$i.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.notesSlide+xml"/>'],
        ].join()}'
        '</Types>',
  );
  add(
    '_rels/.rels',
    rels([('rId1', '$relBase/officeDocument', 'ppt/presentation.xml')]),
  );
  add(
    'ppt/presentation.xml',
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<p:presentation xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
        'xmlns:r="$relBase" '
        'xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">'
        '<p:sldMasterIdLst><p:sldMasterId id="2147483648" r:id="rId1"/></p:sldMasterIdLst>'
        '<p:notesMasterIdLst><p:notesMasterId r:id="rId2"/></p:notesMasterIdLst>'
        '<p:sldIdLst>${[for (var i = 0; i < slides.length; i++) '<p:sldId id="${256 + i}" r:id="rId${i + 3}"/>'].join()}</p:sldIdLst>'
        '<p:sldSz cx="$width" cy="$height"/><p:notesSz cx="6858000" cy="9144000"/>'
        '</p:presentation>',
  );
  add(
    'ppt/_rels/presentation.xml.rels',
    rels([
      ('rId1', '$relBase/slideMaster', 'slideMasters/slideMaster1.xml'),
      ('rId2', '$relBase/notesMaster', 'notesMasters/notesMaster1.xml'),
      for (var i = 1; i <= slides.length; i++)
        ('rId${i + 2}', '$relBase/slide', 'slides/slide$i.xml'),
    ]),
  );
  const theme =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<a:theme xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" name="OpenHubs">'
      '<a:themeElements>'
      '<a:clrScheme name="OpenHubs"><a:dk1><a:sysClr val="windowText" lastClr="000000"/></a:dk1>'
      '<a:lt1><a:sysClr val="window" lastClr="FFFFFF"/></a:lt1><a:dk2><a:srgbClr val="1F3864"/></a:dk2>'
      '<a:lt2><a:srgbClr val="D9E2F3"/></a:lt2><a:accent1><a:srgbClr val="0B4EA2"/></a:accent1>'
      '<a:accent2><a:srgbClr val="ED7D31"/></a:accent2><a:accent3><a:srgbClr val="A5A5A5"/></a:accent3>'
      '<a:accent4><a:srgbClr val="FFC000"/></a:accent4><a:accent5><a:srgbClr val="5B9BD5"/></a:accent5>'
      '<a:accent6><a:srgbClr val="70AD47"/></a:accent6><a:hlink><a:srgbClr val="0563C1"/></a:hlink>'
      '<a:folHlink><a:srgbClr val="954F72"/></a:folHlink></a:clrScheme>'
      '<a:fontScheme name="OpenHubs"><a:majorFont><a:latin typeface="Calibri"/>'
      '<a:ea typeface="Microsoft YaHei"/></a:majorFont><a:minorFont><a:latin typeface="Calibri"/>'
      '<a:ea typeface="Microsoft YaHei"/></a:minorFont></a:fontScheme>'
      '<a:fmtScheme name="OpenHubs"><a:fillStyleLst>'
      '<a:solidFill><a:schemeClr val="phClr"/></a:solidFill>'
      '<a:solidFill><a:schemeClr val="phClr"/></a:solidFill>'
      '<a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:fillStyleLst>'
      '<a:lnStyleLst>'
      '<a:ln w="9525"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln>'
      '<a:ln w="9525"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln>'
      '<a:ln w="9525"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln></a:lnStyleLst>'
      '<a:effectStyleLst><a:effectStyle><a:effectLst/></a:effectStyle>'
      '<a:effectStyle><a:effectLst/></a:effectStyle>'
      '<a:effectStyle><a:effectLst/></a:effectStyle></a:effectStyleLst>'
      '<a:bgFillStyleLst>'
      '<a:solidFill><a:schemeClr val="phClr"/></a:solidFill>'
      '<a:solidFill><a:schemeClr val="phClr"/></a:solidFill>'
      '<a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:bgFillStyleLst>'
      '</a:fmtScheme></a:themeElements></a:theme>';
  add('ppt/theme/theme1.xml', theme);
  String textBox(
    int id,
    String name,
    int x,
    int y,
    int cx,
    int cy,
    List<String> paragraphs,
    int size,
    bool bold,
    String color,
  ) {
    final body = paragraphs
        .map(
          (line) =>
              '<a:p><a:r><a:rPr lang="zh-CN" sz="$size"${bold ? ' b="1"' : ''}>'
              '<a:solidFill><a:srgbClr val="$color"/></a:solidFill>'
              '<a:latin typeface="Calibri"/><a:ea typeface="Microsoft YaHei"/></a:rPr>'
              '<a:t>${_xmlEscape(line)}</a:t></a:r></a:p>',
        )
        .join();
    return '<p:sp><p:nvSpPr><p:cNvPr id="$id" name="$name"/><p:cNvSpPr txBox="1"/><p:nvPr/></p:nvSpPr>'
        '<p:spPr><a:xfrm><a:off x="$x" y="$y"/><a:ext cx="$cx" cy="$cy"/></a:xfrm>'
        '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></p:spPr>'
        '<p:txBody><a:bodyPr wrap="square"><a:normAutofit/></a:bodyPr><a:lstStyle/>$body</p:txBody></p:sp>';
  }

  const masterShapes =
      '<p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr>'
      '<p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/>'
      '<a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr></p:spTree>';
  const txStyles =
      '<p:txStyles><p:titleStyle><a:lvl1pPr><a:defRPr sz="3200"/></a:lvl1pPr></p:titleStyle>'
      '<p:bodyStyle><a:lvl1pPr><a:defRPr sz="1800"/></a:lvl1pPr></p:bodyStyle>'
      '<p:otherStyle><a:lvl1pPr><a:defRPr sz="1800"/></a:lvl1pPr></p:otherStyle></p:txStyles>';
  add(
    'ppt/slideMasters/slideMaster1.xml',
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<p:sldMaster xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
        'xmlns:r="$relBase" '
        'xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">'
        '<p:cSld><p:bg><p:bgPr><a:solidFill><a:srgbClr val="FFFFFF"/></a:solidFill>'
        '<a:effectLst/></p:bgPr></p:bg>$masterShapes</p:cSld>'
        '<p:clrMap bg1="lt1" tx1="dk1" bg2="lt2" tx2="dk2" accent1="accent1" '
        'accent2="accent2" accent3="accent3" accent4="accent4" accent5="accent5" '
        'accent6="accent6" hlink="hlink" folHlink="folHlink"/>'
        '<p:sldLayoutIdLst><p:sldLayoutId id="2147483649" r:id="rId1"/></p:sldLayoutIdLst>'
        '$txStyles</p:sldMaster>',
  );
  add(
    'ppt/slideMasters/_rels/slideMaster1.xml.rels',
    rels([
      ('rId1', '$relBase/slideLayout', '../slideLayouts/slideLayout1.xml'),
      ('rId2', '$relBase/theme', '../theme/theme1.xml'),
    ]),
  );
  add(
    'ppt/slideLayouts/slideLayout1.xml',
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<p:sldLayout xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
        'xmlns:r="$relBase" '
        'xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main" type="blank">'
        '<p:cSld name="Blank">$masterShapes</p:cSld>'
        '<p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sldLayout>',
  );
  add(
    'ppt/slideLayouts/_rels/slideLayout1.xml.rels',
    rels([
      ('rId1', '$relBase/slideMaster', '../slideMasters/slideMaster1.xml'),
    ]),
  );
  add(
    'ppt/notesMasters/notesMaster1.xml',
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<p:notesMaster xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
        'xmlns:r="$relBase" '
        'xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">'
        '<p:cSld><p:bg><p:bgPr><a:solidFill><a:srgbClr val="FFFFFF"/></a:solidFill>'
        '<a:effectLst/></p:bgPr></p:bg>$masterShapes</p:cSld>'
        '<p:clrMap bg1="lt1" tx1="dk1" bg2="lt2" tx2="dk2" accent1="accent1" '
        'accent2="accent2" accent3="accent3" accent4="accent4" accent5="accent5" '
        'accent6="accent6" hlink="hlink" folHlink="folHlink"/>'
        '$txStyles</p:notesMaster>',
  );
  add(
    'ppt/notesMasters/_rels/notesMaster1.xml.rels',
    rels([('rId1', '$relBase/theme', '../theme/theme1.xml')]),
  );
  for (final (index, slide) in slides.indexed) {
    final number = index + 1;
    final band =
        '<p:sp><p:nvSpPr><p:cNvPr id="2" name="Band"/><p:cNvSpPr/><p:nvPr/></p:nvSpPr>'
        '<p:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="$width" cy="1143000"/></a:xfrm>'
        '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom>'
        '<a:solidFill><a:srgbClr val="$accentHex"/></a:solidFill><a:ln><a:noFill/></a:ln>'
        '</p:spPr></p:sp>';
    add(
      'ppt/slides/slide$number.xml',
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<p:sld xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
          'xmlns:r="$relBase" '
          'xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">'
          '<p:cSld><p:spTree>'
          '<p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr>'
          '<p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/>'
          '<a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr>'
          '$band'
          '${textBox(3, 'Title', 685800, 228600, width - 1371600, 685800, [slide.title.isEmpty ? title : slide.title], 2800, true, 'FFFFFF')}'
          '${textBox(4, 'Body', 685800, 1600200, width - 1371600, 4572000, [for (final point in slide.points) '• $point'], 1800, false, '1C1C1E')}'
          '</p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sld>',
    );
    add(
      'ppt/slides/_rels/slide$number.xml.rels',
      rels([
        ('rId1', '$relBase/slideLayout', '../slideLayouts/slideLayout1.xml'),
        ('rId2', '$relBase/notesSlide', '../notesSlides/notesSlide$number.xml'),
      ]),
    );
    add(
      'ppt/notesSlides/notesSlide$number.xml',
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<p:notes xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
          'xmlns:r="$relBase" '
          'xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">'
          '<p:cSld><p:spTree>'
          '<p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr>'
          '<p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/>'
          '<a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr>'
          '${textBox(2, 'Notes', 685800, 685800, 5486400, 6858000, slide.notes.split('\n'), 1400, false, '1C1C1E')}'
          '</p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:notes>',
    );
    add(
      'ppt/notesSlides/_rels/notesSlide$number.xml.rels',
      rels([
        ('rId1', '$relBase/notesMaster', '../notesMasters/notesMaster1.xml'),
        ('rId2', '$relBase/slide', '../slides/slide$number.xml'),
      ]),
    );
  }
  return ZipEncoder().encodeBytes(archive);
}

/// Simple multi-page PDF (one slide/report section per page) with
/// CJK text carried as UTF-16BE through a UniGB-UCS2-H CID font, so
/// readers substitute their CJK face; no embedded font subset.
Uint8List aiBuildPdf(List<({String title, List<String> lines})> pages) {
  String hexText(String text) {
    final units = <int>[0xfe, 0xff];
    for (final unit in text.codeUnits) {
      units.add((unit >> 8) & 0xff);
      units.add(unit & 0xff);
    }
    return '<${units.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}>';
  }

  List<String> wrap(String line, int width) {
    final result = <String>[];
    var rest = line;
    while (rest.length > width) {
      result.add(rest.substring(0, width));
      rest = rest.substring(width);
    }
    result.add(rest);
    return result;
  }

  // Object ids: 1 font, 2 descendant, then contents, pages, root, catalog.
  final count = pages.isEmpty ? 1 : pages.length;
  const firstContent = 3;
  final firstPage = firstContent + count;
  final pagesId = firstPage + count;
  final catalogId = pagesId + 1;
  final objects = <int, String>{
    1:
        '<< /Type /Font /Subtype /Type0 /BaseFont /STSong-Light '
        '/Encoding /UniGB-UCS2-H /DescendantFonts [2 0 R] >>',
    2:
        '<< /Type /Font /Subtype /CIDFontType2 /BaseFont /STSong-Light '
        '/CIDSystemInfo << /Registry (Adobe) /Ordering (GB1) /Supplement 2 >> '
        '/DW 1000 >>',
  };
  final effective = pages.isEmpty
      ? [(title: '', lines: const <String>[])]
      : pages;
  for (final (index, page) in effective.indexed) {
    final lines = [for (final line in page.lines) ...wrap(line, 42)];
    final stream = StringBuffer()
      ..writeln('BT /F1 22 Tf 56 760 Td ${hexText(page.title)} Tj ET');
    var y = 712;
    for (final line in lines.take(34)) {
      stream.writeln('BT /F1 13 Tf 56 $y Td ${hexText(line)} Tj ET');
      y -= 20;
    }
    final content = stream.toString();
    objects[firstContent + index] =
        '<< /Length ${content.length} >>\nstream\n$content'
        'endstream';
    objects[firstPage + index] =
        '<< /Type /Page /Parent $pagesId 0 R /MediaBox [0 0 595 842] '
        '/Resources << /Font << /F1 1 0 R >> >> '
        '/Contents ${firstContent + index} 0 R >>';
  }
  objects[pagesId] =
      '<< /Type /Pages /Kids [${[for (var i = 0; i < count; i++) '${firstPage + i} 0 R'].join(' ')}] /Count $count >>';
  objects[catalogId] = '<< /Type /Catalog /Pages $pagesId 0 R >>';
  final out = StringBuffer('%PDF-1.4\n');
  final offsets = <int, int>{};
  for (var id = 1; id <= catalogId; id++) {
    offsets[id] = out.length;
    out.write('$id 0 obj\n${objects[id]}\nendobj\n');
  }
  final xref = out.length;
  out.write('xref\n0 ${catalogId + 1}\n0000000000 65535 f \n');
  for (var id = 1; id <= catalogId; id++) {
    out.write('${offsets[id].toString().padLeft(10, '0')} 00000 n \n');
  }
  out.write(
    'trailer\n<< /Size ${catalogId + 1} /Root $catalogId 0 R >>\n'
    'startxref\n$xref\n%%EOF',
  );
  return Uint8List.fromList(latin1.encode(out.toString()));
}

/// Skydive safety gate （方案 9.6), enforced locally, never by the
/// model: forbidden instructions are refused outright, high-risk
/// actions need a full-text confirmation that cannot be disabled.
const aiSkydiveForbidden = [
  '绕过验证码',
  '人机验证',
  '批量注册',
  '刷量',
  '未经授权访问',
  '盗取',
  '破解密码',
  'captcha',
];

const aiSkydiveHighRiskWords = [
  '付款',
  '支付',
  '转账',
  '下单',
  '删除',
  '发送',
  '密码',
  '验证码',
  '安装',
  '卸载',
  '系统设置',
  'pay',
  'delete',
  'send',
  'password',
  'install',
];

bool aiSkydiveIsForbidden(String text) {
  final lower = text.toLowerCase();
  return aiSkydiveForbidden.any((word) => lower.contains(word));
}

bool aiSkydiveIsHighRisk(String text, {String risk = ''}) {
  if (risk.trim().toLowerCase() == 'high') return true;
  final lower = text.toLowerCase();
  return aiSkydiveHighRiskWords.any((word) => lower.contains(word));
}
