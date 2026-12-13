import 'dart:async';
import 'dart:convert';

import 'package:shtong/common/common.dart';
import 'package:shtong/features/form/form.dart';
import 'package:shtong/features/quick_connect/scenario.dart';
import 'package:shtong/features/quick_connect/scene_model.dart';
import 'package:shtong/features/quick_connect/state.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'ai_chat_store.dart';
import 'ai_common.dart';
import 'ai_markdown.dart';
import 'ai_settings_view.dart';
import 'models.dart';
import 'plans_view.dart';
import 'state.dart';

/// ChatGPT-style chat (v0.2.0 阶段2): top bar is drawer button, model
/// name (tap to pick, auto-configured on select) and new chat; history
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

class _AiChatTabState extends ConsumerState<AiChatTab> {
  final _store = AiChatStore();
  final _inputController = TextEditingController();
  late final ScrollController _scrollController;
  var _sessions = <AiChatSession>[];
  AiChatSession? _session;
  String? _defaultModelId;
  AiChatParams? _defaultParams;
  var _loaded = false;
  var _sending = false;
  var _drawerOpen = false;
  var _settingsOpen = false;
  var _showParams = false;
  var _temporary = false;
  var _webSearch = false;
  var _imageGen = false;
  var _density = 'comfortable';
  var _codeTheme = 'auto';
  var _stopRequested = false;
  var _listening = false;
  String? _error;
  String? _notice;
  String? _pendingImage;
  String? _pendingFileName;
  String? _pendingFileText;
  final _drawerSearchController = TextEditingController();
  final _speech = SpeechToText();
  final _tts = FlutterTts();
  String? _lastSceneKey;
  var _appliedNonce = 0;
  String? _queuedPickModel;
  var _hasQueuedPick = false;

  @override
  void initState() {
    super.initState();
    _scrollController = sheetScrollController(context);
    unawaited(_load());
  }

