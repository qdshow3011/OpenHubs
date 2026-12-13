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
import 'package:image_picker/image_picker.dart';

import 'ai_chat_store.dart';
import 'ai_common.dart';
import 'ai_markdown.dart';
import 'models.dart';
import 'plans_view.dart';
import 'state.dart';

/// Grok-style chat tab: a model is auto-configured from the scene on
/// open, the top model name opens the picker, sessions persist locally.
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
  var _showSessions = false;
  var _showParams = false;
  String? _error;
  String? _notice;
  String? _pendingImage;
  String? _lastSceneKey;
  var _appliedNonce = 0;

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
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final sessions = await _store.loadSessions();
    final defaultModel = await _store.loadDefaultModel();
    final defaultParams = await _store.loadDefaultParams();
    if (!mounted) return;
    setState(() {
      _sessions = sessions;
      _defaultModelId = defaultModel;
      _defaultParams = defaultParams;
      _session = sessions.isEmpty ? _newSession() : sessions.first;
      _loaded = true;
    });
    if (widget.pendingModelId != null) {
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
    if (session == null) return;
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
    if (session == null) return;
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
      final text = _inputController.text.trim();
      if (text.isEmpty && _pendingImage == null) return;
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
      _error = null;
      _pendingImage = null;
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
    )) {
      buffer.write(delta);
      if (!mounted) break;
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
    if (buffer.isEmpty) {
      return notifier.aiChat(
        model: model.id,
        messages: history,
        temperature: params.temperature,
        topP: params.topP,
        maxTokens: params.maxTokens > 0 ? params.maxTokens : null,
      );
    }
    return buffer.toString();
  }

  void _finishReply(List<XboardAiChatMessage> history, String reply) {
    final session = _session;
    if (session == null) return;
    _updateSession(
      session.copyWith(
        messages: [
          ...history,
          XboardAiChatMessage(role: 'assistant', content: reply),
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

    final effective = _effectiveModel();
    final model = effective.model;
    final session = _session;
    final entitlement = _overview.entitlement;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _statusHeader(context, effective),
        if (_showSessions) _sessionList(context),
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
              Expanded(
                child: GestureDetector(
                  onTap: () => unawaited(_showModelPicker()),
                  child: Row(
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
              const SizedBox(width: 6),
              TonalButton(
                size: TonalButtonSize.bar,
                glyph: AppGlyphs.appsList,
                label: l10n.aiChatSessions,
                onPressed: () => setState(() => _showSessions = !_showSessions),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            effective.downgradedFrom != null && model != null
                ? l10n.aiChatDowngraded(effective.downgradedFrom!, model.name)
                : status,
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
    final groups = <int, List<AiChatSession>>{};
    for (final session in _sessions) {
      groups
          .putIfAbsent(aiChatDayGroup(session.updatedAt), () => [])
          .add(session);
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 260),
      child: ListView(
        shrinkWrap: true,
        padding: context.listInsets.page().copyWith(top: 4, bottom: 8),
        children: [
          if (_sessions.isEmpty)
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
                        _showSessions = false;
                        _error = null;
                      }),
                    ),
                ],
              ),
        ],
      ),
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
      padding: const EdgeInsets.only(bottom: 12),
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
                    l10n.aiChatThinking,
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
                  AiMarkdown(text: message.content),
              ],
            ),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              TonalButton(
                size: TonalButtonSize.bar,
                glyph: AppGlyphs.photos,
                label: l10n.aiChatImageAdd,
                onPressed: _sending ? null : () => unawaited(_pickImage(model)),
              ),
              const SizedBox(width: 6),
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
              TonalButton(
                size: TonalButtonSize.section,
                glyph: AppGlyphs.send,
                label: l10n.aiChatSend,
                onPressed: _sending ? null : () => unawaited(_send()),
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
