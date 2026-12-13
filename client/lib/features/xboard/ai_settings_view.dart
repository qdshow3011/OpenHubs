import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/l10n/l10n.dart';
import 'package:shtong/features/form/form.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ai_models_view.dart';
import 'ai_usage_view.dart';
import 'models.dart';
import 'state.dart';

/// Which drawer entry opened this sheet: 更多 carries 模型试用/
/// 应用助手/工具调用/联网搜索，设置 carries 记忆/数据/接入/外观.
/// One function lives in exactly one place (v0.2.2 scheme 9/12).
enum AiSettingsMode { more, settings }

class AiSettingsView extends ConsumerStatefulWidget {
  const AiSettingsView({
    super.key,
    this.mode = AiSettingsMode.settings,
    required this.overview,
    required this.onClose,
    required this.onPickModel,
    required this.currentAssistantId,
    required this.onUseAssistant,
    required this.webSearch,
    required this.imageGen,
    required this.onToolsChanged,
    required this.temporary,
    required this.onTemporaryChanged,
    required this.density,
    required this.codeTheme,
    required this.onAppearanceChanged,
    required this.onExportHistory,
    required this.onImportHistory,
    required this.onClearHistory,
  });

  final AiSettingsMode mode;
  final XboardAiOverview overview;
  final VoidCallback onClose;

  /// 模型试用点击：自动配置对话并回对话窗口。
  final void Function(String modelId) onPickModel;
  final String? currentAssistantId;
  final void Function(String? assistantId) onUseAssistant;
  final bool webSearch;
  final bool imageGen;
  final void Function({bool? webSearch, bool? imageGen}) onToolsChanged;
  final bool temporary;
  final ValueChanged<bool> onTemporaryChanged;

  /// compact / comfortable；auto / dark / light。
  final String density;
  final String codeTheme;
  final void Function({String? density, String? codeTheme}) onAppearanceChanged;
  final String Function() onExportHistory;

  /// 返回导入的会话数，-1 表示内容无效。
  final int Function(String raw) onImportHistory;
  final VoidCallback onClearHistory;

  @override
  ConsumerState<AiSettingsView> createState() => _AiSettingsViewState();
}

class _AiSettingsViewState extends ConsumerState<AiSettingsView> {
  var _group = -1;
  final _memoryController = TextEditingController();
  final _instructionController = TextEditingController();
  var _instructionLoaded = false;
  var _busy = false;

  @override
  void dispose() {
    _memoryController.dispose();
    _instructionController.dispose();
    super.dispose();
  }

