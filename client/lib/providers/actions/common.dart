part of '../action.dart';

@Riverpod(keepAlive: true)
class CommonAction extends _$CommonAction {
  CoreController get _core => ref.read(coreHandlerProvider);
  bool _isUpdatingTraffic = false;
  CancelToken? _updateCancelToken;

  /// Per-node traffic reported to the panel; totals survive restarts.
  final _trafficAccumulator = TrafficAccumulator();
  var _trafficLoaded = false;
  var _trafficFlushing = false;
  DateTime? _trafficLastSnapshot;
  DateTime? _trafficLastAttempt;
  final _trafficServers = TrafficServerCache();

  @override
  void build() {}

  void toggleRunning() {
    final running = !ref.read(isStartProvider);
    if (running && ref.read(coreStatusProvider) == CoreStatus.disconnected) {
      ref.read(setupActionProvider.notifier).resumeOnRestart();
      unawaited(
        globalState.safeRun(ref.read(coreActionProvider.notifier).restartCore),
      );
      return;
    }
    unawaited(
      globalState.safeRun(
        () => ref
            .read(setupActionProvider.notifier)
            .setRunning(
              running,
              initialize: running && !ref.read(initProvider),
            ),
      ),
    );
  }

  void updateSpeedStatistics() {
    ref
        .read(appSettingProvider.notifier)
        .update((state) => state.copyWith(showTrayTitle: !state.showTrayTitle));
  }

  void updateMonochromeTrayIcon() {
    ref
        .read(appSettingProvider.notifier)
        .update(
          (state) =>
              state.copyWith(monochromeTrayIcon: !state.monochromeTrayIcon),
        );
  }

  void updateMode() {
    ref.read(patchClashConfigProvider.notifier).update((state) {
      final index = Mode.values.indexWhere((item) => item == state.mode);
      if (index == -1) return state;
      final nextIndex = index + 1 > Mode.values.length - 1 ? 0 : index + 1;
      return state.copyWith(mode: Mode.values[nextIndex]);
    });
  }

  Future<void> updateTraffic() async {
    if (_isUpdatingTraffic) {
      return;
    }
    _isUpdatingTraffic = true;
    try {
      final onlyStatisticsProxy = ref.read(
        appSettingProvider.select((state) => state.onlyStatisticsProxy),
      );
      final [traffic, totalTraffic] = await Future.wait([
        _readTraffic(() => _core.getTraffic(onlyStatisticsProxy)),
        _readTraffic(() => _core.getTotalTraffic(onlyStatisticsProxy)),
      ]);
      if (traffic != null) {
        ref.read(trafficsProvider.notifier).addTraffic(traffic);
      }
      if (totalTraffic != null) {
        ref.read(totalTrafficProvider.notifier).value = totalTraffic;
      }
      unawaited(_trafficTick());
    } finally {
      _isUpdatingTraffic = false;
    }
  }

  /// One report step on the runtime ticker: snapshot every 10s at most,
  /// send every 60s at most; silent unless the panel applies.
  /// Plan 8: the client counter is the single source of truth for VPN
  /// traffic (panel date/node views and billing all book from it), so
  /// snapshots are frequent enough that short-lived connections are
  /// rarely missed entirely, and sends keep the panel near-real-time.
  /// Totals are cumulative per (node, Shanghai day) and persisted, so
  /// offline periods backfill on reconnect and retries never double
  /// count (the panel keeps the per-device high-water mark).
  Future<void> _trafficTick() async {
    final now = DateTime.now();
    final lastSnapshot = _trafficLastSnapshot;
    if (lastSnapshot != null &&
        now.difference(lastSnapshot) < const Duration(seconds: 10)) {
      return;
    }
    await _trafficSnapshot(now);
    if (!trafficReportDue(_trafficLastAttempt, now)) return;
    await _trafficFlush();
  }

  /// Sends the accumulated totals now; used when the VPN stops.
  Future<void> flushTrafficReport() async {
    await _trafficSnapshot(DateTime.now());
    await _trafficFlush();
  }

