import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Sampling preset for a chat; [custom] keeps whatever the user typed in
/// the advanced fields.
enum AiChatPreset { balanced, creative, strict, custom }

/// Effective sampling parameters for one chat session.
class AiChatParams {
  const AiChatParams({
    this.preset = AiChatPreset.balanced,
    this.temperature = 0.7,
    this.topP = 1.0,
    this.maxTokens = 0,
  });

  factory AiChatParams.fromJson(Map<String, Object?> json) {
    return AiChatParams(
      preset: AiChatPreset.values.firstWhere(
        (item) => item.name == json['preset'],
        orElse: () => AiChatPreset.balanced,
      ),
      temperature: xboardAsDouble(json['temperature'], 0.7),
      topP: xboardAsDouble(json['top_p'], 1.0),
      maxTokens: xboardAsInt(json['max_tokens']),
    );
  }

  /// Preset values layered on the model's own defaults: balanced is the
  /// model default, creative loosens it, strict tightens it.
  factory AiChatParams.forPreset(
    AiChatPreset preset,
    XboardAiDefaultParams defaults,
  ) {
    return switch (preset) {
      AiChatPreset.balanced => AiChatParams(
        preset: preset,
        temperature: defaults.temperature,
        topP: defaults.topP,
        maxTokens: defaults.maxOutputTokens,
      ),
      AiChatPreset.creative => AiChatParams(
        preset: preset,
        temperature: 1.1,
        topP: 0.95,
        maxTokens: defaults.maxOutputTokens,
      ),
      AiChatPreset.strict => AiChatParams(
        preset: preset,
        temperature: 0.2,
        topP: 0.9,
        maxTokens: defaults.maxOutputTokens,
      ),
      AiChatPreset.custom => AiChatParams(
        preset: preset,
        temperature: defaults.temperature,
        topP: defaults.topP,
        maxTokens: defaults.maxOutputTokens,
      ),
    };
  }

  final AiChatPreset preset;
  final double temperature;
  final double topP;

  /// 0 means "model default" and is omitted from the request.
  final int maxTokens;

  AiChatParams copyWith({
    AiChatPreset? preset,
    double? temperature,
    double? topP,
    int? maxTokens,
  }) {
    return AiChatParams(
      preset: preset ?? this.preset,
      temperature: temperature ?? this.temperature,
      topP: topP ?? this.topP,
      maxTokens: maxTokens ?? this.maxTokens,
    );
  }

  Map<String, Object?> toJson() => {
    'preset': preset.name,
    'temperature': temperature,
    'top_p': topP,
    'max_tokens': maxTokens,
  };
}

/// One persisted chat session. [modelId] is the concrete model the
/// session runs on: the user's manual pick, or the default it was
/// migrated/created with (plan6 item 6 — no scene auto-selection).
/// Null only on a legacy session not yet migrated, or one created
/// while the catalog was empty; both migrate on load.
class AiChatSession {
  const AiChatSession({
    required this.id,
    required this.updatedAt,
    this.title = '',
    this.modelId,
    this.assistantId,
    this.params = const AiChatParams(),
    this.messages = const [],
    this.origin = '',
  });

  factory AiChatSession.fromJson(Map<String, Object?> json) {
    final messages = json['messages'];
    final params = xboardAsMap(json['params']);
    return AiChatSession(
      id: xboardAsString(json['id']),
      updatedAt: xboardAsInt(json['updated_at']),
      title: xboardAsString(json['title']),
      modelId:
          json['model_id'] is String && (json['model_id'] as String).isNotEmpty
          ? json['model_id'] as String
          : null,
      assistantId:
          json['assistant_id'] is String &&
              (json['assistant_id'] as String).isNotEmpty
          ? json['assistant_id'] as String
          : null,
      params: params == null
          ? const AiChatParams()
          : AiChatParams.fromJson(params),
      messages: messages is List
          ? [
              for (final item in messages)
                if (xboardAsMap(item) case final map?)
                  XboardAiChatMessage(
                    role: xboardAsString(map['role'], 'user'),
                    content: xboardAsString(map['content']),
                    imageDataUri: map['image'] is String
                        ? map['image'] as String
                        : null,
                    toolNote: map['tool_note'] is String
                        ? map['tool_note'] as String
                        : null,
                    sources: [
                      if (map['sources'] is List)
                        for (final source in map['sources'] as List)
                          if (xboardAsMap(source) case final sourceMap?)
                            XboardAiAppSource.fromJson(sourceMap),
                    ],
                    webSearchUsed: xboardAsBool(map['web_search_used']),
                    modelCostCents: xboardAsNullableInt(
                      map['model_cost_cents'],
                    ),
                    webCostCents: xboardAsNullableInt(map['web_cost_cents']),
                  ),
            ]
          : const [],
      origin: xboardAsString(json['origin']),
    );
  }

