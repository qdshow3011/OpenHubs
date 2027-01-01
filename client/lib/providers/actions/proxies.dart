part of '../action.dart';

class _DelayTestTarget {
  const _DelayTestTarget({
    required this.proxyName,
    required this.testUrl,
    required this.key,
  });

  final String proxyName;
  final String testUrl;
  final String key;
}

typedef _DelayTestBatch = ({List<Proxy> proxies, String? testUrl});

class _DelayTestJob {
  _DelayTestJob(Iterable<String> keys, this.timeout) : held = keys.toSet();

  final Set<String> held;
  final Duration timeout;
  final Set<String> startedOnDispatch = {};
  final List<LatencyTestResult> results = [];
  bool cancelled = false;
}

@Riverpod(keepAlive: true)
class ProxiesAction extends _$ProxiesAction {
  CoreController get _core => ref.read(coreHandlerProvider);

  final TaskPool _delayTestPool = TaskPool(maxConcurrentDelayTests);

  final List<_DelayTestJob> _delayTestJobs = [];

  final List<Delay> _bufferedDelays = [];

  final List<String> _bufferedStarts = [];

  final List<String> _bufferedFinishes = [];

  Timer? _delayFlushTimer;

  final Map<String, String> _pendingSelectedRollback = {};

  /// Selections saved while the connection was off or the Core had not
  /// answered yet. They are already in the profile's selectedMap; this
  /// queue only owes the Core the switch once it can take it, so picking
  /// a node with the connection off never reports a failure.
  final Map<String, String> _pendingOfflineSelections = {};

  Timer? _pendingFlushTimer;

  Timer? _autoDelayTestTimer;

  var _allNodesTesting = false;

  static const autoDelayTestInterval = Duration(minutes: 10);

  @override
  void build() {
    ref.onDispose(() {
      _delayFlushTimer?.cancel();
      _pendingFlushTimer?.cancel();
      _autoDelayTestTimer?.cancel();
    });
    ref.listen(coreStatusProvider, (_, next) {
      if (next != CoreStatus.connected) {
        cancelDelayTests();
      } else {
        _flushPendingSelections();
      }
      _syncAutoDelayTestTimer();
    });
    ref.listen(isStartProvider, (_, next) {
      if (next) _flushPendingSelections();
      _syncAutoDelayTestTimer();
    });
    ref.listen(appVisibleProvider, (_, _) => _syncAutoDelayTestTimer());
  }

  /// The 10-minute auto test only ticks while it could actually run
  /// (foreground, connection up); the timer is not left running idle.
  void _syncAutoDelayTestTimer() {
    final eligible = ref.read(appVisibleProvider) && _switchReady;
    if (eligible && _autoDelayTestTimer == null) {
      _autoDelayTestTimer = Timer.periodic(
        autoDelayTestInterval,
        (_) => unawaited(testAllNodes(automatic: true)),
      );
    } else if (!eligible) {
      _autoDelayTestTimer?.cancel();
      _autoDelayTestTimer = null;
    }
  }

  bool get _switchReady =>
      ref.read(isStartProvider) &&
      ref.read(coreStatusProvider) == CoreStatus.connected;

  void _flushPendingSelections() {
    if (!_switchReady || _pendingOfflineSelections.isEmpty) return;
    final pending = Map.of(_pendingOfflineSelections);
    _pendingOfflineSelections.clear();
    for (final entry in pending.entries) {
      unawaited(changeProxy(groupName: entry.key, proxyName: entry.value));
    }
  }

  void _schedulePendingFlush() {
    _pendingFlushTimer ??= Timer(const Duration(seconds: 2), () {
      _pendingFlushTimer = null;
      _flushPendingSelections();
    });
  }

  void cancelDelayTests() {
    for (final job in _delayTestJobs) {
      job.cancelled = true;
      job.held.clear();
    }
    _delayFlushTimer?.cancel();
    _delayFlushTimer = null;
    _bufferedDelays.clear();
    _bufferedStarts.clear();
    _bufferedFinishes.clear();
    ref.read(pendingDelayTestsProvider.notifier).clear();
  }

  void _scheduleDelayFlush() {
    _delayFlushTimer ??= Timer(renderThrottleDuration, _flushDelayResults);
  }

