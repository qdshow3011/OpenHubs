import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/form/form.dart';
import 'package:shtong/models/clash_config.dart' show RuleExt;
import 'package:shtong/features/xboard/ai_common.dart';
import 'package:shtong/features/xboard/ai_models_view.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/plans_view.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/state.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/views/config/rules.dart';
import 'package:shtong/views/connection/requests.dart';
import 'package:shtong/views/profiles/profiles.dart';
import 'package:shtong/views/resources.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'stats_logic.dart';
import 'usage_pages.dart';

/// v0.2.0 config tab: iOS-settings-style grouped list. Subscription,
/// rules, VPN traffic, Token traffic (right after VPN), requests,
/// resources and AI model setup for other apps.
class ConfigView extends ConsumerStatefulWidget {
  const ConfigView({super.key});

  @override
  ConsumerState<ConfigView> createState() => _ConfigViewState();
}

class _ConfigViewState extends ConsumerState<ConfigView> {
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final notifier = ref.read(xboardProvider.notifier);
    await notifier.init().catchError((Object _) {});
    if (mounted && ref.read(xboardProvider).authed) {
      await notifier.syncAccountIfStale().catchError((Object _) => false);
    }
  }

  Future<void> _updateSubscription() async {
    final l10n = context.appLocalizations;
    await globalState.safeRun(
      () async {
        final summary = await ref.read(xboardProvider.notifier).syncConfigNow();
        dialogs.showBanner(
          summary.applied
              ? l10n.configSyncDone(
                  summary.syncedAt.show,
                  summary.nodes,
                  summary.groups,
                )
              : l10n.configSyncOtherProfile,
        );
      },
      silence: false,
      title: l10n.configUpdateSubscription,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final state = ref.watch(xboardProvider);
    final subscribe = state.subscribe;
    final entitlement = state.aiOverview?.entitlement;
    final vpnRemaining = subscribe == null
        ? null
        : subscribe.transferEnable - subscribe.upload - subscribe.download;
    final vpnExhausted =
        subscribe != null &&
        subscribe.transferEnable > 0 &&
        (vpnRemaining ?? 0) <= 0;
    final tokenExhausted =
        entitlement != null && entitlement.remainingCents <= 0;
    return Scaffold(
      title: l10n.navConfig,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            title: l10n.configSubscription,
            items: [
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.profiles),
                title: Text(l10n.configCurrentSubscription),
                subtitle: Text(subscribe?.plan?.name ?? l10n.xboardNoPlan),
                trailing: subscribe?.expireDate == null
                    ? null
                    : Text(subscribe!.expireDate!.show),
              ),
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.dataUsage),
                title: Text(l10n.configVpnTraffic),
                subtitle: Text(
                  subscribe == null
                      ? l10n.xboardNoPlan
                      : '${formatBytes(subscribe.upload + subscribe.download)}'
                            ' / ${formatBytes(subscribe.transferEnable)}'
                            '${subscribe.expireDate == null ? '' : ' · ${l10n.expireTime} ${subscribe.expireDate!.show}'}'
                            '${vpnExhausted ? ' · ${l10n.subscriptionExhausted}' : ''}',
                ),
              ),
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.sparkle),
                title: Text(l10n.configTokenTraffic),
                subtitle: Text(
                  entitlement == null
                      ? l10n.xboardNoPlan
                      : '${l10n.aiRemaining} '
                            '${formatCnyCents(entitlement.remainingCents)}'
                            ' / ${formatCnyCents(entitlement.totalCents)}'
                            '${entitlement.expireDate == null ? '' : ' · ${l10n.expireTime} ${entitlement.expireDate!.show}'}'
                            '${tokenExhausted ? ' · ${l10n.tokenExhausted}' : ''}',
                ),
              ),
              if (vpnExhausted || tokenExhausted || subscribe?.plan == null)
                ListItem.open(
                  leading: const GlyphIcon(AppGlyphs.addCircle),
                  title: Text(l10n.subscriptionRenew),
                  widget: const XboardPlansView(),
                ),
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.refresh),
                title: Text(l10n.configUpdateSubscription),
                onPressed: state.authed
                    ? () => unawaited(_updateSubscription())
                    : null,
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.profiles),
                title: Text(l10n.profiles),
                widget: const ProfilesView(),
              ),
            ],
          ),
          generateSection(
            title: l10n.configRulesRouting,
            items: [
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.rulePresets),
                title: Text(l10n.rules),
                widget: const AddedRulesView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.target),
                title: Text(l10n.ruleTest),
                widget: const RuleTestView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.resources),
                title: Text(l10n.ruleProviders),
                widget: const ResourcesView(),
              ),
            ],
          ),
          generateSection(
            items: [
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.dataUsage),
                title: Text(l10n.configVpnTraffic),
                widget: VpnTrafficView(
                  onOpenRequests: () => unawaited(
                    pushNestedPage<void>(context, const RequestsView()),
                  ),
                ),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.sparkle),
                title: Text(l10n.configTokenTraffic),
                widget: const TokenTrafficView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.requests),
                title: Text(l10n.requests),
                widget: const RequestsView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.resources),
                title: Text(l10n.resources),
                subtitle: Text(l10n.geoResources),
                widget: const ResourcesView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.key),
                title: Text(l10n.configAiModel),
                subtitle: Text(
                  l10n.aiModelAliases(
                    'besthubs/fast · balanced · coding · flagship',
                  ),
                ),
                widget: const AiModelConfigView(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Domain -> added-rule match, decidable locally; profile GEOSITE/RULE-SET
/// rules still need the core and are reported as undecided, not guessed.
class RuleTestView extends ConsumerStatefulWidget {
  const RuleTestView({super.key});

  @override
  ConsumerState<RuleTestView> createState() => _RuleTestViewState();
}

class _RuleTestViewState extends ConsumerState<RuleTestView> {
  final _controller = TextEditingController();
  String? _result;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _test() {
    final rules = ref.read(globalRulesProvider).value ?? const [];
    final match = matchAddedRule(_controller.text, [
      for (final rule in rules)
        (
          action: rule.ruleAction.value,
          content: rule.realContent,
          target: rule.realTarget,
        ),
    ]);
    setState(() {
      _result = match == null
          ? context.appLocalizations.ruleTestNoMatch
          : '${match.rule} → ${match.target}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    return Scaffold(
      title: l10n.ruleTest,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            items: [
              DecorationListItem(
                title: FormRowTextField(
                  controller: _controller,
                  hintText: l10n.ruleTestHint,
                  onFieldSubmitted: (_) => _test(),
                ),
              ),
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.target),
                title: Text(l10n.ruleTest),
                onPressed: _test,
              ),
              if (_result != null) DecorationListItem(title: Text(_result!)),
            ],
          ),
        ],
      ),
    );
  }
}

