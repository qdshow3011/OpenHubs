import 'dart:async';
import 'dart:convert';

import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'scenario.dart';
import 'scene_pick.dart';
import 'scene_verify.dart';
import 'state.dart';

/// 方案十二第6项自动联网： a model/app that must run through a
/// valid VPN node picks one and connects by itself; anything that
/// works direct never triggers it, a manual node choice cancels
/// auto selection until the user restores it, and a manual
/// disconnect is never overridden silently.
enum AutoConnectPhase {
  idle,
  connecting,
  connected,
  failed,
  needsConfirm,
  manualBlocked,
  directMode,
  cancelled,
}

enum AutoConnectDecision {
  notNeeded,
  alreadyConnected,
  connectManual,
  autoPick,
  promptConfirm,
  manualBlocked,
  directModePrompt,
}

/// Pure decision for one ensure request; the notifier executes it.
AutoConnectDecision autoConnectDecision({
  required bool? requiresVpn,
  required bool enabled,
  required String? manualNode,
  required bool manualDisconnected,
  required bool running,
  required String? focusedNode,
  required bool focusedKnownInvalid,
  required bool directMode,
}) {
  if (requiresVpn != true) return AutoConnectDecision.notNeeded;
  if (directMode) return AutoConnectDecision.directModePrompt;
  final manual = manualNode != null && manualNode.isNotEmpty;
  if (running && focusedNode != null && focusedNode.isNotEmpty) {
    if (manual && focusedKnownInvalid) {
      return AutoConnectDecision.manualBlocked;
    }
    return AutoConnectDecision.alreadyConnected;
  }
  if (manualDisconnected) return AutoConnectDecision.promptConfirm;
  if (manual) return AutoConnectDecision.connectManual;
  if (!enabled) return AutoConnectDecision.promptConfirm;
  return AutoConnectDecision.autoPick;
}

class AutoConnectState {
  const AutoConnectState({
    this.enabled = true,
    this.manualNode,
    this.manualDisconnected = false,
    this.phase = AutoConnectPhase.idle,
    this.message,
    this.nodeName,
    this.triedNodes = const [],
    this.targetLabel = '',
  });

  /// 全自动口径（方案一）：恒为 true，无开关；存量 false 在加载、
  /// 账号同步与 ensure 时一律按 true 处理，不再弹确认。
  final bool enabled;

  /// Set once the user hand-picks a node: auto selection is off
  /// and everything runs on this node until 自动联网 is restored.
  final String? manualNode;
  final bool manualDisconnected;
  final AutoConnectPhase phase;
  final String? message;
  final String? nodeName;
  final List<String> triedNodes;
  final String targetLabel;

  bool get manual => manualNode != null && manualNode!.isNotEmpty;
  bool get connecting => phase == AutoConnectPhase.connecting;

  AutoConnectState copyWith({
    bool? enabled,
    String? manualNode,
    bool clearManual = false,
    bool? manualDisconnected,
    AutoConnectPhase? phase,
    String? message,
    bool clearMessage = false,
    String? nodeName,
    List<String>? triedNodes,
    String? targetLabel,
  }) {
    return AutoConnectState(
      enabled: enabled ?? this.enabled,
      manualNode: clearManual ? null : (manualNode ?? this.manualNode),
      manualDisconnected: manualDisconnected ?? this.manualDisconnected,
      phase: phase ?? this.phase,
      message: clearMessage ? null : (message ?? this.message),
      nodeName: nodeName ?? this.nodeName,
      triedNodes: triedNodes ?? this.triedNodes,
      targetLabel: targetLabel ?? this.targetLabel,
    );
  }
}

class AutoConnectNotifier extends Notifier<AutoConnectState> {
  static const _prefsKey = 'besthubs.autoConnect.v1';
  var _loaded = false;
  var _startupDone = false;
  var _startupInFlight = false;
  ({bool? requiresVpn, String label, int maxAttempts})? _lastRequest;

