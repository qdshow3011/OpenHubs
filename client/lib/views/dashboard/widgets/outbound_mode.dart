import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/quick_connect/diagnostics.dart';
import 'package:shtong/features/quick_connect/feature_hub.dart';
import 'package:shtong/features/quick_connect/announcements_view.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/xboard/nodes_view.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/features/xboard/view.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/state.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/ui/ui.dart';
import 'package:shtong/views/dashboard/layout.dart';
import 'package:shtong/views/dashboard/style.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';

import 'card.dart';

void _changeMode(WidgetRef ref, Mode mode) {
  if (ref.read(patchClashConfigProvider).mode == mode) return;
  ref.read(setupActionProvider.notifier).changeMode(mode);
}

AccountSummary _summaryOf(WidgetRef ref) {
  final xboard = ref.watch(xboardProvider);
  return accountSummaryOf(
    initialized: xboard.initialized,
    authed: xboard.authed,
    busy: xboard.busy,
    subscribe: xboard.subscribe,
  );
}

String _accountText(BuildContext context, AccountSummary summary) {
  final l10n = context.appLocalizations;
  return switch (summary.kind) {
    AccountSummaryKind.loading => l10n.diagnosticUnknown,
    AccountSummaryKind.signedOut => l10n.accountSummarySignedOut,
    AccountSummaryKind.signedInNoPlan => l10n.accountSummaryNoPlan,
    AccountSummaryKind.signedIn => l10n.accountSummaryPlan(
      summary.planName,
      summary.remainingBytes.traffic.show,
      summary.expireDate?.show ?? l10n.infiniteTime,
    ),
  };
}

String _selectionText(
  BuildContext context,
  Mode mode,
  ({String group, String node})? selection,
) {
  final l10n = context.appLocalizations;
  if (mode == Mode.direct) return mode.description;
  if (selection == null) return l10n.noCurrentNode;
  return l10n.currentSelection(selection.group, selection.node);
}

Future<void> _openAccount(BuildContext context) {
  return pushNestedPage<void>(context, const XboardView());
}

Future<void> _importSubscription(BuildContext context, WidgetRef ref) async {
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
    title: l10n.quickImportOrUpdate,
  );
}

class _ModeSegmented extends ConsumerWidget {
  const _ModeSegmented({required this.height, required this.outer});