/// AI model setup for other apps: same overview/keys/templates as the AI
/// tab's model setup, second entry point, one data source.
class AiModelConfigView extends ConsumerStatefulWidget {
  const AiModelConfigView({super.key});

  @override
  ConsumerState<AiModelConfigView> createState() => _AiModelConfigViewState();
}

class _AiModelConfigViewState extends ConsumerState<AiModelConfigView> {
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final notifier = ref.read(xboardProvider.notifier);
    await notifier.init().catchError((Object _) {});
    if (mounted && ref.read(xboardProvider).authed) {
      await notifier.refreshAiOverview().catchError((Object _) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final state = ref.watch(xboardProvider);
    final overview = state.aiOverview;
    return Scaffold(
      title: l10n.configAiModel,
      body: overview == null
          ? ListView(
              padding: context.listInsets.page().copyWith(
                top: context.sectionsTopPadding,
              ),
              children: [
                generateSection(
                  items: [
                    DecorationListItem(
                      title: Text(
                        state.authed ? l10n.loading : l10n.aiLoginFirst,
                      ),
                    ),
                  ],
                ),
              ],
            )
          : AiModelsTab(
              overview: overview,
              subscribe: state.subscribe,
              onGoChat: (modelId) {
                ref.read(aiPendingModelProvider.notifier).pick(modelId);
                ref
                    .read(currentPageLabelProvider.notifier)
                    .toPage(PageLabel.ai);
              },
            ),
    );
  }
}
