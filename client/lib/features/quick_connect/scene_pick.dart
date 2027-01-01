import 'dart:async';

import 'package:shtong/common/zh_hant_text.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'logic.dart';
import 'scenario.dart';
import 'scene_memory.dart';
import 'scene_verify.dart';
import 'state.dart';

enum ScenePickPhase { idle, verifying, done, failed }

enum ScenePickFailure { noEligible, startFailed, verifyFailed }

/// The last scene pick run, shared by the dashboard card, the home node
/// list and any other surface that starts one, so every entry shows the
/// same progress and outcome for the same selection.
class ScenePickState {
  const ScenePickState({
    this.phase = ScenePickPhase.idle,
    this.scenario,
    this.app,
    this.nodeName,
    this.verifiedAt,
    this.failure,
    this.triedNodes = const [],
    this.detail,
    this.manual = false,
  });

  final ScenePickPhase phase;
  final OverseasScenario? scenario;
  final AiApp? app;
  final String? nodeName;
  final DateTime? verifiedAt;
  final ScenePickFailure? failure;
  final List<String> triedNodes;

  /// Plain-language composition behind a failure (counts per reason),
  /// so a failure never reads as a bare "no eligible node".
  final String? detail;

  /// The winning node was the scene's manually specified one.
  final bool manual;

  bool get verifying => phase == ScenePickPhase.verifying;
}

