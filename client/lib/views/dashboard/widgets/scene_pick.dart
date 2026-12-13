import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/quick_connect/scenario.dart';
import 'package:shtong/features/quick_connect/scene_pick.dart';
import 'package:shtong/features/quick_connect/scene_verify.dart';
import 'package:shtong/features/quick_connect/state.dart';
import 'package:shtong/features/xboard/plans_view.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/features/xboard/nodes_view.dart';
import 'package:shtong/features/xboard/view.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/state.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/ui/ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';

import '../style.dart';
import 'card.dart';

/// Home scene quick pick: one tap selects a scene and runs the shared
/// verified pick, so the first screen carries the core selling point.
/// Selection, verification and the model pick all live in
/// `features/quick_connect`, shared with the node and AI pages.
class ScenePickCard extends ConsumerStatefulWidget {
  const ScenePickCard({super.key});

  @override
  ConsumerState<ScenePickCard> createState() => _ScenePickCardState();
}

class _ScenePickCardState extends ConsumerState<ScenePickCard> {
  var _ready = false;
  var _hadStoredScene = true;
  var _firstPickAttempted = false;

  @override
  void initState() {
    super.initState();
    // Nothing here waits on the network or the tunnel: the card paints a
    // skeleton first, then the stored selection, then picks if this is
    // the first open.
    unawaited(_bootstrap());
    ref.listenManual(xboardProvider, (_, _) => _maybeFirstPick());
    ref.listenManual(groupsProvider, (_, _) => _maybeFirstPick());
  }

  Future<void> _bootstrap() async {
    final hadStored = await ref
        .read(overseasScenarioProvider.notifier)
        .ensureLoaded();
    if (!mounted) return;
    setState(() {
      _ready = true;
      _hadStoredScene = hadStored;
    });
    _maybeFirstPick();
  }

  void _maybeFirstPick() {
    if (!_ready || _hadStoredScene || _firstPickAttempted || !mounted) {
      return;
    }
    final xboard = ref.read(xboardProvider);
    if (!xboard.initialized || !xboard.authed) return;
    final hasPlan =
        xboard.subscribe?.plan != null ||
        (xboard.bootstrap?.planName.isNotEmpty ?? false);
    if (!hasPlan || ref.read(groupsProvider).isEmpty) return;
    _firstPickAttempted = true;
    unawaited(ref.read(scenePickProvider.notifier).apply(OverseasScenario.ai));
  }

  void _pick(OverseasScenario scenario, {AiApp? app}) {
    unawaited(ref.read(scenePickProvider.notifier).apply(scenario, app: app));
  }

  String _scenarioLabel(OverseasScenario scenario) {
    return switch (scenario.canonical) {
      OverseasScenario.general => context.appLocalizations.sceneGeneral,
      OverseasScenario.work => context.appLocalizations.sceneWork,
      _ => context.appLocalizations.overseasScenarioAi,
    };
  }