  final String id;

  /// Epoch milliseconds of the last message, for list grouping.
  final int updatedAt;
  final String title;
  final String? modelId;

  /// 应用助手 id（preset:x / user:{id}）；null 不使用助手。
  final String? assistantId;
  final AiChatParams params;
  final List<XboardAiChatMessage> messages;

  /// 方案十二第4项： `原联网搜索` for sessions migrated from the
  /// retired search app; empty for ordinary chats.
  final String origin;

  AiChatSession copyWith({
    int? updatedAt,
    String? title,
    String? modelId,
    String? assistantId,
    bool clearAssistant = false,
    AiChatParams? params,
    List<XboardAiChatMessage>? messages,
    String? origin,
  }) {
    return AiChatSession(
      id: id,
      updatedAt: updatedAt ?? this.updatedAt,
      title: title ?? this.title,
      modelId: modelId ?? this.modelId,
      assistantId: clearAssistant ? null : (assistantId ?? this.assistantId),
      params: params ?? this.params,
      messages: messages ?? this.messages,
      origin: origin ?? this.origin,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'updated_at': updatedAt,
    'title': title,
    if (modelId != null) 'model_id': modelId,
    if (assistantId != null) 'assistant_id': assistantId,
    'params': params.toJson(),
    if (origin.isNotEmpty) 'origin': origin,
    'messages': [
      for (final message in messages)
        {
          'role': message.role,
          'content': message.content,
          if (message.imageDataUri != null) 'image': message.imageDataUri,
          if (message.toolNote != null) 'tool_note': message.toolNote,
          if (message.sources.isNotEmpty)
            'sources': [for (final source in message.sources) source.toJson()],
          if (message.webSearchUsed) 'web_search_used': true,
          if (message.modelCostCents != null)
            'model_cost_cents': message.modelCostCents,
          if (message.webCostCents != null)
            'web_cost_cents': message.webCostCents,
        },
    ],
  };
}

/// Session title from the first user message, trimmed to one line.
String aiChatTitleFor(List<XboardAiChatMessage> messages) {
  for (final message in messages) {
    if (message.role != 'user') continue;
    final text = message.content.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) continue;
    return text.length > 40 ? '${text.substring(0, 40)}…' : text;
  }
  return '';
}

/// 0 today, 1 yesterday, 2 earlier, by local calendar day.
int aiChatDayGroup(int updatedAtMs, {DateTime? now}) {
  final at = DateTime.fromMillisecondsSinceEpoch(updatedAtMs);
  final today = now ?? DateTime.now();
  final day = DateTime(at.year, at.month, at.day);
  final todayDay = DateTime(today.year, today.month, today.day);
  final diff = todayDay.difference(day).inDays;
  if (diff <= 0) return 0;
  if (diff == 1) return 1;
  return 2;
}

/// Same-provider balanced fallback when [model] is unavailable: the
/// featured standard/economy model of the same company, else the cheapest
/// same-provider model, else null.
XboardAiModel? aiChatDowngradeModel(
  List<XboardAiModel> models,
  XboardAiModel model,
) {
  final same = [
    for (final item in models)
      if (item.provider == model.provider && item.id != model.id) item,
  ];
  if (same.isEmpty) return null;
  for (final tier in ['standard', 'economy', 'free']) {
    for (final item in same) {
      if (item.priceTier == tier) return item;
    }
  }
  same.sort((a, b) {
    final priceA = (a.promptPrice ?? 1) + (a.completionPrice ?? 1);
    final priceB = (b.promptPrice ?? 1) + (b.completionPrice ?? 1);
    return priceA.compareTo(priceB);
  });
  return same.first;
}

