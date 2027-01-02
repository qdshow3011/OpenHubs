import 'models.dart';

/// 方案十二第4项：联网融入 AI 对话。The switch is the long-term
/// state (default on, remembered per account); one message may
/// override it by saying so, without moving the switch.
enum AiWebSearchMode {
  /// Switch on: the panel searches only when the question needs
  /// outside information; pure creation/calculation/chat is answered
  /// directly with no web fee.
  auto,

  /// The user explicitly asked to search this time.
  force,

  /// Switch off, or the user said 不要联网 this time.
  off,
}

extension AiWebSearchModeWire on AiWebSearchMode {
  String get wire => name;
}

const _forcePhrases = [
  '联网查',
  '联网搜索',
  '上网查',
  '查一下最新',
  '搜索一下',
  '帮我查',
  'web search',
  'search the web',
  'look it up online',
];

const _offPhrases = [
  '不要联网',
  '不用联网',
  '别联网',
  '不要搜索',
  '不用搜索',
  '离线回答',
  "don't search",
  'do not search',
  'no web search',
  'offline',
];

/// This message's mode: an explicit 不要联网 wins over everything,
/// an explicit 联网查 forces a search even with the switch off,
/// otherwise the remembered switch decides.
AiWebSearchMode aiWebSearchModeFor(String text, {required bool switchOn}) {
  final lower = text.toLowerCase();
  if (_offPhrases.any(lower.contains)) return AiWebSearchMode.off;
  if (_forcePhrases.any(lower.contains)) return AiWebSearchMode.force;
  return switchOn ? AiWebSearchMode.auto : AiWebSearchMode.off;
}

const _latestPhrases = [
  '最新',
  '今天',
  '今日',
  '现在',
  '当前',
  '实时',
  '价格',
  '行情',
  '股价',
  '汇率',
  '天气',
  '新闻',
  '政策',
  '法规',
  '近况',
  '最近',
  '发布',
  '上市',
  'latest',
  'today',
  'current price',
  'news',
  'weather',
];

/// Whether the question smells like it needs fresh information;
/// used only to明示 未联网可能不是最新 when search is off — the
/// panel still makes the real auto decision.
bool aiQuestionNeedsLatest(String text) {
  final lower = text.toLowerCase();
  return _latestPhrases.any(lower.contains);
}

/// One streamed chat event: a text delta, a web-search process
/// status, or the settled sources/costs. The panel may send these
/// as SSE `event: web_search` frames or data objects carrying
/// `type: web_search`; plain delta streams stay valid.
class AiChatStreamEvent {
  const AiChatStreamEvent({
    this.delta,
    this.webStatus,
    this.sources = const [],
    this.webSearchUsed = false,
    this.modelCostCents,
    this.webCostCents,
    this.actualModel,
    this.fallbackFrom,
  });

  final String? delta;
  final String? actualModel;
  final String? fallbackFrom;

  /// `searching` / `reading` / `done` / `skipped` / `failed` /
  /// `no_result`, as the panel reports the retrieval process.
  final String? webStatus;
  final List<XboardAiAppSource> sources;
  final bool webSearchUsed;
  final int? modelCostCents;
  final int? webCostCents;

  bool get isDelta => delta != null && delta!.isNotEmpty;
}

/// A settled chat reply with its sources and split costs.
class AiChatReply {
  const AiChatReply({
    required this.content,
    this.sources = const [],
    this.webSearchUsed = false,
    this.modelCostCents,
    this.webCostCents,
    this.actualModel,
    this.fallbackFrom,
  });

  final String content;
  final String? actualModel;
  final String? fallbackFrom;
  final List<XboardAiAppSource> sources;
  final bool webSearchUsed;
  final int? modelCostCents;
  final int? webCostCents;
}

List<XboardAiAppSource> aiSourcesFromJson(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final item in raw)
      if (xboardAsMap(item) case final map?) XboardAiAppSource.fromJson(map),
  ];
}

/// Sources/costs carried on a chat response body (panel envelope
/// data or bare OpenAI shape), wherever the panel puts them.
({List<XboardAiAppSource> sources, bool used, int? modelCost, int? webCost})
aiChatWebMetaFromJson(Map<String, Object?> json) {
  final data = xboardAsMap(json['data']) ?? json;
  // 服务端契约（方案12）：答复 meta 对象 {sources,web_searched,
  // billing:{model_fee_cents,web_fee_cents}}；流式末尾 meta 帧
  // 的 data 即该对象本身。旧 web_search/sources 形状兜底。
  final meta =
      xboardAsMap(data['openhubs']) ??
      xboardAsMap(json['openhubs']) ??
      xboardAsMap(data['besthubs']) ??
      xboardAsMap(json['besthubs']) ??
      (data['web_searched'] != null || data['billing'] != null ? data : null);
  final billing = xboardAsMap(meta?['billing']);
  final web =
      xboardAsMap(data['web_search']) ?? xboardAsMap(json['web_search']);
  final sources = aiSourcesFromJson(
    meta?['sources'] ?? data['sources'] ?? data['citations'] ?? web?['sources'],
  );
  final used =
      sources.isNotEmpty ||
      xboardAsBool(meta?['web_searched']) ||
      xboardAsBool(web?['used']) ||
      xboardAsBool(data['web_search_used']);
  return (
    sources: sources,
    used: used,
    modelCost: xboardAsNullableInt(
      billing?['model_fee_cents'] ??
          data['model_cost_cents'] ??
          web?['model_cost_cents'],
    ),
    webCost: xboardAsNullableInt(
      billing?['web_fee_cents'] ??
          data['web_cost_cents'] ??
          data['search_cost_cents'] ??
          web?['cost_cents'] ??
          web?['web_cost_cents'],
    ),
  );
}

/// Process line for a web status, in plain language.
String? aiWebStatusText(String? status) => switch (status) {
  'searching' || 'started' => '正在联网检索…',
  'reading' => '正在阅读来源…',
  'generating' => '正在生成答案…',
  'done' => '已联网检索',
  'skipped' => '无需联网，直接答复',
  'failed' => '联网检索失败',
  'no_result' || 'empty' => '未检索到相关信息',
  _ => null,
};

/// 分列扣费 line under a reply: model fee and web fee always named
/// separately; an unsearched reply says so instead of hiding it.
String aiChatCostNote({
  required bool webSearchUsed,
  int? modelCostCents,
  int? webCostCents,
  required int webPriceCents,
  bool modelFree = false,
}) {
  final modelPart = modelCostCents != null
      ? '模型费 ${formatCnyCents(modelCostCents)}'
      : modelFree
      ? '模型费 ¥0（免费模型）'
      : '模型费按量计';
  if (!webSearchUsed) return '$modelPart · 未联网，无联网费';
  final webPart = webCostCents != null
      ? '联网费 ${formatCnyCents(webCostCents)}'
      : '联网费 ${formatCnyCents(webPriceCents)}';
  return '$modelPart · $webPart';
}