  void _flushDelayResults() {
    _delayFlushTimer?.cancel();
    _delayFlushTimer = null;
    if (_bufferedDelays.isNotEmpty) {
      final delays = List.of(_bufferedDelays);
      _bufferedDelays.clear();
      ref.read(delayDataSourceProvider.notifier).setDelays(delays);
    }
    if (_bufferedStarts.isNotEmpty || _bufferedFinishes.isNotEmpty) {
      final started = List.of(_bufferedStarts);
      final finished = List.of(_bufferedFinishes);
      _bufferedStarts.clear();
      _bufferedFinishes.clear();
      ref
          .read(pendingDelayTestsProvider.notifier)
          .apply(started: started, finished: finished);
    }
  }

  void updateGroupsDebounce([Duration? duration]) {
    debouncer.call(FunctionTag.updateGroups, updateGroups, duration: duration);
  }

  void changeProxyDebounce(String groupName, String proxyName) {
    _pendingSelectedRollback.putIfAbsent(
      groupName,
      () => _currentSelectedName(groupName),
    );
    ref
        .read(profilesActionProvider.notifier)
        .updateCurrentSelectedMap(groupName, proxyName);
    debouncer.call((FunctionTag.changeProxy, groupName), (
      String groupName,
      String proxyName,
    ) async {
      await changeProxy(groupName: groupName, proxyName: proxyName);
      updateGroupsDebounce();
    }, args: [groupName, proxyName]);
  }

  String _currentSelectedName(String groupName) {
    return ref.read(currentProfileProvider)?.selectedMap[groupName] ?? '';
  }

  Future<void> updateGroups() async {
    try {
      ref.read(groupsProvider.notifier).value = await retry(
        task: () async {
          final sortType = ref.read(
            proxiesStyleSettingProvider.select((state) => state.sortType),
          );
          final delayMap = ref.read(delayDataSourceProvider);
          final testUrl = ref.read(
            patchClashConfigProvider.select((state) => state.testUrl),
          );
          final selectedMap = ref.read(
            currentProfileProvider.select((state) => state?.selectedMap ?? {}),
          );
          try {
            return await _core.getProxiesGroups(
              selectedMap: selectedMap,
              sortType: sortType,
              delayMap: delayMap,
              defaultTestUrl: testUrl,
              profileId: ref.read(currentProfileIdProvider),
            );
          } catch (e) {
            commonPrint.log(
              'updateGroups error: $e',
              logLevel: coreFailureLogLevel(e),
            );
            return [];
          }
        },
        retryIf: (res) => res.isEmpty,
      );
    } catch (e) {
      // The Core failure path already runs inside the retry task above; a
      // throw here only means ref.read hit a disposed container or the
      // groupsProvider write itself failed.
      commonPrint.log(
        'updateGroups failed: $e',
        logLevel: coreFailureLogLevel(e),
      );
    }
  }

  void updateCurrentGroupName(String groupName) {
    final profile = ref.read(currentProfileProvider);
    if (profile == null || profile.currentGroupName == groupName) return;
    ref
        .read(profilesProvider.notifier)
        .put(profile.copyWith(currentGroupName: groupName));
  }

  void updateCurrentUnfoldSet(Set<String> value) {
    final currentProfile = ref.read(currentProfileProvider);
    if (currentProfile == null) return;
    ref
        .read(profilesProvider.notifier)
        .put(currentProfile.copyWith(unfoldSet: value));
  }

  void setDelay(Delay delay) {
    _bufferedDelays.add(delay);
    _scheduleDelayFlush();
  }

  Future<void> changeProxy({
    required String groupName,
    required String proxyName,
  }) async {
    final profilesAction = ref.read(profilesActionProvider.notifier);
    final rollbackName =
        _pendingSelectedRollback.remove(groupName) ??
        _currentSelectedName(groupName);
    profilesAction.updateCurrentSelectedMap(groupName, proxyName);
    if (!_switchReady) {
      // Connection off (or Core still coming up): the selection is saved
      // above and owed to the Core, never a failure. It applies when the
      // connection next comes up, through the flush listeners.
      _pendingOfflineSelections[groupName] = proxyName;
      return;
    }
    final ChangeProxyResult result;
    try {
      result = await _core.changeProxy(
        ChangeProxyParams(groupName: groupName, proxyName: proxyName),
      );
      if (result.message.isNotEmpty) {
        throw MessageException(result.message);
      }
    } catch (error) {
      commonPrint.log(
        'changeProxy($groupName -> $proxyName) failed: $error',
        logLevel: coreFailureLogLevel(error),
      );
      if (isUnansweredCoreError(error)) {
        // The Core never answered (extension still starting, transport
        // dropped): keep the saved selection and owe the switch instead
        // of rolling back with a failure banner.
        _pendingOfflineSelections[groupName] = proxyName;
        _schedulePendingFlush();
        return;
      }
      profilesAction.updateCurrentSelectedMap(groupName, rollbackName);
      dialogs.showBanner(
        _changeProxyFailureText(groupName, proxyName, error),
        level: BannerLevel.error,
      );
      return;
    }
    _pendingOfflineSelections.remove(groupName);
    if (!result.changed) {
      return;
    }
    try {
      if (ref.read(appSettingProvider).closeConnections) {
        await _core.closeConnections();
      } else {
        await _core.resetConnections();
      }
    } catch (error) {
      commonPrint.log(
        'changeProxy($groupName -> $proxyName) connection reset failed: $error',
        logLevel: coreFailureLogLevel(error),
      );
    }
    // After the reset, which closes the probes out through the tunnel too.
    ref.read(routeTrackerProvider.notifier).markPicked();
  }

