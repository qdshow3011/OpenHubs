import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/form/form.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:shtong/features/quick_connect/auto_connect.dart';
import 'package:shtong/features/quick_connect/state.dart'
    show focusedNodeProvider;

import 'ai_app_store_view.dart';
import 'ai_app_usage.dart';
import 'ai_chat_store.dart';
import 'ai_common.dart';
import 'ai_internal_apps.dart';
import 'ai_markdown.dart';
import 'ai_recommended.dart';
import 'ai_settings_view.dart';
import 'ai_web_chat.dart';
import 'api_client.dart';
import 'models.dart';
import 'balance_view.dart';
import 'state.dart';

/// Speaker for the read-aloud action; the glyph set has no audio icon.
const _speakerGlyph = Glyph([
  GlyphPolyline([
    GlyphVertex(4, 9.5, 0.8),
    GlyphVertex(7.6, 9.5),
    GlyphVertex(13, 5, 0.8),
    GlyphVertex(13, 19, 0.8),
    GlyphVertex(7.6, 14.5),
    GlyphVertex(4, 14.5, 0.8),
  ], closed: true),
  GlyphPath('M16.2 9.2a4 4 0 0 1 0 5.6', role: GlyphRole.detail),
  GlyphPath('M18.7 6.7a7.5 7.5 0 0 1 0 10.6', role: GlyphRole.detail),
]);

/// Markdown stripped for speech: links keep their label, markers and
/// table pipes drop out so TTS does not read the syntax aloud.
String _plainTextForSpeech(String text) {
  return text
      .replaceAllMapped(
        RegExp(r'\[([^\]]+)\]\([^)]+\)'),
        (match) => match.group(1)!,
      )
      .replaceAll(RegExp(r'```[a-zA-Z]*'), '')
      .replaceAll(RegExp(r'^\s{0,3}#{1,6}\s+', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*>\s?', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*[-*+]\s+', multiLine: true), '')
      .replaceAll(RegExp(r'[*_`|]'), '')
      .trim();
}

/// ChatGPT-style chat (v0.2.0 阶段2): top bar is drawer button, model
/// name (tap to pick by hand; plan6 item 6 removed the automatic
/// scene selection, so the pick is kept until changed by hand) and
/// new chat; history
/// lives in the left drawer, everything else in the seven-group
/// settings at the drawer's bottom. Sessions persist locally.
class AiChatTab extends ConsumerStatefulWidget {
  const AiChatTab({
    super.key,
    required this.overview,
    required this.onRefresh,
    this.pendingModelId,
    this.pendingNonce = 0,
  });

  final XboardAiOverview overview;
  final Future<void> Function() onRefresh;

  /// Model handed over from the model tab's "go to chat"; applied once
  /// per [pendingNonce] change.
  final String? pendingModelId;
  final int pendingNonce;

  @override
  ConsumerState<AiChatTab> createState() => _AiChatTabState();
}