/// Applies a scene end to end: the scene's remembered node (manual
/// first, then the last auto pick while its verification is fresh) or
/// the best ranked node is verified live before anything switches.
/// Scenes never change the AI model (plan6 item 6: manual selection
/// only). Verification never touches the current connection; a failed
/// candidate falls through to the next ranked node, and when all fail
/// nothing switches and the previous scene stays selected. Starting a
/// pick while one is verifying supersedes it (the stale run's result
/// is discarded), and [cancel] abandons the run, so scene buttons are
/// never locked.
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

  /// The probe channel is the Core itself, so a pick needs the Core
  /// answering, not just the UI timer running. When the UI says
  /// connected but the Core status is down (session desync after a
  /// tunnel drop the app missed), every probe fails and the scene
  /// looks node-less; heal through the same restart the connect
  /// toggle uses instead of probing a dead channel (方案七第9项).
  Future<bool> _ensureRunning() async {
    if (ref.read(coreStatusProvider) == CoreStatus.connecting) {
      await waitCoreSettled(() => ref.read(coreStatusProvider));
    }
    if (ref.read(isStartProvider)) {
      if (ref.read(coreStatusProvider) == CoreStatus.connected) {
        return true;
      }
      ref.read(setupActionProvider.notifier).resumeOnRestart();
      try {
        await ref.read(coreActionProvider.notifier).restartCore();
      } catch (_) {
        return false;
      }
      return ref.read(coreStatusProvider) == CoreStatus.connected;
    }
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
    int? maxCandidates,
  }) async {
    final generation = ++_generation;
    // v0.2.18 一期5: 先显后探——所选场景立即选中显示, 探测在后;
    // 失败保留所选, 不跳回旧场景。
    ref.read(overseasScenarioProvider.notifier).select(scenario.canonical);
    if (app != null) {
      ref.read(aiAppProvider.notifier).select(app);
    }
    final effectiveApp = ref.read(aiAppProvider);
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
    // The switch writes into the scene group, and the Core refuses a
    // node that is not a member of it ("proxy not exist"). Candidates
    // therefore come from the group's own members only: the catalog's
    // region rules are wider than the panel's group membership, so an
    // eligible-looking node can still be absent from the group.
    final memberNames = group == null
        ? const <String>{}
        : {for (final proxy in group.all) proxy.name};
    var memory = forceAuto ? null : memories.of(target);
    CatalogNode? remembered;
    if (memory != null) {
      for (final node in catalog) {
        if (node.name == memory.nodeName) remembered = node;
      }
      if (remembered == null ||
          !remembered.usable ||
          !memberNames.contains(remembered.name)) {
        // The remembered node was removed, went into maintenance, or is
        // not in the scene group: drop the memory, fall back to auto.
        ref.read(sceneNodeMemoryProvider.notifier).clear(target);
        memory = null;
        remembered = null;
      }
    }
    final ranked = [
      for (final node in rankScenarioNodes(
        catalog,
        target,
        demoted: ref.read(sceneVerifyProvider).demotedNames(),
      ))
        if (memberNames.contains(node.name)) node,
    ];
    if (group == null || (ranked.isEmpty && remembered == null)) {
      return fail(
        ScenePickFailure.noEligible,
        const [],
        '${breakdown.describe()}${localizeZh('。可手工选节点或同步订阅后重试。')}',
      );
    }
    // Fresh verification on the remembered node: switch straight to it
    // without probing again.
    final verifiedAt = memory?.verifiedAt;
    if (remembered != null &&
        verifiedAt != null &&
        !sceneVerificationExpired(verifiedAt)) {
      ref.read(overseasScenarioProvider.notifier).select(target);
      _selectInGroup(group.name, group.type, remembered.name, startIfOff: true);
      if (stale()) return state;
      return state = ScenePickState(
        phase: ScenePickPhase.done,
        scenario: target,
        app: effectiveApp,
        nodeName: remembered.name,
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
      maxCandidates: maxCandidates ?? sceneVerifyMaxCandidates,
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
        localizeZh(
          '已试 ${result.tried.length} 个节点均连通失败，已保留所选场景与当前连接。'
          '可手工选节点或同步订阅后重试。',
        ),
      );
    }
    verify.recordSuccess(node.name, at: result.verifiedAt);
    _selectInGroup(group.name, group.type, node.name, startIfOff: true);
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
    if (stale()) return state;
    return state = ScenePickState(
      phase: ScenePickPhase.done,
      scenario: target,
      app: effectiveApp,
      nodeName: node.name,
      verifiedAt: result.verifiedAt,
      manual: memory?.manual == true && node.name == memory?.nodeName,
    );
  }

  /// 手工调整： the user tapped [nodeName] for [scenario]. The switch
  /// commits at once; connectivity verification is a hint refreshed
  /// in the background, never a gate on the user's own pick
  /// (方案七第11项: no 仍要使用 confirmation).
  Future<ScenePickState> applyManual(
    OverseasScenario scenario,
    String nodeName,
  ) async {
    final generation = ++_generation;
    final target = scenario.canonical;
    final effectiveApp = ref.read(aiAppProvider);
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
        detail: localizeZh('该节点已不在订阅中，请同步订阅后重试。'),
      );
    }
    if (!group.all.any((proxy) => proxy.name == nodeName)) {
      // The Core would refuse this switch ("proxy not exist"): say why
      // up front instead of probing first and failing at the switch.
      return state = ScenePickState(
        phase: ScenePickPhase.failed,
        scenario: target,
        app: effectiveApp,
        failure: ScenePickFailure.noEligible,
        detail:
            '${localizeZh('节点「')}$nodeName${localizeZh('」不在「')}'
            '${group.name}'
            '${localizeZh('」组内，当前场景下不能切换到它。请换一个节点，或切换场景后再选。')}',
        manual: true,
      );
    }
    final committed = await _commitManual(
      target,
      group,
      nodeName,
      ref.read(sceneVerifyProvider).verifiedAtFor(nodeName),
    );
    unawaited(
      _refreshManualVerification(generation, target, effectiveApp, node),
    );
    return committed;
  }

  /// Background hint only: heals a desynced Core session if needed,
  /// then probes the manually picked node so an expired verification
  /// refreshes itself. A failed probe changes nothing the user sees;
  /// the pick already stands.
  Future<void> _refreshManualVerification(
    int generation,
    OverseasScenario target,
    AiApp effectiveApp,
    CatalogNode node,
  ) async {
    // 方案八第5项： a manual pick while disconnected is free and
    // silent; the background hint must not start the tunnel either.
    if (!ref.read(isStartProvider)) return;
    if (!await _ensureRunning()) return;
    if (generation != _generation || !ref.mounted) return;
    final result = await verifySceneNodes(
      candidates: [node],
      probeUrl: sceneProbeUrl(target, effectiveApp),
      probe: (candidate, url) => ref
          .read(proxiesActionProvider.notifier)
          .probeProxy(proxyName: candidate.name, testUrl: url),
    );
    if (result.node == null ||
        generation != _generation ||
        !ref.mounted ||
        state.nodeName != node.name) {
      return;
    }
    ref
        .read(sceneVerifyProvider.notifier)
        .recordSuccess(node.name, at: result.verifiedAt);
    ref
        .read(sceneNodeMemoryProvider.notifier)
        .remember(
          target,
          SceneNodeMemory(
            nodeName: node.name,
            manual: true,
            verifiedAt: result.verifiedAt,
          ),
        );
    state = ScenePickState(
      phase: ScenePickPhase.done,
      scenario: target,
      app: effectiveApp,
      nodeName: node.name,
      verifiedAt: result.verifiedAt,
      manual: true,
    );
  }

  Future<ScenePickState> _commitManual(
    OverseasScenario target,
    Group group,
    String nodeName,
    DateTime? verifiedAt,
  ) async {
    ref.read(overseasScenarioProvider.notifier).select(target);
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
    return state = ScenePickState(
      phase: ScenePickPhase.done,
      scenario: target,
      app: ref.read(aiAppProvider),
      nodeName: nodeName,
      verifiedAt: verifiedAt,
      manual: true,
    );
  }

  /// 恢复自动： clears the scene's manual node memory and re-runs the
  /// auto node pick for it. (Node only; the AI model is manual-only.)
  Future<ScenePickState> restoreAuto(OverseasScenario scenario) async {
    ref.read(sceneNodeMemoryProvider.notifier).clear(scenario.canonical);
    return apply(scenario, forceAuto: true);
  }

  /// Commits [proxyName] as the one current node （方案八第4–6项）: the
  /// focus moves to it, the scene group and GLOBAL (when it is a
  /// member) both select it, so 首页/列表/场景/手工/配置 never name
  /// different nodes whatever the routing mode. A manual pick while
  /// disconnected only moves the focus — it never starts the tunnel
  /// and never banners （方案八第5项）; the offline selection queue in
  /// changeProxy hands the switch to the Core once it runs. Only an
  /// explicit scene pick passes [startIfOff].
  void _selectInGroup(
    String groupName,
    GroupType groupType,
    String proxyName, {
    bool startIfOff = false,
  }) {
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
        ref.read(focusedNodeProvider.notifier).focus(next);
        _syncGlobalSelection(next);
      }
    }
    if (startIfOff && !ref.read(isStartProvider)) {
      unawaited(ref.read(setupActionProvider.notifier).setRunning(true));
    }
  }

  /// Re-asserts the focused node into the scene group and GLOBAL
  /// without starting anything （方案八第4、6项）: called when the
  /// connection starts （启动读焦点节点） and when the routing rule
  /// changes, so the group that will carry traffic names the focus.
  void syncFocusSelection() {
    final focus = ref.read(focusedNodeProvider);
    if (focus == null || focus.isEmpty) return;
    final group = scenarioGroupFor(
      ref.read(groupsProvider),
      ref.read(overseasScenarioProvider).canonical,
      app: ref.read(aiAppProvider),
    );
    if (group != null &&
        group.all.any((proxy) => proxy.name == focus) &&
        ref.read(proxyNameProvider(group.name)) != focus &&
        (group.type == GroupType.Selector || group.type.isComputedSelected)) {
      ref
          .read(proxiesActionProvider.notifier)
          .changeProxyDebounce(group.name, focus);
    }
    _syncGlobalSelection(focus);
  }

  void _syncGlobalSelection(String proxyName) {
    for (final group in ref.read(groupsProvider)) {
      if (group.name != GroupName.GLOBAL.name) continue;
      if (group.type != GroupType.Selector && !group.type.isComputedSelected) {
        return;
      }
      if (!group.all.any((proxy) => proxy.name == proxyName)) return;
      if (ref.read(proxyNameProvider(group.name)) == proxyName) return;
      ref
          .read(proxiesActionProvider.notifier)
          .changeProxyDebounce(group.name, proxyName);
      return;
    }
  }
}

final scenePickProvider = NotifierProvider<ScenePickNotifier, ScenePickState>(
  ScenePickNotifier.new,
);
