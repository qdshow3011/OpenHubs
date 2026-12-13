import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/features/form/form.dart';
import 'package:shtong/features/quick_connect/scene_model.dart';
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

/// Model page: seven-company featured cards with the three setup
/// methods and a parameter table per model, the user's default
/// parameters, and the virtual-key + one-click config sections below.
/// In trial mode tapping a model auto-configures the chat and returns
/// to it; the parameter table stays one tap away on the info button.
class AiModelsTab extends ConsumerStatefulWidget {
  const AiModelsTab({
    super.key,
    required this.overview,
    required this.onGoChat,
    this.subscribe,
    this.section = AiModelsSection.all,
  });

  final XboardAiOverview overview;
  final XboardSubscribe? subscribe;
  final void Function(String modelId) onGoChat;
  final AiModelsSection section;

  @override
  ConsumerState<AiModelsTab> createState() => _AiModelsTabState();
}

class _AiModelsTabState extends ConsumerState<AiModelsTab> {
  final _store = AiChatStore();
  late final TextEditingController _searchController;
  late final TextEditingController _keyNameController;
  late final TextEditingController _subquotaController;
  late final TextEditingController _keyExpiryController;
  final _allowedModelIds = <String>{};
  String? _defaultModelId;
  AiChatParams? _defaultParams;
  XboardAiCreatedKey? _createdKey;
  String? _keyTestResult;
  var _creating = false;
  var _testingKey = false;
  var _secretVisible = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _keyNameController = TextEditingController();
    _subquotaController = TextEditingController();
    _keyExpiryController = TextEditingController();
    unawaited(_loadDefaults());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _keyNameController.dispose();
    _subquotaController.dispose();
    _keyExpiryController.dispose();
    super.dispose();
  }

  Future<void> _loadDefaults() async {
    final model = await _store.loadDefaultModel();
    final params = await _store.loadDefaultParams();
    if (!mounted) return;
    setState(() {
      _defaultModelId = model;
      _defaultParams = params;
    });
  }

  XboardAiOverview get _overview => widget.overview;

  String get _apiKeyOrPlaceholder => _createdKey?.secret ?? '<your-api-key>';

  Future<void> _setDefaultModel(XboardAiModel model) async {
    await _store.saveDefaultModel(model.id);
    if (!mounted) return;
    setState(() => _defaultModelId = model.id);
    dialogs.showBanner(context.appLocalizations.aiDefaultModelSet(model.name));
  }

  void _saveParams(AiChatParams params) {
    setState(() => _defaultParams = params);
    unawaited(_store.saveDefaultParams(params));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final query = _searchController.text.trim();
    return ListView(
      padding: context.listInsets.page().copyWith(
        top: context.sectionsTopPadding,
        bottom: 20 + context.bottomInset,
      ),
      children: [
        if (widget.subscribe != null && widget.subscribe!.transferEnable > 0)
          generateSection(
            title: l10n.aiQuota,
            items: [
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.vpn),
                title: Text(l10n.aiVpnTraffic),
                subtitle: SubscriptionInfoView(
                  subscriptionInfo: widget.subscribe!.subscriptionInfo,
                ),
              ),
              if (_overview.entitlement case final entitlement?)
                DecorationListItem(
                  title: Text(
                    '${l10n.aiUsed} ${formatCnyCents(entitlement.usedCents)}'
                    '${entitlement.reservedCents > 0 ? ' · ${l10n.aiReserved} ${formatCnyCents(entitlement.reservedCents)}' : ''}'
                    '${entitlement.extraQuotaCents > 0 ? ' · ${l10n.aiExtraQuota} ${formatCnyCents(entitlement.extraQuotaCents)}' : ''}',
                  ),
                  subtitle: Text(
                    [
                      if (entitlement.keyLimit > 0)
                        '${l10n.aiKeyLimit} ${_overview.keys.length} / ${entitlement.keyLimit}',
                      if (entitlement.concurrency > 0)
                        '${l10n.aiConcurrency} ${entitlement.concurrency}',
                      if (entitlement.expireDate != null)
                        '${l10n.aiExpires} ${entitlement.expireDate!.show}',
                    ].join(' · '),
                  ),
                ),
            ],
          ),
        if (widget.section != AiModelsSection.access) ...[
          generateSection(
            items: [DecorationListItem(title: Text(l10n.aiSetModelTrialDesc))],
          ),
          generateSection(
            title: l10n.aiFeaturedModels,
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
            for (final (title, rows) in [
              ('闭源精选', aiTrialBoardOf(_overview).closed),
              ('开源精选', aiTrialBoardOf(_overview).open),
            ])
              generateSection(
                title: title,
                items: [
                  if (rows.isEmpty)
                    DecorationListItem(title: Text(l10n.aiModelFeaturedEmpty)),
                  for (final row in rows) _trialCard(context, row),
                ],
              ),
          ] else
            generateSection(
              title: l10n.aiAllModels,
              items: [
                if (_overview.chatModels.where((m) => m.matches(query)).isEmpty)
                  DecorationListItem(title: Text(l10n.aiModelsEmpty)),
                for (final model in _overview.chatModels)
                  if (model.matches(query)) _modelCard(context, model),
              ],
            ),
          _defaultParamsSection(context),
        ],
        if (widget.section != AiModelsSection.trial) ...[
          _keysSection(context),
          _oneClickSection(context),
        ],
      ],
    );
  }

  Widget _modelCard(BuildContext context, XboardAiModel model) {
    final l10n = context.appLocalizations;
    final isDefault = _defaultModelId == model.id;
    return DecorationListItem(
      leading: GlyphIcon(isDefault ? AppGlyphs.checkCircle : AppGlyphs.sparkle),
      title: Text(model.name),
      subtitle: Text(
        [
          aiModelSubtitle(l10n, model),
          if (isDefault) l10n.aiIsDefaultModel,
        ].join(' · '),
      ),
      trailing: widget.section == AiModelsSection.trial
          ? TonalButton(
              size: TonalButtonSize.bar,
              glyph: AppGlyphs.info,
              label: l10n.aiParamTable,
              onPressed: () => unawaited(_showModelDetail(model)),
            )
          : Text(l10n.aiGoChat),
      onPressed: widget.section == AiModelsSection.trial
          ? () => widget.onGoChat(model.id)
          : () => unawaited(_showModelDetail(model)),
    );
  }

  Widget _trialCard(BuildContext context, AiTrialRow row) {
    final model = row.model;
    final price = [
      if (model.promptPriceCnyPer1m != null)
        '输入 ¥${model.promptPriceCnyPer1m!.toStringAsFixed(2)}/百万',
      if (model.completionPriceCnyPer1m != null)
        '输出 ¥${model.completionPriceCnyPer1m!.toStringAsFixed(2)}/百万',
    ].join(' · ');
    return DecorationListItem(
      leading: GlyphIcon(
        _defaultModelId == model.id ? AppGlyphs.checkCircle : AppGlyphs.sparkle,
      ),
      title: Text(model.name),
      subtitle: Text(
        [
          if (row.vendor.isNotEmpty) row.vendor,
          if (row.index != null)
            '智能指数 ${row.index! == row.index!.roundToDouble() ? row.index!.toInt() : row.index}',
          if (model.tagline.isNotEmpty) model.tagline,
          if (price.isNotEmpty) price,
        ].join(' · '),
      ),
      trailing: widget.section == AiModelsSection.trial
          ? TonalButton(
              size: TonalButtonSize.bar,
              glyph: AppGlyphs.info,
              label: context.appLocalizations.aiParamTable,
              onPressed: () => unawaited(_showModelDetail(model)),
            )
          : Text(context.appLocalizations.aiGoChat),
      onPressed: () => _pickTrialModel(context, model),
    );
  }

  void _pickTrialModel(BuildContext context, XboardAiModel model) {
    final balance = ref.read(xboardProvider).balanceCents;
    if (balance != null && balance <= 0) {
      dialogs.showBanner('余额为零，充值后可试用模型');
      unawaited(BaseNavigator.push(context, const XboardBalanceView()));
      return;
    }
    if (widget.section == AiModelsSection.trial) {
      widget.onGoChat(model.id);
    } else {
      unawaited(_showModelDetail(model));
    }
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

  String _priceText(XboardAiModel model) {
    final l10n = context.appLocalizations;
    final input = model.promptPriceCnyPer1m;
    final output = model.completionPriceCnyPer1m;
    if (input != null && output != null) {
      if (input <= 0 && output <= 0) return l10n.aiModelDetailFree;
      return l10n.aiModelPriceCny(
        input.toStringAsFixed(2),
        output.toStringAsFixed(2),
      );
    }
    final prompt = model.promptPrice;
    final completion = model.completionPrice;
    if (prompt == null && completion == null) {
      return l10n.aiModelDetailNoPrice;
    }
    if ((prompt ?? 0) <= 0 && (completion ?? 0) <= 0) {
      return l10n.aiModelDetailFree;
    }
    String perMillion(double? price) =>
        price == null ? '-' : '\$${(price * 1000000).toStringAsFixed(2)}';
    return '${l10n.aiModelDetailInput} ${perMillion(prompt)} '
        '${l10n.aiModelDetailPerMillion}, '
        '${l10n.aiModelDetailOutput} ${perMillion(completion)} '
        '${l10n.aiModelDetailPerMillion} '
        '(${l10n.aiModelDetailUpstreamPrice})';
  }

  String _curlExample(XboardAiModel model) {
    final base = _overview.aiBaseUrl.replaceAll(RegExp(r'/$'), '');
    final params =
        _defaultParams ??
        AiChatParams.forPreset(AiChatPreset.balanced, model.defaultParams);
    final maxTokens = params.maxTokens > 0
        ? params.maxTokens
        : model.defaultParams.maxOutputTokens;
    return 'curl $base/chat/completions \\\n'
        '  -H "Authorization: Bearer $_apiKeyOrPlaceholder" \\\n'
        '  -H "Content-Type: application/json" \\\n'
        '  -d \'{\n'
        '    "model": "${model.id}",\n'
        '    "messages": [{"role": "user", "content": "Hello"}],\n'
        '    "temperature": ${params.temperature},\n'
        '    "top_p": ${params.topP},\n'
        '    "max_tokens": $maxTokens\n'
        '  }\'';
  }

  /// Plain-text model note kept for copy/paste sharing: identity, price,
  /// parameters and the three setup methods in one block.
  String modelDetailText(XboardAiModel model) {
    final l10n = context.appLocalizations;
    final chatModels = _overview.chatModels;
    final rank = chatModels.indexWhere((item) => item.id == model.id) + 1;
    final entitlement = _overview.entitlement;
    final lines = <String>[
      '${l10n.aiModelDetailModel}: ${model.name} (${model.id})',
      '${l10n.aiModelDetailProvider}: ${model.company.isEmpty ? model.provider : model.company}',
      if (model.tagline.isNotEmpty) model.tagline,
      if (model.aliases.isNotEmpty)
        l10n.aiModelAliases(model.aliases.map(aliasLabel).join('、')),
      '${l10n.aiModelDetailRank}: $rank / ${chatModels.length}',
      '${l10n.aiModelDetailTier}: ${model.priceTier.isEmpty ? l10n.aiModelDetailNoPrice : aiPriceTierLabel(l10n, model.priceTier)}',
      '${l10n.aiModelDetailPrice}: ${_priceText(model)}',
      if (model.contextLength > 0)
        '${l10n.aiModelDetailContext}: ${model.contextLength}',
      if (model.maxOutputTokens > 0)
        '${l10n.aiModelMaxOutput}: ${model.maxOutputTokens}',
      if (model.capabilities.isNotEmpty)
        '${l10n.aiModelDetailCapabilities}: ${model.capabilities.map((c) => aiCapabilityLabel(l10n, c)).join(' · ')}',
      '${l10n.aiChatTemperature}: ${model.defaultParams.temperature} · top_p: ${model.defaultParams.topP}',
      if (entitlement != null &&
          (entitlement.concurrency > 0 || entitlement.rpm > 0))
        '${l10n.aiParamConcurrency}: ${entitlement.concurrency} / ${entitlement.rpm}',
      '${l10n.aiParamBilling}: ${l10n.aiParamBillingDesc}',
      '',
      '${l10n.aiModelDetailUsage}:',
      '1. ${l10n.aiUseInChat}: ${l10n.aiUseInChatDesc}',
      '2. ${l10n.aiUseThirdParty}: ${l10n.aiUseThirdPartyDesc}',
      '${l10n.aiBaseUrl}: ${_overview.aiBaseUrl}',
      '${l10n.aiModel}: ${model.id}',
      '3. ${l10n.aiUseApi}: ${l10n.aiUseApiDesc}',
      _curlExample(model),
    ];
    return lines.join('\n');
  }

  Future<void> _showModelDetail(XboardAiModel model) async {
    final l10n = context.appLocalizations;
    final entitlement = _overview.entitlement;
    const endpoints = [
      'chat/completions',
      'responses',
      'messages',
      'embeddings',
    ];
    await dialogs.showCommonDialog<void>(
      child: Builder(
        builder: (dialogContext) {
          Widget copyRow(String title, String text, {String? subtitle}) {
            return DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.copy),
              title: Text(title),
              subtitle: subtitle == null ? null : Text(subtitle),
              trailing: Text(l10n.aiCopyText),
              onPressed: () => unawaited(dialogs.copy(text)),
            );
          }

          return AlertDialog(
            title: model.name,
            actions: [
              TextButton(
                onPressed: () =>
                    unawaited(dialogs.copy(modelDetailText(model))),
                child: Text(l10n.aiModelDetailCopy),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.close),
              ),
            ],
            child: SizedBox(
              width: 640,
              child: ListView(
                shrinkWrap: true,
                children: [
                  generateSection(
                    title: l10n.aiParamTable,
                    items: [
                      DecorationListItem(
                        title: Text(model.id),
                        subtitle: Text(
                          '${aiModelSubtitle(l10n, model)}\n'
                          '${l10n.aiModelDetailRank}: '
                          '${_overview.chatModels.indexWhere((item) => item.id == model.id) + 1}'
                          ' / ${_overview.chatModels.length}',
                        ),
                      ),
                      DecorationListItem(
                        title: Text(l10n.aiModelDetailPrice),
                        subtitle: Text(_priceText(model)),
                      ),
                      if (model.contextLength > 0)
                        DecorationListItem(
                          title: Text(l10n.aiModelDetailContext),
                          trailing: Text(
                            '${model.contextLength} '
                            '(${aiFormatTokens(model.contextLength)})',
                          ),
                        ),
                      if (model.maxOutputTokens > 0)
                        DecorationListItem(
                          title: Text(l10n.aiModelMaxOutput),
                          trailing: Text(model.maxOutputTokens.toString()),
                        ),
                      if (model.capabilities.isNotEmpty)
                        DecorationListItem(
                          title: Text(l10n.aiModelDetailCapabilities),
                          subtitle: Text(
                            model.capabilities
                                .map((c) => aiCapabilityLabel(l10n, c))
                                .join(' · '),
                          ),
                        ),
                      DecorationListItem(
                        title: Text(l10n.aiUserDefaultParams),
                        subtitle: Text(
                          '${l10n.aiChatTemperature} '
                          '${model.defaultParams.temperature} · '
                          'top_p ${model.defaultParams.topP} · '
                          '${l10n.aiChatMaxOutput} '
                          '${model.defaultParams.maxOutputTokens}\n'
                          '${l10n.aiParamRange}: '
                          '${l10n.aiChatTemperature} 0–2 · top_p 0–1 · '
                          '${l10n.aiChatMaxOutput} ≤ ${model.maxOutputTokens}',
                        ),
                      ),
                      if (entitlement != null &&
                          (entitlement.concurrency > 0 || entitlement.rpm > 0))
                        DecorationListItem(
                          title: Text(l10n.aiParamConcurrency),
                          trailing: Text(
                            '${entitlement.concurrency} / ${entitlement.rpm}',
                          ),
                        ),
                      DecorationListItem(
                        title: Text(l10n.aiParamBilling),
                        subtitle: Text(l10n.aiParamBillingDesc),
                      ),
                    ],
                  ),
                  generateSection(
                    title: l10n.aiUseInChat,
                    items: [
                      DecorationListItem(
                        title: Text(l10n.aiUseInChatDesc),
                        trailing: Text(l10n.aiGoChat),
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                          widget.onGoChat(model.id);
                        },
                      ),
                      DecorationListItem(
                        leading: GlyphIcon(
                          _defaultModelId == model.id
                              ? AppGlyphs.checkCircle
                              : AppGlyphs.star,
                        ),
                        title: Text(
                          _defaultModelId == model.id
                              ? l10n.aiIsDefaultModel
                              : l10n.aiSetDefaultModel,
                        ),
                        onPressed: () => unawaited(_setDefaultModel(model)),
                      ),
                    ],
                  ),
                  generateSection(
                    title: l10n.aiUseThirdParty,
                    items: [
                      DecorationListItem(
                        title: Text(l10n.aiUseThirdPartyDesc),
                        subtitle: Text(l10n.aiKeyEntryHint),
                      ),
                      copyRow(
                        l10n.aiBaseUrl,
                        _overview.aiBaseUrl,
                        subtitle: _overview.aiBaseUrl,
                      ),
                      copyRow(l10n.aiModel, model.id, subtitle: model.id),
                      for (final template in aiOneClickTemplates)
                        copyRow(
                          template,
                          aiOneClickConfig(
                            template,
                            baseUrl: _overview.aiBaseUrl,
                            apiKey: _apiKeyOrPlaceholder,
                            model: model.id,
                          ),
                        ),
                    ],
                  ),
                  generateSection(
                    title: l10n.aiUseApi,
                    items: [
                      for (final endpoint in endpoints)
                        DecorationListItem(
                          leading: GlyphIcon(
                            model.endpoints.contains(endpoint)
                                ? AppGlyphs.checkCircle
                                : AppGlyphs.block,
                          ),
                          title: Text(
                            '${_overview.aiBaseUrl.replaceAll(RegExp(r'/$'), '')}/$endpoint',
                          ),
                          trailing: Text(
                            model.endpoints.contains(endpoint)
                                ? l10n.aiEndpointSupported
                                : l10n.aiEndpointUnsupported,
                          ),
                        ),
                      copyRow(
                        l10n.aiCurlExample,
                        _curlExample(model),
                        subtitle: _curlExample(model),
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

  Future<void> _createKey() async {
    final name = _keyNameController.text.trim();
    if (name.isEmpty || _creating) return;
    final subquota = parseAiKeySubquota(_subquotaController.text);
    final expiry = parseAiKeyExpiryDays(_keyExpiryController.text);
    if (subquota.invalid || expiry.invalid) {
      dialogs.showBanner(
        subquota.invalid
            ? context.appLocalizations.aiKeySubquotaInvalid
            : context.appLocalizations.aiKeyExpiryInvalid,
        level: BannerLevel.warning,
      );
      return;
    }
    setState(() => _creating = true);
    try {
      final created = await ref
          .read(xboardProvider.notifier)
          .createAiKey(
            name: name,
            monthlySubquotaCents: subquota.cents,
            allowedModels: _allowedModelIds.toList(),
            expiresAt: expiry.days == null
                ? null
                : DateTime.now()
                          .add(Duration(days: expiry.days!))
                          .millisecondsSinceEpoch ~/
                      1000,
          );
      if (!mounted) return;
      setState(() {
        _createdKey = created;
        _keyTestResult = null;
        _keyNameController.clear();
        _subquotaController.clear();
        _keyExpiryController.clear();
        _allowedModelIds.clear();
      });
    } catch (e) {
      if (mounted) {
        await dialogs.showAlert(
          title: context.appLocalizations.tip,
          message: TextSpan(
            text: userFacingErrorMessage(e, context.appLocalizations),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _testKey() async {
    final secret = _createdKey?.secret;
    if (secret == null || secret.isEmpty || _testingKey) return;
    setState(() {
      _testingKey = true;
      _keyTestResult = null;
    });
    try {
      final ok = await ref
          .read(xboardProvider.notifier)
          .testAiKey(baseUrl: _overview.aiBaseUrl, secret: secret);
      if (!mounted) return;
      setState(
        () => _keyTestResult = ok
            ? context.appLocalizations.aiKeyTestOk
            : context.appLocalizations.aiKeyTestFailed,
      );
    } catch (e) {
      if (mounted) {
        setState(
          () => _keyTestResult = userFacingErrorMessage(
            e,
            context.appLocalizations,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _testingKey = false);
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
        title: context.appLocalizations.aiConnectApps,
      ),
    );
  }

  Widget _keysSection(BuildContext context) {
    final l10n = context.appLocalizations;
    final created = _createdKey;
    final model =
        aiBalancedModel(_overview.chatModels)?.id ??
        _overview.chatModels.firstOrNull?.id ??
        '';
    final config = created == null
        ? ''
        : '${l10n.aiBaseUrl}: ${_overview.aiBaseUrl}\n'
              '${l10n.aiApiKey}: ${created.secret}\n'
              '${l10n.aiModel}: $model';
    return generateSection(
      title: l10n.aiConnectApps,
      items: [
        FormRow(
          title: l10n.aiKeyName,
          trailing: FormRowTextField(
            controller: _keyNameController,
            hintText: l10n.aiKeyNameHint,
            autocorrect: false,
          ),
        ),
        FormRow(
          title: l10n.aiKeySubquota,
          trailing: FormRowTextField(
            controller: _subquotaController,
            hintText: l10n.optional,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
          ),
        ),
        FormRow(
          title: l10n.aiKeyExpiresDays,
          trailing: FormRowTextField(
            controller: _keyExpiryController,
            hintText: l10n.optional,
            keyboardType: const TextInputType.numberWithOptions(),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9]')),
            ],
          ),
        ),
        DecorationListItem(
          title: Text(l10n.aiKeyAllowedModels),
          subtitle: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final item in _overview.chatModels)
                TonalButton(
                  size: TonalButtonSize.bar,
                  glyph: _allowedModelIds.contains(item.id)
                      ? AppGlyphs.checkCircle
                      : null,
                  label: item.name,
                  onPressed: () => setState(() {
                    if (_allowedModelIds.contains(item.id)) {
                      _allowedModelIds.remove(item.id);
                    } else {
                      _allowedModelIds.add(item.id);
                    }
                  }),
                ),
            ],
          ),
        ),
        DecorationListItem(
          leading: const GlyphIcon(AppGlyphs.add),
          title: Text(l10n.aiNewKey),
          onPressed: _overview.hasEntitlement && !_creating
              ? () => unawaited(_createKey())
              : null,
        ),
        if (created != null) ...[
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.warning),
            title: Text(l10n.aiKeyCreatedOnce),
          ),
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.status),
            title: Text(l10n.aiKeyTest),
            subtitle: _keyTestResult == null ? null : Text(_keyTestResult!),
            onPressed: _testingKey ? null : () => unawaited(_testKey()),
          ),
          DecorationListItem(
            title: Text(l10n.aiBaseUrl),
            subtitle: Text(_overview.aiBaseUrl),
            trailing: Text(l10n.aiCopied),
            onPressed: () => unawaited(dialogs.copy(_overview.aiBaseUrl)),
          ),
          DecorationListItem(
            title: Text(l10n.aiApiKey),
            subtitle: Text(_secretVisible ? created.secret : '••••••••'),
            trailing: Text(l10n.aiCopied),
            onPressed: () => unawaited(dialogs.copy(created.secret)),
          ),
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.eye),
            title: Text(
              _secretVisible ? l10n.aiKeyHideSecret : l10n.aiKeyShowSecret,
            ),
            onPressed: () => setState(() => _secretVisible = !_secretVisible),
          ),
          DecorationListItem(
            title: Text(l10n.aiModel),
            subtitle: Text(model),
            trailing: Text(l10n.aiCopied),
            onPressed: () => unawaited(dialogs.copy(model)),
          ),
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.copy),
            title: Text(l10n.aiCopyConfig),
            onPressed: () => unawaited(dialogs.copy(config)),
          ),
        ],
        if (_overview.keys.isEmpty)
          DecorationListItem(title: Text(l10n.aiKeysEmpty)),
        for (final key in _overview.keys) ...[
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.key),
            title: Text(key.name.isEmpty ? key.keyPrefix : key.name),
            subtitle: Text(
              [
                if (key.keyPrefix.isNotEmpty) key.keyPrefix,
                key.enabled ? l10n.aiKeyEnabled : l10n.aiKeyDisabled,
                '${l10n.aiUsed} ${formatCnyCents(key.usedCents)}',
                if (key.monthlySubquotaCents != null)
                  '/ ${formatCnyCents(key.monthlySubquotaCents!)}',
                if (key.allowedModels.isNotEmpty)
                  l10n.aiKeyAllowedModelsShort + key.allowedModels.join('、'),
                if (key.expiresAt > 0)
                  '${l10n.aiExpires} ${DateTime.fromMillisecondsSinceEpoch(key.expiresAt * 1000).show}',
                if (key.lastUsedAt > 0)
                  '${l10n.aiKeyLastUsed} ${DateTime.fromMillisecondsSinceEpoch(key.lastUsedAt * 1000).show}',
              ].join(' · '),
            ),
            trailing: Text(key.enabled ? l10n.aiKeyDisable : l10n.aiKeyEnable),
            onPressed: () => _keyAction(
              () => ref
                  .read(xboardProvider.notifier)
                  .setAiKeyEnabled(key.id, !key.enabled),
            ),
          ),
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.delete),
            title: Text('${l10n.aiKeyDelete} ${key.name}'),
            onPressed: () => unawaited(_confirmDeleteKey(key.id)),
          ),
        ],
      ],
    );
  }

  Widget _oneClickSection(BuildContext context) {
    final l10n = context.appLocalizations;
    final model =
        _defaultModelId ?? aiBalancedModel(_overview.chatModels)?.id ?? '';
    return generateSection(
      title: l10n.aiSectionOneClick,
      items: [
        DecorationListItem(
          leading: const GlyphIcon(AppGlyphs.info),
          title: Text(l10n.aiOneClickDesc),
          subtitle: Text(
            '${l10n.aiBaseUrl}: ${_overview.aiBaseUrl}\n'
            '${l10n.aiDefaultModel}: $model',
          ),
        ),
        if (_createdKey == null)
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.warning),
            title: Text(l10n.aiOneClickNoKey),
          ),
        for (final template in aiOneClickTemplates)
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.copy),
            title: Text(template),
            trailing: Text(l10n.aiCopyConfig),
            onPressed: () => unawaited(
              dialogs.copy(
                aiOneClickConfig(
                  template,
                  baseUrl: _overview.aiBaseUrl,
                  apiKey: _apiKeyOrPlaceholder,
                  model: model,
                ),
              ),
            ),
          ),
      ],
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
