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

/// One persisted chat session. [modelId] null means auto-configure from
/// the scene; a set value is the user's manual pick for this session.
class AiChatSession {
  const AiChatSession({
    required this.id,
    required this.updatedAt,
    this.title = '',
    this.modelId,
    this.params = const AiChatParams(),
    this.messages = const [],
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
                  ),
            ]
          : const [],
    );
  }

  final String id;

  /// Epoch milliseconds of the last message, for list grouping.
  final int updatedAt;
  final String title;
  final String? modelId;
  final AiChatParams params;
  final List<XboardAiChatMessage> messages;

  AiChatSession copyWith({
    int? updatedAt,
    String? title,
    String? modelId,
    bool clearModel = false,
    AiChatParams? params,
    List<XboardAiChatMessage>? messages,
  }) {
    return AiChatSession(
      id: id,
      updatedAt: updatedAt ?? this.updatedAt,
      title: title ?? this.title,
      modelId: clearModel ? null : (modelId ?? this.modelId),
      params: params ?? this.params,
      messages: messages ?? this.messages,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'updated_at': updatedAt,
    'title': title,
    if (modelId != null) 'model_id': modelId,
    'params': params.toJson(),
    'messages': [
      for (final message in messages)
        {
          'role': message.role,
          'content': message.content,
          if (message.imageDataUri != null) 'image': message.imageDataUri,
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

/// Local persistence for chat sessions, the user's default model and
/// default parameters. Everything degrades to in-memory when the store
/// is unavailable; a corrupt payload reads as empty, never throws.
class AiChatStore {
  static const _sessionsKey = 'besthubs.ai.chat.sessions.v1';
  static const _defaultModelKey = 'besthubs.ai.chat.defaultModel';
  static const _defaultParamsKey = 'besthubs.ai.chat.defaultParams';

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

  Future<String?> loadDefaultModel() async {
    final prefs = await _prefs();
    final value = prefs?.getString(_defaultModelKey);
    return value == null || value.isEmpty ? null : value;
  }

  Future<void> saveDefaultModel(String? modelId) async {
    final prefs = await _prefs();
    if (modelId == null || modelId.isEmpty) {
      await prefs?.remove(_defaultModelKey);
    } else {
      await prefs?.setString(_defaultModelKey, modelId);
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
}