  String _changeProxyFailureText(
    String groupName,
    String proxyName,
    Object error,
  ) {
    final l10n = currentAppLocalizations;
    final message = switch (error) {
      MessageException(:final message) => message,
      CoreMethodException(:final message) => message,
      _ => '$error',
    };
    if (message.contains('proxy not exist')) {
      return l10n.changeProxyFailedNotMember(proxyName, groupName);
    }
    if (message.contains('Not found group')) {
      return l10n.changeProxyFailedGroupMissing(groupName);
    }
    return l10n.changeProxyFailedWithReason(message);
  }

  /// Connectivity test over every leaf node in the current groups, then
  /// the delay map (and with it the home list order) refreshes. The
  /// automatic run only fires in the foreground with the connection up
  /// and no other delay test in flight, so it never disturbs the current
  /// connection or piles onto a manual run.
  Future<void> testAllNodes({bool automatic = false}) async {
    if (_allNodesTesting) return;
    if (automatic &&
        (!ref.read(appVisibleProvider) ||
            !_switchReady ||
            _delayTestJobs.isNotEmpty ||
            ref.read(pendingDelayTestsProvider).isNotEmpty)) {
      return;
    }
    final seen = <String>{};
    final proxies = <Proxy>[];
    for (final group in ref.read(groupsProvider)) {
      for (final proxy in group.all) {
        if (!seen.add(proxy.name)) continue;
        if (const {
          'DIRECT',
          'REJECT',
          'REJECT-DROP',
          'PASS',
          'COMPATIBLE',
        }.contains(proxy.name)) {
          continue;
        }
        if (GroupTypeExtension.getGroupType(proxy.type) != null ||
            const {
              'selector',
              'url-test',
              'urltest',
              'fallback',
              'load-balance',
              'relay',
            }.contains(proxy.type.toLowerCase())) {
          continue;
        }
        proxies.add(proxy);
      }
    }
    if (proxies.isEmpty) return;
    _allNodesTesting = true;
    try {
      await delayTest(proxies);
    } finally {
      _allNodesTesting = false;
    }
  }

  Future<void> updateProvider(
    ExternalProvider provider, {
    bool showLoading = false,
  }) async {
    final operation = showLoading
        ? ref
              .read(updatingKeysProvider.notifier)
              .start(provider.updatingKey, scope: UpdatingScope.core)
        : null;
    try {
      final clashProvidersAction = ref.read(
        clashProvidersActionProvider.notifier,
      );
      final ruleSet = await clashProvidersAction.remoteProviderOf(provider);
      if (ruleSet != null && !await clashProvidersAction.syncRemote(ruleSet)) {
        return;
      }
      await _core.updateExternalProvider(provider.name);
      ref
          .read(providersProvider.notifier)
          .setProvider(await _core.getExternalProvider(provider.name));
    } finally {
      if (operation != null) {
        ref
            .read(updatingKeysProvider.notifier)
            .stop(provider.updatingKey, operation);
      }
    }
  }

  Future<void> sideLoadExternalProvider(
    ExternalProvider provider,
    String data, {
    bool showLoading = false,
  }) async {
    final operation = showLoading
        ? ref
              .read(updatingKeysProvider.notifier)
              .start(provider.updatingKey, scope: UpdatingScope.core)
        : null;
    try {
      await _core.sideLoadExternalProvider(
        providerName: provider.name,
        data: data,
      );
      ref
          .read(providersProvider.notifier)
          .setProvider(await _core.getExternalProvider(provider.name));
    } finally {
      if (operation != null) {
        ref
            .read(updatingKeysProvider.notifier)
            .stop(provider.updatingKey, operation);
      }
    }
  }

