import 'dart:async';

import 'package:shtong/common/preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'logic.dart';
import 'node_override.dart';
import 'scenario.dart';
import 'scene_memory.dart';
import 'scene_verify.dart';

/// Persisted AI app (level-2 under AI 应用). A stored flat scene from
/// before the simplification migrates here: the app is recovered from the
/// old scenario key when no app was ever stored.
class AiAppNotifier extends Notifier<AiApp> {
  var _loaded = false;
  var _touched = false;

  @override
  AiApp build() {
    unawaited(_load());
    return AiApp.general;
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    final preferences = Preferences();
    final stored = await preferences.getAiApp();
    if (!ref.mounted || _touched) return;
    if (stored != null) {
      state = AiAppInfo.fromStorageKey(stored);
      return;
    }
    final legacy = switch (await preferences.getOverseasScenario()) {
      'chatgpt' => AiApp.chatgpt,
      'claude' => AiApp.claude,
      'muse' => AiApp.muse,
      'gemini' => AiApp.gemini,
      _ => null,
    };
    if (legacy != null && !_touched) {
      state = legacy;
      unawaited(preferences.saveAiApp(legacy.storageKey));
    }
  }

  void select(AiApp app) {
    _touched = true;
    state = app;
    unawaited(Preferences().saveAiApp(app.storageKey));
  }
}

final aiAppProvider = NotifierProvider<AiAppNotifier, AiApp>(AiAppNotifier.new);

/// Persisted task preference inside the selected AI app.
class AiTaskNotifier extends Notifier<AiTask> {
  var _loaded = false;
  var _touched = false;

  @override
  AiTask build() {
    unawaited(_load());
    return AiTask.none;
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    final stored = await Preferences().getAiTask();
    if (!ref.mounted || _touched) return;
    state = AiTaskInfo.fromStorageKey(stored);
  }

  void select(AiTask task) {
    _touched = true;
    state = task;
    unawaited(Preferences().saveAiTask(task.storageKey));
  }
}

final aiTaskProvider = NotifierProvider<AiTaskNotifier, AiTask>(
  AiTaskNotifier.new,
);

/// Session live-verification record: failed nodes are demoted in the next
/// ranking, passed nodes carry their last verified time for display.
class SceneVerifyNotifier extends Notifier<SceneVerifyState> {
  @override
  SceneVerifyState build() => const SceneVerifyState();

  void recordSuccess(String nodeName, {DateTime? at}) {
    final time = at ?? DateTime.now();
    state = SceneVerifyState(
      failedAt: state.failedAt,
      verifiedAt: {...state.verifiedAt, nodeName: time},
    );
  }

  void recordFailure(String nodeName, {DateTime? at}) {
    final time = at ?? DateTime.now();
    state = SceneVerifyState(
      failedAt: {...state.failedAt, nodeName: time},
      verifiedAt: state.verifiedAt,
    );
  }
}

final sceneVerifyProvider =
    NotifierProvider<SceneVerifyNotifier, SceneVerifyState>(
      SceneVerifyNotifier.new,
    );

/// Favorites and recent picks, loaded once from local preferences and kept
/// in memory afterwards. Writes are fire-and-forget name lists; a failed
/// write only loses a mark, never a connection setting.
class ProxyMarksNotifier extends Notifier<ProxyMarks> {
  var _loaded = false;
  var _touched = false;

  @override
  ProxyMarks build() {
    unawaited(_load());
    return const ProxyMarks();
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    final preferences = Preferences();
    final marks = ProxyMarks.fromLists(
      favorites: await preferences.getFavoriteProxies(),
      recent: await preferences.getRecentProxies(),
    );
    if (!ref.mounted || _touched) return;
    state = marks;
  }

  void toggleFavorite(String name) {
    _touched = true;
    state = state.toggleFavorite(name);
    unawaited(Preferences().saveFavoriteProxies(state.favorites.toList()));
  }

  void recordRecent(String name) {
    _touched = true;
    final next = state.recordRecent(name);
    if (identical(next, state)) return;
    state = next;
    unawaited(Preferences().saveRecentProxies(state.recent));
  }
}

final proxyMarksProvider = NotifierProvider<ProxyMarksNotifier, ProxyMarks>(
  ProxyMarksNotifier.new,
);

/// Persisted overseas app / scene selection.
class OverseasScenarioNotifier extends Notifier<OverseasScenario> {
  var _loaded = false;
  var _touched = false;
  var _hadStored = false;
  Future<void>? _loading;

  @override
  OverseasScenario build() {
    _loading = _load();
    unawaited(_loading);
    // OpenHubs: AI 应用 is the default scene card; a stored
    // selection still wins once it loads.
    return OverseasScenario.ai;
  }