/// Plan6 item 6 migration: sessions stored with the old automatic
/// selection ([AiChatSession.modelId] null) are pinned to the current
/// default concrete model, so no session is left model-less or stuck
/// on auto. Sessions with a model keep it untouched. Without a
/// fallback (empty catalog) the list is returned unchanged and the
/// migration retries on a later load.
List<AiChatSession> aiChatMigrateAutoSessions(
  List<AiChatSession> sessions,
  String? fallbackModelId,
) {
  if (fallbackModelId == null || fallbackModelId.isEmpty) return sessions;
  return [
    for (final session in sessions)
      if (session.modelId == null || session.modelId!.isEmpty)
        session.copyWith(modelId: fallbackModelId)
      else
        session,
  ];
}

/// Local persistence for chat sessions, the user's default model and
/// default parameters. Everything degrades to in-memory when the store
/// is unavailable; a corrupt payload reads as empty, never throws.
class AiChatStore {
  static const _sessionsKey = 'besthubs.ai.chat.sessions.v1';
  static const _defaultModelKey = 'besthubs.ai.chat.defaultModel';
  static const _defaultModelManualKey = 'besthubs.ai.chat.defaultModelManual';
  static const _defaultParamsKey = 'besthubs.ai.chat.defaultParams';
  static const _prefsKey = 'besthubs.ai.chat.prefs.v1';
  static const _appHistoryKey = 'besthubs.ai.appHistory.v1';

