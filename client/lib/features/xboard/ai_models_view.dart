import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/features/form/form.dart';
import 'package:shtong/state.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ai_chat_store.dart';
import 'ai_common.dart';
import 'balance_view.dart';
import 'models.dart';
import 'state.dart';

/// Which slice of the model page to render: [all] is the config page's
/// AI模型配置 (trial + access together), [trial] is the AI settings
/// 模型试用 group, [access] is the 接入 group. Same data, one source.
enum AiModelsSection { all, trial, access }

/// Model page (plan3 items 8-10): key management on top of the
/// AI模型配置 (Base URL and the default model live inside it, no
/// one-click config block), then the curated model board. Tapping a
/// model sets it as the default with a check, no detail dialog; in
/// trial mode tapping a model auto-configures the chat instead.
class AiModelsTab extends ConsumerStatefulWidget {
  const AiModelsTab({
    super.key,
    required this.overview,
    required this.onGoChat,
    this.section = AiModelsSection.all,
  });

  final XboardAiOverview overview;
  final void Function(String modelId) onGoChat;
  final AiModelsSection section;

  @override
  ConsumerState<AiModelsTab> createState() => _AiModelsTabState();
}

class _AiModelsTabState extends ConsumerState<AiModelsTab> {
  final _store = AiChatStore();
  late final TextEditingController _searchController;
  String? _defaultModelId;
  var _manualDefault = false;
  var _defaultsLoaded = false;
  AiChatParams? _defaultParams;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    unawaited(_loadDefaults());
    unawaited(
      ref
          .read(xboardProvider.notifier)
          .refreshAiKeys()
          .catchError((Object _) {}),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(AiModelsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_defaultsLoaded && !_manualDefault) _applyCheapestDefault();
  }

  Future<void> _loadDefaults() async {
    final model = await _store.loadDefaultModel();
    final manual = await _store.loadDefaultModelManual();
    final params = await _store.loadDefaultParams();
    if (!mounted) return;
    setState(() {
      _defaultModelId = model;
      _manualDefault = manual;
      _defaultsLoaded = true;
      _defaultParams = params;
    });
    if (!manual) _applyCheapestDefault();
  }

  XboardAiOverview get _overview => widget.overview;

  /// Live key list (v0.2.2): the refreshed ai/keys result wins over
  /// the overview snapshot, which is the fallback before it lands.
  /// Both endpoints return the same key shape, secret included.
  List<XboardAiKey> get _keys {
    final listed = ref.watch(xboardProvider).aiKeys;
    return listed.isNotEmpty ? listed : _overview.keys;
  }

  XboardAiModel? get _cheapest => aiCheapestBoardModel(_overview);

  /// Automatic default (plan3 item 8): the cheapest board model,
  /// following daily board updates until the user picks by hand.
  void _applyCheapestDefault() {
    final cheapest = _cheapest;
    if (cheapest == null || cheapest.id == _defaultModelId) return;
    setState(() => _defaultModelId = cheapest.id);
    unawaited(_store.saveDefaultModel(cheapest.id, manual: false));
  }

  Future<void> _setDefaultModel(XboardAiModel model) async {
    await _store.saveDefaultModel(model.id);
    if (!mounted) return;
    setState(() {
      _defaultModelId = model.id;
      _manualDefault = true;
    });
    dialogs.showBanner('${localizeZh('已设为默认模型：')}${model.name}');
  }

  Future<void> _restoreCheapestDefault() async {
    final cheapest = _cheapest;
    if (cheapest == null) return;
    await _store.saveDefaultModel(cheapest.id, manual: false);
    if (!mounted) return;
    setState(() {
      _defaultModelId = cheapest.id;
      _manualDefault = false;
    });
    dialogs.showBanner('${localizeZh('已恢复最便宜默认模型：')}${cheapest.name}');
  }

  void _saveParams(AiChatParams params) {
    setState(() => _defaultParams = params);
    unawaited(_store.saveDefaultParams(params));
  }