  Future<void> addToLocalProxies(String proxyName) async {
    final appLocalizations = currentAppLocalizations;
    final definition = await _core.getProxyDefinition(proxyName);
    if (definition == null) {
      throw MessageException(
        appLocalizations.customIssueMissingProxies(proxyName),
      );
    }
    final (proxies, groupNames) = await (
      database.customProxiesDao.query().get(),
      database.proxyGroupsDao.names().get(),
    ).wait;
    final (:name, :added) = importProxy(
      definition,
      existing: [for (final proxy in proxies) proxy.definition],
      groupNames: groupNames.toSet(),
    );
    if (added == null) {
      dialogs.showBanner(appLocalizations.alreadyInLocalProxies(name));
      return;
    }
    final order = indexing.generateKeyBetween(
      proxies.map((proxy) => proxy.order).nonNulls.lastOrNull,
      null,
    );
    await database.customProxies.put(
      CustomProxy.fromDefinition(added).copyWith(order: order).toCompanion(),
    );
    dialogs.showBanner(appLocalizations.addedToLocalProxies(name));
  }

  Future<void> proxyDelayTest(Proxy proxy, [String? testUrl]) {
    return _runDelayTests([
      (proxies: [proxy], testUrl: testUrl),
    ]);
  }

  /// Single-shot reachability probe: dials [proxyName] and requests
  /// [testUrl] through it, without touching the current selection.
  /// Returns the measured delay in ms, or null when unreachable.
  /// A pass also refreshes the node's shown delay.
  Future<int?> probeProxy({
    required String proxyName,
    required String testUrl,
    Duration timeout = const Duration(seconds: 3),
  }) async {
    try {
      final delay = await _core.testDelay(
        TestDelayParams(
          proxyName: proxyName,
          testUrl: testUrl,
          timeout: timeout.inMilliseconds,
        ),
      );
      final value = delay.value;
      if (value != null && value >= 0) {
        setDelay(delay);
        return value;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> delayTest(List<Proxy> proxies, [String? testUrl]) async {
    await ref.read(coreActionProvider.notifier).withProbeCore(() async {
      await _runDelayTests([(proxies: proxies, testUrl: testUrl)]);
    });
    ref.read(sortNumProvider.notifier).add();
  }

  Future<void> delayTestGroups(List<Group> groups) async {
    await ref.read(coreActionProvider.notifier).withProbeCore(() async {
      await _runDelayTests([
        for (final group in groups)
          (proxies: group.all, testUrl: group.testUrl),
      ]);
    });
    ref.read(sortNumProvider.notifier).add();
  }

  Future<void> delayTestPageGroup(
    String groupName, {
    bool matchSearch = true,
  }) async {
    final group = ref.read(groupsProvider).getGroup(groupName);
    if (group == null) {
      return;
    }
    final testing = ref.read(delayTestingGroupsProvider.notifier);
    if (!testing.start(groupName)) {
      return;
    }
    try {
      final query = SearchQuery(
        matchSearch ? ref.read(queryProvider(QueryTag.proxies)) : '',
      );
      await delayTest(
        group.all.whereMatches(query, (proxy) => proxy.searchFields).toList(),
        group.testUrl,
      );
    } finally {
      testing.stop(groupName);
    }
  }

  List<_DelayTestTarget> _resolveDelayTestTargets(
    List<_DelayTestBatch> batches,
  ) {
    final groups = ref.read(groupsProvider);
    final selectedMap = ref.read(
      currentProfileProvider.select((state) => state?.selectedMap ?? {}),
    );
    final seen = <String>{};
    final targets = <_DelayTestTarget>[];
    for (final batch in batches) {
      final fallbackTestUrl = ref.read(realTestUrlProvider(batch.testUrl));
      for (final proxy in batch.proxies) {
        final state = computeRealSelectedProxyState(
          proxy.name,
          groups: groups,
          selectedMap: selectedMap,
        );
        if (state.proxyName.isEmpty) {
          continue;
        }
        final currentTestUrl = state.testUrl.takeFirstValid([fallbackTestUrl]);
        final key = delayTestKey(currentTestUrl, state.proxyName);
        if (!seen.add(key)) {
          continue;
        }
        targets.add(
          _DelayTestTarget(
            proxyName: state.proxyName,
            testUrl: currentTestUrl,
            key: key,
          ),
        );
      }
    }
    return targets;
  }

  Future<void> _runDelayTests(List<_DelayTestBatch> batches) async {
    final targets = _resolveDelayTestTargets(batches);
    if (targets.isEmpty) {
      return;
    }
    final pending = ref.read(pendingDelayTestsProvider.notifier);
    final job = _DelayTestJob(
      targets.map((target) => target.key),
      Duration(milliseconds: ref.read(appSettingProvider).delayTestTimeout),
    );
    _delayTestJobs.add(job);
    // TaskPool.run starts a task synchronously while it has an idle slot.
    job.startedOnDispatch.addAll(
      targets.take(_delayTestPool.idleSlots).map((target) => target.key),
    );
    pending.apply(acquired: job.held, started: job.startedOnDispatch);
    try {
      await Future.wait(
        targets.map(
          (target) => _delayTestPool.run(() => _runDelayTest(job, target)),
        ),
      );
    } finally {
      _delayTestJobs.remove(job);
      _flushDelayResults();
      unawaited(_flushLatencyReport(job));
      final abandoned = job.held.toList();
      job.held.clear();
      pending.apply(
        finished: abandoned.where(job.startedOnDispatch.contains),
        released: abandoned.where(
          (key) => !job.startedOnDispatch.contains(key),
        ),
      );
    }
  }

  Future<void> _runDelayTest(_DelayTestJob job, _DelayTestTarget target) async {
    if (job.cancelled) {
      return;
    }
    if (!job.startedOnDispatch.contains(target.key)) {
      _bufferedStarts.add(target.key);
      _scheduleDelayFlush();
    }
    try {
      final delay = await _core.testDelay(
        TestDelayParams(
          proxyName: target.proxyName,
          testUrl: target.testUrl,
          timeout: job.timeout.inMilliseconds,
        ),
      );
      if (!job.cancelled) {
        setDelay(delay);
        job.results.add(
          LatencyTestResult(
            proxyName: delay.name,
            delayMs: delay.value,
            testedAt: DateTime.now(),
          ),
        );
      }
    } catch (error) {
      if (error is CoreMethodException && error.isCoreUnavailable) {
        job.cancelled = true;
      }
      commonPrint.log(
        'Delay test failed for ${target.proxyName}: $error',
        logLevel: coreFailureLogLevel(error),
      );
    } finally {
      if (job.held.remove(target.key)) {
        _bufferedFinishes.add(target.key);
        _scheduleDelayFlush();
      }
    }
  }

  /// Sends the finished run's measurements to the panel, fire-and-forget.
  /// Only the OpenHubs subscription reports: the current profile must be a
  /// URL profile carrying the saved subscription token, so another
  /// subscription's same-named nodes are never reported as panel nodes.
  /// A failure here never surfaces: the delay results are already shown.
  /// Entries a failed report still owes the panel; merged into the next
  /// flush instead of being dropped with the job.
  final List<LatencyReportEntry> _pendingLatency = [];

  Future<void> _flushLatencyReport(_DelayTestJob job) async {
    if (job.results.isEmpty && _pendingLatency.isEmpty) return;
    try {
      final profile = ref.read(currentProfileProvider);
      final url = profile?.url ?? '';
      if (profile?.type != ProfileType.url || url.isEmpty) return;
      final preferences = Preferences();
      final token = await preferences.getXboardSubscribeToken();
      final authData = await preferences.getXboardAuthData();
      if (token == null ||
          token.isEmpty ||
          authData == null ||
          authData.isEmpty) {
        return;
      }
      if (!url.contains(token)) return;
      final baseUrl = await preferences.getXboardBaseUrl();
      final client = ref.read(latencyReportClientFactoryProvider)(
        baseUrl: baseUrl == null || baseUrl.isEmpty
            ? defaultPanelBaseUrl
            : baseUrl,
        authData: authData,
      );
      final servers = await client.serverFetch();
      final fresh = mapLatencyResults(
        results: job.results,
        servers: servers.nodes,
      );
      final byServer = {
        for (final entry in _pendingLatency) entry.serverId: entry,
        for (final entry in fresh) entry.serverId: entry,
      };
      final entries = byServer.values.toList();
      if (entries.isEmpty) return;
      try {
        await client.reportLatency(entries);
        _pendingLatency.clear();
      } catch (_) {
        _pendingLatency
          ..clear()
          ..addAll(entries);
        rethrow;
      }
    } catch (error) {
      commonPrint.log(
        'Latency report failed: $error',
        logLevel: coreFailureLogLevel(error),
      );
    }
  }
}