  XboardAiOverview get _overview =>
      ref.watch(xboardProvider).aiOverview ?? widget.overview;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        dialogs.showBanner(
          userFacingErrorMessage(e, context.appLocalizations),
          level: BannerLevel.warning,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final allGroups = [
      (AppGlyphs.sparkle, l10n.aiSetModelTrial),
      (AppGlyphs.puzzle, l10n.aiSetAssistants),
      (AppGlyphs.wrench, l10n.aiSetTools),
      (AppGlyphs.memory, l10n.aiSetMemory),
      (AppGlyphs.dataUsage, l10n.aiSetData),
      (AppGlyphs.key, l10n.aiSetAccess),
      (AppGlyphs.palette, l10n.aiSetAppearance),
      (AppGlyphs.search, l10n.aiToolWebSearch),
    ];
    final visible = widget.mode == AiSettingsMode.more
        ? const [0, 1, 2, 7]
        : const [3, 4, 5, 6];
    final title = _group < 0
        ? (widget.mode == AiSettingsMode.more ? l10n.more : l10n.settings)
        : allGroups[_group].$2;
    return ColoredBox(
      color: context.colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.listInsets.margin,
              8,
              context.listInsets.margin,
              4,
            ),
            child: Row(
              children: [
                TonalButton(
                  size: TonalButtonSize.bar,
                  glyph: _group < 0 ? AppGlyphs.close : AppGlyphs.chevronBack,
                  label: _group < 0 ? l10n.close : l10n.settings,
                  onPressed: () => _group < 0
                      ? widget.onClose()
                      : setState(() => _group = -1),
                ),
                Expanded(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppTextStyle.headline.of(context),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GestureDetector(
                  onTap: () => dialogs.showBanner(title),
                  child: const GlyphIcon(AppGlyphs.info),
                ),
              ],
            ),
          ),
          Expanded(
            child: _group < 0
                ? ListView(
                    padding: context.listInsets.page().copyWith(
                      top: 8,
                      bottom: 20 + context.bottomInset,
                    ),
                    children: [
                      generateSection(
                        items: [
                          for (final index in visible)
                            DecorationListItem(
                              leading: GlyphIcon(allGroups[index].$1),
                              title: Text(allGroups[index].$2),
                              trailing: const GlyphIcon(
                                AppGlyphs.chevronForward,
                              ),
                              onPressed: () => setState(() => _group = index),
                            ),
                        ],
                      ),
                      if (widget.mode == AiSettingsMode.settings)
                        generateSection(
                          items: [
                            DecorationListItem(
                              leading: const GlyphIcon(AppGlyphs.close),
                              title: Text(
                                l10n.xboardLogout,
                                style: TextStyle(
                                  color: context.colorScheme.error,
                                ),
                              ),
                              onPressed: () => unawaited(
                                ref.read(xboardProvider.notifier).logout(),
                              ),
                            ),
                          ],
                        ),
                    ],
                  )
                : _groupPage(context, _group),
          ),
        ],
      ),
    );
  }

  Widget _groupPage(BuildContext context, int group) {
    return switch (group) {
      0 => _modelTrialPage(context),
      1 => _assistantsPage(context),
      2 => _toolsPage(context),
      3 => _memoryPage(context),
      4 => _dataPage(context),
      5 => AiModelsTab(
        overview: _overview,
        section: AiModelsSection.access,
        onGoChat: widget.onPickModel,
      ),
      7 => _webSearchPage(context),
      _ => _appearancePage(context),
    };
  }

  Widget _scroll(List<Widget> children) {
    return ListView(
      padding: context.listInsets.page().copyWith(
        top: 8,
        bottom: 20 + context.bottomInset,
      ),
      children: children,
    );
  }

  // ---- 1. 模型试用 ----
  Widget _modelTrialPage(BuildContext context) {
    final l10n = context.appLocalizations;
    if (!_instructionLoaded) {
      _instructionLoaded = true;
      _instructionController.text =
          _overview.chatSetting.customInstruction ?? '';
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: AiModelsTab(
            overview: _overview,
            section: AiModelsSection.trial,
            onGoChat: widget.onPickModel,
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.listInsets.margin,
            4,
            context.listInsets.margin,
            12 + context.bottomInset,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.aiCustomInstruction,
                style: AppTextStyle.headline.of(context),
              ),
              const SizedBox(height: 6),
              FormRowTextField(
                controller: _instructionController,
                hintText: l10n.aiCustomInstructionHint,
                keyboardType: TextInputType.multiline,
              ),
              const SizedBox(height: 6),
              TonalButton(
                size: TonalButtonSize.bar,
                glyph: AppGlyphs.check,
                label: l10n.save,
                onPressed: _busy
                    ? null
                    : () => unawaited(
                        _run(() async {
                          await ref
                              .read(xboardProvider.notifier)
                              .aiUpdateChatSettings(
                                customInstruction: _instructionController.text
                                    .trim(),
                              );
                          if (mounted) dialogs.showBanner(l10n.aiSaved);
                        }),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---- 2. 应用助手 ----
  Widget _assistantsPage(BuildContext context) {
    final l10n = context.appLocalizations;
    final assistants = _overview.assistants;
    return _scroll([
      generateSection(
        items: [
          DecorationListItem(
            leading: GlyphIcon(
              widget.currentAssistantId == null
                  ? AppGlyphs.checkCircle
                  : AppGlyphs.sparkle,
            ),
            title: Text(l10n.aiAssistantNone),
            onPressed: () => widget.onUseAssistant(null),
          ),
          for (final assistant in assistants)
            DecorationListItem(
              leading: GlyphIcon(
                widget.currentAssistantId == assistant.id
                    ? AppGlyphs.checkCircle
                    : AppGlyphs.puzzle,
              ),
              title: Text(assistant.name),
              subtitle: Text(
                [
                  if (assistant.description.isNotEmpty) assistant.description,
                  if (widget.currentAssistantId == assistant.id)
                    l10n.aiAssistantCurrent,
                  if (assistant.modelId != null) assistant.modelId!,
                ].join(' · '),
              ),
              trailing: assistant.isPreset
                  ? Text(l10n.aiAssistantUse)
                  : Wrap(
                      spacing: 4,
                      children: [
                        TonalButton(
                          size: TonalButtonSize.bar,
                          glyph: AppGlyphs.edit,
                          label: l10n.edit,
                          onPressed: () => unawaited(_assistantForm(assistant)),
                        ),
                        TonalButton(
                          size: TonalButtonSize.bar,
                          glyph: AppGlyphs.delete,
                          label: l10n.delete,
                          onPressed: () =>
                              unawaited(_deleteAssistant(assistant)),
                        ),
                      ],
                    ),
              onPressed: () => widget.onUseAssistant(assistant.id),
            ),
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.add),
            title: Text(l10n.aiAssistantNew),
            onPressed: () => unawaited(_assistantForm(null)),
          ),
        ],
      ),
    ]);
  }

  Future<void> _deleteAssistant(XboardAiAssistant assistant) async {
    final l10n = context.appLocalizations;
    final confirmed = await dialogs.showMessage(
      title: l10n.delete,
      message: TextSpan(text: l10n.aiAssistantDeleteConfirm),
    );
    if (confirmed != true || !mounted || assistant.userId == null) return;
    await _run(
      () => ref
          .read(xboardProvider.notifier)
          .aiDeleteAssistant(assistant.userId!),
    );
  }

  Future<void> _assistantForm(XboardAiAssistant? existing) async {
    final l10n = context.appLocalizations;
    final name = TextEditingController(text: existing?.name ?? '');
    final desc = TextEditingController(text: existing?.description ?? '');
    final prompt = TextEditingController(text: existing?.systemPrompt ?? '');
    final model = TextEditingController(text: existing?.modelId ?? '');
    await dialogs.showCommonDialog<void>(
      child: Builder(
        builder: (dialogContext) {
          return AlertDialog(
            title: existing == null ? l10n.aiAssistantNew : l10n.edit,
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.cancel),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  unawaited(
                    _run(() async {
                      final notifier = ref.read(xboardProvider.notifier);
                      final modelId = model.text.trim().isEmpty
                          ? null
                          : model.text.trim();
                      if (existing?.userId != null) {
                        await notifier.aiUpdateAssistant(
                          existing!.userId!,
                          name: name.text.trim(),
                          description: desc.text.trim(),
                          systemPrompt: prompt.text.trim(),
                          modelId: modelId,
                        );
                      } else {
                        await notifier.aiCreateAssistant(
                          name: name.text.trim(),
                          description: desc.text.trim(),
                          systemPrompt: prompt.text.trim(),
                          modelId: modelId,
                        );
                      }
                      if (mounted) dialogs.showBanner(l10n.aiSaved);
                    }),
                  );
                },
                child: Text(l10n.save),
              ),
            ],
            child: SizedBox(
              width: 560,
              child: ListView(
                shrinkWrap: true,
                children: [
                  generateSection(
                    items: [
                      FormRow(
                        title: l10n.aiAssistantName,
                        trailing: FormRowTextField(controller: name),
                      ),
                      FormRow(
                        title: l10n.aiAssistantDesc,
                        trailing: FormRowTextField(controller: desc),
                      ),
                      FormRow(
                        title: l10n.aiModel,
                        trailing: FormRowTextField(
                          controller: model,
                          hintText: l10n.aiChatDefaultModelHint,
                        ),
                      ),
                      FormRow(
                        title: l10n.aiAssistantPrompt,
                        trailing: FormRowTextField(
                          controller: prompt,
                          keyboardType: TextInputType.multiline,
                        ),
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
    name.dispose();
    desc.dispose();
    prompt.dispose();
    model.dispose();
  }

  // ---- 3. 工具调用 ----
  Widget _toolsPage(BuildContext context) {
    final l10n = context.appLocalizations;
    final tools = _overview.tools;
    return _scroll([
      generateSection(
        items: [
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.search),
            title: Text(l10n.aiToolWebSearch),
            subtitle: Text(
              '${l10n.aiToolWebSearchDesc} '
              '${l10n.aiToolPerUse} ${formatCnyCents(tools.webSearchPriceCents)}',
            ),
            trailing: Switch(
              value: widget.webSearch && tools.webSearchEnabled,
              onChanged: tools.webSearchEnabled
                  ? (value) => widget.onToolsChanged(webSearch: value)
                  : null,
            ),
          ),
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.photos),
            title: Text(l10n.aiToolImageGen),
            subtitle: Text(
              '${l10n.aiToolImageGenDesc} '
              '${l10n.aiToolPerImage} ${formatCnyCents(tools.imagePriceCents)}'
              '${tools.imageModel.isEmpty ? '' : ' · ${tools.imageModel}'}',
            ),
            trailing: Switch(
              value: widget.imageGen && tools.imageGenerationEnabled,
              onChanged: tools.imageGenerationEnabled
                  ? (value) => widget.onToolsChanged(imageGen: value)
                  : null,
            ),
          ),
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.eye),
            title: Text(l10n.aiToolImageUnderstanding),
            subtitle: Text(l10n.aiToolImageUnderstandingDesc),
          ),
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.importFile),
            title: Text(l10n.aiToolFileParse),
            subtitle: Text(l10n.aiToolFileParseDesc),
          ),
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.keyboard),
            title: Text(l10n.aiChatVoice),
            subtitle: Text(l10n.aiToolVoiceDesc),
          ),
        ],
      ),
    ]);
  }

  Widget _webSearchPage(BuildContext context) {
    final l10n = context.appLocalizations;
    final tools = _overview.tools;
    return _scroll([
      generateSection(
        items: [
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.search),
            title: Text(l10n.aiToolWebSearch),
            subtitle: Text(
              '${l10n.aiToolWebSearchDesc} '
              '${l10n.aiToolPerUse} ${formatCnyCents(tools.webSearchPriceCents)}',
            ),
            trailing: Switch(
              value: widget.webSearch && tools.webSearchEnabled,
              onChanged: tools.webSearchEnabled
                  ? (value) => widget.onToolsChanged(webSearch: value)
                  : null,
            ),
          ),
        ],
      ),
    ]);
  }

  // ---- 4. 记忆 ----
  Widget _memoryPage(BuildContext context) {
    final l10n = context.appLocalizations;
    final setting = _overview.chatSetting;
    return _scroll([
      generateSection(
        items: [
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.memory),
            title: Text(l10n.aiMemoryEnabled),
            subtitle: Text(l10n.aiMemoryDesc),
            trailing: Switch(
              value: setting.memoryEnabled,
              onChanged: _busy
                  ? null
                  : (value) => unawaited(
                      _run(
                        () => ref
                            .read(xboardProvider.notifier)
                            .aiUpdateChatSettings(memoryEnabled: value),
                      ),
                    ),
            ),
          ),
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.clock),
            title: Text(l10n.aiChatTemporary),
            subtitle: Text(l10n.aiChatTemporaryDesc),
            trailing: Switch(
              value: widget.temporary,
              onChanged: widget.onTemporaryChanged,
            ),
          ),
        ],
      ),
      generateSection(
        items: [
          FormRow(
            title: l10n.aiMemoryAdd,
            trailing: FormRowTextField(
              controller: _memoryController,
              hintText: l10n.aiMemoryHint,
              onFieldSubmitted: (_) => unawaited(_addMemory()),
            ),
          ),
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.add),
            title: Text(l10n.aiMemoryAdd),
            onPressed: _busy ? null : () => unawaited(_addMemory()),
          ),
          if (_overview.memories.isEmpty)
            DecorationListItem(title: Text(l10n.aiMemoryEmpty)),
          for (final memory in _overview.memories)
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.memory),
              title: Text(memory.content),
              trailing: TonalButton(
                size: TonalButtonSize.bar,
                glyph: AppGlyphs.delete,
                label: l10n.delete,
                onPressed: _busy
                    ? null
                    : () => unawaited(
                        _run(
                          () => ref
                              .read(xboardProvider.notifier)
                              .aiDeleteMemory(memory.id),
                        ),
                      ),
              ),
            ),
          if (_overview.memories.isNotEmpty)
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.clearAll),
              title: Text(l10n.aiMemoryClear),
              onPressed: _busy ? null : () => unawaited(_clearMemories()),
            ),
        ],
      ),
    ]);
  }

  Future<void> _addMemory() async {
    final text = _memoryController.text.trim();
    if (text.isEmpty) return;
    await _run(() async {
      await ref.read(xboardProvider.notifier).aiCreateMemory(text);
      _memoryController.clear();
    });
  }

  Future<void> _clearMemories() async {
    final l10n = context.appLocalizations;
    final confirmed = await dialogs.showMessage(
      title: l10n.aiMemoryClear,
      message: TextSpan(text: l10n.aiMemoryClearConfirm),
    );
    if (confirmed != true || !mounted) return;
    await _run(() => ref.read(xboardProvider.notifier).aiClearMemories());
  }

  // ---- 5. 数据 ----
  Widget _dataPage(BuildContext context) {
    final l10n = context.appLocalizations;
    final entitlement = _overview.entitlement;
    return _scroll([
      generateSection(
        title: l10n.aiDataTokenStats,
        items: [
          ListItem.open(
            leading: const GlyphIcon(AppGlyphs.dataUsage),
            title: Text(l10n.aiDataTokenStats),
            subtitle: Text(
              entitlement == null
                  ? l10n.aiNoEntitlement
                  : '${l10n.aiRemaining} '
                        '${formatCnyCents(entitlement.remainingCents)} / '
                        '${formatCnyCents(entitlement.totalCents)} · '
                        '${l10n.usageLast5Days}',
            ),
            widget: const AiUsageView(),
          ),
        ],
      ),
      generateSection(
        items: [
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.export),
            title: Text(l10n.aiDataExport),
            subtitle: Text(l10n.aiDataExportDesc),
            onPressed: () => unawaited(dialogs.copy(widget.onExportHistory())),
          ),
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.importFile),
            title: Text(l10n.aiDataImport),
            subtitle: Text(l10n.aiDataImportDesc),
            onPressed: () => unawaited(_importHistory()),
          ),
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.clearAll),
            title: Text(l10n.aiDataClear),
            onPressed: () => unawaited(_clearHistory()),
          ),
        ],
      ),
    ]);
  }

  Future<void> _importHistory() async {
    final l10n = context.appLocalizations;
    final controller = TextEditingController();
    await dialogs.showCommonDialog<void>(
      child: Builder(
        builder: (dialogContext) {
          return AlertDialog(
            title: l10n.aiDataImport,
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.cancel),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  final count = widget.onImportHistory(controller.text);
                  dialogs.showBanner(
                    count < 0
                        ? l10n.aiDataImportFailed
                        : '${l10n.aiDataImported}: $count',
                    level: count < 0 ? BannerLevel.warning : BannerLevel.info,
                  );
                },
                child: Text(l10n.import),
              ),
            ],
            child: SizedBox(
              width: 560,
              child: FormRowTextField(
                controller: controller,
                hintText: l10n.aiDataImportHint,
                keyboardType: TextInputType.multiline,
              ),
            ),
          );
        },
      ),
    );
    controller.dispose();
  }

  Future<void> _clearHistory() async {
    final l10n = context.appLocalizations;
    final confirmed = await dialogs.showMessage(
      title: l10n.aiDataClear,
      message: TextSpan(text: l10n.aiDataClearConfirm),
    );
    if (confirmed != true || !mounted) return;
    widget.onClearHistory();
  }

  // ---- 7. 外观 ----
  Widget _appearancePage(BuildContext context) {
    final l10n = context.appLocalizations;
    final themeMode = ref.watch(
      themeSettingProvider.select((state) => state.themeMode),
    );
    final textScale = ref.watch(
      themeSettingProvider.select((state) => state.textScale),
    );
    final locale = ref.watch(
      appSettingProvider.select((state) => state.locale),
    );
    final currentLocale = getLocaleForString(locale);
    return _scroll([
      generateSection(
        items: [
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.sun),
            title: Text(l10n.aiAppearanceTheme),
            subtitle: SegmentedControl<ThemeMode>(
              size: TonalButtonSize.bar,
              segments: [
                (ThemeMode.system, l10n.auto),
                (ThemeMode.light, l10n.light),
                (ThemeMode.dark, l10n.dark),
              ],
              value: themeMode,
              onChanged: (value) => ref
                  .read(themeSettingProvider.notifier)
                  .update((state) => state.copyWith(themeMode: value)),
            ),
          ),
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.textSize),
            title: Text(l10n.aiAppearanceFontSize),
            subtitle: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final scale in [0.9, 1.0, 1.1, 1.25])
                  TonalButton(
                    size: TonalButtonSize.bar,
                    glyph:
                        (textScale.enable &&
                            (textScale.scale - scale).abs() < 0.01)
                        ? AppGlyphs.checkCircle
                        : null,
                    label: '${(scale * 100).round()}%',
                    onPressed: () => ref
                        .read(themeSettingProvider.notifier)
                        .update(
                          (state) => state.copyWith(
                            textScale: TextScale(enable: true, scale: scale),
                          ),
                        ),
                  ),
              ],
            ),
          ),
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.appsList),
            title: Text(l10n.aiAppearanceDensity),
            subtitle: SegmentedControl<String>(
              size: TonalButtonSize.bar,
              segments: [
                ('compact', l10n.aiAppearanceDensityCompact),
                ('comfortable', l10n.aiAppearanceDensityComfortable),
              ],
              value: widget.density,
              onChanged: (value) => widget.onAppearanceChanged(density: value),
            ),
          ),
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.code),
            title: Text(l10n.aiAppearanceCodeTheme),
            subtitle: SegmentedControl<String>(
              size: TonalButtonSize.bar,
              segments: [
                ('auto', l10n.aiAppearanceCodeAuto),
                ('dark', l10n.aiAppearanceCodeDark),
                ('light', l10n.aiAppearanceCodeLight),
              ],
              value: widget.codeTheme,
              onChanged: (value) =>
                  widget.onAppearanceChanged(codeTheme: value),
            ),
          ),
          ListItem<Locale?>.options(
            leading: const GlyphIcon(AppGlyphs.language),
            title: Text(l10n.language),
            subtitle: Text(l10n.aiAppearanceLanguageDesc),
            options: [null, ...AppLocalizations.supportedLocales],
            onChanged: (value) {
              ref
                  .read(appSettingProvider.notifier)
                  .update((state) => state.copyWith(locale: value?.toString()));
            },
            textBuilder: (value) =>
                value == null ? l10n.defaultText : value.label,
            value: currentLocale == null
                ? null
                : basicLocaleListResolution([
                    currentLocale,
                  ], AppLocalizations.supportedLocales),
          ),
        ],
      ),
    ]);
  }
}
