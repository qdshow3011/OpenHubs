part of '../action.dart';

@Riverpod(keepAlive: true)
class CoreAction extends _$CoreAction {
  CoreController get _core => ref.read(coreHandlerProvider);

  int _requestedRestartRevision = 0;
  Future<bool>? _restartOperation;

  @override
  void build() {}

  Future<void> initCore() async {
    final isInit = await _core.isInit;

    final version = ref.read(versionProvider);
    if (!isInit) {
      await _core.init(version);
    } else {
      await ref.read(proxiesActionProvider.notifier).updateGroups();
      await ref.read(providersProvider.notifier).syncProviders();
    }
  }

  Future<void> startCore() async {
    ref.read(coreStatusProvider.notifier).value = CoreStatus.connecting;
    try {
      final result = await startLifecycle();
      await _applyLifecycleResult(result);
    } catch (error) {
      _markStopped(error);
      dialogs.showBanner(
        ref.read(coreStopReasonProvider) ?? '',
        level: BannerLevel.error,
      );
    }
  }

  void _markStopped(Object error) {
    ref.read(coreStatusProvider.notifier).value = CoreStatus.disconnected;
    ref.read(setupActionProvider.notifier).onCoreStartFailed();
    final reason = userFacingErrorMessage(error, currentAppLocalizations);
    ref.read(coreStopReasonProvider.notifier).value = reason.isEmpty
        ? null
        : reason;
  }

  @protected
  Future<CoreLifecycleResult> startLifecycle() {
    return _core.start();
  }

  @protected
  Future<CoreLifecycleResult> restartLifecycle() {
    return _core.restart();
  }

  @protected
  Future<CoreLifecycleResult> stopLifecycle() {
    return _core.stop();
  }

  // Nothing in lib/ calls CoreController.stop(); only close() (app exit)
  // supersedes a start/restart. statusFirst lets onCrash catch a crash
  // during initCore itself (it early-returns unless status is connected).
  Future<bool> _applyLifecycleResult(
    CoreLifecycleResult result, {
    bool statusFirst = false,
  }) async {
    if (result.outcome == CoreLifecycleOutcome.superseded) {
      return false;
    }
    if (statusFirst) {
      ref.read(coreStatusProvider.notifier).value = CoreStatus.connected;
      await initCore();
    } else {
      await initCore();
      ref.read(coreStatusProvider.notifier).value = CoreStatus.connected;
    }
    ref.read(coreStopReasonProvider.notifier).value = null;
    if (rsFeature && ref.read(patchClashConfigProvider).mitm.enable) {
      unawaited(ref.read(mitmTrustStateProvider.notifier).refresh());
    }
    return true;
  }

  var _probeSessionActive = false;

  bool get probeSessionActive => _probeSessionActive;

  /// v0.2.18 一期4: 未连接探活。核心已连通时直接探; 未连通且
  /// 连接开关关时只启动核心会话探活(iOS 隧道不接管流量,
  /// capture 只在 startListener 打开, 本路径不调用), 探完停
  /// 会话恢复未连接, 连接开关状态不变。
  Future<T> withProbeCore<T>(Future<T> Function() run) async {
    if (ref.read(coreStatusProvider) == CoreStatus.connected ||
        ref.read(isStartProvider) ||
        _probeSessionActive) {
      return run();
    }
    _probeSessionActive = true;
    try {
      ref.read(coreStatusProvider.notifier).value = CoreStatus.connecting;
      try {
        final result = await startLifecycle();
        if (!await _applyLifecycleResult(result)) {
          throw StateError('探活核心未启动');
        }
        await ref.read(setupActionProvider.notifier).applyProfile(force: true);
        await ref.read(proxiesActionProvider.notifier).updateGroups();
      } catch (error) {
        commonPrint.log(
          'probe core start failed: $error',
          logLevel: LogLevel.debug,
        );
      }
      return await run();
    } finally {
      _probeSessionActive = false;
      try {
        await stopLifecycle();
      } catch (_) {}
      if (!ref.read(isStartProvider)) {
        ref.read(coreStatusProvider.notifier).value = CoreStatus.disconnected;
      }
    }
  }

  Future<void> closeConnection(String id) async {
    await _core.closeConnection(id);
  }

  Future<void> closeConnections() async {
    await _core.closeConnections();
  }

  Future<void> reportNetworkChange() async {
    if (ref.read(coreStatusProvider) != CoreStatus.connected) {
      return;
    }
    try {
      await _core.reportNetworkChange();
    } catch (error) {
      commonPrint.log(
        'reportNetworkChange error: $error',
        logLevel: coreFailureLogLevel(error),
      );
    }
  }

  Future<void> forceGc() async {
    await _core.forceGc();
  }

  Future<void> crash() async {
    await _core.crash();
  }

  Future<bool> restartCore() {
    _requestedRestartRevision++;
    final activeOperation = _restartOperation;
    if (activeOperation != null) {
      return activeOperation;
    }

    final operation = _runRestartWorker();
    _restartOperation = operation;
    return operation;
  }

  Future<bool> _runRestartWorker() async {
    final setup = ref.read(setupActionProvider.notifier);
    final stopGeneration = setup.stopGeneration;
    bool cancelled() =>
        setup.stopGeneration != stopGeneration && !setup.wantsRunning;
    var authorizedNow = false;
    try {
      ref.read(coreStatusProvider.notifier).value = CoreStatus.connecting;
      authorizedNow = await setup._authorizeTunBeforeRestart();
      final result = await restartLifecycle();
      if (!await _applyLifecycleResult(result, statusFirst: true)) {
        return false;
      }

      var appliedRevision = 0;
      var applied = true;
      while (appliedRevision < _requestedRestartRevision && !cancelled()) {
        final revision = _requestedRestartRevision;
        if (setup.wantsRunning) {
          applied = await setup.setRunning(true, initialize: true);
        } else {
          applied = await setup.applyProfile(force: true);
        }
        appliedRevision = revision;
      }
      if (cancelled() && setup.coreInTunnel) {
        await stopLifecycle();
        ref.read(coreStatusProvider.notifier).value = CoreStatus.disconnected;
        return false;
      }
      return applied;
    } catch (error) {
      if (authorizedNow) {
        setup._forgetTunAuthorization();
      }
      _markStopped(error);
      // Never fail silently: the one-click connect path reaches the
      // core through here, and a swallowed error looks like a dead
      // button (iOS build 2026110412: no VPN prompt, no message).
      dialogs.showBanner(
        ref.read(coreStopReasonProvider) ??
            userFacingErrorMessage(error, currentAppLocalizations),
        level: BannerLevel.error,
      );
      rethrow;
    } finally {
      _restartOperation = null;
    }
  }
}