  Future<SharedPreferences?> _prefs() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  Future<List<AiChatSession>> loadSessions() async {
    final prefs = await _prefs();
    final raw = prefs?.getString(_sessionsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final sessions = [
        for (final item in decoded)
          if (xboardAsMap(item) case final map?) AiChatSession.fromJson(map),
      ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return sessions;
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveSessions(List<AiChatSession> sessions) async {
    final prefs = await _prefs();
    // Cap history so a long-lived install cannot grow without bound.
    final kept = sessions.take(100).toList();
    await prefs?.setString(
      _sessionsKey,
      jsonEncode([for (final session in kept) session.toJson()]),
    );
  }

  /// 方案一第9项：具体应用生成内容的历史，与首页会话分开存，
  /// 首页历史列表用 [loadHomeHistorySessions] 合并展示。分开存是
  /// 因为首页页常驻内存、整表回写会盖掉应用刚写入的记录。
  Future<List<AiChatSession>> loadAppHistorySessions() async {
    final prefs = await _prefs();
    final raw = prefs?.getString(_appHistoryKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (xboardAsMap(item) case final map?) AiChatSession.fromJson(map),
      ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveAppHistorySessions(List<AiChatSession> sessions) async {
    final prefs = await _prefs();
    await prefs?.setString(
      _appHistoryKey,
      jsonEncode([for (final session in sessions.take(100)) session.toJson()]),
    );
  }

  /// Records one internal-app run into the app history. Runs from
  /// the same app entry share [sessionId] and append to one history
  /// item (chunked translation, outline then slides, follow-ups).
  Future<void> recordAppRun({
    required String sessionId,
    required String appName,
    required String? modelId,
    required String input,
    required XboardAiAppRunResult result,
    int? nowMs,
  }) async {
    final messages = aiAppRunHistoryMessages(input, result);
    if (messages.isEmpty) return;
    final incoming = AiChatSession(
      id: sessionId,
      updatedAt: nowMs ?? DateTime.now().millisecondsSinceEpoch,
      title: aiChatTitleFor(messages),
      modelId: modelId,
      messages: messages,
      origin: appName,
    );
    final existing = await loadAppHistorySessions();
    await _saveAppHistorySessions(aiMergeAppHistorySession(existing, incoming));
  }

  /// 首页历史（方案一第9项接口）：普通会话 + 具体应用记录，
  /// 按更新时间倒序。应用记录 origin 为应用名，标题为首条输入。
  Future<List<AiChatSession>> loadHomeHistorySessions() async {
    final sessions = await loadSessions();
    final appSessions = await loadAppHistorySessions();
    return aiMergeHomeHistorySessions(sessions, appSessions);
  }

  /// Deletes one history item from whichever store holds it, so a
  /// 首页 delete of an app record does not resurrect on next load.
  Future<void> deleteHomeHistorySession(String id) async {
    final sessions = await loadSessions();
    if (sessions.any((session) => session.id == id)) {
      await saveSessions([
        for (final session in sessions)
          if (session.id != id) session,
      ]);
    }
    final appSessions = await loadAppHistorySessions();
    if (appSessions.any((session) => session.id == id)) {
      await _saveAppHistorySessions([
        for (final session in appSessions)
          if (session.id != id) session,
      ]);
    }
  }

  /// 清空历史：普通会话与具体应用生成记录一并清掉，首页历史
  /// 不留任何一条（方案一第9项的合并展示口径）。
  Future<void> clearAllHistory() async {
    final prefs = await _prefs();
    await prefs?.remove(_sessionsKey);
    await prefs?.remove(_appHistoryKey);
  }

  Future<String?> loadDefaultModel() async {
    final prefs = await _prefs();
    final value = prefs?.getString(_defaultModelKey);
    return value == null || value.isEmpty ? null : value;
  }

  /// Whether the saved default model was picked by hand (plan3 item
  /// 8): a manual pick survives board updates, an automatic cheapest
  /// pick follows them. Absent flag with a saved model counts as
  /// manual, so pre-plan3 picks are kept.
  Future<bool> loadDefaultModelManual() async {
    final prefs = await _prefs();
    return prefs?.getBool(_defaultModelManualKey) ??
        (await loadDefaultModel()) != null;
  }

  Future<void> saveDefaultModel(String? modelId, {bool manual = true}) async {
    final prefs = await _prefs();
    if (modelId == null || modelId.isEmpty) {
      await prefs?.remove(_defaultModelKey);
      await prefs?.remove(_defaultModelManualKey);
    } else {
      await prefs?.setString(_defaultModelKey, modelId);
      await prefs?.setBool(_defaultModelManualKey, manual);
    }
  }

  Future<AiChatParams?> loadDefaultParams() async {
    final prefs = await _prefs();
    final raw = prefs?.getString(_defaultParamsKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      final map = xboardAsMap(decoded);
      return map == null ? null : AiChatParams.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveDefaultParams(AiChatParams params) async {
    final prefs = await _prefs();
    await prefs?.setString(_defaultParamsKey, jsonEncode(params.toJson()));
  }

  /// 工具开关与外观偏好（本地）：webSearch/imageGen/density/codeTheme。
  Future<Map<String, Object?>> loadPrefs() async {
    final prefs = await _prefs();
    final raw = prefs?.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      return xboardAsMap(decoded) ?? const {};
    } catch (_) {
      return const {};
    }
  }

  Future<void> savePrefs(Map<String, Object?> values) async {
    final prefs = await _prefs();
    final merged = {...await loadPrefs(), ...values};
    await prefs?.setString(_prefsKey, jsonEncode(merged));
  }
}

/// 历史导出：全部会话 JSON（与本地存储同格式，可再导入）。
String aiChatExportJson(List<AiChatSession> sessions) {
  return jsonEncode({
    'app': 'openhubs',
    'kind': 'ai-chat-history',
    'version': 1,
    'sessions': [for (final session in sessions) session.toJson()],
  });
}

/// 历史导入解析：接受导出包或裸会话数组；无效内容返回 null（不抛）。
List<AiChatSession>? aiChatImportJson(String raw) {
  try {
    final decoded = jsonDecode(raw.trim());
    final list = decoded is List ? decoded : xboardAsMap(decoded)?['sessions'];
    if (list is! List) return null;
    final sessions = [
      for (final item in list)
        if (xboardAsMap(item) case final map?) AiChatSession.fromJson(map),
    ].where((session) => session.id.isNotEmpty).toList();
    return sessions;
  } catch (_) {
    return null;
  }
}

/// 导入合并：按 id 去重，已有会话保留本地版本，新会话按时间并入。
List<AiChatSession> aiChatMergeSessions(
  List<AiChatSession> local,
  List<AiChatSession> imported,
) {
  final ids = {for (final session in local) session.id};
  final merged = [
    ...local,
    for (final session in imported)
      if (!ids.contains(session.id)) session,
  ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  return merged.take(100).toList();
}

/// Messages one internal-app run contributes to 首页历史： the input,
/// generated text, slides/outline as text, each image, and any
/// file/audio/video links the panel returned in `extra`.
List<XboardAiChatMessage> aiAppRunHistoryMessages(
  String input,
  XboardAiAppRunResult result,
) {
  final messages = <XboardAiChatMessage>[];
  if (input.trim().isNotEmpty) {
    messages.add(XboardAiChatMessage(role: 'user', content: input.trim()));
  }
  if (result.text.trim().isNotEmpty) {
    messages.add(
      XboardAiChatMessage(
        role: 'assistant',
        content: result.text.trim(),
        modelCostCents: result.costCents > 0 ? result.costCents : null,
      ),
    );
  }
  String slideText(List<XboardAiAppSlide> slides) => [
    for (final (index, slide) in slides.indexed)
      [
        '${index + 1}. ${slide.title}',
        for (final point in slide.points) '   $point',
      ].join('\n'),
  ].join('\n');
  if (result.slides.isNotEmpty) {
    messages.add(
      XboardAiChatMessage(role: 'assistant', content: slideText(result.slides)),
    );
  } else if (result.outline.isNotEmpty) {
    messages.add(
      XboardAiChatMessage(
        role: 'assistant',
        content: slideText(result.outline),
      ),
    );
  }
  for (final image in result.images) {
    if (image.startsWith('data:')) {
      // Cap inline images so history cannot grow without bound;
      // oversized ones keep a placeholder line instead.
      messages.add(
        XboardAiChatMessage(
          role: 'assistant',
          content: image.length > 1500000 ? '（生成的图片）' : '',
          imageDataUri: image.length > 1500000 ? null : image,
        ),
      );
    } else {
      messages.add(XboardAiChatMessage(role: 'assistant', content: image));
    }
  }
  final media = <String>[];
  void collect(Object? value, String key) {
    if (value is String &&
        (value.startsWith('http://') || value.startsWith('https://')) &&
        RegExp(
          r'\.(pdf|pptx?|docx?|xlsx?|csv|txt|mp3|wav|m4a|mp4|mov|webm)(\?|$)',
          caseSensitive: false,
        ).hasMatch(value)) {
      media.add(value);
    } else if (value is List) {
      for (final item in value) {
        collect(item, key);
      }
    } else if (value is Map) {
      for (final entry in value.entries) {
        collect(entry.value, '${entry.key}');
      }
    }
  }

  collect(result.extra, '');
  if (media.isNotEmpty) {
    messages.add(
      XboardAiChatMessage(role: 'assistant', content: media.join('\n')),
    );
  }
  return messages;
}

/// Appends [incoming] to the app-history item with the same id, or
/// inserts it as a new item; newest first, capped at 100 items.
List<AiChatSession> aiMergeAppHistorySession(
  List<AiChatSession> existing,
  AiChatSession incoming,
) {
  final merged = <AiChatSession>[];
  var found = false;
  for (final session in existing) {
    if (session.id == incoming.id) {
      found = true;
      merged.add(
        session.copyWith(
          updatedAt: incoming.updatedAt > session.updatedAt
              ? incoming.updatedAt
              : session.updatedAt,
          title: session.title.isEmpty ? incoming.title : session.title,
          messages: [...session.messages, ...incoming.messages],
        ),
      );
    } else {
      merged.add(session);
    }
  }
  if (!found) merged.add(incoming);
  merged.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  return merged.take(100).toList();
}

/// 首页历史合并：普通会话与应用记录按 id 去重（应用记录优先，
/// 其 id 带 app: 前缀不会与普通会话撞），更新时间倒序。
List<AiChatSession> aiMergeHomeHistorySessions(
  List<AiChatSession> sessions,
  List<AiChatSession> appSessions,
) {
  final appIds = {for (final session in appSessions) session.id};
  final merged = [
    for (final session in sessions)
      if (!appIds.contains(session.id)) session,
    ...appSessions,
  ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  return merged.take(100).toList();
}
