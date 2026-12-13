import 'dart:async';

import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'logic.dart';
import 'scenario.dart';
import 'scene_model.dart';
import 'scene_verify.dart';
import 'state.dart';

enum ScenePickPhase { idle, verifying, done, failed }

enum ScenePickFailure { noEligible, startFailed, verifyFailed }

/// The last scene pick run, shared by the dashboard card and any other
/// surface that starts one, so every entry shows the same progress and
/// outcome for the same selection.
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
  });

  final ScenePickPhase phase;
  final OverseasScenario? scenario;
  final AiApp? app;
  final String? nodeName;
  final String? modelName;
  final DateTime? verifiedAt;
  final ScenePickFailure? failure;
  final List<String> triedNodes;

  bool get verifying => phase == ScenePickPhase.verifying;
}

/// Applies a scene end to end: the best node for the scene group is
/// verified live before anything switches, then the best model for the
/// scene. Verification never touches the current connection; a failed
/// candidate falls through to the next ranked node, and when all fail
/// nothing switches and the previous scene stays selected. A missing AI
/// overview or entitlement only drops the model half.
class ScenePickNotifier extends Notifier<ScenePickState> {
  @override
  ScenePickState build() => const ScenePickState();

  Future<ScenePickState> apply(OverseasScenario scenario, {AiApp? app}) async {
    if (state.verifying) return state;
    final previousScenario = ref.read(overseasScenarioProvider);
    if (app != null) {
      ref.read(aiAppProvider.notifier).select(app);
    }
    final effectiveApp = ref.read(aiAppProvider);
    final task = ref.read(aiTaskProvider);
    state = ScenePickState(
      phase: ScenePickPhase.verifying,
      scenario: scenario,
      app: effectiveApp,
    );
    ScenePickState fail(
      ScenePickFailure failure, [
      List<String> tried = const [],
    ]) {
      ref.read(overseasScenarioProvider.notifier).select(previousScenario);
      return state = ScenePickState(
        phase: ScenePickPhase.failed,
        scenario: scenario,
        app: effectiveApp,
        failure: failure,
        triedNodes: tried,
      );
    }

    final delayMap = ref.read(delayDataSourceProvider);
    final catalog = buildNodeCatalog(
      groups: ref.read(groupsProvider),
      selectedMap: ref.read(selectedMapProvider),
      panelNodes: ref.read(xboardProvider).servers,
      delays: {for (final byName in delayMap.values) ...byName},
      marks: ref.read(proxyMarksProvider),
    );
    final ranked = rankScenarioNodes(
      catalog,
      scenario,
      demoted: ref.read(sceneVerifyProvider).demotedNames(),
    );
    final group = scenarioGroupFor(
      ref.read(groupsProvider),
      scenario,
      app: effectiveApp,
    );
    if (ranked.isEmpty || group == null) {
      return fail(ScenePickFailure.noEligible);
    }
    // Probing needs a running core; without one every candidate fails.
    if (!ref.read(isStartProvider)) {
      var started = false;
      try {
        started = await ref.read(setupActionProvider.notifier).setRunning(true);
      } catch (_) {
        started = false;
      }
      if (!ref.mounted) return state;
      if (!started && !ref.read(isStartProvider)) {
        return fail(ScenePickFailure.startFailed);
      }
    }
    ref.read(overseasScenarioProvider.notifier).select(scenario);
    final result = await verifySceneNodes(
      candidates: ranked,
      probeUrl: sceneProbeUrl(scenario, effectiveApp),
      probe: (node, url) => ref
          .read(proxiesActionProvider.notifier)
          .probeProxy(proxyName: node.name, testUrl: url),
    );
    if (!ref.mounted) return state;
    final verify = ref.read(sceneVerifyProvider.notifier);
    for (final attempt in result.tried) {
      if (!attempt.passed) verify.recordFailure(attempt.nodeName);
    }
    final node = result.node;
    if (node == null) {
      return fail(ScenePickFailure.verifyFailed, [
        for (final attempt in result.tried) attempt.nodeName,
      ]);
    }
    verify.recordSuccess(node.name, at: result.verifiedAt);
    _selectInGroup(group.name, group.type, node.name);
    final modelName = await _applySceneModel(
      scenario,
      app: effectiveApp,
      task: task,
    );
    if (!ref.mounted) return state;
    return state = ScenePickState(
      phase: ScenePickPhase.done,
      scenario: scenario,
      app: effectiveApp,
      nodeName: node.name,
      modelName: modelName,
      verifiedAt: result.verifiedAt,
    );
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