  String _aiAppLabel(AiApp app) {
    return switch (app) {
      AiApp.general => context.appLocalizations.aiAppGeneral,
      AiApp.chatgpt => 'ChatGPT',
      AiApp.claude => 'Claude',
      AiApp.muse => 'Muse',
      AiApp.gemini => 'Gemini',
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final colors = DashboardColors.of(context);
    if (!_ready) {
      return DashboardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            _titleRow(context, l10n.loading),
            for (final width in [220.0, 160.0])
              Container(
                width: width,
                height: 36,
                decoration: ShapeDecoration(
                  color: colors.tone,
                  shape: AppShape.full,
                ),
              ),
          ],
        ),
      );
    }
    final scenario = ref.watch(overseasScenarioProvider);
    final app = ref.watch(aiAppProvider);
    final pick = ref.watch(scenePickProvider);
    final xboard = ref.watch(xboardProvider);
    final groups = ref.watch(groupsProvider);
    final selectedMap = ref.watch(selectedMapProvider);
    final delayMap = ref.watch(delayDataSourceProvider);
    final catalog = buildNodeCatalog(
      groups: groups,
      selectedMap: selectedMap,
      panelNodes: xboard.servers,
      delays: {for (final byName in delayMap.values) ...byName},
      marks: ref.watch(proxyMarksProvider),
    );
    final hasPlan =
        xboard.subscribe?.plan != null ||
        (xboard.bootstrap?.planName.isNotEmpty ?? false);
    final reason = nodeEmptyReason(
      authed: xboard.authed,
      hasPlan: hasPlan,
      hasSubscriptionProfile: ref.watch(
        profilesProvider.select((profiles) => profiles.isNotEmpty),
      ),
      catalogCount: catalog.length,
    );
    final guided = reason != NodeEmptyReason.none;
    final verifying = pick.verifying;
    final group = scenarioGroupFor(groups, scenario, app: app);
    final currentNode = group?.getCurrentSelectedName(
      selectedMap[group.name] ?? '',
    );
    final nodeName = pick.phase == ScenePickPhase.done && pick.nodeName != null
        ? pick.nodeName
        : (currentNode == null || currentNode.isEmpty ? null : currentNode);
    final verifiedAt = nodeName == null
        ? null
        : ref.watch(sceneVerifyProvider).verifiedAtFor(nodeName);
    final modelPick = ref.watch(sceneModelPickProvider);
    String? modelName = pick.modelName;
    if (modelName == null && modelPick != null) {
      modelName = modelPick.modelId;
      for (final model in xboard.aiOverview?.chatModels ?? const []) {
        if (model.id == modelPick.modelId) modelName = model.name;
      }
    }
    final status = verifying
        ? l10n.sceneVerifying
        : verifiedAt != null
        ? sceneVerificationExpired(verifiedAt)
              ? l10n.sceneVerifiedExpired
              : l10n.sceneVerifiedAt(showHourMinute(verifiedAt))
        : l10n.scenePickNotVerified;
    return DashboardCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth > 640;
          final extraWide = constraints.maxWidth > 900;
          final button = _pickButton(
            context,
            guided: guided,
            reason: reason,
            verifying: verifying,
            scenario: scenario,
          );
          final scenarioChips = Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in sceneChoices)
                _SceneChip(
                  label: _scenarioLabel(item),
                  selected: item == scenario.canonical,
                  enabled: !guided,
                  onTap: () => _pick(item),
                ),
            ],
          );
          final aiChips = Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in AiApp.values)
                _SceneChip(
                  label: _aiAppLabel(item),
                  selected: item == app,
                  enabled: !guided,
                  onTap: () => _pick(OverseasScenario.ai, app: item),
                ),
            ],
          );
          final memory = ref.watch(sceneNodeMemoryProvider).of(scenario);
          final result = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              _resultRow(
                context,
                reason: reason,
                pick: pick,
                nodeName: nodeName,
                modelName: scenario.isAi ? modelName : null,
                verifiedAt: verifiedAt,
              ),
              if (memory?.manual == true)
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        '已手动指定：${memory!.nodeName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DashboardText.label(context),
                      ),
                    ),
                    TextButton(
                      onPressed: guided
                          ? null
                          : () => unawaited(
                              ref
                                  .read(scenePickProvider.notifier)
                                  .restoreAuto(scenario),
                            ),
                      child: const Text('恢复自动'),
                    ),
                  ],
                ),
              if (pick.pendingManualNode != null)
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        '仍要使用 ${pick.pendingManualNode} 吗？',
                        style: DashboardText.label(context),
                      ),
                    ),
                    TextButton(
                      onPressed: () => unawaited(
                        ref.read(scenePickProvider.notifier).confirmManual(),
                      ),
                      child: const Text('仍要使用'),
                    ),
                  ],
                ),
            ],
          );
          final isAi = scenario == OverseasScenario.ai;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              if (extraWide)
                Row(
                  spacing: 16,
                  children: [
                    SizedBox(width: 180, child: _titleRow(context, status)),
                    Expanded(child: scenarioChips),
                  ],
                )
              else ...[
                _titleRow(context, status),
                scenarioChips,
              ],
              if (wide) ...[
                Row(
                  spacing: 16,
                  children: [
                    Expanded(child: isAi ? aiChips : result),
                    SizedBox(width: 200, child: button),
                  ],
                ),
                if (isAi) result,
              ] else ...[
                if (isAi) aiChips,
                result,
                button,
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _titleRow(BuildContext context, String status) {
    return Row(
      spacing: 8,
      children: [
        const GlyphIcon(AppGlyphs.sparkle, size: 18),
        Expanded(
          child: Text(
            context.appLocalizations.scenePickTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DashboardText.mobileCardTitle(context),
          ),
        ),
        Flexible(
          child: Text(
            status,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DashboardText.label(context),
          ),
        ),
      ],
    );
  }

  Widget _resultRow(
    BuildContext context, {
    required NodeEmptyReason reason,
    required ScenePickState pick,
    required String? nodeName,
    required String? modelName,
    required DateTime? verifiedAt,
  }) {
    final l10n = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final (glyph, text, color) = switch (reason) {
      NodeEmptyReason.signedOut => (
        AppGlyphs.account,
        l10n.scenePickLoginHint,
        colorScheme.onSurfaceVariant,
      ),
      NodeEmptyReason.noPlan => (
        AppGlyphs.warning,
        l10n.accountSummaryNoPlan,
        colorScheme.onSurfaceVariant,
      ),
      NodeEmptyReason.notSynced || NodeEmptyReason.noNodes => (
        AppGlyphs.warning,
        l10n.xboardNodesEmpty,
        colorScheme.onSurfaceVariant,
      ),
      NodeEmptyReason.none when pick.verifying => (
        AppGlyphs.refresh,
        l10n.sceneVerifying,
        colorScheme.onSurfaceVariant,
      ),
      NodeEmptyReason.none when pick.phase == ScenePickPhase.failed => (
        AppGlyphs.warning,
        switch (pick.failure) {
          ScenePickFailure.startFailed => l10n.sceneStartFailed,
          ScenePickFailure.verifyFailed => l10n.sceneVerifyAllFailed(
            _scenarioLabel(pick.scenario ?? OverseasScenario.general),
            pick.triedNodes.join('、'),
          ),
          ScenePickFailure.manualFailed =>
            pick.detail ?? l10n.overseasScenarioNoEligible,
          _ =>
            pick.detail == null
                ? l10n.overseasScenarioNoEligible
                : '${l10n.overseasScenarioNoEligible}\n${pick.detail}',
        },
        colorScheme.error,
      ),
      NodeEmptyReason.none => (
        verifiedAt != null ? AppGlyphs.checkCircle : AppGlyphs.status,
        [
          nodeName ?? l10n.scenePickNoNode,
          if (modelName != null) '${l10n.sceneSummaryModel}：$modelName',
          if (verifiedAt != null && !sceneVerificationExpired(verifiedAt))
            l10n.sceneVerifiedAt(showHourMinute(verifiedAt)),
        ].join(' · '),
        colorScheme.onSurfaceVariant,
      ),
    };
    return PressSurface(
      fill: Colors.transparent,
      shape: AppShape.all(DashboardCorner.block),
      onPressed: reason == NodeEmptyReason.none
          ? () => pushNestedPage<void>(context, const XboardNodesView())
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          spacing: 8,
          children: [
            if (pick.verifying && reason == NodeEmptyReason.none)
              const ActivityIndicator(size: 16)
            else
              GlyphIcon(glyph, size: 18, color: color),
            Expanded(
              child: Text(
                text,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.footnote.of(context).copyWith(color: color),
              ),
            ),
            if (reason == NodeEmptyReason.none)
              GlyphIcon(
                AppGlyphs.chevronForward,
                size: 16,
                color: colorScheme.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
  }

  Widget _pickButton(
    BuildContext context, {
    required bool guided,
    required NodeEmptyReason reason,
    required bool verifying,
    required OverseasScenario scenario,
  }) {
    final l10n = context.appLocalizations;
    final (label, onPressed) = switch (reason) {
      NodeEmptyReason.signedOut => (
        l10n.registerOrLogin,
        () => pushNestedPage<void>(context, const XboardView()),
      ),
      NodeEmptyReason.noPlan => (
        l10n.goBuyPlan,
        () => pushNestedPage<void>(context, const XboardPlansView()),
      ),
      NodeEmptyReason.notSynced || NodeEmptyReason.noNodes => (
        l10n.syncNow,
        () => unawaited(
          globalState.safeRun(
            () => ref.read(xboardProvider.notifier).syncAccount(),
            silence: false,
            title: l10n.syncNow,
          ),
        ),
      ),
      NodeEmptyReason.none when verifying => (
        '取消优选',
        () => ref.read(scenePickProvider.notifier).cancel(),
      ),
      NodeEmptyReason.none => (l10n.scenePickAction, () => _pick(scenario)),
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: FilledButton(
        style: ButtonStyle.from(shape: AppShape.all(DashboardCorner.block)),
        onPressed: onPressed,
        child: verifying && !guided
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  ActivityIndicator(
                    size: 16,
                    color: context.colorScheme.onPrimary,
                  ),
                  Text(l10n.sceneVerifying),
                ],
              )
            : Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

class _SceneChip extends StatelessWidget {
  const _SceneChip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final foreground = selected
        ? colorScheme.onPrimary
        : enabled
        ? colorScheme.onSurface
        : colorScheme.onSurfaceVariant;
    return PressSurface(
      fill: selected ? colorScheme.primary : DashboardColors.of(context).tone,
      shape: AppShape.full,
      selected: selected,
      onPressed: enabled ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Text(
          label,
          maxLines: 1,
          style: AppTextStyle.footnote
              .of(context, emphasized: selected)
              .copyWith(color: foreground),
        ),
      ),
    );
  }
}