  /// Folds the Core's open connections into the persisted accumulator.
  Future<void> _trafficSnapshot(DateTime now) async {
    _trafficLastSnapshot = now;
    try {
      await _trafficLoad();
      final connections = await _core.getConnectionsWith(
        (connections) => connections,
      );
      _trafficAccumulator.observe(connections, now);
      _trafficAccumulator.prune(now);
      await Preferences().saveXboardTrafficTotals(_trafficAccumulator.encode());
    } catch (error) {
      // No core yet (tunnel down or still starting) is the normal
      // pre-connect state, not a failure worth a log line every tick.
      if (!isUnansweredCoreError(error)) {
        commonPrint.log(
          'Traffic report snapshot failed: $error',
          logLevel: coreFailureLogLevel(error),
        );
      }
    }
  }

  Future<void> _trafficLoad() async {
    if (_trafficLoaded) return;
    _trafficLoaded = true;
    final saved = await Preferences().getXboardTrafficTotals();
    if (saved == null || saved.isEmpty) return;
    try {
      _trafficAccumulator.merge(TrafficAccumulator.decode(saved));
    } catch (error) {
      commonPrint.log(
        'Traffic report totals unreadable, starting fresh: $error',
        logLevel: coreFailureLogLevel(error),
      );
    }
  }

  Future<void> _trafficFlush() async {
    if (_trafficFlushing || _trafficAccumulator.isEmpty) return;
    if (!trafficReportDue(_trafficLastAttempt, DateTime.now())) return;
    _trafficFlushing = true;
    var attempted = false;
    try {
      await _trafficLoad();
      final panel = await _resolveTrafficPanel();
      if (panel == null) return;
      attempted = true;
      final client = ref.read(latencyReportClientFactoryProvider)(
        baseUrl: panel.baseUrl,
        authData: panel.authData,
      );
      final cacheKey = '${panel.baseUrl}\n${panel.authData}';
      final servers = await client.serverFetch(
        etag: _trafficServers.etagFor(cacheKey),
      );
      final entries = mapTrafficReports(
        accumulator: _trafficAccumulator,
        servers: _trafficServers.accept(
          cacheKey,
          nodes: servers.nodes,
          etag: servers.etag,
          notModified: servers.notModified,
        ),
      );
      if (entries.isEmpty) return;
      await client.reportTraffic(deviceKey: panel.deviceKey, entries: entries);
    } catch (error) {
      // Log only: reporting must never surface UI or block the panel
      // calls the user is actually waiting on. Totals are cumulative
      // and persisted, so the backed-off retry loses nothing.
      commonPrint.log(
        'Traffic report failed: $error',
        logLevel: coreFailureLogLevel(error),
      );
    } finally {
      // Success, failure, and nothing-mappable all stamp the attempt:
      // the next try is at least trafficReportInterval out, not the
      // next 10s tick.
      if (attempted) _trafficLastAttempt = DateTime.now();
      _trafficFlushing = false;
    }
  }

  /// Same guards as the latency report: a URL profile carrying the token.
  Future<({String baseUrl, String? authData, String token, String deviceKey})?>
  _resolveTrafficPanel() async {
    final profile = ref.read(currentProfileProvider);
    final url = profile?.url ?? '';
    if (profile?.type != ProfileType.url || url.isEmpty) return null;
    final preferences = Preferences();
    final token = await preferences.getXboardSubscribeToken();
    final authData = await preferences.getXboardAuthData();
    if (token == null ||
        token.isEmpty ||
        authData == null ||
        authData.isEmpty) {
      return null;
    }
    if (!url.contains(token)) return null;
    final baseUrl = await preferences.getXboardBaseUrl();
    var deviceKey = await preferences.getXboardDeviceId();
    if (deviceKey == null || deviceKey.isEmpty) {
      deviceKey = uuidV4;
      await preferences.saveXboardDeviceId(deviceKey);
    }
    return (
      baseUrl: baseUrl == null || baseUrl.isEmpty
          ? defaultPanelBaseUrl
          : baseUrl,
      authData: authData,
      token: token,
      deviceKey: deviceKey,
    );
  }

  Future<Traffic?> _readTraffic(Future<Traffic> Function() request) async {
    try {
      return await request();
    } catch (error) {
      if (!isUnansweredCoreError(error)) {
        commonPrint.log(
          'updateTraffic error: $error',
          logLevel: coreFailureLogLevel(error),
        );
      }
      return null;
    }
  }

