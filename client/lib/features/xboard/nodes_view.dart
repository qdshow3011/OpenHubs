import 'package:shtong/models/models.dart';

import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/quick_connect/scenario.dart';
import 'package:shtong/features/quick_connect/scene_model.dart';
import 'package:shtong/features/quick_connect/scene_verify.dart';
import 'package:shtong/features/quick_connect/state.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/state.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/ui/ui.dart';
import 'package:shtong/views/proxies/card.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'state.dart';
import 'view.dart';

/// Merged node list: subscription proxies (pickable, with delay) joined
/// with panel metadata (rate, online, maintenance, region) by name.
class XboardNodesView extends ConsumerStatefulWidget {
  const XboardNodesView({super.key});

  @override
  ConsumerState<XboardNodesView> createState() => _XboardNodesViewState();
}

class _XboardNodesViewState extends ConsumerState<XboardNodesView> {
  var _query = '';
  var _sort = NodeSort.recommended;
  var _verifying = false;
  String? _manualNodeName;

  /// Scene operations run one at a time; a newer pick supersedes a
  /// queued older one instead of being swallowed by it.
  Future<void> _sceneQueue = Future.value();
  var _sceneGeneration = 0;

  Future<void> _enqueueScene(Future<void> Function() operation) {
    final generation = ++_sceneGeneration;
    final run = _sceneQueue.then((_) async {
      if (generation != _sceneGeneration) return;
      await operation();
    });
    _sceneQueue = run.catchError((Object _) {});
    return run;
  }

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final notifier = ref.read(xboardProvider.notifier);
    await notifier.init().catchError((Object _) {});
    if (ref.read(xboardProvider).authed) {
      await notifier.syncAccount().catchError((Object _) {});
    }
    if (mounted) _validateScenario();
  }

  Future<void> _syncNow() async {
    final summary = await globalState.safeRun(
      () => ref.read(xboardProvider.notifier).syncConfigNow(),
      silence: false,
      title: currentAppLocalizations.xboardNodes,
    );
    if (summary == null) return;
    dialogs.showBanner(
      summary.applied
          ? currentAppLocalizations.configSyncDone(
              summary.syncedAt.show,
              summary.nodes,
              summary.groups,
            )
          : currentAppLocalizations.configSyncOtherProfile,
    );
    if (mounted) _validateScenario();
  }

  List<CatalogNode> _catalog() {
    final delayMap = ref.read(delayDataSourceProvider);
    return buildNodeCatalog(
      groups: ref.read(groupsProvider),
      selectedMap: ref.read(selectedMapProvider),
      panelNodes: ref.read(xboardProvider).servers,
      delays: {for (final byName in delayMap.values) ...byName},
      marks: ref.read(proxyMarksProvider),
    );
  }

  void _selectInGroup(Group group, CatalogNode node, {bool silent = false}) {
    selectGroupProxy(
      ref,
      groupName: group.name,
      groupType: group.type,
      proxyName: node.name,
    );
    if (!ref.read(isStartProvider)) {
      unawaited(ref.read(setupActionProvider.notifier).setRunning(true));
    }
    if (!silent) {
      dialogs.showBanner(
        '${currentAppLocalizations.nodeSelected}: ${node.name}',
      );
    }
  }

  /// Applies a scene end to end: the best node for the scene group is
  /// verified live before anything switches, then the best model for the
  /// scene. Verification runs in the background and never touches the
  /// current connection; a failed candidate falls through to the next
  /// ranked node, and when all fail nothing switches and the tried nodes
  /// are reported. A missing AI overview or entitlement only drops the
  /// model half; the node half still applies and reports alone.
  Future<void> _applyScenario(OverseasScenario scenario) {
    return _enqueueScene(() => _applyScenarioNow(scenario));
  }

  Future<void> _applyScenarioNow(OverseasScenario scenario) async {
    final previousScenario = ref.read(overseasScenarioProvider);
    final app = ref.read(aiAppProvider);
    final task = ref.read(aiTaskProvider);
    final verify = ref.read(sceneVerifyProvider.notifier);
    final ranked = rankScenarioNodes(
      _catalog(),
      scenario,
      demoted: ref.read(sceneVerifyProvider).demotedNames(),
    );
    final group = scenarioGroupFor(
      ref.read(groupsProvider),
      scenario,
      app: app,
    );
    if (ranked.isEmpty || group == null) {
      dialogs.showBanner(
        currentAppLocalizations.overseasScenarioNoEligible,
        level: BannerLevel.warning,
      );
      return;
    }
    // Probing needs a running core; without one every candidate fails.
    // Start it first, and roll the scene back if it will not start so a
    // persisted scene never points at the old node.
    if (!ref.read(isStartProvider)) {
      var started = false;
      try {
        started = await ref.read(setupActionProvider.notifier).setRunning(true);
      } catch (_) {
        started = false;
      }
      if (!mounted) return;
      if (!started && !ref.read(isStartProvider)) {
        ref.read(overseasScenarioProvider.notifier).select(previousScenario);
        dialogs.showBanner(
          currentAppLocalizations.sceneStartFailed,
          level: BannerLevel.warning,
        );
        return;
      }
    }
    ref.read(overseasScenarioProvider.notifier).select(scenario);
    if (mounted) setState(() => _verifying = true);
    SceneVerifyResult result;
    try {
      result = await verifySceneNodes(
        candidates: ranked,
        probeUrl: sceneProbeUrl(scenario, app),
        probe: (node, url) => ref
            .read(proxiesActionProvider.notifier)
            .probeProxy(proxyName: node.name, testUrl: url),
      );
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
    if (!mounted) return;
    for (final attempt in result.tried) {
      if (!attempt.passed) verify.recordFailure(attempt.nodeName);
    }
    final l10n = currentAppLocalizations;
    final node = result.node;
    if (node == null) {
      // Nothing verified: keep the previous scene persisted too, so the
      // stored scene and the live node stay in agreement.
      ref.read(overseasScenarioProvider.notifier).select(previousScenario);
      dialogs.showBanner(
        l10n.sceneVerifyAllFailed(
          _sceneDisplayName(scenario, app, task),
          result.tried.map((attempt) => attempt.nodeName).join('、'),
        ),
        level: BannerLevel.warning,
      );
      return;
    }
    verify.recordSuccess(node.name, at: result.verifiedAt);
    _manualNodeName = null;
    _selectInGroup(group, node, silent: true);
    final verifiedAt = showHourMinute(result.verifiedAt!);
    final modelPick = await _applySceneModel(scenario, app: app, task: task);
    if (!mounted) return;
    if (modelPick == null) {
      dialogs.showBanner(
        '${l10n.nodeSelected}: ${node.name} '
        '(${l10n.sceneVerifiedAt(verifiedAt)})',
      );
      return;
    }
    final overview = ref.read(xboardProvider).aiOverview;
    var modelName = modelPick.modelId;
    for (final model in overview?.chatModels ?? const []) {
      if (model.id == modelPick.modelId) modelName = model.name;
    }
    dialogs.showBanner(
      '${l10n.scenePickDone(node.name, modelName, _sceneDisplayName(scenario, app, task))}'
      '（${_sceneModelReasonText(modelPick.reason)}，'
      '${l10n.sceneVerifiedAt(verifiedAt)}）',
    );
  }

  Future<void> _applyAiApp(AiApp app) {
    return _enqueueScene(() async {
      ref.read(aiAppProvider.notifier).select(app);
      await _applyScenarioNow(OverseasScenario.ai);
    });
  }

  /// A task preference only re-picks the model; the node is already
  /// verified for the app, so no probe runs here. Serialized with any
  /// running scene pick so the two never interleave.
  Future<void> _applyTask(AiTask task) {
    return _enqueueScene(() async {
      ref.read(aiTaskProvider.notifier).select(task);
      if (ref.read(overseasScenarioProvider) != OverseasScenario.ai) return;
      final modelPick = await _applySceneModel(
        OverseasScenario.ai,
        app: ref.read(aiAppProvider),
        task: task,
      );
      if (!mounted || modelPick == null) return;
      final overview = ref.read(xboardProvider).aiOverview;
      var modelName = modelPick.modelId;
      for (final model in overview?.chatModels ?? const []) {
        if (model.id == modelPick.modelId) modelName = model.name;
      }
      dialogs.showBanner(
        '${currentAppLocalizations.sceneModelPicked(modelName)}'
        '（${_sceneModelReasonText(modelPick.reason)}）',
      );
    });
  }

  Future<SceneModelPick?> _applySceneModel(
    OverseasScenario scenario, {
    AiApp app = AiApp.general,
    AiTask task = AiTask.none,
  }) async {
    final notifier = ref.read(xboardProvider.notifier);
    var overview = ref.read(xboardProvider).aiOverview;
    if (overview == null) {
      if (!ref.read(xboardProvider).authed) return null;
      try {
        await notifier.refreshAiOverview();
      } catch (_) {
        return null;
      }
      if (!mounted) return null;
      overview = ref.read(xboardProvider).aiOverview;
    }
    if (overview == null) return null;
    final pick = pickSceneModel(
      models: overview.chatModels,
      scenario: scenario,
      app: app,
      task: task,
      sceneModels: overview.sceneModels,
    );
    if (pick == null) return null;
    ref.read(sceneModelPickProvider.notifier).apply(pick);
    return pick;
  }

  String _sceneModelReasonText(SceneModelReason reason) {
    final l10n = currentAppLocalizations;
    return switch (reason) {
      SceneModelReason.mapping => l10n.sceneReasonMapping,
      SceneModelReason.task => l10n.sceneReasonTask,
      SceneModelReason.provider => l10n.sceneReasonProvider,
      SceneModelReason.cheapest => l10n.sceneReasonCheapest,
      SceneModelReason.first => l10n.sceneReasonDefault,
    };
  }

  void _validateScenario() {
    final scenario = ref.read(overseasScenarioProvider);
    if (scenario == OverseasScenario.general) return;
    final catalog = _catalog();
    if (catalog.isEmpty) return;
    final group = scenarioGroupFor(
      ref.read(groupsProvider),
      scenario,
      app: ref.read(aiAppProvider),
    );
    final selected = group?.getCurrentSelectedName(
      ref.read(selectedMapProvider)[group.name] ?? '',
    );
    if (scenarioSelectionStillEligible(
      nodes: catalog,
      scenario: scenario,
      selectedNodeName: selected,
    )) {
      return;
    }
    unawaited(_applyScenario(scenario));
  }

  void _connect(CatalogNode node) {
    _manualNodeName = node.name;
    final scenario = ref.read(overseasScenarioProvider);
    if (scenario != OverseasScenario.general &&
        scenarioEligible(node, scenario)) {
      final group = scenarioGroupFor(
        ref.read(groupsProvider),
        scenario,
        app: ref.read(aiAppProvider),
      );
      if (group != null) {
        _selectInGroup(group, node);
        return;
      }
    }
    if (scenario.isAi && !scenarioEligible(node, scenario)) {
      ref
          .read(overseasScenarioProvider.notifier)
          .select(OverseasScenario.general);
      dialogs.showBanner(
        currentAppLocalizations.overseasScenarioManualExcluded,
        level: BannerLevel.warning,
      );
    }
    final groupName = node.groupName;
    final groupType = node.groupType;
    if (groupName == null || groupType == null) return;
    selectGroupProxy(
      ref,
      groupName: groupName,
      groupType: groupType,
      proxyName: node.name,
    );
    if (!ref.read(isStartProvider)) {
      unawaited(ref.read(setupActionProvider.notifier).setRunning(true));
    }
    dialogs.showBanner('${currentAppLocalizations.nodeSelected}: ${node.name}');
  }

  String _scenarioLabel(OverseasScenario scenario) {
    final l10n = context.appLocalizations;
    return switch (scenario) {
      OverseasScenario.general => l10n.overseasScenarioGeneral,
      OverseasScenario.streaming => l10n.overseasScenarioStreaming,
      OverseasScenario.social => l10n.sceneOfficeSocial,
      OverseasScenario.work => l10n.sceneOfficeSocial,
      OverseasScenario.smart => l10n.sceneSmart,
      OverseasScenario.global => l10n.sceneGlobal,
      OverseasScenario.ai => l10n.overseasScenarioAi,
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

  String _taskLabel(AiTask task) {
    final l10n = context.appLocalizations;
    return switch (task) {
      AiTask.none => l10n.aiTaskDefault,
      AiTask.chat => l10n.aiTaskChat,
      AiTask.coding => l10n.aiTaskCoding,
      AiTask.translate => l10n.aiTaskTranslate,
      AiTask.longform => l10n.aiTaskLongform,
      AiTask.writing => l10n.aiTaskWriting,
      AiTask.review => l10n.aiTaskReview,
    };
  }

  String _sceneDisplayName(OverseasScenario scenario, AiApp app, AiTask task) {
    if (scenario != OverseasScenario.ai) return _scenarioLabel(scenario);
    final parts = [_scenarioLabel(scenario), _aiAppLabel(app)];
    if (task != AiTask.none) parts.add(_taskLabel(task));
    return parts.join(' · ');
  }

  String _emptyText(NodeEmptyReason reason) {
    final l10n = context.appLocalizations;
    return switch (reason) {
      NodeEmptyReason.signedOut => l10n.nodesEmptySignedOut,
      NodeEmptyReason.notSynced => l10n.nodesEmptyNotSynced,
      NodeEmptyReason.noNodes => l10n.nodesEmptyNoNodes,
      NodeEmptyReason.none => l10n.xboardNodesEmpty,
    };
  }

  String _subtitle(CatalogNode node) {
    final l10n = context.appLocalizations;
    return [
      if (node.rate != null) l10n.proxyRate(formatProxyRate(node.rate!)),
      if (node.maintenance)
        l10n.nodeMaintenance
      else if (node.online != null)
        node.online! ? l10n.xboardNodeOnline : l10n.xboardNodeOffline,
      if (node.favorite) l10n.favorite,
      if (node.recent) l10n.recentUse,
      if (!node.inSubscription) l10n.nodeNotInSubscription,
    ].join(' · ');
  }

  String _delayText(CatalogNode node) {
    final delay = node.delayMs;
    if (delay == null) return '';
    if (delay < 0) return context.appLocalizations.delayFailed;
    return '$delay ms';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(xboardProvider);
    final l10n = context.appLocalizations;
    final groups = ref.watch(groupsProvider);
    final delayMap = ref.watch(delayDataSourceProvider);
    final delays = <String, int?>{
      for (final byName in delayMap.values) ...byName,
    };
    final catalog = buildNodeCatalog(
      groups: groups,
      selectedMap: ref.watch(selectedMapProvider),
      panelNodes: state.servers,
      delays: delays,
      marks: ref.watch(proxyMarksProvider),
    );
    final visible = sortCatalog(filterCatalog(catalog, _query), _sort);
    final grouped = groupCatalogByRegion(visible);
    final hasProfile = ref.watch(
      profilesProvider.select((profiles) => profiles.isNotEmpty),
    );
    final reason = nodeEmptyReason(
      authed: state.authed,
      hasSubscriptionProfile: hasProfile,
      catalogCount: catalog.length,
    );
    final auto = autoSelectNode(catalog);
    final scenario = ref.watch(overseasScenarioProvider);
    final app = ref.watch(aiAppProvider);
    final task = ref.watch(aiTaskProvider);
    final verifyState = ref.watch(sceneVerifyProvider);
    final scenarioGroup = scenarioGroupFor(groups, scenario, app: app);
    final scenarioNode = scenarioGroup?.getCurrentSelectedName(
      ref.watch(selectedMapProvider)[scenarioGroup.name] ?? '',
    );
    final scenarioPick = selectScenarioNode(
      catalog,
      scenario,
      demoted: verifyState.demotedNames(),
    );
    final sceneModelPick = ref.watch(sceneModelPickProvider);
    String? sceneModelName;
    if (sceneModelPick != null) {
      sceneModelName = sceneModelPick.modelId;
      for (final model in state.aiOverview?.chatModels ?? const []) {
        if (model.id == sceneModelPick.modelId) sceneModelName = model.name;
      }
    }
    final currentNodeName = scenarioNode == null || scenarioNode.isEmpty
        ? scenarioPick?.name
        : scenarioNode;
    final verifiedAt = currentNodeName == null
        ? null
        : verifyState.verifiedAtFor(currentNodeName);
    return Scaffold(
      title: l10n.xboardNodes,
      searchState: AppBarSearchState(
        onSearch: (value) => setState(() => _query = value),
      ),
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.bolt,
          tooltip: l10n.delayTest,
          onPressed: groups.isEmpty
              ? null
              : () => unawaited(
                  ref
                      .read(proxiesActionProvider.notifier)
                      .delayTestGroups(groups),
                ),
        ),
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l10n.xboardRefresh,
          isLoading: state.busy,
          onPressed: () => unawaited(_syncNow()),
        ),
      ],
      body: Builder(
        builder: (context) => NullStatusSwitcher(
          isLoading: catalog.isEmpty && state.busy,
          child: ListView(
            padding: context.listInsets.page().copyWith(
              top: context.sectionsTopPadding,
              bottom: 20 + context.bottomInset,
            ),
            children: [
              generateSection(
                title: l10n.overseasAppSelection,
                footer: l10n.overseasScenarioHint,
                items: [
                  ListItem<OverseasScenario>.options(
                    leading: const GlyphIcon(AppGlyphs.sparkle),
                    title: Text(l10n.overseasAppSelection),
                    subtitle: Text(
                      _verifying
                          ? l10n.sceneVerifying
                          : scenarioPick == null
                          ? l10n.overseasScenarioNoEligible
                          : [
                              _sceneDisplayName(scenario, app, task),
                              currentNodeName,
                              sceneModelName,
                              if (_manualNodeName != null &&
                                  _manualNodeName == currentNodeName)
                                l10n.sceneManualNode,
                              if (verifiedAt != null)
                                sceneVerificationExpired(verifiedAt)
                                    ? l10n.sceneVerifiedExpired
                                    : l10n.sceneVerifiedAt(
                                        showHourMinute(verifiedAt),
                                      ),
                            ].whereType<String>().join(' · '),
                    ),
                    options: sceneChoices,
                    value: scenario,
                    textBuilder: _scenarioLabel,
                    onChanged: (value) => unawaited(_applyScenario(value)),
                  ),
                  if (globalModeDirect(
                    mode: ref.watch(
                      patchClashConfigProvider.select((state) => state.mode),
                    ),
                    groups: groups,
                    selectedMap: ref.watch(selectedMapProvider),
                  ))
                    DecorationListItem(
                      leading: const GlyphIcon(AppGlyphs.warning),
                      title: Text(l10n.globalDirectSceneWarning),
                    ),
                  if (scenario == OverseasScenario.ai)
                    ListItem<AiApp>.options(
                      leading: const GlyphIcon(AppGlyphs.sparkle),
                      title: Text(l10n.aiAppSelection),
                      subtitle: Text(_aiAppLabel(app)),
                      options: AiApp.values,
                      value: app,
                      textBuilder: _aiAppLabel,
                      onChanged: (value) => unawaited(_applyAiApp(value)),
                    ),
                  if (scenario == OverseasScenario.ai)
                    ListItem<AiTask>.options(
                      leading: const GlyphIcon(AppGlyphs.sparkle),
                      title: Text(l10n.aiTaskSelection),
                      subtitle: Text(_taskLabel(task)),
                      options: AiTask.values,
                      value: task,
                      textBuilder: _taskLabel,
                      onChanged: (value) => unawaited(_applyTask(value)),
                    ),
                ],
              ),
              generateSection(
                footer: l10n.nodeRateTrafficHint,
                items: [
                  DecorationListItem(
                    leading: const GlyphIcon(AppGlyphs.status),
                    title: Text(
                      catalog
                              .where((node) => node.selected)
                              .firstOrNull
                              ?.name ??
                          l10n.noCurrentNode,
                    ),
                    subtitle: Text(
                      ref.watch(isStartProvider)
                          ? l10n.running
                          : l10n.notRunning,
                    ),
                  ),
                  ListItem<NodeSort>.options(
                    leading: const GlyphIcon(AppGlyphs.sort),
                    title: Text(l10n.sort),
                    options: NodeSort.values,
                    value: _sort,
                    textBuilder: (sort) => switch (sort) {
                      NodeSort.recommended => l10n.sortRecommended,
                      NodeSort.delay => l10n.sortByDelay,
                      NodeSort.rate => l10n.sortByRate,
                    },
                    onChanged: (sort) => setState(() => _sort = sort),
                  ),
                  DecorationListItem(
                    leading: const GlyphIcon(AppGlyphs.sparkle),
                    title: Text(l10n.autoSelectNode),
                    subtitle: Text(auto?.name ?? _emptyText(reason)),
                    onPressed: auto == null ? null : () => _connect(auto),
                  ),
                  if (state.syncError != null)
                    DecorationListItem(
                      leading: const GlyphIcon(AppGlyphs.warning),
                      title: Text(l10n.syncFailedRetry),
                      subtitle: Text(state.syncError!),
                      onPressed: () => unawaited(_refresh()),
                    ),
                ],
              ),
              if (visible.isEmpty)
                generateSection(
                  items: [
                    DecorationListItem(title: Text(_emptyText(reason))),
                    if (reason == NodeEmptyReason.signedOut)
                      ListItem.open(
                        leading: const GlyphIcon(AppGlyphs.account),
                        title: Text(l10n.registerOrLogin),
                        widget: const XboardView(),
                      ),
                    if (reason == NodeEmptyReason.notSynced)
                      DecorationListItem(
                        leading: const GlyphIcon(AppGlyphs.refresh),
                        title: Text(l10n.syncNow),
                        onPressed: () => unawaited(_refresh()),
                      ),
                    if (reason == NodeEmptyReason.noNodes)
                      DecorationListItem(
                        leading: const GlyphIcon(AppGlyphs.refresh),
                        title: Text(l10n.xboardRefresh),
                        onPressed: () => unawaited(_refresh()),
                      ),
                  ],
                ),
              for (final entry in grouped.entries)
                generateSection(
                  title: entry.key,
                  items: [
                    for (final node in entry.value)
                      DecorationListItem(
                        leading: GlyphIcon(
                          node.maintenance || node.online == false
                              ? AppGlyphs.block
                              : AppGlyphs.status,
                        ),
                        title: Text(node.name),
                        subtitle: Text(_subtitle(node)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 8,
                          children: [
                            if (_delayText(node).isNotEmpty)
                              Text(_delayText(node)),
                            if (node.selected)
                              const GlyphIcon(AppGlyphs.checkCircle, size: 18),
                            GestureDetector(
                              onTap: () => ref
                                  .read(proxyMarksProvider.notifier)
                                  .toggleFavorite(node.name),
                              child: GlyphIcon(
                                AppGlyphs.star,
                                size: 18,
                                fill: node.favorite ? 1 : 0,
                              ),
                            ),
                          ],
                        ),
                        onPressed: node.usable ? () => _connect(node) : null,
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

/// After a background subscription sync, re-pick the scene node when the
/// selected one vanished or stopped being eligible. Only while the core
/// is running: a background timer must not start the VPN, and probing
/// needs the core. Silent on success; failures keep the current node.
Future<void> healSceneSelection(WidgetRef ref) async {
  final scenario = ref.read(overseasScenarioProvider);
  if (scenario == OverseasScenario.general) return;
  if (!ref.read(isStartProvider)) return;
  final app = ref.read(aiAppProvider);
  final groups = ref.read(groupsProvider);
  final group = scenarioGroupFor(groups, scenario, app: app);
  if (group == null) return;
  final delayMap = ref.read(delayDataSourceProvider);
  final catalog = buildNodeCatalog(
    groups: groups,
    selectedMap: ref.read(selectedMapProvider),
    panelNodes: ref.read(xboardProvider).servers,
    delays: {for (final byName in delayMap.values) ...byName},
    marks: ref.read(proxyMarksProvider),
  );
  if (catalog.isEmpty) return;
  final selected = group.getCurrentSelectedName(
    ref.read(selectedMapProvider)[group.name] ?? '',
  );
  if (scenarioSelectionStillEligible(
    nodes: catalog,
    scenario: scenario,
    selectedNodeName: selected,
  )) {
    return;
  }
  final ranked = rankScenarioNodes(
    catalog,
    scenario,
    demoted: ref.read(sceneVerifyProvider).demotedNames(),
  );
  if (ranked.isEmpty) return;
  final result = await verifySceneNodes(
    candidates: ranked,
    probeUrl: sceneProbeUrl(scenario, app),
    probe: (node, url) => ref
        .read(proxiesActionProvider.notifier)
        .probeProxy(proxyName: node.name, testUrl: url),
  );
  final verify = ref.read(sceneVerifyProvider.notifier);
  for (final attempt in result.tried) {
    if (!attempt.passed) verify.recordFailure(attempt.nodeName);
  }
  final node = result.node;
  if (node == null) return;
  verify.recordSuccess(node.name, at: result.verifiedAt);
  selectGroupProxy(
    ref,
    groupName: group.name,
    groupType: group.type,
    proxyName: node.name,
  );
}