  @override
  void didUpdateWidget(AiChatTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pendingNonce != _appliedNonce && widget.pendingModelId != null) {
      _appliedNonce = widget.pendingNonce;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pickModel(widget.pendingModelId);
      });
    }
  }

  @override
  void dispose() {
    _inputController.dispose();
    _drawerSearchController.dispose();
    _scrollController.dispose();
    unawaited(_speech.stop());
    unawaited(_tts.stop());
    super.dispose();
  }

  Future<void> _load() async {
    final sessions = await _store.loadSessions();
    final defaultModel = await _store.loadDefaultModel();
    final defaultParams = await _store.loadDefaultParams();
    final prefs = await _store.loadPrefs();
    if (!mounted) return;
    setState(() {
      _sessions = sessions;
      _defaultModelId = defaultModel;
      _defaultParams = defaultParams;
      _webSearch = prefs['webSearch'] == true;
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
    if (_hasQueuedPick) {
      _hasQueuedPick = false;
      _pickModel(_queuedPickModel);
    } else if (widget.pendingModelId != null) {
      _appliedNonce = widget.pendingNonce;
      _pickModel(widget.pendingModelId);
    }
  }

  AiChatSession _newSession() {
    return AiChatSession(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      params: _defaultParams ?? const AiChatParams(),
    );
  }

  XboardAiOverview get _overview => widget.overview;

  /// Auto model: scene recommendation first, then the user's default,
  /// then the panel default, then the balanced featured model.
  XboardAiModel? _autoModel() {
    final models = _overview.chatModels;
    if (models.isEmpty) return null;
    final scenario = ref.read(overseasScenarioProvider);
    if (scenario != OverseasScenario.general) {
      final pick = pickSceneModel(
        models: models,
        scenario: scenario,
        app: ref.read(aiAppProvider),
        task: ref.read(aiTaskProvider),
        sceneModels: _overview.sceneModels,
      );
      final picked = _overview.modelById(pick?.modelId);
      if (picked != null) return picked;
    }
    return _overview.modelById(_defaultModelId) ??
        _overview.modelById(_overview.chatSettings.defaultModel) ??
        aiBalancedModel(models);
  }

  /// Effective model for the current session; a manual pick that left
  /// the catalog downgrades to a same-provider balanced model.
  ({XboardAiModel? model, bool manual, String? downgradedFrom})
  _effectiveModel() {
    final manualId = _session?.modelId;
    if (manualId != null) {
      final manual = _overview.modelById(manualId);
      if (manual != null) {
        return (model: manual, manual: true, downgradedFrom: null);
      }
      final provider = manualId.contains('/') ? manualId.split('/').first : '';
      final fallback = aiChatDowngradeModel(
        _overview.chatModels,
        XboardAiModel(id: manualId, provider: provider),
      );
      return (
        model: fallback ?? _autoModel(),
        manual: true,
        downgradedFrom: manualId,
      );
    }
    return (model: _autoModel(), manual: false, downgradedFrom: null);
  }

  String _sceneDisplayName() {
    final l10n = context.appLocalizations;
    final scenario = ref.read(overseasScenarioProvider);
    final scenarioLabel = switch (scenario) {
      OverseasScenario.general => l10n.overseasScenarioGeneral,
      OverseasScenario.streaming => l10n.overseasScenarioStreaming,
      OverseasScenario.social => l10n.overseasScenarioSocial,
      OverseasScenario.work => l10n.overseasScenarioWork,
      OverseasScenario.ai => l10n.overseasScenarioAi,
    };
    if (scenario != OverseasScenario.ai) return scenarioLabel;
    final app = ref.read(aiAppProvider);
    final appLabel = switch (app) {
      AiApp.general => l10n.aiAppGeneral,
      AiApp.chatgpt => 'ChatGPT',
      AiApp.claude => 'Claude',
      AiApp.muse => 'Muse',
      AiApp.gemini => 'Gemini',
    };
    final task = ref.read(aiTaskProvider);
    return [
      scenarioLabel,
      appLabel,
      if (task != AiTask.none)
        switch (task) {
          AiTask.none => l10n.aiTaskDefault,
          AiTask.chat => l10n.aiTaskChat,
          AiTask.coding => l10n.aiTaskCoding,
          AiTask.translate => l10n.aiTaskTranslate,
          AiTask.longform => l10n.aiTaskLongform,
          AiTask.writing => l10n.aiTaskWriting,
          AiTask.review => l10n.aiTaskReview,
        },
    ].join(' · ');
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

  /// Manual pick (or back to auto with null): parameters follow the new
  /// model, context is kept, the choice is remembered per session.
  void _pickModel(String? modelId) {
    final session = _session;
    if (session == null) {
      // 会话尚未加载完时先排队，加载完成立即应用，避免点选丢失。
      _queuedPickModel = modelId;
      _hasQueuedPick = true;
      return;
    }
    final model = modelId == null ? _autoModel() : _overview.modelById(modelId);
    final params =
        _defaultParams ??
        (model == null
            ? session.params
            : AiChatParams.forPreset(
                AiChatPreset.balanced,
                model.defaultParams,
              ));
    _updateSession(
      session.copyWith(
        modelId: modelId,
        clearModel: modelId == null,
        params: params,
      ),
    );
    setState(() => _notice = null);
  }

  void _applyParams(AiChatParams params) {
    final session = _session;
    if (session == null) return;
    _defaultParams = params;
    unawaited(_store.saveDefaultParams(params));
    _updateSession(session.copyWith(params: params));
  }

  Future<void> _pickImage(XboardAiModel? model) async {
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
      source: ImageSource.gallery,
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

  bool get _quotaBlocked {
    final entitlement = _overview.entitlement;
    return entitlement == null || entitlement.remainingCents <= 0;
  }

  Future<void> _send({bool regenerate = false}) async {
    final session = _session;
    if (session == null || _sending) return;
    final l10n = context.appLocalizations;
    if (_quotaBlocked) {
      setState(() => _error = l10n.aiChatNoQuotaGuide);
      return;
    }
    final effective = _effectiveModel();
    final model = effective.model;
    if (model == null) {
      setState(() => _error = l10n.aiModelsEmpty);
      return;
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
      final reply = await _streamReply(model, history, params);
      if (!mounted) return;
      _finishReply(history, reply);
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
          () => _notice = l10n.aiChatDowngraded(model.name, fallback.name),
        );
        try {
          final reply = await _streamReply(fallback, history, params);
          if (!mounted) return;
          _finishReply(history, reply);
          return;
        } catch (retryError) {
          if (!mounted) return;
          _failReply(history, retryError);
          return;
        }
      }
      _failReply(history, e);
    } finally {
      if (mounted) setState(() => _sending = false);
      unawaited(widget.onRefresh());
    }
  }

  Future<String> _streamReply(
    XboardAiModel model,
    List<XboardAiChatMessage> history,
    AiChatParams params,
  ) async {
    final notifier = ref.read(xboardProvider.notifier);
    final buffer = StringBuffer();
    await for (final delta in notifier.aiChatStream(
      model: model.id,
      messages: history,
      temperature: params.temperature,
      topP: params.topP,
      maxTokens: params.maxTokens > 0 ? params.maxTokens : null,
      webSearch: _webSearch && _overview.tools.webSearchEnabled,
      temporary: _temporary,
      assistantId: _session?.assistantId,
    )) {
      buffer.write(delta);
      if (!mounted || _stopRequested) break;
      setState(() {
        final current = _session;
        if (current == null || current.messages.isEmpty) return;
        _session = current.copyWith(
          messages: [
            ...current.messages.take(current.messages.length - 1),
            XboardAiChatMessage(role: 'assistant', content: buffer.toString()),
          ],
        );
      });
      _scrollToBottom();
    }
    if (buffer.isEmpty && !_stopRequested) {
      return notifier.aiChat(
        model: model.id,
        messages: history,
        temperature: params.temperature,
        topP: params.topP,
        maxTokens: params.maxTokens > 0 ? params.maxTokens : null,
        webSearch: _webSearch && _overview.tools.webSearchEnabled,
        temporary: _temporary,
        assistantId: _session?.assistantId,
      );
    }
    return buffer.toString();
  }

  /// 图片生成工具：走服务端 /ai/images，图片与工具过程折叠说明入消息。
  Future<void> _sendImageGen(List<XboardAiChatMessage> history) async {
    final l10n = context.appLocalizations;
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
      if (!mounted) return;
      _failReply(history, e);
    } finally {
      if (mounted) setState(() => _sending = false);
      unawaited(widget.onRefresh());
    }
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

  /// 朗读助手回复（设备 TTS）。
  Future<void> _readAloud(String text) async {
    await _tts.stop();
    await _tts.setLanguage(
      Localizations.localeOf(context).languageCode == 'zh' ? 'zh-CN' : 'en-US',
    );
    await _tts.speak(text);
  }

  void _finishReply(
    List<XboardAiChatMessage> history,
    String reply, {
    String? toolNote,
    String? imageDataUri,
  }) {
    final session = _session;
    if (session == null) return;
    final l10n = context.appLocalizations;
    _updateSession(
      session.copyWith(
        messages: [
          ...history,
          XboardAiChatMessage(
            role: 'assistant',
            content: reply,
            imageDataUri: imageDataUri,
            toolNote:
                toolNote ??
                (_webSearch && _overview.tools.webSearchEnabled
                    ? '${l10n.aiToolWebSearch} · ${l10n.aiToolPerUse} '
                          '${formatCnyCents(_overview.tools.webSearchPriceCents)}'
                    : null),
          ),
        ],
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    _scrollToBottom();
  }

  void _failReply(List<XboardAiChatMessage> history, Object error) {
    final session = _session;
    if (session != null) {
      _updateSession(session.copyWith(messages: history));
    }
    setState(
      () => _error = userFacingErrorMessage(error, context.appLocalizations),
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
    // Scene changes re-run auto-configuration (manual picks stay) and
    // surface a banner instead of silently swapping the model.
    final scenario = ref.watch(overseasScenarioProvider);
    final app = ref.watch(aiAppProvider);
    final task = ref.watch(aiTaskProvider);
    final sceneKey = '${scenario.name}/${app.name}/${task.name}';
    if (_loaded && _lastSceneKey != null && _lastSceneKey != sceneKey) {
      final session = _session;
      if (session != null && session.modelId == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final model = _autoModel();
          if (model != null) {
            dialogs.showBanner(l10n.aiChatSceneChanged(model.name));
          }
        });
      }
    }
    _lastSceneKey = sceneKey;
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
    final entitlement = _overview.entitlement;
    return Stack(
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
                        for (final (index, message) in session.messages.indexed)
                          _messageBubble(context, message, index),
                        if (_notice != null)
                          _inlineNote(context, _notice!, warning: false),
                        if (_error != null)
                          _inlineNote(context, _error!, warning: true),
                      ],
                    ),
            ),
            if (_quotaBlocked)
              generateSection(
                items: [
                  ListItem.open(
                    leading: const GlyphIcon(AppGlyphs.warning),
                    title: Text(l10n.aiChatGoShop),
                    subtitle: Text(l10n.aiChatNoQuotaGuide),
                    widget: const XboardPlansView(aiOnly: true),
                  ),
                ],
              ),
            if (_showParams && model != null) _paramsPanel(context, model),
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.listInsets.margin,
                2,
                context.listInsets.margin,
                0,
              ),
              child: Text(
                entitlement == null
                    ? ''
                    : l10n.aiChatQuotaLeft(
                        formatCnyCents(entitlement.remainingCents),
                      ),
                style: AppTextStyle.caption1
                    .of(context)
                    .copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
            ),
            _inputBar(context, model),
          ],
        ),
        if (_drawerOpen) _drawer(context),
        if (_settingsOpen) Positioned.fill(child: _settings(context)),
      ],
    );
  }

  /// 左上抽屉：历史会话列表（新建/搜索/删除/按时间分组）+ 底部设置按钮。
  Widget _drawer(BuildContext context) {
    final l10n = context.appLocalizations;
    return Positioned.fill(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 320,
            child: ColoredBox(
              color: context.colorScheme.surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.aiDrawerHistory,
                            style: AppTextStyle.headline.of(context),
                          ),
                        ),
                        TonalButton(
                          size: TonalButtonSize.bar,
                          glyph: AppGlyphs.compose,
                          label: l10n.aiChatNew,
                          onPressed: () => setState(() {
                            _session = _newSession();
                            _drawerOpen = false;
                            _error = null;
                            _notice = null;
                            _pendingImage = null;
                          }),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: FormRowTextField(
                      controller: _drawerSearchController,
                      hintText: l10n.aiChatSearchSessions,
                      autocorrect: false,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  Expanded(child: _sessionList(context)),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      8,
                      16,
                      12 + context.bottomInset,
                    ),
                    child: TonalButton(
                      size: TonalButtonSize.section,
                      glyph: AppGlyphs.settings,
                      label: l10n.settings,
                      onPressed: () => setState(() {
                        _drawerOpen = false;
                        _settingsOpen = true;
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _drawerOpen = false),
              child: ColoredBox(
                color: context.colorScheme.onSurfaceVariant.withValues(
                  alpha: 0.35,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _settings(BuildContext context) {
    return AiSettingsView(
      overview: _overview,
      onClose: () => setState(() => _settingsOpen = false),
      onPickModel: (modelId) {
        _pickModel(modelId);
        setState(() => _settingsOpen = false);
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
        setState(() => _settingsOpen = false);
      },
      webSearch: _webSearch,
      imageGen: _imageGen,
      onToolsChanged: ({bool? webSearch, bool? imageGen}) {
        setState(() {
          if (webSearch != null) _webSearch = webSearch;
          if (imageGen != null) _imageGen = imageGen;
        });
        unawaited(
          _store.savePrefs({'webSearch': _webSearch, 'imageGen': _imageGen}),
        );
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
    final status = model == null
        ? l10n.aiModelsEmpty
        : effective.manual
        ? l10n.aiChatSelectedConfigured(model.name)
        : l10n.aiChatAutoConfigured(model.name, _sceneDisplayName());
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
              TonalButton(
                size: TonalButtonSize.bar,
                glyph: AppGlyphs.appsList,
                label: l10n.aiChatSessions,
                onPressed: () => setState(() => _drawerOpen = true),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => unawaited(_showModelPicker()),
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
                      const GlyphIcon(AppGlyphs.chevronDown),
                    ],
                  ),
                ),
              ),
              TonalButton(
                size: TonalButtonSize.bar,
                glyph: AppGlyphs.compose,
                label: l10n.aiChatNew,
                onPressed: () => setState(() {
                  _session = _newSession();
                  _error = null;
                  _notice = null;
                  _pendingImage = null;
                }),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            [
              effective.downgradedFrom != null && model != null
                  ? l10n.aiChatDowngraded(effective.downgradedFrom!, model.name)
                  : status,
              if (_overview.assistantById(_session?.assistantId)
                  case final assistant?)
                '${l10n.aiAssistantCurrent}: ${assistant.name}',
              if (_temporary) l10n.aiChatTemporary,
              if (_webSearch) l10n.aiToolWebSearch,
              if (_imageGen) l10n.aiToolImageGen,
            ].join(' · '),
            style: AppTextStyle.footnote
                .of(context)
                .copyWith(color: context.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _sessionList(BuildContext context) {
    final l10n = context.appLocalizations;
    final query = _drawerSearchController.text.trim().toLowerCase();
    final visible = [
      for (final session in _sessions)
        if (query.isEmpty ||
            session.title.toLowerCase().contains(query) ||
            session.messages.any(
              (message) => message.content.toLowerCase().contains(query),
            ))
          session,
    ];
    final groups = <int, List<AiChatSession>>{};
    for (final session in visible) {
      groups
          .putIfAbsent(aiChatDayGroup(session.updatedAt), () => [])
          .add(session);
    }
    return ListView(
      padding: context.listInsets.page().copyWith(top: 4, bottom: 8),
      children: [
        if (visible.isEmpty)
          generateSection(
            items: [DecorationListItem(title: Text(l10n.aiChatNoSessions))],
          ),
        for (final group in [0, 1, 2])
          if (groups[group] case final items?)
            generateSection(
              title: switch (group) {
                0 => l10n.aiChatToday,
                1 => l10n.aiChatYesterday,
                _ => l10n.aiChatEarlier,
              },
              items: [
                for (final item in items)
                  DecorationListItem(
                    leading: GlyphIcon(
                      item.id == _session?.id
                          ? AppGlyphs.checkCircle
                          : AppGlyphs.sparkle,
                    ),
                    title: Text(
                      item.title.isEmpty ? l10n.aiChatNew : item.title,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: TonalButton(
                      size: TonalButtonSize.bar,
                      glyph: AppGlyphs.delete,
                      label: l10n.aiChatDeleteSession,
                      onPressed: () => unawaited(_deleteSession(item)),
                    ),
                    onPressed: () => setState(() {
                      _session = item;
                      _drawerOpen = false;
                      _error = null;
                    }),
                  ),
              ],
            ),
      ],
    );
  }

  Widget _emptyState(BuildContext context) {
    final l10n = context.appLocalizations;
    final prompts = [
      l10n.aiChatPromptWrite,
      l10n.aiChatPromptExplain,
      l10n.aiChatPromptTranslate,
      l10n.aiChatPromptCode,
    ];
    return ListView(
      padding: context.listInsets.page().copyWith(top: 24, bottom: 12),
      children: [
        Text(
          l10n.aiChatEmpty,
          style: AppTextStyle.callout
              .of(context)
              .copyWith(color: context.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final prompt in prompts)
              TonalButton(
                size: TonalButtonSize.bar,
                label: prompt,
                onPressed: () {
                  _inputController.text = prompt;
                  _inputController.selection = TextSelection.collapsed(
                    offset: prompt.length,
                  );
                },
              ),
          ],
        ),
        if (_error != null) _inlineNote(context, _error!, warning: true),
      ],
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
    final session = _session!;
    final isLastAssistant =
        !isUser && index == session.messages.length - 1 && !_sending;
    return Padding(
      padding: EdgeInsets.only(bottom: _density == 'compact' ? 6 : 12),
      child: Column(
        crossAxisAlignment: isUser
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Text(
            isUser ? l10n.aiChatYou : l10n.aiChatAssistant,
            style: AppTextStyle.caption1
                .of(context)
                .copyWith(color: context.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 2),
          Container(
            constraints: const BoxConstraints(maxWidth: 640),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: ShapeDecoration(
              color: isUser
                  ? context.colorScheme.primaryContainer
                  : context.colorScheme.onSurfaceVariant.withValues(alpha: 0.1),
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                        errorBuilder: (_, _, _) =>
                            Text(l10n.aiChatImageAttached),
                      ),
                    ),
                  ),
                if (message.content.isEmpty && _sending)
                  Text(
                    _imageGen
                        ? l10n.aiChatImageGenerating
                        : _webSearch
                        ? l10n.aiChatWebSearching
                        : l10n.aiChatThinking,
                    style: AppTextStyle.callout
                        .of(context)
                        .copyWith(color: context.colorScheme.onSurfaceVariant),
                  )
                else if (isUser)
                  SelectableText(
                    message.content,
                    style: AppTextStyle.callout.of(context),
                  )
                else
                  AiMarkdown(text: message.content, codeTheme: _codeTheme),
                if (message.toolNote case final note?)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: GestureDetector(
                      onTap: () =>
                          dialogs.showBanner('${l10n.aiToolProcess}: $note'),
                      child: Text(
                        '${l10n.aiToolProcess}: $note',
                        style: AppTextStyle.caption1
                            .of(context)
                            .copyWith(
                              color: context.colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (isUser && !_sending)
            TonalButton(
              size: TonalButtonSize.bar,
              glyph: AppGlyphs.edit,
              label: l10n.aiChatEditResend,
              onPressed: () {
                _inputController.text = message.content;
                _inputController.selection = TextSelection.collapsed(
                  offset: message.content.length,
                );
                _updateSession(
                  session.copyWith(
                    messages: session.messages.take(index).toList(),
                  ),
                );
              },
            ),
          if (!isUser && message.content.isNotEmpty)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TonalButton(
                  size: TonalButtonSize.bar,
                  glyph: AppGlyphs.copy,
                  label: l10n.aiChatCopy,
                  onPressed: () => unawaited(dialogs.copy(message.content)),
                ),
                const SizedBox(width: 6),
                TonalButton(
                  size: TonalButtonSize.bar,
                  glyph: AppGlyphs.status,
                  label: l10n.aiChatReadAloud,
                  onPressed: () => unawaited(_readAloud(message.content)),
                ),
                if (isLastAssistant) ...[
                  const SizedBox(width: 6),
                  TonalButton(
                    size: TonalButtonSize.bar,
                    glyph: AppGlyphs.refresh,
                    label: l10n.aiChatRegenerate,
                    onPressed: () => unawaited(_send(regenerate: true)),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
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
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.listInsets.margin,
        4,
        context.listInsets.margin,
        12 + context.bottomInset,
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
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              TonalButton(
                size: TonalButtonSize.bar,
                glyph: AppGlyphs.photos,
                label: l10n.aiChatImageAdd,
                onPressed: _sending ? null : () => unawaited(_pickImage(model)),
              ),
              TonalButton(
                size: TonalButtonSize.bar,
                glyph: AppGlyphs.importFile,
                label: l10n.aiChatAttach,
                onPressed: _sending ? null : () => unawaited(_pickFile()),
              ),
              TonalButton(
                size: TonalButtonSize.bar,
                glyph: _listening ? AppGlyphs.close : AppGlyphs.keyboard,
                label: l10n.aiChatVoice,
                onPressed: _sending ? null : () => unawaited(_toggleVoice()),
              ),
              TonalButton(
                size: TonalButtonSize.bar,
                glyph: _webSearch ? AppGlyphs.checkCircle : AppGlyphs.search,
                label: l10n.aiToolWebSearch,
                onPressed: _overview.tools.webSearchEnabled
                    ? () {
                        setState(() => _webSearch = !_webSearch);
                        unawaited(_store.savePrefs({'webSearch': _webSearch}));
                      }
                    : null,
              ),
              TonalButton(
                size: TonalButtonSize.bar,
                glyph: _imageGen ? AppGlyphs.checkCircle : AppGlyphs.sparkle,
                label: l10n.aiToolImageGen,
                onPressed: _overview.tools.imageGenerationEnabled
                    ? () {
                        setState(() => _imageGen = !_imageGen);
                        unawaited(_store.savePrefs({'imageGen': _imageGen}));
                      }
                    : null,
              ),
              TonalButton(
                size: TonalButtonSize.bar,
                glyph: AppGlyphs.sliders,
                label: l10n.aiChatParams,
                onPressed: () => setState(() => _showParams = !_showParams),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FormRowTextField(
                  controller: _inputController,
                  hintText: l10n.aiChatHint,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.send,
                  onFieldSubmitted: (_) => unawaited(_send()),
                ),
              ),
              const SizedBox(width: 8),
              if (_sending)
                TonalButton(
                  size: TonalButtonSize.section,
                  glyph: AppGlyphs.close,
                  label: l10n.aiChatStop,
                  onPressed: () => setState(() => _stopRequested = true),
                )
              else
                TonalButton(
                  size: TonalButtonSize.section,
                  glyph: AppGlyphs.send,
                  label: l10n.aiChatSend,
                  onPressed: () => unawaited(_send()),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showModelPicker() async {
    final l10n = context.appLocalizations;
    final searchController = TextEditingController();
    await dialogs.showCommonDialog<void>(
      child: Builder(
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              final query = searchController.text;
              final groups = aiFeaturedGroupsOf(_overview);
              final all = [
                for (final model in _overview.chatModels)
                  if (model.matches(query)) model,
              ];
              Widget modelRow(XboardAiModel model) {
                return DecorationListItem(
                  leading: GlyphIcon(
                    _session?.modelId == model.id
                        ? AppGlyphs.checkCircle
                        : AppGlyphs.sparkle,
                  ),
                  title: Text(model.name),
                  subtitle: Text(aiModelSubtitle(l10n, model)),
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    _pickModel(model.id);
                  },
                );
              }

              return AlertDialog(
                title: l10n.aiChatPickModel,
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: Text(l10n.close),
                  ),
                ],
                child: SizedBox(
                  width: 560,
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      FormRow(
                        title: l10n.aiChatSearchAll,
                        trailing: FormRowTextField(
                          controller: searchController,
                          hintText: l10n.aiChatSearchAll,
                          autocorrect: false,
                          onChanged: (_) => setDialogState(() {}),
                        ),
                      ),
                      generateSection(
                        items: [
                          DecorationListItem(
                            leading: GlyphIcon(
                              _session?.modelId == null
                                  ? AppGlyphs.checkCircle
                                  : AppGlyphs.bolt,
                            ),
                            title: Text(l10n.aiChatAutoOption),
                            subtitle: Text(
                              _autoModel() == null
                                  ? ''
                                  : l10n.aiChatAutoConfigured(
                                      _autoModel()!.name,
                                      _sceneDisplayName(),
                                    ),
                            ),
                            onPressed: () {
                              Navigator.of(dialogContext).pop();
                              _pickModel(null);
                            },
                          ),
                        ],
                      ),
                      if (query.trim().isEmpty)
                        for (final group in groups)
                          if (group.models.isNotEmpty)
                            generateSection(
                              title: group.company,
                              items: [
                                for (final model in group.models)
                                  modelRow(model),
                              ],
                            )
                          else
                            generateSection(
                              title: l10n.aiAllModels,
                              items: [
                                if (all.isEmpty)
                                  DecorationListItem(
                                    title: Text(l10n.aiModelsEmpty),
                                  ),
                                for (final model in all) modelRow(model),
                              ],
                            ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
    searchController.dispose();
  }
}