  /// Resolves once the stored selection has loaded, reporting whether one
  /// was ever stored; a first open has none and defaults to the AI scene.
  Future<bool> ensureLoaded() async {
    await _loading;
    return _hadStored;
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    final stored = await Preferences().getOverseasScenario();
    _hadStored = stored != null;
    if (!ref.mounted || _touched) return;
    state = OverseasScenarioInfo.fromStorageKey(stored);
  }

  void select(OverseasScenario scenario) {
    _touched = true;
    state = scenario;
    unawaited(Preferences().saveOverseasScenario(scenario.storageKey));
  }
}

final overseasScenarioProvider =
    NotifierProvider<OverseasScenarioNotifier, OverseasScenario>(
      OverseasScenarioNotifier.new,
    );

/// Per-scene remembered nodes, persisted across restarts. A manual
/// memory is never overwritten by the auto pick; clearing it （恢复自动）
/// hands the scene back to the auto pick.
class SceneNodeMemoryNotifier extends Notifier<SceneNodeMemories> {
  var _loaded = false;
  var _touched = false;
  Future<void>? _loading;

  @override
  SceneNodeMemories build() {
    _loading = _load();
    unawaited(_loading);
    return const SceneNodeMemories();
  }

  Future<SceneNodeMemories> ensureLoaded() async {
    await _loading;
    return state;
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    final stored = await Preferences().getSceneNodeMemory();
    if (!ref.mounted || _touched) return;
    state = SceneNodeMemories.decode(stored);
  }

  void remember(OverseasScenario scenario, SceneNodeMemory memory) {
    _touched = true;
    state = state.withMemory(scenario, memory);
    unawaited(Preferences().saveSceneNodeMemory(state.encode()));
  }

  void clear(OverseasScenario scenario) {
    _touched = true;
    state = state.withMemory(scenario, null);
    unawaited(Preferences().saveSceneNodeMemory(state.encode()));
  }
}

final sceneNodeMemoryProvider =
    NotifierProvider<SceneNodeMemoryNotifier, SceneNodeMemories>(
      SceneNodeMemoryNotifier.new,
    );

/// The one focused node （方案八第4项）: every surface （首页第一行、节点
/// 列表勾选、场景行、手工指定、配置） reads this single name, and every
/// pick — manual, scene auto, routing — writes it, so no two places can
/// name different current nodes. Persisted across restarts; null until
/// the first pick, when surfaces fall back to the group selection.
class FocusedNodeNotifier extends Notifier<String?> {
  var _loaded = false;
  var _touched = false;
  Future<void>? _loading;

  @override
  String? build() {
    _loading = _load();
    unawaited(_loading);
    return null;
  }

  Future<String?> ensureLoaded() async {
    await _loading;
    return state;
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    final stored = await Preferences().getFocusedNode();
    if (!ref.mounted || _touched) return;
    if (stored != null && stored.isNotEmpty) state = stored;
  }

  void focus(String name) {
    if (name.isEmpty) return;
    _touched = true;
    if (state != name) state = name;
    unawaited(Preferences().saveFocusedNode(name));
  }
}

final focusedNodeProvider = NotifierProvider<FocusedNodeNotifier, String?>(
  FocusedNodeNotifier.new,
);

/// Local node edits （方案八第7项）, persisted outside the subscription
/// profile so updates never overwrite them.
class NodeOverridesNotifier extends Notifier<NodeOverrides> {
  var _loaded = false;
  var _touched = false;
  Future<void>? _loading;

  @override
  NodeOverrides build() {
    _loading = _load();
    unawaited(_loading);
    return {};
  }

  Future<NodeOverrides> ensureLoaded() async {
    await _loading;
    return state;
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    final stored = await Preferences().getNodeOverrides();
    if (!ref.mounted || _touched) return;
    state = decodeNodeOverrides(stored);
  }

  bool hasOverride(String nodeName) => state.containsKey(nodeName);

  void save(String nodeName, Map<String, Object?> fields) {
    _touched = true;
    state = {...state, nodeName: fields};
    unawaited(Preferences().saveNodeOverrides(encodeNodeOverrides(state)));
  }

  void clear(String nodeName) {
    if (!state.containsKey(nodeName)) return;
    _touched = true;
    state = {...state}..remove(nodeName);
    unawaited(Preferences().saveNodeOverrides(encodeNodeOverrides(state)));
  }
}

final nodeOverridesProvider =
    NotifierProvider<NodeOverridesNotifier, NodeOverrides>(
      NodeOverridesNotifier.new,
    );