  Future<bool> autoCheckUpdate() async {
    final setting = ref.read(appSettingProvider);
    if (!setting.autoCheckUpdate) return false;
    final Map<String, dynamic>? res;
    try {
      res = await request.checkForUpdate(setting.updateChannel);
    } catch (error) {
      commonPrint.log(
        'checkForUpdate failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      return false;
    }
    await checkUpdateResultHandle(data: res);
    return res != null;
  }

  TextSpan _releaseSpan(BuildContext context, String tagName, String? body) {
    final version = parseReleaseChangelog(body);
    return TextSpan(
      text: '$tagName \n',
      style: AppTextStyle.title2.of(context),
      children: version == null
          ? [
              TextSpan(text: '\n', style: AppTextStyle.subheadline.of(context)),
              for (final submit in parseReleaseBody(body))
                TextSpan(
                  text: '- $submit \n',
                  style: AppTextStyle.subheadline.of(context),
                ),
            ]
          : _changelogSpans(context, version),
    );
  }

  List<TextSpan> _changelogSpans(
    BuildContext context,
    ChangelogVersion version,
  ) {
    return [
      for (final group in version.visibleGroups) ...[
        TextSpan(
          text:
              '\n${changelogGroupTitle(currentAppLocalizations, group.type)}\n',
          style: AppTextStyle.subheadline
              .of(context, emphasized: true)
              .copyWith(
                color: group.type == ChangelogType.breaking
                    ? context.colorScheme.error
                    : context.colorScheme.primary,
              ),
        ),
        for (final entry in group.entries)
          TextSpan(
            text: '• ${entry.text}\n',
            style: AppTextStyle.subheadline.of(context),
          ),
      ],
    ];
  }

  Future<void> checkUpdateResultHandle({
    Map<String, dynamic>? data,
    bool isUser = false,
  }) async {
    if (data != null) {
      final context = globalState.navigatorKey.currentContext!;
      final tag = data['tag_name'] as String;
      final asset = selfUpdateAsset;
      final res = await dialogs.showMessage(
        title: currentAppLocalizations.discoverNewVersion,
        message: _releaseSpan(context, tag, data['body'] as String?),
        confirmText: asset == null
            ? currentAppLocalizations.goDownload
            : currentAppLocalizations.update,
        cancelText: isUser ? null : currentAppLocalizations.noLongerRemind,
      );
      if (res == true) {
        if (asset == null) {
          _openReleasePage(tag);
        } else {
          unawaited(_downloadUpdate(tag, updateAssetName(tag, asset)));
        }
      } else if (!isUser && res == false) {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(autoCheckUpdate: false));
      }
    } else if (isUser) {
      unawaited(
        dialogs.showAlert(
          title: currentAppLocalizations.checkUpdate,
          message: TextSpan(text: currentAppLocalizations.checkUpdateError),
        ),
      );
    }
  }

  void _openReleasePage(String tag) {
    unawaited(openReleasePage(tag));
  }

  /// Downloads the latest release for this build even when it is not newer.
  Future<void> testUpdateDownload() async {
    final asset = selfUpdateAsset;
    if (asset == null || ref.read(updateDownloadStateProvider) != null) {
      return;
    }
    final channel = ref.read(appSettingProvider).updateChannel;
    final release = await globalState.loadingRun(
      () => request.newestRelease(channel),
      title: currentAppLocalizations.updateDownloadTest,
      tag: LoadingTag.checkUpdate,
    );
    if (release == null) return;
    final tag = release['tag_name'] as String;
    await _downloadUpdate(tag, updateAssetName(tag, asset));
  }

