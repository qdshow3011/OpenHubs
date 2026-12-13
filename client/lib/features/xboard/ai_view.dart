import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ai_apps_view.dart';
import 'ai_chat_view.dart';
import 'ai_models_view.dart';
import 'models.dart';
import 'plans_view.dart';
import 'state.dart';

export 'ai_models_view.dart'
    show
        aiOneClickConfig,
        aiOneClickTemplates,
        parseAiKeyExpiryDays,
        parseAiKeySubquota;

/// AI应用 page with three tabs: 对话 (auto-configured chat), 模型配置
/// (featured models, keys, one-click configs) and 应用推荐 (popular AI
/// apps with per-platform downloads).
class XboardAiView extends ConsumerStatefulWidget {
  const XboardAiView({super.key});

  @override
  ConsumerState<XboardAiView> createState() => _XboardAiViewState();
}

class _XboardAiViewState extends ConsumerState<XboardAiView> {
  var _tab = 0;
  String? _loadError;
  String? _pendingModelId;
  var _pendingNonce = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_init());
  }

  Future<void> _init() async {
    await ref.read(xboardProvider.notifier).init();
    if (!mounted || !ref.read(xboardProvider).authed) return;
    await _refresh();
  }

  Future<void> _refresh() async {
    try {
      await ref.read(xboardProvider.notifier).refreshAiOverview();
      if (mounted) setState(() => _loadError = null);
    } catch (e) {
      if (mounted) {
        setState(
          () =>
              _loadError = userFacingErrorMessage(e, context.appLocalizations),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(xboardProvider);
    final l10n = context.appLocalizations;
    return Scaffold(
      title: l10n.navSelectModel,
      iconActions: [
        if (state.authed)
          IconButtonData(
            glyph: AppGlyphs.refresh,
            tooltip: l10n.xboardRefresh,
            isLoading: state.busy,
            onPressed: () => unawaited(_refresh()),
          ),
      ],
      body: NullStatusSwitcher(
        isLoading: !state.initialized,
        child: !state.authed ? _loginFirst(context) : _content(context, state),
      ),
    );
  }

  Widget _loginFirst(BuildContext context) {
    final l10n = context.appLocalizations;
    return ListView(
      padding: context.listInsets.page().copyWith(
        top: context.sectionsTopPadding,
        bottom: 20 + context.bottomInset,
      ),
      children: [
        generateSection(
          title: l10n.navSelectModel,
          items: [
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.sparkle),
              title: Text(l10n.aiLoginFirst),
              subtitle: Text(l10n.aiLoginFirstDesc),
            ),
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.account),
              title: Text(l10n.aiGoAccount),
              onPressed: () {
                ref
                    .read(currentPageLabelProvider.notifier)
                    .toPage(PageLabel.userCenter);
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _content(BuildContext context, XboardState state) {
    final l10n = context.appLocalizations;
    final overview = state.aiOverview;
    if (overview == null) {
      return ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            items: [
              if (_loadError != null)
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.warning),
                  title: Text(l10n.aiLoadFailed),
                  subtitle: Text(_loadError!),
                  onPressed: () => unawaited(_refresh()),
                )
              else
                DecorationListItem(title: Text(l10n.aiModels)),
            ],
          ),
        ],
      );
    }
    final descriptions = [
      l10n.aiTabChatDesc,
      l10n.aiTabModelConfigDesc,
      l10n.aiTabAppRecommendDesc,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_loadError != null)
          generateSection(
            items: [
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.warning),
                title: Text(l10n.aiLoadFailed),
                subtitle: Text(_loadError!),
                onPressed: () => unawaited(_refresh()),
              ),
            ],
          ),
        _quotaStrip(context, state, overview),
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.listInsets.margin,
            8,
            context.listInsets.margin,
            8,
          ),
          child: SegmentedControl<int>(
            size: TonalButtonSize.section,
            stretches: true,
            segments: [
              (0, l10n.aiTabChat),
              (1, l10n.aiTabModelConfig),
              (2, l10n.aiTabAppRecommend),
            ],
            value: _tab,
            onChanged: (tab) => setState(() => _tab = tab),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.listInsets.margin,
            0,
            context.listInsets.margin,
            4,
          ),
          child: Text(
            descriptions[_tab],
            style: AppTextStyle.footnote
                .of(context)
                .copyWith(color: context.colorScheme.onSurfaceVariant),
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: _tab,
            children: [
              AiChatTab(
                overview: overview,
                onRefresh: _refresh,
                pendingModelId: _pendingModelId,
                pendingNonce: _pendingNonce,
              ),
              AiModelsTab(
                overview: overview,
                subscribe: state.subscribe,
                onGoChat: (modelId) => setState(() {
                  _pendingModelId = modelId;
                  _pendingNonce++;
                  _tab = 0;
                }),
              ),
              AiAppsTab(overview: overview),
            ],
          ),
        ),
      ],
    );
  }

  /// Compact quota header above the tabs; the full breakdown lives on
  /// the usage charts page in system settings.
  Widget _quotaStrip(
    BuildContext context,
    XboardState state,
    XboardAiOverview overview,
  ) {
    final l10n = context.appLocalizations;
    final entitlement = overview.entitlement;
    if (entitlement == null) {
      return generateSection(
        title: l10n.aiQuota,
        items: [
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.sparkle),
            title: Text(l10n.aiNoEntitlement),
            subtitle: Text(l10n.aiNoEntitlementDesc),
          ),
          ListItem.open(
            leading: const GlyphIcon(AppGlyphs.sparkle),
            title: Text(l10n.aiViewPlans),
            widget: const XboardPlansView(aiOnly: true),
          ),
        ],
      );
    }
    final level = entitlement.quotaWarningLevel();
    return generateSection(
      items: [
        DecorationListItem(
          leading: const GlyphIcon(AppGlyphs.sparkle),
          title: Text(
            '${entitlement.planName.isEmpty ? l10n.aiQuota : entitlement.planName}'
            ' · ${l10n.aiRemaining} '
            '${formatCnyCents(entitlement.remainingCents)}'
            ' / ${formatCnyCents(entitlement.totalCents)}',
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              LinearProgressIndicator(
                minHeight: 4,
                value: entitlement.usedFraction,
                backgroundColor: context.colorScheme.primary.opacity15,
              ),
              if (level > 0)
                Text(
                  switch (level) {
                    100 => l10n.aiQuotaExhausted,
                    95 => l10n.aiQuotaWarning95,
                    _ => l10n.aiQuotaWarning80,
                  },
                  style: AppTextStyle.footnote
                      .of(context)
                      .copyWith(color: context.colorScheme.warning),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
