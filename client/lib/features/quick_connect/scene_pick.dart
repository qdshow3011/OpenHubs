import 'dart:async';

import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'logic.dart';
import 'scenario.dart';
import 'scene_memory.dart';
import 'scene_model.dart';
import 'scene_verify.dart';
import 'state.dart';

enum ScenePickPhase { idle, verifying, done, failed }

enum ScenePickFailure { noEligible, startFailed, verifyFailed, manualFailed }

/// The last scene pick run, shared by the dashboard card, the home node
/// list and any other surface that starts one, so every entry shows the
/// same progress and outcome for the same selection.
class ScenePickState {
  const ScenePickState({
    this.phase = ScenePickPhase.idle,
    this.scenario,
    this.app,
    this.nodeName,
    this.modelName,
    this.verifiedAt,
    this.failure,
    this.triedNodes = const [],
    this.detail,
    this.manual = false,
    this.pendingManualNode,
  });

  final ScenePickPhase phase;
  final OverseasScenario? scenario;
  final AiApp? app;
  final String? nodeName;
  final String? modelName;
  final DateTime? verifiedAt;
  final ScenePickFailure? failure;
  final List<String> triedNodes;

  /// Plain-language composition behind a failure (counts per reason),
  /// so a failure never reads as a bare "no eligible node".
  final String? detail;

  /// The winning node was the scene's manually specified one.
  final bool manual;

  /// A manually tapped node whose probe failed; the UI asks whether to
  /// use it anyway instead of switching silently.
  final String? pendingManualNode;

  bool get verifying => phase == ScenePickPhase.verifying;
}

/// Applies a scene end to end: the scene's remembered node (manual
/// first, then the last auto pick while its verification is fresh) or
/// the best ranked node is verified live before anything switches, then
/// the best model for the scene. Verification never touches the current
/// connection; a failed candidate falls through to the next ranked node,
/// and when all fail nothing switches and the previous scene stays
/// selected. Starting a pick while one is verifying supersedes it (the
/// stale run's result is discarded), and [cancel] abandons the run, so
/// scene buttons are never locked. A missing AI overview or entitlement
/// only drops the model half.
class ScenePickNotifier extends Notifier<ScenePickState> {
  var _generation = 0;

  @override
  ScenePickState build() => const ScenePickState();