class _AiChatTabState extends ConsumerState<AiChatTab>
    with WidgetsBindingObserver {
  final _store = AiChatStore();
  final _inputController = TextEditingController();
  late final ScrollController _scrollController;
  var _sessions = <AiChatSession>[];
  AiChatSession? _session;
  String? _defaultModelId;
  var _defaultModelManual = false;
  AiChatParams? _defaultParams;
  var _loaded = false;
  var _sending = false;
  var _drawerOpen = false;
  var _searchOpen = false;
  AiDrawerOpenNotifier? _drawerNotifier;
  var _modelPickerOpen = false;
  final _modelSearchController = TextEditingController();
  var _internalApps = aiBuiltInInternalApps();
  List<XboardAiRecommendation>? _serverRecommendations;
  AiSettingsMode? _settingsMode;

  /// 「更多」内部应用列表全屏打开；抽屉「图像」直达图像生成页。
  var _storeOpen = false;
  String? _storeInitialApp;
  int? _settingsGroup;
  var _showParams = false;
  var _temporary = false;

  /// 方案十二第4项联网开关： default on, remembered locally and on
  /// the account; one message may override it by saying so.
  var _webSearch = true;
  String? _webStatus;
  var _usage = const <String, AiAppUsage>{};
  var _webRetryOffered = false;
  var _webBalanceBlocked = false;
  var _imageGen = false;
  var _density = 'comfortable';
  var _codeTheme = 'auto';
  var _stopRequested = false;
  var _listening = false;
  String? _error;
  String? _notice;
  ({String sessionId, List<XboardAiChatMessage> history})? _imageRetry;
  String? _pendingImage;
  String? _pendingFileName;
  String? _pendingFileText;
  final _drawerSearchController = TextEditingController();
  final _speech = SpeechToText();
  final _tts = FlutterTts();
  var _appliedNonce = 0;
  String? _queuedPickModel;
  var _hasQueuedPick = false;

  /// 正在朗读的 AI 回答下标（复制/朗读/分享小图标，方案六第1项；
  /// 点选聚焦已按方案七第5项取消）。
  int? _speakingIndex;

  @override
  void initState() {
    super.initState();
    _scrollController = sheetScrollController(context);
    _inputController.addListener(_onInputChanged);
    _drawerNotifier = ref.read(aiDrawerOpenProvider.notifier);
    _tts.setCompletionHandler(_onSpeechDone);
    _tts.setCancelHandler(_onSpeechDone);
    WidgetsBinding.instance.addObserver(this);
    // 方案九第7项： prewarm the panel connection and let the cached
    // overview carry the page; input never waits on sync.
    ref.read(xboardProvider.notifier).prewarmAiConnection();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(AiChatTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The catalog may only arrive after load; retry the legacy-auto
    // migration then (idempotent once every session has a model).
    if (_loaded) _migrateAutoSessions();
    if (widget.pendingNonce != _appliedNonce && widget.pendingModelId != null) {
      _appliedNonce = widget.pendingNonce;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pickModel(widget.pendingModelId!);
      });
    }
  }

  /// Pins legacy automatic sessions (no stored model) to the current
  /// default concrete model and persists the result. Direct field
  /// assignment: callers run before a build, never inside one.
  void _migrateAutoSessions() {
    final fallback = _defaultModel()?.id;
    if (fallback == null) return;
    final migrated = aiChatMigrateAutoSessions(_sessions, fallback);
    var changed = false;
    for (var i = 0; i < migrated.length; i++) {
      if (migrated[i].modelId != _sessions[i].modelId) changed = true;
    }
    if (changed) {
      _sessions = migrated;
      unawaited(_store.saveSessions(_sessions));
    }
    final session = _session;
    if (session != null &&
        (session.modelId == null || session.modelId!.isEmpty)) {
      _session = session.copyWith(modelId: fallback);
    } else if (changed && session != null) {
      for (final item in migrated) {
        if (item.id == session.id) _session = item;
      }
    }
  }

  void _onInputChanged() {
    if (mounted) setState(() {});
  }

  /// Bottom tabs hide while any full-screen AI overlay is up.
  void _syncOverlayNotifier() {
    _drawerNotifier?.set(
      _drawerOpen || _searchOpen || _storeOpen || _settingsMode != null,
    );
  }

  void _setDrawer(bool open) {
    setState(() => _drawerOpen = open);
    _syncOverlayNotifier();
  }

  /// 独立搜索页（方案第7项）: opened from the drawer search icon,
  /// searches history sessions and jumps to the picked one.
  void _setSearch(bool open) {
    setState(() => _searchOpen = open);
    _syncOverlayNotifier();
  }

  /// 更多/设置全屏页（方案五第12项）：打开即占满、不露底层，
  /// 底部菜单同步隐藏，关闭后恢复。
  void _setSettingsMode(AiSettingsMode? mode) {
    setState(() => _settingsMode = mode);
    _syncOverlayNotifier();
  }

  void _setStore(bool open, {String? initialApp}) {
    setState(() {
      _storeOpen = open;
      _storeInitialApp = open ? initialApp : null;
    });
    _syncOverlayNotifier();
    // Returning from an app reorders 为你推荐 by the new counts;
    // while browsing it never jumps.
    if (!open) unawaited(_loadInternalApps());
  }

  @override
  void didChangeMetrics() {
    if (MediaQuery.viewInsetsOf(context).bottom > 0) _scrollToBottom();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inputController.removeListener(_onInputChanged);
    final drawerNotifier = _drawerNotifier;
    if (drawerNotifier != null) {
      Future.microtask(() {
        try {
          drawerNotifier.set(false);
        } catch (_) {}
      });
    }
    _inputController.dispose();
    _drawerSearchController.dispose();
    _modelSearchController.dispose();
    _scrollController.dispose();
    unawaited(_speech.stop());
    unawaited(_tts.stop());
    super.dispose();
  }

  Future<void> _load() async {
    final sessions = await _store.loadSessions();
    final defaultModel = await _store.loadDefaultModel();
    final defaultModelManual = await _store.loadDefaultModelManual();
    final defaultParams = await _store.loadDefaultParams();
    final prefs = await _store.loadPrefs();
    if (!mounted) return;
    _defaultModelId = defaultModel;
    _defaultModelManual = defaultModelManual;
    setState(() {
      _sessions = sessions;
      _defaultParams = defaultParams;
      _webSearch = prefs['webSearch'] is bool
          ? prefs['webSearch'] as bool
          : (_overview.chatSetting.webSearchEnabled ??
                _overview.tools.webSearchDefaultEnabled);
      _imageGen = prefs['imageGen'] == true;
      _density = prefs['density'] is String
          ? prefs['density'] as String
          : 'comfortable';
      _codeTheme = prefs['codeTheme'] is String
          ? prefs['codeTheme'] as String
          : 'auto';
      _session = sessions.isEmpty ? _newSession() : sessions.first;
      _loaded = true;
    });
    _migrateAutoSessions();
    unawaited(_loadInternalApps());
    unawaited(_migrateSearchHistory());
    ref
        .read(autoConnectProvider.notifier)
        .applyAccountSetting(_overview.chatSetting.autoConnectEnabled);
    if (_hasQueuedPick) {
      _hasQueuedPick = false;
      _pickModel(_queuedPickModel!);
    } else if (widget.pendingModelId != null) {
      _appliedNonce = widget.pendingNonce;
      _pickModel(widget.pendingModelId!);
    }
  }

  AiChatSession _newSession() {
    return AiChatSession(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      // A new chat keeps the model in use; before any pick that is
      // the cheapest featured default (plan6 item 6).
      modelId: _session?.modelId ?? _defaultModel()?.id,
      params: _defaultParams ?? const AiChatParams(),
    );
  }

  Future<void> _loadInternalApps() async {
    final localUsage = await AiAppUsageStore().load();
    if (mounted) {
      setState(() => _usage = aiMergeAppUsage(localUsage, _usage));
    }
    // 本机未合并计数（未登录/离线）登录后合并到账号，只传增量
    final pending = await AiAppUsageStore().pendingMergeItems();
    if (pending.isNotEmpty) {
      final ok = await ref
          .read(xboardProvider.notifier)
          .aiMergeAppUsage(pending);
      if (ok) await AiAppUsageStore().markAllMerged();
    }
    final result = await ref.read(xboardProvider.notifier).aiInternalApps();
    if (!mounted || result == null) return;
    setState(() {
      _internalApps = aiMergeInternalApps(result.apps);
      _usage = aiMergeAppUsage(_usage, aiUsageFromAppsResult(result));
      _serverRecommendations =
          result.recommendations ?? _overview.recommendations;
    });
  }

  /// 方案十二第4项历史迁移：服务端已把原联网搜索历史迁入
  /// ai/chat-history（source_label=原联网搜索），旧 search/history
  /// 只回 redirect。客户端读 chat-history 并入本地会话，按服务端
  /// id 去重；本地旧 search-history-* 与服务端同题记录视为同一条
  /// 移除，避免两处重复历史。图片/出处完整保留，可追问可删除。
  Future<void> _migrateSearchHistory() async {
    try {
      final items = await ref.read(xboardProvider.notifier).aiChatHistory();
      if (!mounted || items.isEmpty) return;
      final existing = {for (final session in _sessions) session.id};
      final migrated = <AiChatSession>[];
      final serverTitles = <String>{};
      for (final item in items) {
        final serverId = xboardAsInt(item['id']);
        if (serverId <= 0) continue;
        final id = 'server-chat-history-$serverId';
        final title = xboardAsString(item['title']);
        final origin = xboardAsString(item['source_label']);
        if (origin.isNotEmpty) serverTitles.add(title);
        if (existing.contains(id)) continue;
        final sources = aiSourcesFromJson(item['sources']);
        final rawMessages = item['messages'];
        final messages = <XboardAiChatMessage>[];
        if (rawMessages is List) {
          for (final raw in rawMessages) {
            final map = xboardAsMap(raw);
            if (map == null) continue;
            final role = xboardAsString(map['role'], 'user');
            final images = map['images'];
            messages.add(
              XboardAiChatMessage(
                role: role,
                content: xboardAsString(map['content']),
                imageDataUri: images is List && images.isNotEmpty
                    ? images.first.toString()
                    : null,
                sources: role == 'assistant' ? sources : const [],
                webSearchUsed: role == 'assistant' && sources.isNotEmpty,
              ),
            );
          }
        }
        if (messages.isEmpty) continue;
        migrated.add(
          AiChatSession(
            id: id,
            updatedAt:
                DateTime.tryParse(
                  xboardAsString(item['updated_at'] ?? item['created_at']),
                )?.millisecondsSinceEpoch ??
                DateTime.now().millisecondsSinceEpoch,
            title: title.isEmpty ? aiChatTitleFor(messages) : title,
            modelId: xboardAsString(item['model']).isEmpty
                ? _defaultModel()?.id
                : xboardAsString(item['model']),
            origin: origin,
            messages: messages,
          ),
        );
      }
      if (!mounted) return;
      // 本地旧迁移副本与服务端记录同题即重复，移除本地副本
      final kept = [
        for (final session in _sessions)
          if (!(session.id.startsWith('search-history-') &&
              serverTitles.contains(session.title)))
            session,
      ];
      if (migrated.isEmpty && kept.length == _sessions.length) return;
      setState(() {
        _sessions = [...migrated, ...kept]
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      });
      unawaited(_store.saveSessions(_sessions));
    } catch (_) {
      // 历史拉取失败不打扰对话，下次进入重试
    }
  }

  void _setWebSearch(bool value) {
    setState(() => _webSearch = value);
    unawaited(_store.savePrefs({'webSearch': value}));
    unawaited(
      ref
          .read(xboardProvider.notifier)
          .aiUpdateChatSettings(webSearchEnabled: value)
          .catchError((Object _) {}),
    );
  }

  XboardAiOverview get _overview => widget.overview;

  /// Default model (plan6 item 6): the user's hand-picked default,
  /// else the cheapest featured model until picked by hand. Scenes
  /// and tasks never change the model.
  XboardAiModel? _defaultModel() {
    return aiManualOrCheapestModel(
      _overview,
      storedDefaultId: _defaultModelId,
      storedManual: _defaultModelManual,
    );
  }

  /// Effective model for the current session. A manual pick is
  /// remembered while it stays in the ten-model pool （顶级5/开源2/
  /// 免费3); rotated out of the pool it rolls over to the highest-
  /// ranked available model of the same category with a提示
  /// （方案十）, and a pick that left the catalog entirely
  /// downgrades to a same-provider balanced model. An empty pool
  /// (catalog not loaded yet) never forces a fallback.
  ({XboardAiModel? model, bool manual, String? downgradedFrom})
  _effectiveModel() {
    final manualId = _session?.modelId;
    if (manualId != null) {
      final manual = _overview.modelById(manualId);
      if (manual != null) {
        final board = aiCategorizedModels(_overview);
        final pool = [...board.top, ...board.open, ...board.free];
        if (pool.isEmpty || pool.any((model) => model.id == manual.id)) {
          return (model: manual, manual: true, downgradedFrom: null);
        }
        final sameCategory = switch (aiModelGroupOf(manual)) {
          AiModelGroup.top => board.top,
          AiModelGroup.open => board.open,
          AiModelGroup.free => board.free,
        };
        return (
          model: sameCategory.firstOrNull ?? _defaultModel(),
          manual: false,
          downgradedFrom: manual.name,
        );
      }
      final provider = manualId.contains('/') ? manualId.split('/').first : '';
      final fallback = aiChatDowngradeModel(
        _overview.chatModels,
        XboardAiModel(id: manualId, provider: provider),
      );
      return (
        model: fallback ?? _defaultModel(),
        manual: true,
        downgradedFrom: manualId,
      );
    }
    return (model: _defaultModel(), manual: false, downgradedFrom: null);
  }

  void _persist() {
    final session = _session;
    if (session == null || _temporary) return;
    final rest = [
      for (final item in _sessions)
        if (item.id != session.id) item,
    ];
    _sessions = session.messages.isEmpty ? rest : [session, ...rest];
    unawaited(_store.saveSessions(_sessions));
  }

  void _updateSession(AiChatSession session) {
    setState(() => _session = session);
    _persist();
  }

  /// Manual pick: parameters follow the new model, context is kept,
  /// the choice is remembered per session and kept until the user
  /// picks another model by hand (plan6 item 6).
  void _pickModel(String modelId) {
    final session = _session;
    if (session == null) {
      // 会话尚未加载完时先排队，加载完成立即应用，避免点选丢失。
      _queuedPickModel = modelId;
      _hasQueuedPick = true;
      return;
    }
    final model = _overview.modelById(modelId);
    final params =
        _defaultParams ??
        (model == null
            ? session.params
            : AiChatParams.forPreset(
                AiChatPreset.balanced,
                model.defaultParams,
              ));
    _updateSession(session.copyWith(modelId: modelId, params: params));
    setState(() => _notice = null);
    // 方案十二第6项： completing a model pick the panel marks
    // 须 VPN auto-connects a valid node right away.
    if (model?.requiresVpn == true) {
      unawaited(
        ref
            .read(autoConnectProvider.notifier)
            .ensure(
              requiresVpn: true,
              targetLabel: model!.name,
              maxAttempts: _overview.tools.autoConnectMaxAttempts,
            ),
      );
    }
  }

  void _applyParams(AiChatParams params) {
    final session = _session;
    if (session == null) return;
    _defaultParams = params;
    unawaited(_store.saveDefaultParams(params));
    _updateSession(session.copyWith(params: params));
  }

  Future<void> _pickImage(
    XboardAiModel? model, {
    ImageSource source = ImageSource.gallery,
  }) async {
    final l10n = context.appLocalizations;
    if (!_overview.chatSettings.imageInputEnabled) {
      dialogs.showBanner(l10n.aiChatImageDisabled, level: BannerLevel.warning);
      return;
    }
    if (model == null || !model.supportsVision) {
      dialogs.showBanner(
        l10n.aiChatImageUnsupported,
        level: BannerLevel.warning,
      );
      return;
    }
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1568,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    final bytes = await picked.readAsBytes();
    final name = picked.name.toLowerCase();
    final mime = name.endsWith('.png')
        ? 'image/png'
        : name.endsWith('.webp')
        ? 'image/webp'
        : name.endsWith('.gif')
        ? 'image/gif'
        : 'image/jpeg';
    setState(() => _pendingImage = 'data:$mime;base64,${base64Encode(bytes)}');
  }

  bool get _balanceBlocked {
    final balance = ref.read(xboardProvider).balanceCents;
    return balance != null && balance <= 0;
  }

  bool _modelFree(XboardAiModel model) =>
      aiModelGroupOf(model) == AiModelGroup.free;

  Future<void> _send({
    bool regenerate = false,
    AiWebSearchMode? modeOverride,
  }) async {
    final session = _session;
    if (session == null || _sending) return;
    final l10n = context.appLocalizations;
    final effective = _effectiveModel();
    var model = effective.model;
    if (model == null) {
      setState(() => _error = l10n.aiModelsEmpty);
      return;
    }
    final questionText = regenerate
        ? (session.messages.lastOrNull?.content ?? '')
        : _inputController.text.trim();
    var mode =
        modeOverride ??
        (_overview.tools.webSearchEnabled
            ? aiWebSearchModeFor(questionText, switchOn: _webSearch)
            : AiWebSearchMode.off);
    // 图片提问： a model without vision never receives the picture;
    // roll to a free vision model when one exists, else say so.
    if (_pendingImage != null && !model.supportsVision) {
      final vision = aiCategorizedModels(
        _overview,
      ).free.where((item) => item.supportsVision).firstOrNull;
      if (vision == null) {
        setState(
          () => _error = localizeZh('当前模型不支持图片输入，请切换到支持图片的模型后再发送；本次未扣费。'),
        );
        return;
      }
      _pickModel(vision.id);
      model = vision;
      setState(() => _notice = localizeZh('已切换到支持图片的免费模型 ${vision.name}'));
    }
    // 余额口径（方案十二第4项）: a free model with web off always
    // works; balance short of the web fee offers 关闭联网继续
    // instead of dead-ending the chat.
    final balance = ref.read(xboardProvider).balanceCents;
    final webPrice = _overview.tools.webSearchPriceCents;
    if (balance != null && balance <= 0 && !_modelFree(model)) {
      setState(() => _error = l10n.authInsufficientBalance);
      return;
    }
    if (mode != AiWebSearchMode.off && balance != null && balance < webPrice) {
      final choice = await dialogs.showCommonDialog<String>(
        child: Builder(
          builder: (dialogContext) => AlertDialog(
            title: localizeZh('余额不足以支付联网费'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop('recharge'),
                child: Text(localizeZh('去充值')),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop('offline'),
                child: Text(localizeZh('关闭联网继续提问')),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.close),
              ),
            ],
            child: Text(
              localizeZh(
                '每次联网检索 ${formatCnyCents(webPrice)}，当前余额 '
                '${formatCents(balance)}。关闭联网后可用免费模型继续提问，不产生联网费。',
              ),
            ),
          ),
        ),
      );
      if (!mounted) return;
      if (choice == 'recharge') {
        await BaseNavigator.push(context, const XboardBalanceView());
        return;
      }
      if (choice != 'offline') return;
      _setWebSearch(false);
      mode = AiWebSearchMode.off;
    }
    final List<XboardAiChatMessage> history;
    if (regenerate) {
      history = [...session.messages];
      while (history.isNotEmpty && history.last.role == 'assistant') {
        history.removeLast();
      }
      if (history.isEmpty) return;
    } else {
      var text = _inputController.text.trim();
      if (text.isEmpty && _pendingImage == null && _pendingFileText == null) {
        return;
      }
      // 文件解析：文本文件内容随消息发送，文件名标注来源。
      if (_pendingFileText != null) {
        text = [
          if (text.isNotEmpty) text,
          '[${_pendingFileName ?? 'file'}]\n${_pendingFileText!}',
        ].join('\n\n');
      }
      history = [
        ...session.messages,
        XboardAiChatMessage(
          role: 'user',
          content: text,
          imageDataUri: _pendingImage,
        ),
      ];
    }
    final params = session.params;
    setState(() {
      _sending = true;
      _stopRequested = false;
      _error = null;
      _imageRetry = null;
      _pendingImage = null;
      _pendingFileName = null;
      _pendingFileText = null;
      if (!regenerate) _inputController.clear();
      _session = session.copyWith(
        messages: [
          ...history,
          const XboardAiChatMessage(role: 'assistant', content: ''),
        ],
        title: aiChatTitleFor(history),
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
    });
    _persist();
    _scrollToBottom();
    if (_imageGen && !regenerate) {
      await _sendImageGen(history);
      return;
    }
    try {
      final reply = await _streamReply(model, history, params, mode);
      if (!mounted) return;
      _finishReply(
        history,
        reply.content,
        sources: reply.sources,
        webSearchUsed: reply.webSearchUsed,
        modelCostCents: reply.modelCostCents,
        webCostCents: reply.webCostCents,
        mode: mode,
        question: questionText,
        modelFree: _modelFree(model),
      );
    } catch (e) {
      if (!mounted) return;
      // A model that vanished upstream downgrades once to the same
      // provider's balanced model instead of failing the chat.
      final message = e.toString().toLowerCase();
      final modelGone =
          message.contains('model') ||
          message.contains('not found') ||
          message.contains('unavailable') ||
          message.contains('404') ||
          message.contains('不存在') ||
          message.contains('不可用');
      final fallback = modelGone
          ? aiChatDowngradeModel(_overview.chatModels, model)
          : null;
      if (fallback != null) {
        setState(
          () => _notice = l10n.aiChatDowngraded(model!.name, fallback.name),
        );
        try {
          final reply = await _streamReply(fallback, history, params, mode);
          if (!mounted) return;
          _finishReply(
            history,
            reply.content,
            sources: reply.sources,
            webSearchUsed: reply.webSearchUsed,
            modelCostCents: reply.modelCostCents,
            webCostCents: reply.webCostCents,
            mode: mode,
            question: questionText,
            modelFree: _modelFree(fallback),
          );
          return;
        } catch (retryError) {
          if (!mounted) return;
          _failReply(history, retryError);
          return;
        }
      }
      // 服务端 402（联网费余额不足）：不提供重试联网（必再 402），
      // 只给「不联网直接答复」与充值提示，不卡死对话。
      final insufficientWebBalance =
          e is XboardException &&
          (e.statusCode == 402 ||
              e.reason == 'web_search_insufficient_balance');
      if (insufficientWebBalance) {
        _webBalanceBlocked = true;
        _webRetryOffered = true;
      } else if (mode != AiWebSearchMode.off) {
        _webRetryOffered = true;
      }
      _failReply(history, e);
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
          _webStatus = null;
        });
      }
      unawaited(widget.onRefresh());
    }
  }

  Future<AiChatReply> _streamReply(
    XboardAiModel model,
    List<XboardAiChatMessage> history,
    AiChatParams params,
    AiWebSearchMode mode,
  ) async {
    final notifier = ref.read(xboardProvider.notifier);
    final buffer = StringBuffer();
    var sources = const <XboardAiAppSource>[];
    var webUsed = false;
    int? modelCost;
    int? webCost;
    if (mode != AiWebSearchMode.off) {
      setState(() => _webStatus = '正在联网检索…');
    }
    await for (final event in notifier.aiChatStream(
      model: model.id,
      messages: history,
      temperature: params.temperature,
      topP: params.topP,
      maxTokens: params.maxTokens > 0 ? params.maxTokens : null,
      webMode: mode,
      temporary: _temporary,
      assistantId: _session?.assistantId,
    )) {
      if (event.webStatus != null) {
        final text = aiWebStatusText(event.webStatus);
        if (text != null && mounted) {
          setState(() => _webStatus = localizeZh(text));
        }
        if (event.webStatus == 'failed' || event.webStatus == 'no_result') {
          _webRetryOffered = true;
        }
      }
      if (event.sources.isNotEmpty) sources = event.sources;
      webUsed = webUsed || event.webSearchUsed;
      modelCost = event.modelCostCents ?? modelCost;
      webCost = event.webCostCents ?? webCost;
      if (event.isDelta) buffer.write(event.delta);
      if (!mounted || _stopRequested) break;
      setState(() {
        final current = _session;
        if (current == null || current.messages.isEmpty) return;
        _session = current.copyWith(
          messages: [
            ...current.messages.take(current.messages.length - 1),
            XboardAiChatMessage(
              role: 'assistant',
              content: buffer.toString(),
              sources: sources,
              webSearchUsed: webUsed,
            ),
          ],
        );
      });
      _scrollToBottom();
    }
    if (mounted) setState(() => _webStatus = null);
    if (buffer.isEmpty && !_stopRequested) {
      return notifier.aiChat(
        model: model.id,
        messages: history,
        temperature: params.temperature,
        topP: params.topP,
        maxTokens: params.maxTokens > 0 ? params.maxTokens : null,
        webMode: mode,
        temporary: _temporary,
        assistantId: _session?.assistantId,
      );
    }
    return AiChatReply(
      content: buffer.toString(),
      sources: sources,
      webSearchUsed: webUsed,
      modelCostCents: modelCost,
      webCostCents: webCost,
    );
  }

  /// 图片生成工具：走服务端 /ai/images，图片与工具过程折叠说明入消息。
  Future<void> _sendImageGen(List<XboardAiChatMessage> history) async {
    final l10n = context.appLocalizations;
    final stopwatch = Stopwatch()..start();
    try {
      final prompt = history.last.content;
      final result = await ref
          .read(xboardProvider.notifier)
          .aiGenerateImage(prompt);
      if (!mounted) return;
      _finishReply(
        history,
        result.text.isEmpty ? l10n.aiToolImageGen : result.text,
        imageDataUri: result.images.first,
        toolNote:
            '${l10n.aiToolImageGen} · ${formatCnyCents(result.costCents)}',
      );
    } catch (e) {
      final failure = aiImageFailureOf(e);
      // Kind and timing only: never the prompt or any credential.
      commonPrint.log(
        'AI image generation failed: kind=${failure.name} '
        'elapsedMs=${stopwatch.elapsedMilliseconds} '
        'errorType=${e.runtimeType}'
        '${e is XboardException && e.statusCode != null ? ' status=${e.statusCode}' : ''}',
        logLevel: LogLevel.warning,
      );
      if (!mounted) return;
      final session = _session;
      _imageRetry = session == null
          ? null
          : (sessionId: session.id, history: history);
      _failReply(
        history,
        e,
        message: switch (failure) {
          AiImageFailure.connection => l10n.aiChatImageConnectionFailed,
          AiImageFailure.receiveTimeout => l10n.aiChatImageReceiveTimeout,
          AiImageFailure.other => null,
        },
      );
    } finally {
      if (mounted) setState(() => _sending = false);
      unawaited(widget.onRefresh());
    }
  }

  Future<void> _retryImageGen() async {
    final retry = _imageRetry;
    final session = _session;
    if (retry == null ||
        session == null ||
        session.id != retry.sessionId ||
        _sending) {
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
      _imageRetry = null;
      _session = session.copyWith(
        messages: [
          ...retry.history,
          const XboardAiChatMessage(role: 'assistant', content: ''),
        ],
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
    });
    _persist();
    _scrollToBottom();
    await _sendImageGen(retry.history);
  }

  /// 文件附件（文件解析工具）：文本文件读入随消息发送，上限 200KB。
  Future<void> _pickFile() async {
    final l10n = context.appLocalizations;
    final picked = await picker.pickerFile();
    if (picked == null || !mounted) return;
    try {
      final bytes = await picked.readBytes();
      if (bytes.length > 200 * 1024) {
        dialogs.showBanner(
          '${l10n.aiChatFileAttached}: ${picked.name} > 200KB',
          level: BannerLevel.warning,
        );
        return;
      }
      final text = utf8.decode(bytes, allowMalformed: false);
      setState(() {
        _pendingFileName = picked.name;
        _pendingFileText = text;
      });
    } catch (_) {
      if (mounted) {
        dialogs.showBanner(
          '${l10n.aiToolFileParse}: ${picked.name}',
          level: BannerLevel.warning,
        );
      }
    }
  }

  /// 语音输入：设备系统识别，结果填入输入框；不可用时明示不假装。
  Future<void> _toggleVoice() async {
    final l10n = context.appLocalizations;
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final available = await _speech.initialize(
      onStatus: (status) {
        if ((status == 'done' || status == 'notListening') && mounted) {
          setState(() => _listening = false);
        }
      },
      onError: (_) {
        if (mounted) setState(() => _listening = false);
      },
    );
    if (!available) {
      dialogs.showBanner(
        l10n.aiChatVoiceUnsupported,
        level: BannerLevel.warning,
      );
      return;
    }
    setState(() => _listening = true);
    await _speech.listen(
      onResult: (result) {
        if (!mounted) return;
        _inputController.text = result.recognizedWords;
        _inputController.selection = TextSelection.collapsed(
          offset: _inputController.text.length,
        );
        if (result.finalResult) setState(() => _listening = false);
      },
    );
  }

  /// 朗读助手回复（设备 TTS），Markdown 标记先剥掉再读。
  Future<void> _readAloud(String text) async {
    final locale = Localizations.localeOf(context);
    final language = locale.languageCode != 'zh'
        ? 'en-US'
        : locale.scriptCode == 'Hant'
        ? 'zh-HK'
        : 'zh-CN';
    await _tts.stop();
    await _tts.setLanguage(language);
    await _tts.speak(_plainTextForSpeech(text));
  }

  void _onSpeechDone() {
    if (mounted && _speakingIndex != null) {
      setState(() => _speakingIndex = null);
    }
  }

  /// 点按朗读图标：读该段，再点同一段停止。
  Future<void> _toggleReadAloud(XboardAiChatMessage message, int index) async {
    if (_speakingIndex == index) {
      await _tts.stop();
      _onSpeechDone();
      return;
    }
    setState(() => _speakingIndex = index);
    await _readAloud(message.content);
  }

  /// 系统分享该段全文；平台无分享面板时退回复制，不假装已分享。
  Future<void> _shareMessage(
    BuildContext originContext,
    XboardAiChatMessage message,
  ) async {
    final box = originContext.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    try {
      await SharePlus.instance.share(
        ShareParams(text: message.content, sharePositionOrigin: origin),
      );
    } catch (_) {
      await dialogs.copy(message.content);
    }
  }

  /// 方案七第5项：除文本输入框外点任意处立即隐藏键盘。挂在
  /// 页面最外层监听按下，命中当前聚焦的输入框本身才保留键盘，
  /// 其余位置（对话区、空白、标题、按钮）一律收起。
  void _dismissKeyboardOnTapOutside(PointerDownEvent event) {
    final focus = FocusManager.instance.primaryFocus;
    if (focus == null || !focus.hasFocus) return;
    final renderObject = focus.context?.findRenderObject();
    if (renderObject is RenderBox && renderObject.hasSize) {
      final local = renderObject.globalToLocal(event.position);
      if ((Offset.zero & renderObject.size).contains(local)) return;
    }
    focus.unfocus();
  }

  void _finishReply(
    List<XboardAiChatMessage> history,
    String reply, {
    String? toolNote,
    String? imageDataUri,
    List<XboardAiAppSource> sources = const [],
    bool webSearchUsed = false,
    int? modelCostCents,
    int? webCostCents,
    AiWebSearchMode mode = AiWebSearchMode.off,
    String question = '',
    bool modelFree = false,
  }) {
    final session = _session;
    if (session == null) return;
    final costNote = aiChatCostNote(
      webSearchUsed: webSearchUsed,
      modelCostCents: modelCostCents,
      webCostCents: webCostCents,
      webPriceCents: _overview.tools.webSearchPriceCents,
      modelFree: modelFree,
    );
    final offlineNote =
        mode == AiWebSearchMode.off && aiQuestionNeedsLatest(question)
        ? '未联网，以下可能不是最新情况'
        : null;
    _updateSession(
      session.copyWith(
        messages: [
          ...history,
          XboardAiChatMessage(
            role: 'assistant',
            content: reply,
            imageDataUri: imageDataUri,
            sources: sources,
            webSearchUsed: webSearchUsed,
            modelCostCents: modelCostCents,
            webCostCents: webCostCents,
            toolNote:
                toolNote ?? localizeZh([?offlineNote, costNote].join(' · ')),
          ),
        ],
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    _scrollToBottom();
  }

  void _failReply(
    List<XboardAiChatMessage> history,
    Object error, {
    String? message,
  }) {
    final session = _session;
    if (session != null) {
      _updateSession(session.copyWith(messages: history));
    }
    setState(
      () => _error =
          message ?? userFacingErrorMessage(error, context.appLocalizations),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    });
  }

  Future<void> _deleteSession(AiChatSession target) async {
    final l10n = context.appLocalizations;
    final confirmed = await dialogs.showMessage(
      title: l10n.aiChatDeleteSession,
      message: TextSpan(text: l10n.aiChatDeleteSessionConfirm),
    );
    if (confirmed != true || !mounted) return;
    // 服务端历史会话同步删除，避免下次拉取又回来
    if (target.id.startsWith('server-chat-history-')) {
      final serverId = int.tryParse(
        target.id.substring('server-chat-history-'.length),
      );
      if (serverId != null) {
        unawaited(
          ref.read(xboardProvider.notifier).aiDeleteChatHistory(serverId),
        );
      }
    }
    setState(() {
      _sessions = [
        for (final item in _sessions)
          if (item.id != target.id) item,
      ];
      if (_session?.id == target.id) {
        _session = _sessions.isEmpty ? _newSession() : _sessions.first;
      }
    });
    unawaited(_store.saveSessions(_sessions));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final pending = ref.watch(aiPendingModelProvider);
    if (_loaded && pending != null && pending.nonce != _appliedNonce) {
      _appliedNonce = pending.nonce;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pickModel(pending.id);
      });
    }

    final effective = _effectiveModel();
    final model = effective.model;
    final session = _session;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _dismissKeyboardOnTapOutside,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _statusHeader(context, effective),
              Expanded(
                child: session == null || session.messages.isEmpty
                    ? _emptyState(context)
                    : ListView(
                        controller: _scrollController,
                        padding: context.listInsets.page().copyWith(
                          top: 8,
                          bottom: 12,
                        ),
                        children: [
                          for (final (index, message)
                              in session.messages.indexed)
                            _messageBubble(context, message, index),
                          if (_notice != null)
                            _inlineNote(context, _notice!, warning: false),
                          if (_error != null) _errorNote(context, _error!),
                          if (_error != null &&
                              _imageRetry != null &&
                              _imageRetry!.sessionId == session.id &&
                              !_sending)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                onPressed: () => unawaited(_retryImageGen()),
                                child: Text(l10n.retry),
                              ),
                            ),
                        ],
                      ),
              ),
              if (_balanceBlocked &&
                  (model == null || !_modelFree(model) || _webSearch))
                generateSection(
                  items: [
                    ListItem.open(
                      leading: const GlyphIcon(AppGlyphs.warning),
                      title: Text(l10n.accountStatusInsufficient),
                      subtitle: Text(l10n.authInsufficientBalance),
                      widget: const XboardBalanceView(),
                    ),
                  ],
                ),
              if (_showParams && model != null) _paramsPanel(context, model),
              _inputBar(context, model),
            ],
          ),
          if (_modelPickerOpen) _modelPickerPanel(context),
          if (_drawerOpen) _drawer(context),
          if (_searchOpen) _searchPage(context),
          if (_storeOpen)
            Positioned.fill(
              child: AiAppStoreView(
                overview: _overview,
                initialAppKey: _storeInitialApp,
                onClose: () => _setStore(false),
              ),
            ),
          // 方案五第12项：更多/设置全屏，顶部不留空间、不露底层。
          if (_settingsMode != null)
            Positioned.fill(
              child: ColoredBox(
                color: context.colorScheme.surface,
                child: _settings(context),
              ),
            ),
        ],
      ),
    );
  }

  /// 左侧抽屉（方案第7项，参照图为绑定版式）: top 首页/图像/更多
  /// icon+text a size smaller again, close button kept, 聊天 history
  /// in airy rows, bottom-left blue 新建 capsule and bottom-right
  /// one capsule holding search + settings. Search opens its own
  /// page; it is not an inline field here.
  Widget _drawer(BuildContext context) {
    final l10n = context.appLocalizations;
    Widget topRow(Glyph glyph, String label, VoidCallback onTap) {
      return Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                GlyphIcon(glyph, size: 24),
                const SizedBox(width: 18),
                Text(
                  label,
                  style: AppTextStyle.custom(
                    context,
                    size: 20,
                    leading: 25,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    void newChat() {
      _setDrawer(false);
      setState(() {
        _session = _newSession();
        _error = null;
        _notice = null;
        _pendingImage = null;
      });
    }

    return Positioned.fill(
      child: GestureDetector(
        onHorizontalDragEnd: (details) {
          if ((details.primaryVelocity ?? 0) < -240) _setDrawer(false);
        },
        child: ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 14, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: topRow(AppGlyphs.home, l10n.aiDrawerHome, () {
                            _setDrawer(false);
                            setState(() {
                              _session = _newSession();
                              _error = null;
                              _notice = null;
                            });
                          }),
                        ),
                        Semantics(
                          button: true,
                          label: l10n.close,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _setDrawer(false),
                            child: const SizedBox(
                              width: 40,
                              height: 40,
                              child: Center(
                                child: GlyphIcon(AppGlyphs.close, size: 22),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    topRow(AppGlyphs.photos, l10n.aiDrawerImages, () {
                      _setDrawer(false);
                      _setStore(true, initialApp: 'image');
                    }),
                    topRow(AppGlyphs.grid, localizeZh('应用'), () {
                      _setDrawer(false);
                      ref
                          .read(currentPageLabelProvider.notifier)
                          .toPage(PageLabel.apps);
                    }),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 2),
                child: Text(
                  l10n.aiDrawerChats,
                  style: AppTextStyle.custom(
                    context,
                    size: 16,
                    leading: 21,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(child: _sessionList(context)),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  10,
                  20,
                  16 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: l10n.aiDrawerNew,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: newChat,
                        child: Container(
                          height: 52,
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          decoration: ShapeDecoration(
                            color: const Color(0xff0a84ff),
                            shape: AppShape.all(26),
                          ),
                          child: ExcludeSemantics(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const GlyphIcon(
                                  AppGlyphs.compose,
                                  size: 22,
                                  color: Color(0xffffffff),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  l10n.aiDrawerNew,
                                  style: AppTextStyle.custom(
                                    context,
                                    size: 17,
                                    leading: 22,
                                    weight: FontWeight.w600,
                                  ).copyWith(color: const Color(0xffffffff)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: ShapeDecoration(
                        color: context.colorScheme.surfaceContainer,
                        shape: AppShape.all(26),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Semantics(
                            button: true,
                            label: l10n.search,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _setSearch(true),
                              child: const SizedBox(
                                width: 52,
                                height: 52,
                                child: Center(
                                  child: GlyphIcon(AppGlyphs.search, size: 24),
                                ),
                              ),
                            ),
                          ),
                          Semantics(
                            button: true,
                            label: l10n.settings,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                _setDrawer(false);
                                _setSettingsMode(AiSettingsMode.settings);
                              },
                              child: const SizedBox(
                                width: 52,
                                height: 52,
                                child: Center(
                                  child: GlyphIcon(
                                    AppGlyphs.settings,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 独立搜索页（方案第7项）: full-screen, autofocused field,
  /// filters history by title and message text, tap jumps to the
  /// session. Closing returns to the drawer underneath.
  Widget _searchPage(BuildContext context) {
    final l10n = context.appLocalizations;
    return Positioned.fill(
      child: ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 20, 6),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: l10n.close,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _setSearch(false),
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: GlyphIcon(AppGlyphs.chevronBack, size: 24),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: ShapeDecoration(
                        color: context.colorScheme.surfaceContainer,
                        shape: AppShape.all(23),
                      ),
                      child: Row(
                        children: [
                          GlyphIcon(
                            AppGlyphs.search,
                            size: 20,
                            color: context.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _drawerSearchController,
                              autofocus: true,
                              autocorrect: false,
                              style: AppTextStyle.custom(
                                context,
                                size: 16,
                                leading: 21,
                              ),
                              decoration: InputDecoration.collapsed(
                                hintText: l10n.search,
                                hintStyle:
                                    AppTextStyle.custom(
                                      context,
                                      size: 16,
                                      leading: 21,
                                    ).copyWith(
                                      color:
                                          context.colorScheme.onSurfaceVariant,
                                    ),
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _sessionList(context, searching: true)),
          ],
        ),
      ),
    );
  }

  Widget _settings(BuildContext context) {
    return AiSettingsView(
      mode: _settingsMode ?? AiSettingsMode.settings,
      initialGroup: _settingsGroup,
      overview: _overview,
      onClose: () {
        setState(() {
          _settingsMode = null;
          _settingsGroup = null;
        });
        _syncOverlayNotifier();
      },
      onPickModel: (modelId) {
        _pickModel(modelId);
        setState(() {
          _settingsMode = null;
          _settingsGroup = null;
          _storeOpen = false;
          _drawerOpen = false;
          _searchOpen = false;
        });
        _syncOverlayNotifier();
      },
      currentAssistantId: _session?.assistantId,
      onUseAssistant: (assistantId) {
        final session = _session;
        if (session != null) {
          _updateSession(
            session.copyWith(
              assistantId: assistantId,
              clearAssistant: assistantId == null,
            ),
          );
        }
        setState(() {
          _settingsMode = null;
          _settingsGroup = null;
          _storeOpen = false;
          _drawerOpen = false;
          _searchOpen = false;
        });
        _syncOverlayNotifier();
      },
      webSearch: _webSearch,
      imageGen: _imageGen,
      onToolsChanged: ({bool? webSearch, bool? imageGen}) {
        if (webSearch != null) _setWebSearch(webSearch);
        if (imageGen != null) {
          setState(() => _imageGen = imageGen);
          unawaited(_store.savePrefs({'imageGen': _imageGen}));
        }
      },
      temporary: _temporary,
      onTemporaryChanged: (value) => setState(() => _temporary = value),
      density: _density,
      codeTheme: _codeTheme,
      onAppearanceChanged: ({String? density, String? codeTheme}) {
        setState(() {
          if (density != null) _density = density;
          if (codeTheme != null) _codeTheme = codeTheme;
        });
        unawaited(
          _store.savePrefs({'density': _density, 'codeTheme': _codeTheme}),
        );
      },
      onExportHistory: () => aiChatExportJson(_sessions),
      onImportHistory: (raw) {
        final imported = aiChatImportJson(raw);
        if (imported == null) return -1;
        setState(() => _sessions = aiChatMergeSessions(_sessions, imported));
        unawaited(_store.saveSessions(_sessions));
        return imported.length;
      },
      onClearHistory: () {
        setState(() {
          _sessions = [];
          _session = _newSession();
        });
        unawaited(_store.saveSessions(_sessions));
      },
    );
  }

  Widget _statusHeader(
    BuildContext context,
    ({XboardAiModel? model, bool manual, String? downgradedFrom}) effective,
  ) {
    final l10n = context.appLocalizations;
    final model = effective.model;
    // 方案十二第1项： no 默认模型… annotation at the top; the
    // default-model rule itself is unchanged and silent.
    final notes = [
      if (effective.downgradedFrom != null && model != null)
        l10n.aiChatDowngraded(effective.downgradedFrom!, model.name),
      if (_overview.assistantById(_session?.assistantId) case final assistant?)
        '${l10n.aiAssistantCurrent}: ${assistant.name}',
      if (_temporary) l10n.aiChatTemporary,
      // 方案九第7项： a probed-slow model says so up front; switching
      // stays the user's call, nothing downgrades silently.
      if (model != null && aiModelIsSlow(model))
        localizeZh(
          '当前模型首字较慢（约 ${(model.firstTokenMs! / 1000).toStringAsFixed(0)}s），'
          '可在模型列表换一个更快的',
        ),
    ];
    Widget circle(Glyph glyph, VoidCallback onTap, String label) {
      return Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 40,
            height: 40,
            decoration: ShapeDecoration(
              color: context.colorScheme.surfaceContainer,
              shape: AppShape.all(20),
            ),
            child: Center(child: GlyphIcon(glyph)),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.listInsets.margin,
        8,
        context.listInsets.margin,
        4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              circle(
                AppGlyphs.appsList,
                () => _setDrawer(true),
                l10n.aiChatSessions,
              ),
              Expanded(
                child: Semantics(
                  button: true,
                  label: model?.name ?? l10n.aiChatPickModel,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () =>
                        setState(() => _modelPickerOpen = !_modelPickerOpen),
                    child: SizedBox(
                      height: 44,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              model?.name ?? l10n.aiChatPickModel,
                              style: AppTextStyle.headline.of(context),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Transform.rotate(
                            angle: _modelPickerOpen ? 3.14159 : 0,
                            child: const GlyphIcon(AppGlyphs.chevronDown),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              circle(
                _listening ? AppGlyphs.close : AppGlyphs.mic,
                () => unawaited(_toggleVoice()),
                l10n.aiChatVoice,
              ),
            ],
          ),
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              notes.join(' · '),
              style: AppTextStyle.footnote
                  .of(context)
                  .copyWith(color: context.colorScheme.onSurfaceVariant),
            ),
          ],
          _vpnStatusLine(context),
        ],
      ),
    );
  }

  /// 方案十二第5/6项： VPN state visible on 首页， tap goes straight
  /// to the 联网 page; auto-connect progress/failure shows here too.
  Widget _vpnStatusLine(BuildContext context) {
    final running = ref.watch(isStartProvider);
    final focused = ref.watch(focusedNodeProvider);
    final auto = ref.watch(autoConnectProvider);
    final text = switch (auto.phase) {
      AutoConnectPhase.connecting => auto.message ?? '正在为你自动联网…',
      AutoConnectPhase.failed ||
      AutoConnectPhase.needsConfirm ||
      AutoConnectPhase.manualBlocked ||
      AutoConnectPhase.directMode => auto.message ?? '',
      _ =>
        running
            ? '已联网${focused == null || focused.isEmpty ? '' : ' · $focused'}'
                  '${auto.manual ? '（手工选择）' : ''}'
            : '未联网，点此去联网页连接',
    };
    if (text.isEmpty) return const SizedBox.shrink();
    return Semantics(
      button: true,
      label: localizeZh(text),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => ref
            .read(currentPageLabelProvider.notifier)
            .toPage(PageLabel.dashboard),
        child: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 2),
          child: Row(
            children: [
              GlyphIcon(
                AppGlyphs.dashboard,
                size: 16,
                color: running
                    ? context.colorScheme.primary
                    : context.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  localizeZh(text),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.footnote
                      .of(context)
                      .copyWith(color: context.colorScheme.onSurfaceVariant),
                ),
              ),
              GlyphIcon(
                AppGlyphs.chevronForward,
                size: 16,
                color: context.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sessionList(BuildContext context, {bool searching = false}) {
    final l10n = context.appLocalizations;
    final query = searching
        ? _drawerSearchController.text.trim().toLowerCase()
        : '';
    final visible = [
      for (final session in _sessions)
        if (query.isEmpty ||
            session.title.toLowerCase().contains(query) ||
            session.messages.any(
              (message) => message.content.toLowerCase().contains(query),
            ))
          session,
    ];
    if (visible.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
        child: Text(
          l10n.aiChatNoSessions,
          style: AppTextStyle.custom(
            context,
            size: 15,
            leading: 20,
          ).copyWith(color: context.colorScheme.onSurfaceVariant),
        ),
      );
    }
    return PrismListView(
      padding: const EdgeInsets.fromLTRB(24, 2, 24, 12),
      estimatedItemExtent: 58,
      itemCount: visible.length,
      itemBuilder: (context, index) {
        final item = visible[index];
        final selected = item.id == _session?.id;
        return GestureDetector(
          onTap: () {
            _setSearch(false);
            _setDrawer(false);
            setState(() {
              _session = item;
              _error = null;
            });
          },
          onLongPress: () => unawaited(_sessionLongPress(item)),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 17),
            decoration: selected
                ? ShapeDecoration(
                    color: context.colorScheme.surfaceContainerHigh,
                    shape: AppShape.all(14),
                  )
                : null,
            child: Text(
              item.origin.isEmpty
                  ? (item.title.isEmpty ? l10n.aiChatNew : item.title)
                  : '${localizeZh(item.origin)} · ${item.title}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.custom(
                context,
                size: 17,
                leading: 22,
                weight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _sessionLongPress(AiChatSession target) async {
    final l10n = context.appLocalizations;
    final controller = TextEditingController(text: target.title);
    final action = await dialogs.showCommonDialog<String>(
      child: Builder(
        builder: (dialogContext) {
          return AlertDialog(
            title: target.title.isEmpty ? l10n.aiChatNew : target.title,
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop('delete'),
                child: Text(l10n.aiChatDeleteSession),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop('rename'),
                child: Text(l10n.aiRenameSession),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.close),
              ),
            ],
            child: SizedBox(
              width: 480,
              child: FormRowTextField(
                controller: controller,
                hintText: l10n.aiRenameSession,
                autocorrect: false,
              ),
            ),
          );
        },
      ),
    );
    final title = controller.text.trim();
    controller.dispose();
    if (!mounted) return;
    if (action == 'delete') {
      await _deleteSession(target);
    } else if (action == 'rename' && title.isNotEmpty) {
      setState(() {
        _sessions = [
          for (final item in _sessions)
            if (item.id == target.id) item.copyWith(title: title) else item,
        ];
        if (_session?.id == target.id) {
          _session = _session!.copyWith(title: title);
        }
      });
      unawaited(_store.saveSessions(_sessions));
    }
  }

  /// 新会话空状态（方案十二第2/3项）：「为你推荐」无底框、底色同
  /// 桌面，一行「应用名：宣传语」，点击直达对应具体应用；顺序与
  /// 应用列表一致（初始从新到旧、使用后按次数）。
  Widget _emptyState(BuildContext context) {
    final l10n = context.appLocalizations;
    final chinese = Localizations.localeOf(context).languageCode == 'zh';
    final apps = aiRecommendedApps(
      _internalApps,
      server: _serverRecommendations ?? _overview.recommendations,
      usage: _usage,
    );
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final isDesktop =
        Platform.isMacOS || Platform.isWindows || Platform.isLinux;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.listInsets.margin,
        8,
        context.listInsets.margin,
        12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Center(
              child: Text(
                l10n.aiEmptyGreeting,
                textAlign: TextAlign.center,
                style: AppTextStyle.custom(
                  context,
                  size: 24,
                  leading: 30,
                  weight: FontWeight.w600,
                ),
              ),
            ),
          ),
          if (_error != null) _errorNote(context, _error!),
          if (!keyboardOpen && apps.isNotEmpty) ...[
            Text(
              chinese ? localizeZh('为你推荐') : 'Recommended for you',
              style: AppTextStyle.custom(
                context,
                size: 14,
                leading: 19,
              ).copyWith(color: context.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 6),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final app in apps)
                      Semantics(
                        button: true,
                        label: '${app.name}：${app.slogan}',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (app.desktopOnly && !isDesktop) {
                              dialogs.showBanner(
                                '${app.name} 请到电脑端使用',
                                level: BannerLevel.warning,
                              );
                              return;
                            }
                            _setStore(true, initialApp: app.key);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '${localizeZh(app.name)}：',
                                    style: AppTextStyle.custom(
                                      context,
                                      size: 15,
                                      leading: 21,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  TextSpan(
                                    text: localizeZh(app.slogan),
                                    style:
                                        AppTextStyle.custom(
                                          context,
                                          size: 15,
                                          leading: 21,
                                        ).copyWith(
                                          color: context
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Plain-language failure with a one-tap retry （方案九第7项）:
  /// regenerates from the last user message, keeping the context.
  Widget _errorNote(BuildContext context, String text) {
    final canRetry =
        !_sending &&
        _imageRetry == null &&
        (_session?.messages.any((message) => message.role == 'user') ?? false);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              text,
              style: AppTextStyle.footnote
                  .of(context)
                  .copyWith(color: context.colorScheme.warning),
            ),
          ),
          if (canRetry && _webRetryOffered) ...[
            if (!_webBalanceBlocked)
              TonalButton(
                size: TonalButtonSize.bar,
                glyph: AppGlyphs.refresh,
                label: localizeZh('重试联网'),
                onPressed: () {
                  setState(() {
                    _error = null;
                    _webRetryOffered = false;
                    _webBalanceBlocked = false;
                  });
                  unawaited(
                    _send(
                      regenerate: true,
                      modeOverride: AiWebSearchMode.force,
                    ),
                  );
                },
              ),
            TonalButton(
              size: TonalButtonSize.bar,
              label: localizeZh('不联网直接答复'),
              onPressed: () {
                setState(() {
                  _error = null;
                  _webRetryOffered = false;
                  _webBalanceBlocked = false;
                });
                unawaited(
                  _send(regenerate: true, modeOverride: AiWebSearchMode.off),
                );
              },
            ),
          ] else if (canRetry)
            TonalButton(
              size: TonalButtonSize.bar,
              glyph: AppGlyphs.refresh,
              label: localizeZh('重试'),
              onPressed: () {
                setState(() => _error = null);
                unawaited(_send(regenerate: true));
              },
            ),
        ],
      ),
    );
  }

  Widget _inlineNote(
    BuildContext context,
    String text, {
    required bool warning,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        style: AppTextStyle.footnote
            .of(context)
            .copyWith(
              color: warning
                  ? context.colorScheme.warning
                  : context.colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }

  Widget _messageBubble(
    BuildContext context,
    XboardAiChatMessage message,
    int index,
  ) {
    final l10n = context.appLocalizations;
    final isUser = message.role == 'user';
    if (message.content.isEmpty &&
        message.imageDataUri == null &&
        message.toolNote == null &&
        !_sending) {
      return const SizedBox.shrink();
    }
    // 方案 1.2：用户靠右浅蓝气泡、深色字，宽度随文字收缩；
    // AI 回复无气泡底色，浅色页面上深色正文。
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message.imageDataUri case final image?)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ClipRSuperellipse(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                base64Decode(image.split(',').last),
                width: 180,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Text(l10n.aiChatImageAttached),
              ),
            ),
          ),
        if (message.content.isEmpty && _sending)
          Text(
            _imageGen
                ? l10n.aiChatImageGenerating
                : _webStatus ?? l10n.aiChatThinking,
            style: aiChatTextStyle(
              context,
            ).copyWith(color: context.colorScheme.onSurfaceVariant),
          )
        else if (message.content.isEmpty)
          const SizedBox.shrink()
        else if (isUser)
          SelectableText(
            message.content,
            style: AppTextStyle.custom(
              context,
              size: 17,
              leading: 24,
            ).copyWith(color: AiBubbleColors.userText),
          )
        else
          AiMarkdown(text: message.content, codeTheme: _codeTheme),
        if (!isUser && message.sources.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Text(
              localizeZh('来源'),
              style: AppTextStyle.footnote
                  .of(context, emphasized: true)
                  .copyWith(color: context.colorScheme.onSurfaceVariant),
            ),
          ),
          for (final (sourceIndex, source) in message.sources.indexed)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                final uri = Uri.tryParse(source.url);
                if (uri != null && uri.hasScheme) {
                  unawaited(
                    launchUrl(uri, mode: LaunchMode.externalApplication),
                  );
                }
              },
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '[${sourceIndex + 1}] '),
                      TextSpan(
                        text: source.title.isEmpty ? source.url : source.title,
                        style: const TextStyle(color: AiBubbleColors.link),
                      ),
                      TextSpan(
                        text: [
                          if (source.site.isNotEmpty) ' · ${source.site}',
                          if (source.publishedAt.isNotEmpty)
                            ' · ${source.publishedAt}',
                        ].join(),
                      ),
                    ],
                  ),
                  style: AppTextStyle.footnote
                      .of(context)
                      .copyWith(color: context.colorScheme.onSurfaceVariant),
                ),
              ),
            ),
        ],
        if (message.toolNote case final note?)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              note,
              style: AppTextStyle.caption1
                  .of(context)
                  .copyWith(color: context.colorScheme.onSurfaceVariant),
            ),
          ),
      ],
    );
    final screenWidth = MediaQuery.sizeOf(context).width;
    final bubbleMaxWidth = screenWidth * (isUser ? 0.80 : 0.88);
    final bubble = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(
        horizontal: isUser ? 18 : 4,
        vertical: isUser ? 12 : 6,
      ),
      decoration: ShapeDecoration(
        color: isUser ? AiBubbleColors.userBackground : const Color(0x00000000),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(isUser ? 26 : 28),
        ),
      ),
      child: content,
    );
    // 流式生成中的最后一条不展示操作图标，生成完成后出现。
    final streamingLast =
        _sending && index == (_session?.messages.length ?? 0) - 1;
    final showActions =
        !isUser && message.content.trim().isNotEmpty && !streamingLast;
    return Padding(
      padding: EdgeInsets.only(bottom: _density == 'compact' ? 14 : 28),
      child: GestureDetector(
        onLongPress: () => unawaited(_messageLongPress(message, index)),
        child: Align(
          alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: bubbleMaxWidth > 640 ? 640 : bubbleMaxWidth,
            ),
            // IntrinsicWidth 让短句气泡随文字收缩，不撑满整行。
            child: isUser
                ? IntrinsicWidth(child: bubble)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      bubble,
                      if (showActions) _messageActions(context, message, index),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  /// AI 回答区块下侧的复制/朗读/分享小图标（方案六第1项）：
  /// 小而克制，仅 AI 回答，用户消息不加。
  Widget _messageActions(
    BuildContext context,
    XboardAiChatMessage message,
    int index,
  ) {
    final l10n = context.appLocalizations;
    final chinese = Localizations.localeOf(context).languageCode == 'zh';
    final speaking = _speakingIndex == index;
    Widget action(
      Glyph glyph,
      String label,
      void Function(BuildContext) onTap, {
      bool active = false,
    }) {
      return Semantics(
        button: true,
        label: label,
        child: Builder(
          builder: (actionContext) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onTap(actionContext),
            child: SizedBox(
              width: 34,
              height: 30,
              child: Center(
                child: GlyphIcon(
                  glyph,
                  size: 16,
                  color: active
                      ? context.colorScheme.primary
                      : context.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 2, left: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          action(
            AppGlyphs.copy,
            l10n.aiChatCopy,
            (_) => unawaited(dialogs.copy(message.content)),
          ),
          action(
            _speakerGlyph,
            l10n.aiChatReadAloud,
            (_) => unawaited(_toggleReadAloud(message, index)),
            active: speaking,
          ),
          action(
            AppGlyphs.export,
            chinese ? localizeZh('分享') : 'Share',
            (actionContext) => unawaited(_shareMessage(actionContext, message)),
          ),
        ],
      ),
    );
  }

  Future<void> _messageLongPress(XboardAiChatMessage message, int index) async {
    final l10n = context.appLocalizations;
    final session = _session;
    if (session == null || message.content.isEmpty) return;
    final isUser = message.role == 'user';
    final isLastAssistant =
        !isUser && index == session.messages.length - 1 && !_sending;
    final firstLine = message.content.trim().split('\n').first.trim();
    final title = firstLine.length > 24
        ? '${firstLine.substring(0, 24)}…'
        : firstLine;
    final action = await dialogs.showCommonDialog<String>(
      child: Builder(
        builder: (dialogContext) {
          return AlertDialog(
            title: title,
            actions: [
              if (isUser && !_sending)
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop('edit'),
                  child: Text(l10n.aiChatEditResend),
                ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop('copy'),
                child: Text(l10n.aiChatCopy),
              ),
              if (!isUser)
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop('read'),
                  child: Text(l10n.aiChatReadAloud),
                ),
              if (isLastAssistant)
                TextButton(
                  onPressed: () =>
                      Navigator.of(dialogContext).pop('regenerate'),
                  child: Text(l10n.aiChatRegenerate),
                ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.close),
              ),
            ],
            child: const SizedBox(width: 480),
          );
        },
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'edit':
        _inputController.text = message.content;
        _inputController.selection = TextSelection.collapsed(
          offset: message.content.length,
        );
        _updateSession(
          session.copyWith(messages: session.messages.take(index).toList()),
        );
      case 'copy':
        await dialogs.copy(message.content);
      case 'read':
        await _toggleReadAloud(message, index);
      case 'regenerate':
        await _send(regenerate: true);
    }
  }

  Widget _paramsPanel(BuildContext context, XboardAiModel model) {
    final l10n = context.appLocalizations;
    final params = _session?.params ?? const AiChatParams();
    Widget presetButton(AiChatPreset preset, String label) {
      return TonalButton(
        size: TonalButtonSize.bar,
        glyph: params.preset == preset ? AppGlyphs.checkCircle : null,
        label: label,
        onPressed: () =>
            _applyParams(AiChatParams.forPreset(preset, model.defaultParams)),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.listInsets.margin,
        4,
        context.listInsets.margin,
        4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              presetButton(AiChatPreset.balanced, l10n.aiChatPresetBalanced),
              presetButton(AiChatPreset.creative, l10n.aiChatPresetCreative),
              presetButton(AiChatPreset.strict, l10n.aiChatPresetStrict),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${l10n.aiChatAdvanced}: '
            '${l10n.aiChatTemperature} ${params.temperature.toStringAsFixed(2)} · '
            'top_p ${params.topP.toStringAsFixed(2)} · '
            '${l10n.aiChatMaxOutput} '
            '${params.maxTokens > 0 ? params.maxTokens : model.defaultParams.maxOutputTokens}',
            style: AppTextStyle.footnote
                .of(context)
                .copyWith(color: context.colorScheme.onSurfaceVariant),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final step in [-0.1, 0.1])
                TonalButton(
                  size: TonalButtonSize.bar,
                  label:
                      '${l10n.aiChatTemperature} ${step > 0 ? '+' : ''}${step.toStringAsFixed(1)}',
                  onPressed: () => _applyParams(
                    params.copyWith(
                      preset: AiChatPreset.custom,
                      temperature: (params.temperature + step)
                          .clamp(0.0, 2.0)
                          .toDouble(),
                    ),
                  ),
                ),
              for (final step in [-0.05, 0.05])
                TonalButton(
                  size: TonalButtonSize.bar,
                  label:
                      'top_p ${step > 0 ? '+' : ''}${step.toStringAsFixed(2)}',
                  onPressed: () => _applyParams(
                    params.copyWith(
                      preset: AiChatPreset.custom,
                      topP: (params.topP + step).clamp(0.0, 1.0).toDouble(),
                    ),
                  ),
                ),
              for (final value in [1024, 4096, 8192])
                TonalButton(
                  size: TonalButtonSize.bar,
                  glyph: params.maxTokens == value
                      ? AppGlyphs.checkCircle
                      : null,
                  label: '${l10n.aiChatMaxOutput} $value',
                  onPressed: () => _applyParams(
                    params.copyWith(
                      preset: AiChatPreset.custom,
                      maxTokens: value,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _inputBar(BuildContext context, XboardAiModel? model) {
    final l10n = context.appLocalizations;
    final isEmpty = _inputController.text.isEmpty;
    final hasContent =
        !isEmpty || _pendingImage != null || _pendingFileText != null;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    // 方案四第13项定版：胶囊输入框在上、胶囊菜单栏在下、同宽近似，
    // 两者紧邻留 12 小间距（停靠时 bottomInset 为 0，body 底边即底栏
    // 顶边；浮动时 bottomInset 为底栏顶边距屏底距离）；键盘弹起时底栏
    // 隐藏、输入框随键盘浮动（keyboard + 8）；桌面保留 8。
    final resting = context.isMobileView
        ? 12 + context.bottomInset
        : 8 + context.bottomInset;
    final bottomPad = keyboard + 8 > resting ? keyboard + 8 : resting;
    Widget activeChip(String label, VoidCallback onClose) {
      return GestureDetector(
        onTap: onClose,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: ShapeDecoration(
            color: context.colorScheme.primaryContainer,
            shape: AppShape.all(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: AppTextStyle.footnote.of(context)),
              const SizedBox(width: 4),
              const GlyphIcon(AppGlyphs.close),
            ],
          ),
        ),
      );
    }

    Widget bareIcon(Glyph glyph, String label, VoidCallback? onTap) {
      return Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 44,
            child: Center(child: GlyphIcon(glyph, size: 27)),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.listInsets.margin,
        6,
        context.listInsets.margin,
        bottomPad,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
        decoration: ShapeDecoration(
          color: context.colorScheme.surfaceContainerHigh,
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(
              color: context.colorScheme.outlineVariant,
              width: 1,
            ),
          ),
          shadows: [
            BoxShadow(
              color: const Color(0xff000000).withValues(alpha: 0.22),
              blurRadius: 18,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_pendingImage != null)
              Row(
                children: [
                  ClipRSuperellipse(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      base64Decode(_pendingImage!.split(',').last),
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Text(l10n.aiChatImageAttached),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TonalButton(
                    size: TonalButtonSize.bar,
                    label: l10n.aiChatImageRemove,
                    onPressed: () => setState(() => _pendingImage = null),
                  ),
                ],
              ),
            if (_pendingFileName != null)
              Row(
                children: [
                  const GlyphIcon(AppGlyphs.importFile),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${l10n.aiChatFileAttached}: $_pendingFileName',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TonalButton(
                    size: TonalButtonSize.bar,
                    label: l10n.aiChatImageRemove,
                    onPressed: () => setState(() {
                      _pendingFileName = null;
                      _pendingFileText = null;
                    }),
                  ),
                ],
              ),
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  // 方案十二第4项联网开关： state and per-search
                  // price visible before sending, one tap toggles.
                  Semantics(
                    button: true,
                    selected: _webSearch,
                    label: localizeZh(_webSearch ? '联网开' : '联网关'),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _overview.tools.webSearchEnabled
                          ? () => _setWebSearch(!_webSearch)
                          : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: ShapeDecoration(
                          color: _webSearch
                              ? context.colorScheme.primaryContainer
                              : context.colorScheme.surfaceContainer,
                          shape: AppShape.all(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GlyphIcon(
                              AppGlyphs.search,
                              size: 15,
                              color: _webSearch
                                  ? context.colorScheme.primary
                                  : context.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              localizeZh(
                                _webSearch
                                    ? '联网开 · 每次 ${formatCnyCents(_overview.tools.webSearchPriceCents)}'
                                    : '联网关',
                              ),
                              style: AppTextStyle.footnote.of(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_imageGen)
                    activeChip(l10n.aiToolImageGen, () {
                      setState(() => _imageGen = false);
                      unawaited(_store.savePrefs({'imageGen': false}));
                    }),
                  if (_showParams)
                    activeChip(
                      l10n.aiChatParams,
                      () => setState(() => _showParams = false),
                    ),
                ],
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                bareIcon(
                  AppGlyphs.add,
                  l10n.aiPlusMenu,
                  _sending ? null : () => unawaited(_showPlusMenu(model)),
                ),
                Expanded(
                  // 方案五第4项：单行时输入文字与占位文字上下居中
                  // （最小高与两侧图标同高），多行随行数增高。
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        TextField(
                          controller: _inputController,
                          keyboardType: TextInputType.multiline,
                          textInputAction: TextInputAction.send,
                          textAlign: TextAlign.left,
                          textAlignVertical: TextAlignVertical.center,
                          style: AppTextStyle.body.of(context),
                          minLines: 1,
                          maxLines: 5,
                          decoration: const InputDecoration.collapsed(
                            hintText: null,
                          ),
                          onSubmitted: (_) => unawaited(_send()),
                        ),
                        if (isEmpty)
                          IgnorePointer(
                            child: Text(
                              l10n.aiChatHint,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppTextStyle.body
                                  .of(context)
                                  .copyWith(
                                    color: context.colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (_sending)
                  TonalButton(
                    size: TonalButtonSize.section,
                    glyph: AppGlyphs.close,
                    label: l10n.aiChatStop,
                    onPressed: () => setState(() => _stopRequested = true),
                  )
                else ...[
                  Semantics(
                    button: true,
                    label: l10n.aiChatVoice,
                    child: GestureDetector(
                      onTap: () => unawaited(_toggleVoice()),
                      child: SizedBox(
                        width: 40,
                        height: 44,
                        child: Center(
                          child: GlyphIcon(
                            _listening ? AppGlyphs.close : AppGlyphs.mic,
                            size: 26,
                            color: _listening
                                ? context.colorScheme.primary
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (hasContent)
                    Semantics(
                      button: true,
                      label: l10n.aiChatSend,
                      child: GestureDetector(
                        onTap: () => unawaited(_send()),
                        child: Container(
                          width: 40,
                          height: 40,
                          margin: const EdgeInsets.only(bottom: 2),
                          decoration: ShapeDecoration(
                            color: const Color(0xff0a84ff),
                            shape: AppShape.all(20),
                          ),
                          child: const Center(
                            child: GlyphIcon(
                              AppGlyphs.arrowUp,
                              size: 24,
                              color: Color(0xffffffff),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPlusMenu(XboardAiModel? model) async {
    final l10n = context.appLocalizations;
    await dialogs.showCommonDialog<void>(
      child: Builder(
        builder: (dialogContext) {
          Widget row(Glyph glyph, String label, VoidCallback onTap) {
            return DecorationListItem(
              leading: GlyphIcon(glyph),
              title: Text(label),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onTap();
              },
            );
          }

          return AlertDialog(
            title: l10n.aiPlusMenu,
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.close),
              ),
            ],
            child: SizedBox(
              width: 480,
              child: ListView(
                shrinkWrap: true,
                children: [
                  generateSection(
                    items: [
                      row(
                        AppGlyphs.photos,
                        l10n.aiChatImageAdd,
                        () => unawaited(_pickImage(model)),
                      ),
                      row(
                        AppGlyphs.camera,
                        localizeZh('拍照提问'),
                        () => unawaited(
                          _pickImage(model, source: ImageSource.camera),
                        ),
                      ),
                      row(
                        AppGlyphs.importFile,
                        l10n.aiChatAttach,
                        () => unawaited(_pickFile()),
                      ),
                      row(AppGlyphs.sparkle, l10n.aiToolImageGen, () {
                        if (!_overview.tools.imageGenerationEnabled) return;
                        setState(() => _imageGen = !_imageGen);
                        unawaited(_store.savePrefs({'imageGen': _imageGen}));
                      }),
                      row(
                        AppGlyphs.sliders,
                        l10n.aiChatParams,
                        () => setState(() => _showParams = !_showParams),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// 顶部模型下拉（方案五第6、7项；方案六第6项取消自动选择）：
  /// 点模型名在顶栏下方展开，文字缩小一号、每项只留模型名字
  /// （无备注/单价），手工点选哪个用哪个、顶部名称同步更新，
  /// 之后保持不被场景/任务覆盖；点面板外关闭。
  Widget _modelPickerPanel(BuildContext context) {
    final l10n = context.appLocalizations;
    final query = _modelSearchController.text.trim();
    // 方案十： three categories — 顶级 5 / 开源 2 / 免费 3, ten in
    // all, search included; group titles carry the actual count.
    final board = aiCategorizedModels(_overview);
    final groups = [
      (localizeZh(aiModelGroupTitle('顶级模型', board.top.length)), board.top),
      (localizeZh(aiModelGroupTitle('开源模型', board.open.length)), board.open),
      (localizeZh(aiModelGroupTitle('免费模型', board.free.length)), board.free),
    ];
    final searching = query.isNotEmpty;
    final matches = [
      for (final (_, models) in groups)
        for (final model in models)
          if (model.matches(query)) model,
    ];

    final effectiveId = _effectiveModel().model?.id;
    Widget modelRow(XboardAiModel model) {
      final selected = effectiveId == model.id;
      return Semantics(
        button: true,
        label: model.name,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            setState(() => _modelPickerOpen = false);
            _pickModel(model.id);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: selected
                      ? const GlyphIcon(AppGlyphs.checkCircle, size: 18)
                      : null,
                ),
                Expanded(
                  child: Text(
                    aiModelIsSlow(model)
                        ? '${model.name} · ${localizeZh('较慢')}'
                        : model.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.custom(
                      context,
                      size: 15,
                      leading: 20,
                      weight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget groupTitle(String title) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
        child: Text(
          title,
          style: AppTextStyle.custom(
            context,
            size: 12,
            leading: 16,
          ).copyWith(color: context.colorScheme.onSurfaceVariant),
        ),
      );
    }

    return Positioned.fill(
      child: Stack(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _modelPickerOpen = false),
            child: const ColoredBox(color: Color(0x00000000)),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                context.listInsets.margin,
                56,
                context.listInsets.margin,
                16,
              ),
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: 560,
                  maxHeight: MediaQuery.sizeOf(context).height * 0.62,
                ),
                decoration: ShapeDecoration(
                  color: context.colorScheme.surface,
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: context.colorScheme.outlineVariant),
                  ),
                  shadows: [
                    BoxShadow(
                      color: const Color(0xff000000).withValues(alpha: 0.25),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Row(
                        children: [
                          const GlyphIcon(AppGlyphs.search, size: 17),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _modelSearchController,
                              autocorrect: false,
                              style: AppTextStyle.custom(
                                context,
                                size: 14,
                                leading: 19,
                              ),
                              decoration: InputDecoration.collapsed(
                                hintText: l10n.aiChatSearchAll,
                                hintStyle:
                                    AppTextStyle.custom(
                                      context,
                                      size: 14,
                                      leading: 19,
                                    ).copyWith(
                                      color:
                                          context.colorScheme.onSurfaceVariant,
                                    ),
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.only(bottom: 12),
                        children: [
                          if (searching) ...[
                            if (matches.isEmpty)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  4,
                                ),
                                child: Text(
                                  l10n.aiModelsEmpty,
                                  style: AppTextStyle.custom(
                                    context,
                                    size: 14,
                                    leading: 19,
                                  ),
                                ),
                              ),
                            for (final model in matches) modelRow(model),
                          ] else
                            for (final (title, models) in groups)
                              if (models.isNotEmpty) ...[
                                groupTitle(title),
                                for (final model in models) modelRow(model),
                              ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
