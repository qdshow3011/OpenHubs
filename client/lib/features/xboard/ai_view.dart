import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ai_chat_view.dart';
import 'models.dart';
import 'balance_view.dart';
import 'plans_view.dart';
import 'state.dart';

export 'ai_models_view.dart'
    show
        aiOneClickConfig,
        aiOneClickTemplates,
        parseAiKeyExpiryDays,
        parseAiKeySubquota;

/// AI应用 page (v0.2.0 阶段2): a single ChatGPT-style conversation.
/// History lives in the left drawer, model trial / assistants / tools /
/// memory / data / access / appearance in its seven-group settings.
/// 应用推荐入口已取消（服务端清单保留）。
class XboardAiView extends ConsumerStatefulWidget {
  const XboardAiView({super.key});

  @override
  ConsumerState<XboardAiView> createState() => _XboardAiViewState();
}

class _XboardAiViewState extends ConsumerState<XboardAiView> {
  String? _loadError;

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
    if (state.aiLocked) return _trialLocked(context, state);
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
        Expanded(
          child: AiChatTab(overview: overview, onRefresh: _refresh),
        ),
      ],
    );
  }

  /// Trial period: VPN only, AI locked with a recharge entry and no
  /// model prices shown (scheme section 9.3).
  Widget _trialLocked(BuildContext context, XboardState state) {
    final trial = state.trial;
    final days = trial?.daysLeft();
    return ListView(
      padding: context.listInsets.page().copyWith(
        top: context.sectionsTopPadding,
        bottom: 20 + context.bottomInset,
      ),
      children: [
        generateSection(
          title: '免费试用',
          items: [
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.lock),
              title: const Text('试用期仅 VPN，充值后开通 AI'),
              subtitle: Text(
                [
                  if (trial != null && trial.trafficTotalBytes > 0)
                    '试用流量剩余 ${formatBytes(trial.remainingBytes)}'
                        ' / ${formatBytes(trial.trafficTotalBytes)}',
                  if (days != null) '剩余 $days 天',
                  'AI 对话、模型试用与虚拟密钥在充值后开通',
                ].join(' · '),
              ),
            ),
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.addCircle),
              title: const Text('充值开通 AI'),
              subtitle: const Text('最低充值 ¥100，到账后 VPN 与 AI 全部开通'),
              widget: const XboardBalanceView(),
            ),
          ],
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