  final double height;
  final double outer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final l10n = context.appLocalizations;
    final tone = DashboardColors.of(context).tone;
    final style = AppTextStyle.footnote.of(context, emphasized: true);
    final segments =
        <
          ({
            String label,
            String desc,
            Glyph glyph,
            bool selected,
            VoidCallback onTap,
          })
        >[
          (
            label: Mode.rule.label,
            desc: Mode.rule.description,
            glyph: AppGlyphs.rules,
            selected: mode == Mode.rule,
            onTap: () => _changeMode(ref, Mode.rule),
          ),
          (
            label: Mode.global.label,
            desc: Mode.global.description,
            glyph: AppGlyphs.proxies,
            selected: mode == Mode.global,
            onTap: () => _changeMode(ref, Mode.global),
          ),
          (
            label: l10n.manualSelection,
            desc: l10n.manualSelectionDesc,
            glyph: AppGlyphs.target,
            selected: false,
            onTap: () => pushNestedPage<void>(context, const XboardNodesView()),
          ),
        ];
    return SizedBox(
      height: height,
      child: ConnectedButtonGroup(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, item) in segments.indexed)
            Expanded(
              child: ConnectedButton(
                selected: item.selected,
                first: index == 0,
                last: index == segments.length - 1,
                outer: outer,
                inner: 12,
                background: tone,
                semanticLabel: '${item.label}. ${item.desc}',
                onTap: item.onTap,
                builder: (foreground) => SizedBox(
                  height: height,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 2,
                    children: [
                      GlyphIcon(item.glyph, size: 18, color: foreground),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style.copyWith(color: foreground),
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

class _EntryButton extends StatelessWidget {
  const _EntryButton({
    required this.glyph,
    required this.label,
    required this.onPressed,
  });

  final Glyph glyph;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onPressed,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            GlyphIcon(glyph, size: 20),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: DashboardText.label(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// The home one-click area, in the slot the outbound-mode card already had:
/// connection state, current group/node, plain-language modes, the Xboard
/// account summary, subscription import, manual node picking, and
/// diagnostics. The start button stays on the current-outbound card above.
class OutboundModeCard extends ConsumerStatefulWidget {
  const OutboundModeCard({super.key});

  static const _outer = 26.0;

  @override
  ConsumerState<OutboundModeCard> createState() => _OutboundModeCardState();
}

class _OutboundModeCardState extends ConsumerState<OutboundModeCard> {
  @override
  void initState() {
    super.initState();
    unawaited(_loadAccount());
  }

  Future<void> _loadAccount() async {
    final notifier = ref.read(xboardProvider.notifier);
    await notifier.init().catchError((Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final running = ref.watch(isStartProvider);
    final suspended = running && ref.watch(suspendProvider);
    final selection = currentSelectionOf(
      mode: mode,
      groups: ref.watch(groupsProvider),
      selectedMap: ref.watch(selectedMapProvider),
    );
    final summary = _summaryOf(ref);
    final accountText = _accountText(context, summary);
    final canImport = summary.canImport && !summary.busy;
    final xboard = ref.watch(xboardProvider);
    final delay = selection == null
        ? null
        : ref.watch(delayProvider(proxyName: selection.node));
    final health = subscriptionHealth(
      authed: xboard.authed,
      subscribe: xboard.subscribe,
      bootstrap: xboard.bootstrap,
      deviceCount: xboard.devices.isEmpty ? null : xboard.devices.length,
      syncFailed: xboard.syncError != null,
    );
    final healthText = switch (health) {
      SubscriptionHealth.expired => l10n.subscriptionExpired,
      SubscriptionHealth.trafficExhausted => l10n.subscriptionTrafficExhausted,
      SubscriptionHealth.deviceLimitReached => l10n.subscriptionDeviceLimit,
      SubscriptionHealth.banned => l10n.subscriptionBanned,
      SubscriptionHealth.syncFailed => l10n.syncFailedRetry,
      _ => null,
    };
    return DashboardCard(
      semanticLabel: l10n.quickConnect,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashboardCardHeader(
            glyph: AppGlyphs.bolt,
            title: l10n.quickConnect,
            trailing: [
              DashboardIconButton(
                glyph: AppGlyphs.radar,
                tooltip: l10n.diagnostics,
                onPressed: () => showDiagnosticsSheet(context),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            xboard.authed && xboard.email.isNotEmpty
                ? '${xboard.email} · $accountText'
                : accountText,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: DashboardText.label(context),
          ),
          const SizedBox(height: 10),
          Row(
            spacing: 8,
            children: [
              DashboardChip(
                label: suspended
                    ? l10n.suspended
                    : running
                    ? l10n.running
                    : l10n.notRunning,
                tone: suspended
                    ? DashboardChipTone.warn
                    : running
                    ? DashboardChipTone.ok
                    : DashboardChipTone.idle,
                dot: running,
              ),
              Expanded(
                child: Semantics(
                  button: true,
                  label: l10n.manualSelection,
                  child: GestureDetector(
                    onTap: () =>
                        pushNestedPage<void>(context, const XboardNodesView()),
                    child: Text(
                      _selectionText(context, mode, selection),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DashboardText.rowTitle(context),
                    ),
                  ),
                ),
              ),
              if (delay != null)
                Text(
                  delay > 0 ? '$delay ms' : l10n.delayFailed,
                  style: DashboardText.label(context),
                ),
            ],
          ),
          const SizedBox(height: 10),
          const _ModeSegmented(height: 52, outer: OutboundModeCard._outer),
          const SizedBox(height: 8),
          Text(
            mode.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: DashboardText.label(context),
          ),
          if (globalModeDirect(
            mode: mode,
            groups: ref.watch(groupsProvider),
            selectedMap: ref.watch(selectedMapProvider),
          )) ...[
            const SizedBox(height: 8),
            Text(
              l10n.globalDirectSceneWarning,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: DashboardText.label(context),
            ),
          ],
          if (healthText != null) ...[
            const SizedBox(height: 8),
            Text(
              healthText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: DashboardText.label(context),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _EntryButton(
                  glyph: AppGlyphs.proxies,
                  label: l10n.xboardNodes,
                  onPressed: () =>
                      pushNestedPage<void>(context, const XboardNodesView()),
                ),
              ),
              Expanded(
                child: _EntryButton(
                  glyph: AppGlyphs.account,
                  label: l10n.xboardAccount,
                  onPressed: () => _openAccount(context),
                ),
              ),
              Expanded(
                child: _EntryButton(
                  glyph: AppGlyphs.tools,
                  label: l10n.featureHub,
                  onPressed: () =>
                      pushNestedPage<void>(context, const FeatureHubView()),
                ),
              ),
              Expanded(
                child: _EntryButton(
                  glyph: AppGlyphs.info,
                  label: l10n.announcements,
                  onPressed: () =>
                      pushNestedPage<void>(context, const AnnouncementsView()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: summary.busy
                ? null
                : summary.kind == AccountSummaryKind.signedIn
                ? canImport
                      ? () => _importSubscription(context, ref)
                      : null
                : () => _openAccount(context),
            icon: GlyphIcon(
              summary.kind == AccountSummaryKind.signedIn
                  ? AppGlyphs.cloudDownload
                  : AppGlyphs.account,
              fill: 1,
            ),
            label: Text(
              summary.kind == AccountSummaryKind.signedIn
                  ? l10n.quickImportOrUpdate
                  : l10n.registerOrLogin,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// The desktop control row's one-click bar. It keeps the mode switch at the
/// same height as before and adds manual picking, account import, and
/// diagnostics as icon actions; wider windows also name the current node and
/// account summary.
class OutboundModeBar extends ConsumerStatefulWidget {
  const OutboundModeBar({super.key});

  static const _inset = 8.0;

  @override
  ConsumerState<OutboundModeBar> createState() => _OutboundModeBarState();
}

class _OutboundModeBarState extends ConsumerState<OutboundModeBar> {
  @override
  void initState() {
    super.initState();
    unawaited(_loadAccount());
  }

  Future<void> _loadAccount() async {
    final notifier = ref.read(xboardProvider.notifier);
    await notifier.init().catchError((Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final density = DashboardDensityScope.of(context);
    final l10n = context.appLocalizations;
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final selection = currentSelectionOf(
      mode: mode,
      groups: ref.watch(groupsProvider),
      selectedMap: ref.watch(selectedMapProvider),
    );
    final summary = _summaryOf(ref);
    final accountText = _accountText(context, summary);
    final running = ref.watch(isStartProvider);
    final delay = selection == null
        ? null
        : ref.watch(delayProvider(proxyName: selection.node));
    final selectionText = [
      running ? l10n.running : l10n.notRunning,
      _selectionText(context, mode, selection),
      if (delay != null && delay > 0) '$delay ms',
    ].join(' · ');
    final outer = dashboardCardRadius(density) - OutboundModeBar._inset;
    return DashboardCard(
      semanticLabel: '${l10n.quickConnect}. $selectionText. $accountText',
      padding: EdgeInsetsDirectional.fromSTEB(
        dashboardCardPadding(density).left,
        OutboundModeBar._inset,
        OutboundModeBar._inset,
        OutboundModeBar._inset,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showSummary = constraints.maxWidth >= 680;
          return Row(
            spacing: 12,
            children: [
              GlyphIcon(
                AppGlyphs.bolt,
                size: 18,
                color: context.colorScheme.onSurfaceVariant,
              ),
              if (showSummary)
                SizedBox(
                  width: 190,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectionText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DashboardText.rowTitle(context),
                      ),
                      Text(
                        accountText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DashboardText.label(context),
                      ),
                    ],
                  ),
                ),
              Expanded(child: _ModeSegmented(height: 48, outer: outer)),
              DashboardIconButton(
                glyph: AppGlyphs.proxies,
                tooltip: '${l10n.manualSelection}: $selectionText',
                onPressed: () =>
                    pushNestedPage<void>(context, const XboardNodesView()),
              ),
              DashboardIconButton(
                glyph: summary.kind == AccountSummaryKind.signedIn
                    ? AppGlyphs.cloudDownload
                    : AppGlyphs.account,
                tooltip: summary.kind == AccountSummaryKind.signedIn
                    ? '${l10n.quickImportOrUpdate}: $accountText'
                    : '${l10n.registerOrLogin}: $accountText',
                onPressed: summary.busy
                    ? null
                    : summary.kind == AccountSummaryKind.signedIn
                    ? () => _importSubscription(context, ref)
                    : () => _openAccount(context),
              ),
              DashboardIconButton(
                glyph: AppGlyphs.radar,
                tooltip: l10n.diagnostics,
                onPressed: () => showDiagnosticsSheet(context),
              ),
              if (showSummary) ...[
                DashboardIconButton(
                  glyph: AppGlyphs.tools,
                  tooltip: l10n.featureHub,
                  onPressed: () =>
                      pushNestedPage<void>(context, const FeatureHubView()),
                ),
                DashboardIconButton(
                  glyph: AppGlyphs.info,
                  tooltip: l10n.announcements,
                  onPressed: () =>
                      pushNestedPage<void>(context, const AnnouncementsView()),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