  Future<void> _downloadUpdate(String tag, String name) async {
    final download = ref.read(updateDownloadStateProvider.notifier);
    if (download.value != null) return;
    final cancelToken = CancelToken();
    _updateCancelToken = cancelToken;
    download.value = UpdateDownloading(tag);
    dialogs.showBanner(currentAppLocalizations.updateDownloadStarted);
    try {
      final directory = await appPath.updateDirPath;
      await clearUpdateDownloads();
      await Directory(directory).create(recursive: true);
      var shown = 0;
      final path = await request.downloadVerifiedRelease(
        tag: tag,
        name: name,
        directory: directory,
        cancelToken: cancelToken,
        onReceiveProgress: (received, total) {
          // Every chunk would otherwise rebuild the status on its own frame.
          final step = total > 0 ? total / 100 : 1 << 20;
          if (received - shown < step && received != total) return;
          shown = received;
          download.value = UpdateDownloading(
            tag,
            received: received,
            total: total,
          );
        },
      );
      final ready = switch (macosAppUpdate) {
        final macos? => await macos.stage(path, directory),
        null => path,
      };
      if (cancelToken.cancelError case final cancelled?) throw cancelled;
      download.value = UpdateReady(tag, ready);
      dialogs.showBanner(
        currentAppLocalizations.updateReadyTip,
        level: BannerLevel.success,
        onTap: () => unawaited(installUpdate()),
      );
    } catch (error) {
      download.value = null;
      await clearUpdateDownloads();
      if (error is DioException && CancelToken.isCancel(error)) {
        return;
      }
      if (error is ReleaseFileMissingException) {
        _openReleasePage(tag);
        dialogs.showBanner(currentAppLocalizations.updateFileMissing);
        return;
      }
      commonPrint.log(
        'Update download failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      await _showUpdateFailure(
        tag,
        userFacingErrorMessage(error, currentAppLocalizations),
      );
    } finally {
      if (identical(_updateCancelToken, cancelToken)) {
        _updateCancelToken = null;
      }
    }
  }

  void cancelUpdateDownload() {
    _updateCancelToken?.cancel();
  }

  Future<void> discardUpdate() async {
    if (ref.read(updateDownloadStateProvider) is! UpdateReady) return;
    ref.read(updateDownloadStateProvider.notifier).value = null;
    await clearUpdateDownloads();
  }

  Future<void> installUpdate() async {
    final download = ref.read(updateDownloadStateProvider);
    if (download is! UpdateReady) return;
    if (system.isAndroid) {
      ref.read(updateDownloadStateProvider.notifier).value = null;
      final status = await app?.installPackage(download.path);
      await clearUpdateDownloads();
      if (status != null && packageInstallFailed(status)) {
        await _showUpdateFailure(
          download.tag,
          currentAppLocalizations.updateInstallFailed,
        );
      }
      return;
    }
    if (macosAppUpdate case final macos?) {
      await _installMacosUpdate(macos, download);
      return;
    }
    final started = windows?.runas(download.path, windowsUpdateArguments(pid));
    if (started == true) {
      await ref.read(systemActionProvider.notifier).handleExit();
    } else if (started == false) {
      await _showUpdateFailure(
        download.tag,
        currentAppLocalizations.updateInstallFailed,
      );
    }
  }

  Future<void> _installMacosUpdate(
    MacosAppUpdate macos,
    UpdateReady download,
  ) async {
    try {
      final started = await macos.install(
        staged: download.path,
        tag: download.tag,
        marker: await macosInstallFailurePath,
      );
      if (!started) return;
    } catch (error) {
      commonPrint.log(
        'Update install failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      await _showUpdateFailure(
        download.tag,
        currentAppLocalizations.updateInstallFailed,
      );
      return;
    }
    await ref.read(systemActionProvider.notifier).handleExit();
  }

  /// Clears what an earlier update left behind and reports a macOS install
  /// that could not finish after the app quit.
  Future<void> settleUpdateDownloads() async {
    final failure = system.isMacOS
        ? await takeMacosInstallFailure(await macosInstallFailurePath)
        : null;
    await clearUpdateDownloads();
    if (failure == null) return;
    commonPrint.log(
      'Update install failed: ${failure.reason}',
      logLevel: LogLevel.warning,
    );
    await _showUpdateFailure(
      failure.tag,
      currentAppLocalizations.updateInstallFailed,
    );
  }

  Future<void> _showUpdateFailure(String tag, String message) async {
    final res = await dialogs.showMessage(
      title: currentAppLocalizations.updateFailed,
      message: TextSpan(text: message),
      confirmText: currentAppLocalizations.goDownload,
    );
    if (res == true) {
      _openReleasePage(tag);
    }
  }
}