  /// Plan4 item 14: the config page's text one step smaller (body
  /// 17 -> 15), every level scaled alike so buttons and trailing
  /// text shrink with the rows. Trial/access sections keep theirs.
  Widget _smallerText(BuildContext context, Widget child) {
    if (widget.section != AiModelsSection.all) return child;
    final scaler = MediaQuery.textScalerOf(context);
    return MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scaler.scale(1) * 15 / 17)),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final query = _searchController.text.trim();
    // 方案十： three categories — 顶级 5 / 开源 2 / 免费 3, titles
    // carry the actual count.
    final board = aiCategorizedModels(_overview);
    Widget featured(String title, List<XboardAiModel> models) {
      return generateSection(
        title: title,
        items: [
          if (models.isEmpty)
            DecorationListItem(title: Text(l10n.aiModelFeaturedEmpty)),
          for (final model in models) _modelCard(context, model),
        ],
      );
    }

    return _smallerText(
      context,
      ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          if (widget.section != AiModelsSection.trial) _keysSection(context),
          if (widget.section != AiModelsSection.access) ...[
            generateSection(
              items: [
                FormRow(
                  title: l10n.aiChatSearchAll,
                  trailing: FormRowTextField(
                    controller: _searchController,
                    hintText: l10n.aiChatSearchAll,
                    autocorrect: false,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            if (query.isEmpty) ...[
              featured(
                localizeZh(aiModelGroupTitle('顶级模型', board.top.length)),
                board.top,
              ),
              featured(
                localizeZh(aiModelGroupTitle('开源模型', board.open.length)),
                board.open,
              ),
              featured(
                localizeZh(aiModelGroupTitle('免费模型', board.free.length)),
                board.free,
              ),
            ] else
              generateSection(
                title: l10n.aiAllModels,
                items: [
                  if (_overview.chatModels
                      .where((m) => m.matches(query))
                      .isEmpty)
                    DecorationListItem(title: Text(l10n.aiModelsEmpty)),
                  for (final model in _overview.chatModels)
                    if (model.matches(query)) _modelCard(context, model),
                ],
              ),
            if (widget.section == AiModelsSection.trial)
              _defaultParamsSection(context),
          ],
        ],
      ),
    );
  }

  String _priceLine(XboardAiModel model) {
    // Token prices read the synced rate （方案十）: panel CNY price
    // when present, else USD base x multiplier x USD/CNY.
    final pricing = _overview.pricing;
    final input = aiModelCnySidePrice(
      model.promptPriceCnyPer1m,
      model.promptPrice,
      pricing,
    );
    final output = aiModelCnySidePrice(
      model.completionPriceCnyPer1m,
      model.completionPrice,
      pricing,
    );
    return localizeZh(
      [
        if (input != null) '输入 ¥${input.toStringAsFixed(2)}/百万',
        if (output != null) '输出 ¥${output.toStringAsFixed(2)}/百万',
      ].join(' · '),
    );
  }

  Widget _modelCard(BuildContext context, XboardAiModel model) {
    final l10n = context.appLocalizations;
    final isDefault = _defaultModelId == model.id;
    final price = _priceLine(model);
    return DecorationListItem(
      isSelected: isDefault,
      leading: GlyphIcon(
        isDefault ? AppGlyphs.check : AppGlyphs.sparkle,
        color: isDefault ? context.colorScheme.primary : null,
      ),
      title: Text(model.name),
      subtitle: Text(
        [
          aiModelSubtitle(l10n, model),
          if (model.firstTokenMs != null)
            localizeZh(
              '首字 ${(model.firstTokenMs! / 1000).toStringAsFixed(1)}s'
              '${aiModelIsSlow(model) ? ' · 较慢' : ''}',
            ),
          if (price.isNotEmpty) price,
          if (isDefault) localizeZh('默认模型'),
        ].where((part) => part.isNotEmpty).join(' · '),
      ),
      trailing: widget.section == AiModelsSection.trial
          ? Text(l10n.aiGoChat)
          : isDefault
          ? Text(localizeZh('默认'))
          : null,
      onPressed: () => _pickTrialModel(context, model),
    );
  }

  void _pickTrialModel(BuildContext context, XboardAiModel model) {
    if (widget.section != AiModelsSection.trial) {
      unawaited(_setDefaultModel(model));
      return;
    }
    final balance = ref.read(xboardProvider).balanceCents;
    if (balance != null && balance <= 0) {
      dialogs.showBanner(localizeZh('余额为零，充值后可试用模型'));
      unawaited(BaseNavigator.push(context, const XboardBalanceView()));
      return;
    }
    widget.onGoChat(model.id);
  }

  Widget _defaultParamsSection(BuildContext context) {
    final l10n = context.appLocalizations;
    final base = aiBalancedModel(_overview.chatModels);
    final params =
        _defaultParams ??
        (base == null
            ? const AiChatParams()
            : AiChatParams.forPreset(
                AiChatPreset.balanced,
                base.defaultParams,
              ));
    Widget presetButton(AiChatPreset preset, String label) {
      return TonalButton(
        size: TonalButtonSize.bar,
        glyph: params.preset == preset ? AppGlyphs.checkCircle : null,
        label: label,
        onPressed: base == null
            ? null
            : () => _saveParams(
                AiChatParams.forPreset(preset, base.defaultParams),
              ),
      );
    }

    return generateSection(
      title: l10n.aiUserDefaultParams,
      items: [
        DecorationListItem(
          title: Text(l10n.aiUserDefaultParamsDesc),
          subtitle: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              presetButton(AiChatPreset.balanced, l10n.aiChatPresetBalanced),
              presetButton(AiChatPreset.creative, l10n.aiChatPresetCreative),
              presetButton(AiChatPreset.strict, l10n.aiChatPresetStrict),
              for (final step in [-0.1, 0.1])
                TonalButton(
                  size: TonalButtonSize.bar,
                  label:
                      '${l10n.aiChatTemperature} ${step > 0 ? '+' : ''}${step.toStringAsFixed(1)}',
                  onPressed: () => _saveParams(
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
                  onPressed: () => _saveParams(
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
                  onPressed: () => _saveParams(
                    params.copyWith(
                      preset: AiChatPreset.custom,
                      maxTokens: value,
                    ),
                  ),
                ),
              TonalButton(
                size: TonalButtonSize.bar,
                label: l10n.aiResetDefaults,
                onPressed: base == null
                    ? null
                    : () => _saveParams(
                        AiChatParams.forPreset(
                          AiChatPreset.balanced,
                          base.defaultParams,
                        ),
                      ),
              ),
            ],
          ),
        ),
        DecorationListItem(
          title: Text(
            '${l10n.aiChatTemperature} ${params.temperature.toStringAsFixed(2)} · '
            'top_p ${params.topP.toStringAsFixed(2)} · '
            '${l10n.aiChatMaxOutput} ${params.maxTokens > 0 ? params.maxTokens : (base?.defaultParams.maxOutputTokens ?? 0)}',
          ),
          trailing: Text(l10n.aiSave),
          onPressed: () {
            _saveParams(params);
            dialogs.showBanner(l10n.aiParamsSaved);
          },
        ),
        if (_defaultModelId != null)
          DecorationListItem(
            title: Text(l10n.aiChatDefaultModelHint),
            subtitle: Text(
              _overview.modelById(_defaultModelId)?.name ?? _defaultModelId!,
            ),
          ),
      ],
    );
  }

  /// New keys need a positive balance (v0.2.2 balance rule); a known
  /// zero balance goes to recharge instead of the form. Unknown
  /// balance (not loaded yet) does not block.
  void _onNewKey(BuildContext context) {
    final balance = ref.read(xboardProvider).balanceCents;
    if (balance != null && balance <= 0) {
      dialogs.showBanner(localizeZh('余额为零，充值后可新增密钥'));
      unawaited(BaseNavigator.push(context, const XboardBalanceView()));
      return;
    }
    unawaited(_showKeyForm(context));
  }

  Future<void> _testKey(XboardAiKey key) async {
    final l10n = context.appLocalizations;
    try {
      final ok = await ref
          .read(xboardProvider.notifier)
          .testAiKey(baseUrl: _overview.aiBaseUrl, secret: key.secret);
      if (!mounted) return;
      dialogs.showBanner(
        ok ? l10n.aiKeyTestOk : l10n.aiKeyTestFailed,
        level: ok ? BannerLevel.info : BannerLevel.warning,
      );
    } catch (e) {
      if (!mounted) return;
      dialogs.showBanner(
        userFacingErrorMessage(e, l10n),
        level: BannerLevel.warning,
      );
    }
  }

  Future<void> _confirmDeleteKey(int id) async {
    final confirmed = await dialogs.showMessage(
      title: context.appLocalizations.aiKeyDelete,
      message: TextSpan(text: context.appLocalizations.aiKeyDeleteConfirm),
    );
    if (confirmed != true || !mounted) return;
    _keyAction(() => ref.read(xboardProvider.notifier).deleteAiKey(id));
  }

  void _keyAction(Future<void> Function() run) {
    unawaited(
      globalState.safeRun(
        run,
        silence: false,
        title: context.appLocalizations.aiKeyManagement,
      ),
    );
  }

  String _allowedModelsLabel(List<String> ids) {
    if (ids.isEmpty) return localizeZh('全部模型');
    return ids.map((id) => _overview.modelById(id)?.name ?? id).join('、');
  }

  /// Key management (plan3 item 9), at the top of AI模型配置: Base URL
  /// and the default model stay in this section, the one-click config
  /// block is gone. Keys are shown in full whenever the panel returns
  /// them, with no 已停用/已用 status annotations in the list.
  Widget _keysSection(BuildContext context) {
    final l10n = context.appLocalizations;
    final defaultModel = _overview.modelById(_defaultModelId) ?? _cheapest;
    return generateSection(
      title: l10n.aiKeyManagement,
      items: [
        DecorationListItem(
          title: Text(l10n.aiBaseUrl),
          subtitle: Text(_overview.aiBaseUrl),
          trailing: Text(localizeZh('复制')),
          onPressed: () => unawaited(dialogs.copy(_overview.aiBaseUrl)),
        ),
        DecorationListItem(
          leading: const GlyphIcon(AppGlyphs.check),
          title: Text(localizeZh('默认模型')),
          subtitle: Text(
            defaultModel == null
                ? localizeZh('暂无可用模型')
                : [
                    defaultModel.name,
                    if (_priceLine(defaultModel).isNotEmpty)
                      _priceLine(defaultModel),
                    _manualDefault ? localizeZh('手工指定') : localizeZh('最便宜自动默认'),
                  ].join(' · '),
          ),
          trailing: Text(localizeZh('选择')),
          onPressed: () => _showDefaultModelPicker(context),
        ),
        if (_manualDefault)
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.refresh),
            title: Text(localizeZh('恢复最便宜')),
            subtitle: _cheapest == null
                ? null
                : Text('${localizeZh('回到最便宜模型：')}${_cheapest!.name}'),
            onPressed: () => unawaited(_restoreCheapestDefault()),
          ),
        DecorationListItem(
          leading: const GlyphIcon(AppGlyphs.add),
          title: Text(localizeZh('新增密钥')),
          onPressed: () => _onNewKey(context),
        ),
        if (_keys.isEmpty) DecorationListItem(title: Text(l10n.aiKeysEmpty)),
        for (final key in _keys) _keyRow(context, key),
      ],
    );
  }

  Widget _keyRow(BuildContext context, XboardAiKey key) {
    final secret = key.secret.isNotEmpty ? key.secret : key.keyPrefix;
    return DecorationListItem(
      leading: const GlyphIcon(AppGlyphs.key),
      title: Text(key.name.isEmpty ? secret : key.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              if (secret.isNotEmpty) secret,
              '${localizeZh('可用模型：')}${_allowedModelsLabel(key.allowedModels)}',
              if (key.createdAt > 0)
                '${localizeZh('创建于 ')}${DateTime.fromMillisecondsSinceEpoch(key.createdAt * 1000).show}',
              if (key.secret.isEmpty) localizeZh('完整密钥待服务端返回'),
            ].join('\n'),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            children: [
              TonalButton(
                size: TonalButtonSize.bar,
                glyph: AppGlyphs.copy,
                label: localizeZh('复制'),
                onPressed: secret.isEmpty
                    ? null
                    : () => unawaited(dialogs.copy(secret)),
              ),
              TonalButton(
                size: TonalButtonSize.bar,
                label: localizeZh('测试'),
                onPressed: key.secret.isEmpty
                    ? null
                    : () => unawaited(_testKey(key)),
              ),
              TonalButton(
                size: TonalButtonSize.bar,
                label: key.enabled ? localizeZh('停用') : localizeZh('启用'),
                onPressed: () => _keyAction(
                  () => ref
                      .read(xboardProvider.notifier)
                      .setAiKeyEnabled(key.id, !key.enabled),
                ),
              ),
              TonalButton(
                size: TonalButtonSize.bar,
                label: localizeZh('编辑'),
                onPressed: () => unawaited(_showKeyForm(context, editing: key)),
              ),
              TonalButton(
                size: TonalButtonSize.bar,
                glyph: AppGlyphs.delete,
                label: localizeZh('删除'),
                onPressed: () => unawaited(_confirmDeleteKey(key.id)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Default-model picker （方案十）: the same three categories as
  /// the chat selector — 顶级 5 / 开源 2 / 免费 3 — unit prices
  /// shown, current default checked.
  void _showDefaultModelPicker(BuildContext context) {
    final board = aiCategorizedModels(_overview);
    showNestedSheet<void>(
      context,
      builder: (sheetContext) => _smallerText(
        sheetContext,
        ListView(
          shrinkWrap: true,
          padding: sheetContext.listInsets.page().copyWith(top: 12, bottom: 20),
          children: [
            for (final (title, models) in [
              (
                localizeZh(aiModelGroupTitle('顶级模型', board.top.length)),
                board.top,
              ),
              (
                localizeZh(aiModelGroupTitle('开源模型', board.open.length)),
                board.open,
              ),
              (
                localizeZh(aiModelGroupTitle('免费模型', board.free.length)),
                board.free,
              ),
            ])
              generateSection(
                title: title,
                items: [
                  for (final model in models)
                    DecorationListItem(
                      isSelected: _defaultModelId == model.id,
                      leading: GlyphIcon(
                        _defaultModelId == model.id
                            ? AppGlyphs.check
                            : AppGlyphs.sparkle,
                      ),
                      title: Text(model.name),
                      subtitle: Text(
                        [
                          if (model.company.isNotEmpty) model.company,
                          if (_priceLine(model).isNotEmpty) _priceLine(model),
                        ].join(' · '),
                      ),
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        unawaited(_setDefaultModel(model));
                      },
                    ),
                ],
              ),
            generateSection(
              items: [
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.refresh),
                  title: Text(localizeZh('恢复最便宜')),
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    unawaited(_restoreCheapestDefault());
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Add/edit key form: app name auto-filled BH-xxx (editable), allowed
  /// models behind a dropdown field, never tiled out.
  Future<void> _showKeyForm(
    BuildContext context, {
    XboardAiKey? editing,
  }) async {
    final nameController = TextEditingController(
      text:
          editing?.name ??
          nextBhKeyName([
            for (final key in _overview.keys) key.name,
            for (final key in ref.read(xboardProvider).aiKeys) key.name,
          ]),
    );
    final subquotaController = TextEditingController();
    final expiryController = TextEditingController();
    var allowed = [...?editing?.allowedModels];
    var saving = false;
    await showNestedSheet<void>(
      context,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          Future<void> save() async {
            final name = nameController.text.trim();
            if (name.isEmpty || saving) return;
            final subquota = parseAiKeySubquota(subquotaController.text);
            final expiry = parseAiKeyExpiryDays(expiryController.text);
            if (editing == null && (subquota.invalid || expiry.invalid)) {
              dialogs.showBanner(
                localizeZh(subquota.invalid ? '子额度无效' : '有效期天数无效'),
                level: BannerLevel.warning,
              );
              return;
            }
            setSheetState(() => saving = true);
            try {
              final notifier = ref.read(xboardProvider.notifier);
              if (editing == null) {
                await notifier.createAiKey(
                  name: name,
                  monthlySubquotaCents: subquota.cents,
                  allowedModels: allowed,
                  expiresAt: expiry.days == null
                      ? null
                      : DateTime.now()
                                .add(Duration(days: expiry.days!))
                                .millisecondsSinceEpoch ~/
                            1000,
                );
              } else {
                await notifier.updateAiKey(
                  editing.id,
                  name: name,
                  allowedModels: allowed,
                );
              }
              if (sheetContext.mounted) Navigator.of(sheetContext).pop();
              dialogs.showBanner(
                localizeZh(editing == null ? '密钥已新增' : '密钥已保存'),
              );
            } catch (e) {
              if (sheetContext.mounted) {
                await dialogs.showAlert(
                  title: sheetContext.appLocalizations.tip,
                  message: TextSpan(
                    text: userFacingErrorMessage(
                      e,
                      sheetContext.appLocalizations,
                    ),
                  ),
                );
              }
            } finally {
              if (sheetContext.mounted) {
                setSheetState(() => saving = false);
              }
            }
          }

          return _smallerText(
            sheetContext,
            ListView(
              shrinkWrap: true,
              padding: sheetContext.listInsets.page().copyWith(
                top: 12,
                bottom: 20,
              ),
              children: [
                generateSection(
                  title: localizeZh(editing == null ? '新增密钥' : '编辑密钥'),
                  items: [
                    FormRow(
                      title: localizeZh('应用名称'),
                      trailing: FormRowTextField(
                        controller: nameController,
                        hintText: 'BH-001',
                        autocorrect: false,
                      ),
                    ),
                    DecorationListItem(
                      title: Text(localizeZh('可用模型')),
                      subtitle: Text(_allowedModelsLabel(allowed)),
                      trailing: const GlyphIcon(AppGlyphs.chevronDown),
                      onPressed: () => _showAllowedModelsPicker(
                        sheetContext,
                        allowed,
                        (value) => setSheetState(() => allowed = value),
                      ),
                    ),
                    if (editing == null) ...[
                      FormRow(
                        title: localizeZh('月子额度（元，可选）'),
                        trailing: FormRowTextField(
                          controller: subquotaController,
                          hintText: localizeZh('不限'),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.]'),
                            ),
                          ],
                        ),
                      ),
                      FormRow(
                        title: localizeZh('有效期天数（可选）'),
                        trailing: FormRowTextField(
                          controller: expiryController,
                          hintText: localizeZh('永久'),
                          keyboardType: const TextInputType.numberWithOptions(),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[0-9]')),
                          ],
                        ),
                      ),
                    ],
                    DecorationListItem(
                      leading: const GlyphIcon(AppGlyphs.check),
                      title: Text(localizeZh(editing == null ? '新增密钥' : '保存')),
                      onPressed: saving ? null : () => unawaited(save()),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
    nameController.dispose();
    subquotaController.dispose();
    expiryController.dispose();
  }

  /// Allowed-models dropdown menu: 全部模型 or specific models, checked
  /// rows, applied on close.
  void _showAllowedModelsPicker(
    BuildContext context,
    List<String> current,
    ValueChanged<List<String>> onChanged,
  ) {
    var selected = {...current};
    showNestedSheet<void>(
      context,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => _smallerText(
          sheetContext,
          ListView(
            shrinkWrap: true,
            padding: sheetContext.listInsets.page().copyWith(
              top: 12,
              bottom: 20,
            ),
            children: [
              generateSection(
                title: localizeZh('可用模型'),
                items: [
                  DecorationListItem(
                    isSelected: selected.isEmpty,
                    leading: GlyphIcon(
                      selected.isEmpty ? AppGlyphs.check : AppGlyphs.sparkle,
                    ),
                    title: Text(localizeZh('全部模型')),
                    onPressed: () => setSheetState(() => selected = {}),
                  ),
                  for (final model in _overview.chatModels)
                    DecorationListItem(
                      isSelected: selected.contains(model.id),
                      leading: GlyphIcon(
                        selected.contains(model.id)
                            ? AppGlyphs.check
                            : AppGlyphs.sparkle,
                      ),
                      title: Text(model.name),
                      subtitle: _priceLine(model).isEmpty
                          ? null
                          : Text(_priceLine(model)),
                      onPressed: () => setSheetState(() {
                        if (selected.contains(model.id)) {
                          selected.remove(model.id);
                        } else {
                          selected.add(model.id);
                        }
                      }),
                    ),
                  DecorationListItem(
                    leading: const GlyphIcon(AppGlyphs.check),
                    title: Text(localizeZh('确定')),
                    onPressed: () {
                      onChanged(selected.toList());
                      Navigator.of(sheetContext).pop();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sub-quota input: blank means unlimited, anything else must be a
/// positive amount; garbage is an error, never silently unlimited.
({int? cents, bool invalid}) parseAiKeySubquota(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return (cents: null, invalid: false);
  final yuan = double.tryParse(text);
  if (yuan == null || !yuan.isFinite || yuan <= 0) {
    return (cents: null, invalid: true);
  }
  return (cents: (yuan * 100).round(), invalid: false);
}

/// Expiry input: blank means no expiry, otherwise 1..3650 days.
({int? days, bool invalid}) parseAiKeyExpiryDays(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return (days: null, invalid: false);
  final days = int.tryParse(text);
  if (days == null || days <= 0 || days > 3650) {
    return (days: null, invalid: true);
  }
  return (days: days, invalid: false);
}

const aiOneClickTemplates = [
  'Cherry Studio',
  'Cursor',
  'Cline',
  'Continue',
  'Dify',
  'OpenWebUI',
  'OpenAI Compatible / Env',
];

String aiOneClickConfig(
  String template, {
  required String baseUrl,
  required String apiKey,
  required String model,
}) {
  return switch (template) {
    'Cherry Studio' =>
      '{\n'
          '  "name": "BestHubs",\n'
          '  "type": "openai",\n'
          '  "apiKey": "$apiKey",\n'
          '  "apiHost": "$baseUrl",\n'
          '  "models": ["$model"]\n'
          '}',
    'Cursor' =>
      'OpenAI API Key: $apiKey\n'
          'Override OpenAI Base URL: $baseUrl\n'
          'Model: $model',
    'Cline' =>
      'API Provider: OpenAI Compatible\n'
          'Base URL: $baseUrl\n'
          'API Key: $apiKey\n'
          'Model ID: $model',
    'Continue' =>
      'models:\n'
          '  - name: BestHubs\n'
          '    provider: openai\n'
          '    model: $model\n'
          '    apiBase: $baseUrl\n'
          '    apiKey: $apiKey',
    'Dify' =>
      'Provider: OpenAI-API-compatible\n'
          'API Key: $apiKey\n'
          'API endpoint URL: $baseUrl\n'
          'Model name: $model',
    'OpenWebUI' =>
      'OPENAI_API_BASE_URL=$baseUrl\n'
          'OPENAI_API_KEY=$apiKey\n'
          'Model: $model',
    _ =>
      'OPENAI_BASE_URL=$baseUrl\n'
          'OPENAI_API_KEY=$apiKey\n'
          'OPENAI_MODEL=$model',
  };
}