  /// Abandons the verifying run; its late result changes nothing.
  void cancel() {
    if (!state.verifying) return;
    _generation++;
    state = ScenePickState(scenario: state.scenario, app: state.app);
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

  Future<bool> _ensureRunning() async {
    if (ref.read(isStartProvider)) return true;
    var started = false;
    try {
      started = await ref.read(setupActionProvider.notifier).setRunning(true);
    } catch (_) {
      started = false;
    }
    return started || ref.read(isStartProvider);
  }

  Future<ScenePickState> apply(
    OverseasScenario scenario, {
    AiApp? app,
    bool forceAuto = false,
  }) async {
    final generation = ++_generation;
    final previousScenario = ref.read(overseasScenarioProvider);
    if (app != null) {
      ref.read(aiAppProvider.notifier).select(app);
    }
    final effectiveApp = ref.read(aiAppProvider);
    final task = ref.read(aiTaskProvider);
    final target = scenario.canonical;
    state = ScenePickState(
      phase: ScenePickPhase.verifying,
      scenario: target,
      app: effectiveApp,
    );
    bool stale() => generation != _generation || !ref.mounted;
    ScenePickState fail(
      ScenePickFailure failure, [
      List<String> tried = const [],
      String? detail,
    ]) {
      if (stale()) return state;
      ref.read(overseasScenarioProvider.notifier).select(previousScenario);
      return state = ScenePickState(
        phase: ScenePickPhase.failed,
        scenario: target,
        app: effectiveApp,
        failure: failure,
        triedNodes: tried,
        detail: detail,
      );
    }

    final catalog = _catalog();
    final breakdown = sceneEligibilityBreakdown(catalog, target);
    final group = scenarioGroupFor(
      ref.read(groupsProvider),
      target,
      app: effectiveApp,
    );
    final memories = await ref
        .read(sceneNodeMemoryProvider.notifier)
        .ensureLoaded();
    if (stale()) return state;
    var memory = forceAuto ? null : memories.of(target);
    CatalogNode? remembered;
    if (memory != null) {
      for (final node in catalog) {
        if (node.name == memory.nodeName) remembered = node;
      }
      if (remembered == null || !remembered.usable) {
        // The remembered node was removed or went into maintenance:
        // drop the memory and fall back to the auto pick.
        ref.read(sceneNodeMemoryProvider.notifier).clear(target);
        memory = null;
        remembered = null;
      }
    }
    final ranked = rankScenarioNodes(
      catalog,
      target,
      demoted: ref.read(sceneVerifyProvider).demotedNames(),
    );
    if (group == null || (ranked.isEmpty && remembered == null)) {
      return fail(
        ScenePickFailure.noEligible,
        const [],
        '${breakdown.describe()}。可手工选节点或同步订阅后重试。',
      );
    }
    // Fresh verification on the remembered node: switch straight to it
    // without probing again.
    final verifiedAt = memory?.verifiedAt;
    if (remembered != null &&
        verifiedAt != null &&
        !sceneVerificationExpired(verifiedAt)) {
      ref.read(overseasScenarioProvider.notifier).select(target);
      _applyMode(target);
      _selectInGroup(group.name, group.type, remembered.name);
      final modelName = await _applySceneModel(
        target,
        app: effectiveApp,
        task: task,
      );
      if (stale()) return state;
      return state = ScenePickState(
        phase: ScenePickPhase.done,
        scenario: target,
        app: effectiveApp,
        nodeName: remembered.name,
        modelName: modelName,
        verifiedAt: verifiedAt,
        manual: memory?.manual ?? false,
      );
    }
    if (!await _ensureRunning()) {
      if (stale()) return state;
      return fail(ScenePickFailure.startFailed);
    }
    if (stale()) return state;
    ref.read(overseasScenarioProvider.notifier).select(target);
    // The remembered node probes first; a manual one is the only
    // candidate, because the auto pick must not override it.
    final candidates = <CatalogNode>[
      ?remembered,
      if (memory?.manual != true)
        for (final node in ranked)
          if (node.name != remembered?.name) node,
    ];
    final result = await verifySceneNodes(
      candidates: candidates,
      probeUrl: sceneProbeUrl(target, effectiveApp),
      probe: (node, url) => ref
          .read(proxiesActionProvider.notifier)
          .probeProxy(proxyName: node.name, testUrl: url),
    );
    if (stale()) return state;
    final verify = ref.read(sceneVerifyProvider.notifier);
    for (final attempt in result.tried) {
      if (!attempt.passed) verify.recordFailure(attempt.nodeName);
    }
    final node = result.node;
    if (node == null) {
      return fail(
        ScenePickFailure.verifyFailed,
        [for (final attempt in result.tried) attempt.nodeName],
        '${breakdown.describe()}；已试 ${result.tried.length} 个节点均连通失败。'
        '可手工选节点或同步订阅后重试。',
      );
    }
    verify.recordSuccess(node.name, at: result.verifiedAt);
    _applyMode(target);
    _selectInGroup(group.name, group.type, node.name);
    ref
        .read(sceneNodeMemoryProvider.notifier)
        .remember(
          target,
          SceneNodeMemory(
            nodeName: node.name,
            manual: memory?.manual == true && node.name == memory?.nodeName,
            verifiedAt: result.verifiedAt,
          ),
        );
    final modelName = await _applySceneModel(
      target,
      app: effectiveApp,
      task: task,
    );
    if (stale()) return state;
    return state = ScenePickState(
      phase: ScenePickPhase.done,
      scenario: target,
      app: effectiveApp,
      nodeName: node.name,
      modelName: modelName,
      verifiedAt: result.verifiedAt,
      manual: memory?.manual == true && node.name == memory?.nodeName,
    );
  }

  /// 手工调整： the user tapped [nodeName] for [scenario]. The node is
  /// probed first; a failed probe parks it as [ScenePickState
  /// .pendingManualNode] for the UI to confirm, never a silent switch.
  Future<ScenePickState> applyManual(
    OverseasScenario scenario,
    String nodeName,
  ) async {
    final generation = ++_generation;
    final target = scenario.canonical;
    final effectiveApp = ref.read(aiAppProvider);
    state = ScenePickState(
      phase: ScenePickPhase.verifying,
      scenario: target,
      app: effectiveApp,
      manual: true,
    );
    bool stale() => generation != _generation || !ref.mounted;
    final catalog = _catalog();
    CatalogNode? node;
    for (final item in catalog) {
      if (item.name == nodeName) node = item;
    }
    final group = scenarioGroupFor(
      ref.read(groupsProvider),
      target,
      app: effectiveApp,
    );
    if (node == null || group == null) {
      return state = ScenePickState(
        phase: ScenePickPhase.failed,
        scenario: target,
        app: effectiveApp,
        failure: ScenePickFailure.noEligible,
        detail: '该节点已不在订阅中，请同步订阅后重试。',
      );
    }
    if (!await _ensureRunning()) {
      if (stale()) return state;
      return state = ScenePickState(
        phase: ScenePickPhase.failed,
        scenario: target,
        app: effectiveApp,
        failure: ScenePickFailure.startFailed,
        pendingManualNode: nodeName,
      );
    }
    if (stale()) return state;
    final result = await verifySceneNodes(
      candidates: [node],
      probeUrl: sceneProbeUrl(target, effectiveApp),
      probe: (candidate, url) => ref
          .read(proxiesActionProvider.notifier)
          .probeProxy(proxyName: candidate.name, testUrl: url),
    );
    if (stale()) return state;
    if (result.node == null) {
      ref.read(sceneVerifyProvider.notifier).recordFailure(nodeName);
      return state = ScenePickState(
        phase: ScenePickPhase.failed,
        scenario: target,
        app: effectiveApp,
        failure: ScenePickFailure.manualFailed,
        triedNodes: [nodeName],
        detail: '手工指定的节点连通验证失败，未切换。仍要使用它吗？',
        manual: true,
        pendingManualNode: nodeName,
      );
    }
    return _commitManual(target, group, nodeName, result.verifiedAt);
  }

  /// The user confirmed using a manually tapped node despite its failed
  /// probe.
  Future<ScenePickState> confirmManual() async {
    final pending = state.pendingManualNode;
    final target = state.scenario;
    if (pending == null || target == null) return state;
    final group = scenarioGroupFor(
      ref.read(groupsProvider),
      target,
      app: ref.read(aiAppProvider),
    );
    if (group == null) return state;
    return _commitManual(target, group, pending, null);
  }

  Future<ScenePickState> _commitManual(
    OverseasScenario target,
    Group group,
    String nodeName,
    DateTime? verifiedAt,
  ) async {
    ref.read(overseasScenarioProvider.notifier).select(target);
    _applyMode(target);
    _selectInGroup(group.name, group.type, nodeName);
    if (verifiedAt != null) {
      ref
          .read(sceneVerifyProvider.notifier)
          .recordSuccess(nodeName, at: verifiedAt);
    }
    ref
        .read(sceneNodeMemoryProvider.notifier)
        .remember(
          target,
          SceneNodeMemory(
            nodeName: nodeName,
            manual: true,
            verifiedAt: verifiedAt,
          ),
        );
    final modelName = await _applySceneModel(
      target,
      app: ref.read(aiAppProvider),
      task: ref.read(aiTaskProvider),
    );
    if (!ref.mounted) return state;
    return state = ScenePickState(
      phase: ScenePickPhase.done,
      scenario: target,
      app: ref.read(aiAppProvider),
      nodeName: nodeName,
      modelName: modelName,
      verifiedAt: verifiedAt,
      manual: true,
    );
  }

  /// 恢复自动： clears the scene's manual memory and re-runs the auto
  /// pick for it.
  Future<ScenePickState> restoreAuto(OverseasScenario scenario) async {
    ref.read(sceneNodeMemoryProvider.notifier).clear(scenario.canonical);
    return apply(scenario, forceAuto: true);
  }

  /// Mode follows the committed scene only: a failed pick keeps the
  /// previous scene and its mode. changeMode pushes the new mode to
  /// the running core (updateParams), so it applies without a restart.
  void _applyMode(OverseasScenario scenario) {
    if (ref.read(patchClashConfigProvider).mode != scenario.mode) {
      ref.read(setupActionProvider.notifier).changeMode(scenario.mode);
    }
  }

  void _selectInGroup(String groupName, GroupType groupType, String proxyName) {
    if (groupType.isComputedSelected || groupType == GroupType.Selector) {
      final current = ref.read(proxyNameProvider(groupName));
      final next = groupType.isComputedSelected
          ? (current == proxyName ? '' : proxyName)
          : proxyName;
      ref
          .read(proxiesActionProvider.notifier)
          .changeProxyDebounce(groupName, next);
      if (next.isNotEmpty) {
        ref.read(proxyMarksProvider.notifier).recordRecent(next);
      }
    }
    if (!ref.read(isStartProvider)) {
      unawaited(ref.read(setupActionProvider.notifier).setRunning(true));
    }
  }

  Future<String?> _applySceneModel(
    OverseasScenario scenario, {
    required AiApp app,
    required AiTask task,
  }) async {
    var overview = ref.read(xboardProvider).aiOverview;
    if (overview == null) {
      if (!ref.read(xboardProvider).authed) return null;
      try {
        await ref.read(xboardProvider.notifier).refreshAiOverview();
      } catch (_) {
        return null;
      }
      if (!ref.mounted) return null;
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
    for (final model in overview.chatModels) {
      if (model.id == pick.modelId) return model.name;
    }
    return pick.modelId;
  }
}

final scenePickProvider = NotifierProvider<ScenePickNotifier, ScenePickState>(
  ScenePickNotifier.new,
);
