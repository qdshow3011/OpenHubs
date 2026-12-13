import 'dart:async';

import 'package:shtong/common/preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'logic.dart';
import 'scenario.dart';
import 'scene_memory.dart';
import 'scene_model.dart';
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

/// The model a scene picked (or the user picked by hand afterwards),
/// persisted so the node page and the AI page share one selection.
class SceneModelNotifier extends Notifier<SceneModelPick?> {
  var _loaded = false;
  var _touched = false;

  @override
  SceneModelPick? build() {
    unawaited(_load());
    return null;
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    final preferences = Preferences();
    final id = await preferences.getSceneModelId();
    if (!ref.mounted || id == null || _touched) return;
    final reason =
        sceneModelReasonFromKey(await preferences.getSceneModelReason()) ??
        SceneModelReason.first;
    final manual = await preferences.getSceneModelManual();
    if (!ref.mounted || _touched) return;
    state = SceneModelPick(modelId: id, reason: reason, manual: manual);
  }

  void apply(SceneModelPick pick) {
    _touched = true;
    final auto = pick.asAuto();
    state = auto;
    _persist(auto);
  }

  void markManual(String modelId) {
    _touched = true;
    final pick = SceneModelPick(
      modelId: modelId,
      reason: state?.reason ?? SceneModelReason.first,
      manual: true,
    );
    state = pick;
    _persist(pick);
  }

  void _persist(SceneModelPick pick) {
    final preferences = Preferences();
    unawaited(preferences.saveSceneModelId(pick.modelId));
    unawaited(preferences.saveSceneModelReason(pick.reason.name));
    unawaited(preferences.saveSceneModelManual(pick.manual));
  }
}

final sceneModelPickProvider =
    NotifierProvider<SceneModelNotifier, SceneModelPick?>(
      SceneModelNotifier.new,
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
    return OverseasScenario.general;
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