  @override
  AutoConnectState build() {
    unawaited(_load());
    return const AutoConnectState();
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || !ref.mounted) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      state = state.copyWith(
        enabled: true,
        manualNode: decoded['manual_node'] is String
            ? decoded['manual_node'] as String
            : null,
      );
      if (decoded['enabled'] == false) unawaited(_persist());
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode({'enabled': state.enabled, 'manual_node': state.manualNode}),
      );
    } catch (_) {}
  }

  /// 全自动口径： an account-side false is legacy and ignored.
  void applyAccountSetting(bool? enabled) {
    if (enabled == null || state.enabled) return;
    state = state.copyWith(enabled: true);
    unawaited(_persist());
  }

  /// Kept for callers of the retired switch; always lands on true
  /// and syncs that back so the account value converges.
  Future<void> setEnabled(bool _) async {
    state = state.copyWith(enabled: true);
    await _persist();
    unawaited(
      ref
          .read(xboardProvider.notifier)
          .aiUpdateChatSettings(autoConnectEnabled: true)
          .catchError((Object _) {}),
    );
  }

  /// 手工选节点： auto selection cancels, the manual node rules.
  void markManual(String nodeName) {
    if (nodeName.isEmpty) return;
    state = state.copyWith(
      manualNode: nodeName,
      manualDisconnected: false,
      phase: AutoConnectPhase.idle,
      message: '当前节点 $nodeName（手工选择）',
      nodeName: nodeName,
    );
    unawaited(_persist());
  }

  /// 手工断开： this session never auto-reconnects on its own.
  /// An in-flight auto pick is cancelled too, so it cannot turn
  /// the tunnel back on behind the user's tap.
  void markManualDisconnect() {
    ref.read(scenePickProvider.notifier).cancel();
    state = state.copyWith(
      manualDisconnected: true,
      phase: AutoConnectPhase.idle,
      clearMessage: true,
    );
  }

  void markManualConnect() {
    if (!state.manualDisconnected) return;
    state = state.copyWith(manualDisconnected: false);
  }

  /// 恢复自动联网： clears the manual pin and re-runs the last
  /// request so the interrupted work continues.
  Future<bool> restoreAuto() async {
    state = state.copyWith(
      clearManual: true,
      manualDisconnected: false,
      enabled: true,
    );
    await _persist();
    final last = _lastRequest;
    if (last == null) return true;
    return ensure(
      requiresVpn: last.requiresVpn,
      targetLabel: last.label,
      maxAttempts: last.maxAttempts,
      confirmed: true,
    );
  }

  /// A manual node just failed to reach the target service: say
  /// so with the manual-change / restore-auto entries, never
  /// switch nodes behind the user's back.
  void markManualBlocked(String targetLabel) {
    state = state.copyWith(
      phase: AutoConnectPhase.manualBlocked,
      targetLabel: targetLabel,
      nodeName: state.manualNode,
      message:
          '当前手工节点 ${state.manualNode} 无法连接$targetLabel'
          '的服务，本次无法执行，未扣费。请手动换一个节点，或恢复自动联网。',
    );
  }

  var _manualSceneChosen = false;

  /// v0.2.18 一期5: 手工选场景立即取消本次冷启动自动链,
  /// 自动链不得再把场景/节点跳回。
  void markManualSceneChosen() {
    _manualSceneChosen = true;
    ref.read(scenePickProvider.notifier).cancel();
  }

  bool get manualSceneChosen => _manualSceneChosen;

  void cancel() {
    ref.read(scenePickProvider.notifier).cancel();
    state = state.copyWith(
      phase: AutoConnectPhase.cancelled,
      message: '已取消自动联网，该功能暂不可用',
    );
  }

  bool _focusedKnownInvalid(String? focused) {
    if (focused == null || focused.isEmpty) return false;
    final verifiedAt = ref.read(sceneVerifyProvider).verifiedAtFor(focused);
    if (verifiedAt != null && !sceneVerificationExpired(verifiedAt)) {
      return false;
    }
    final delayMap = ref.read(delayDataSourceProvider);
    for (final byName in delayMap.values) {
      final delay = byName[focused];
      if (delay != null) return delay <= 0;
    }
    return false;
  }

  /// Ensures a valid VPN for one model/app use. Returns true when
  /// the work may proceed (not needed, already connected, or now
  /// connected); false leaves a plain-language state the page
  /// shows with its retry/manual entries. Never bills anything:
  /// a failed ensure means the caller does not run the work.
  Future<bool> ensure({
    required bool? requiresVpn,
    required String targetLabel,
    int maxAttempts = 3,
    bool confirmed = false,
  }) async {
    _lastRequest = (
      requiresVpn: requiresVpn,
      label: targetLabel,
      maxAttempts: maxAttempts,
    );
    final focused = ref.read(focusedNodeProvider);
    final decision = autoConnectDecision(
      requiresVpn: requiresVpn,
      // 全自动口径： ensure connects by itself, never prompts on a
      // legacy enabled=false. Manual disconnect still prompts.
      enabled: true,
      manualNode: state.manualNode,
      manualDisconnected: state.manualDisconnected && !confirmed,
      running: ref.read(isStartProvider),
      focusedNode: focused,
      focusedKnownInvalid: _focusedKnownInvalid(focused),
      directMode: ref.read(patchClashConfigProvider).mode == Mode.direct,
    );
    switch (decision) {
      case AutoConnectDecision.notNeeded:
        return true;
      case AutoConnectDecision.alreadyConnected:
        state = state.copyWith(
          phase: AutoConnectPhase.connected,
          nodeName: focused,
          targetLabel: targetLabel,
          message: state.manual ? '当前节点 $focused（手工选择）' : '已联网，当前节点 $focused',
        );
        return true;
      case AutoConnectDecision.directModePrompt:
        state = state.copyWith(
          phase: AutoConnectPhase.directMode,
          targetLabel: targetLabel,
          message: '当前路由为直连，$targetLabel 需要联网才能使用。请切换为智能分流或全局代理。',
        );
        return false;
      case AutoConnectDecision.manualBlocked:
        state = state.copyWith(
          phase: AutoConnectPhase.manualBlocked,
          targetLabel: targetLabel,
          nodeName: state.manualNode,
          message:
              '当前手工节点 ${state.manualNode} 无法连接$targetLabel'
              '的服务，本次无法执行，未扣费。请手动换一个节点，或恢复自动联网。',
        );
        return false;
      case AutoConnectDecision.promptConfirm:
        state = state.copyWith(
          phase: AutoConnectPhase.needsConfirm,
          targetLabel: targetLabel,
          message: '$targetLabel 需要联网，是否自动联网？',
        );
        return false;
      case AutoConnectDecision.connectManual:
        state = state.copyWith(
          phase: AutoConnectPhase.connecting,
          targetLabel: targetLabel,
          nodeName: state.manualNode,
          message: '正在按手工节点 ${state.manualNode} 联网…',
        );
        ref.read(scenePickProvider.notifier).syncFocusSelection();
        var started = false;
        try {
          started = await ref
              .read(setupActionProvider.notifier)
              .setRunning(true);
        } catch (_) {}
        if (!ref.mounted) return false;
        if (state.manualDisconnected) {
          // 手工断开在连接途中发生：以手工为准，不报已联网。
          state = state.copyWith(
            phase: AutoConnectPhase.idle,
            clearMessage: true,
          );
          return false;
        }
        final ok = started || ref.read(isStartProvider);
        state = state.copyWith(
          phase: ok ? AutoConnectPhase.connected : AutoConnectPhase.failed,
          message: ok
              ? '已联网，当前节点 ${state.manualNode}（手工选择）'
              : '手工节点 ${state.manualNode} 连接失败，未扣费。请手动换一个节点，或恢复自动联网。',
        );
        return ok;
      case AutoConnectDecision.autoPick:
        state = state.copyWith(
          phase: AutoConnectPhase.connecting,
          targetLabel: targetLabel,
          message: '正在为你自动联网…',
          triedNodes: const [],
        );
        final pick = await ref
            .read(scenePickProvider.notifier)
            .apply(
              OverseasScenario.ai,
              forceAuto: true,
              maxCandidates: maxAttempts < 1 ? 1 : maxAttempts,
            );
        if (!ref.mounted) return false;
        if (state.manualDisconnected) {
          state = state.copyWith(
            phase: AutoConnectPhase.idle,
            clearMessage: true,
          );
          return false;
        }
        if (state.phase == AutoConnectPhase.cancelled) return false;
        if (_manualSceneChosen && _startupInFlight) return false;
        if (pick.phase == ScenePickPhase.done && pick.nodeName != null) {
          state = state.copyWith(
            phase: AutoConnectPhase.connected,
            nodeName: pick.nodeName,
            message: '已自动联网，当前节点 ${pick.nodeName}',
          );
          return true;
        }
        state = state.copyWith(
          phase: AutoConnectPhase.failed,
          triedNodes: pick.triedNodes,
          message:
              '自动联网失败${pick.triedNodes.isEmpty ? '' : '，已尝试节点：${pick.triedNodes.join('、')}'}'
              '。本次未扣费，可重试自动联网，或去联网页手动选择。',
        );
        return false;
    }
  }

  /// 方案一第2项： on open, connect by itself on the best node,
  /// no prompt. Manual node connected as-is; direct mode left
  /// alone. Once per launch, silent (no 联网提示 on home).
  Future<void> startupAutoConnect() async {
    if (_startupDone || _startupInFlight) return;
    _startupInFlight = true;
    try {
      await _load();
      if (!ref.mounted) return;
      if (ref.read(patchClashConfigProvider).mode == Mode.direct) {
        _startupDone = true;
        return;
      }
      // Wait (bounded) for node groups from the subscription sync.
      for (var i = 0; i < 40; i++) {
        if (!ref.mounted) return;
        if (ref.read(groupsProvider).isNotEmpty) break;
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
      if (!ref.mounted) return;
      if (state.manualDisconnected || _manualSceneChosen) {
        _startupDone = true;
        return;
      }
      // Only a landed connection closes the startup attempt: a
      // failure (nodes not synced yet, pick failed) stays retryable
      // by the next trigger instead of being spent for the launch.
      final ok = await ensure(
        requiresVpn: true,
        targetLabel: 'VPN',
        confirmed: true,
      );
      if (ok) _startupDone = true;
    } finally {
      _startupInFlight = false;
    }
  }

  /// User confirmed the prompt: one explicit auto/manual connect.
  Future<bool> confirmAndEnsure() async {
    final last = _lastRequest;
    if (last == null) return true;
    state = state.copyWith(manualDisconnected: false);
    return ensure(
      requiresVpn: last.requiresVpn,
      targetLabel: last.label,
      maxAttempts: last.maxAttempts,
      confirmed: true,
    );
  }

  /// 直连提示里用户选了路由： switch only on their tap, then retry.
  Future<bool> switchModeAndEnsure(Mode mode) async {
    ref.read(setupActionProvider.notifier).changeMode(mode);
    ref.read(scenePickProvider.notifier).syncFocusSelection();
    final last = _lastRequest;
    if (last == null) return true;
    return ensure(
      requiresVpn: last.requiresVpn,
      targetLabel: last.label,
      maxAttempts: last.maxAttempts,
      confirmed: true,
    );
  }
}

final autoConnectProvider =
    NotifierProvider<AutoConnectNotifier, AutoConnectState>(
      AutoConnectNotifier.new,
    );
