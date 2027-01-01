part of '../action.dart';

/// The subscription token a panel URL carries (`/s/<token>` or
/// `?token=`), or null for a URL that carries none.
String? subscribeTokenOf(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return null;
  final query = uri.queryParameters['token'];
  if (query != null && query.isNotEmpty) return query;
  final segments = uri.pathSegments.where((part) => part.isNotEmpty).toList();
  return segments.length == 2 && segments.first == 's' ? segments.last : null;
}

/// Same subscription when the URLs agree ignoring fragment and trailing
/// slash, or carry the same token (`/s/<token>` or `?token=`). A
/// different token is a different subscription even on the same path;
/// non-token query flags (flag=meta and the like) do not split identity.
bool sameSubscribeUrl(String a, String b) {
  if (a == b) return true;
  final uriA = Uri.tryParse(a);
  final uriB = Uri.tryParse(b);
  if (uriA == null || uriB == null) return false;
  final tokenA = subscribeTokenOf(a);
  final tokenB = subscribeTokenOf(b);
  if (tokenA != null && tokenB != null) return tokenA == tokenB;
  String trimSlash(String path) => path.length > 1 && path.endsWith('/')
      ? path.substring(0, path.length - 1)
      : path;
  return uriA.scheme == uriB.scheme &&
      uriA.host == uriB.host &&
      trimSlash(uriA.path) == trimSlash(uriB.path) &&
      (tokenA == null) == (tokenB == null);
}

bool sameHost(String a, String b) {
  final hostA = Uri.tryParse(a)?.host;
  final hostB = Uri.tryParse(b)?.host;
  return hostA != null && hostA.isNotEmpty && hostA == hostB;
}

/// Panel profiles a sync of [subscribeUrl] supersedes: every other
/// token-carrying URL profile on the same host, whether its token is
/// the rotated-out one (its updates 403 forever) or a duplicate copy
/// of the current subscription. Third-party hosts and token-less
/// same-host profiles are the user's own and stay.
List<Profile> stalePanelProfiles({
  required List<Profile> profiles,
  required String subscribeUrl,
  required int keepId,
}) {
  return [
    for (final profile in profiles)
      if (profile.id != keepId &&
          profile.type == ProfileType.url &&
          sameHost(profile.url, subscribeUrl) &&
          subscribeTokenOf(profile.url) != null)
        profile,
  ];
}

/// Whether a fresh panel subscription may replace the current profile.
bool shouldAdoptSubscriptionProfile({
  required Profile? current,
  required String subscribeUrl,
}) {
  if (current == null) return true;
  if (current.type != ProfileType.url) return false;
  return sameHost(current.url, subscribeUrl);
}

/// Proxy-group names in a downloaded subscription document.
Set<String> proxyGroupNamesOf(Object? yaml) {
  if (yaml is! Map) return const {};
  final groups = yaml['proxy-groups'];
  if (groups is! List) return const {};
  return {
    for (final group in groups)
      if (group is Map && group['name'] is String) group['name'] as String,
  };
}

/// Group members in a downloaded subscription document, by group name.
Map<String, Set<String>> proxyGroupMembersOf(Object? yaml) {
  if (yaml is! Map) return const {};
  final groups = yaml['proxy-groups'];
  if (groups is! List) return const {};
  return {
    for (final group in groups)
      if (group is Map && group['name'] is String)
        group['name'] as String: {
          if (group['proxies'] is List)
            for (final member in group['proxies'] as List)
              if (member is String) member,
        },
  };
}

/// Drops selections for groups the new subscription no longer carries,
/// and selections naming a node the group no longer contains (deleted
/// or renamed upstream). An empty group set means the document carries
/// no groups at all: keep everything rather than wiping every pick.
/// Groups whose members come from a provider (no inline list) keep
/// their selection, as do built-in and nested-group picks.
({Map<String, String> selectedMap, String? currentGroupName})
pruneStaleSelections({
  required Map<String, String> selectedMap,
  required String? currentGroupName,
  required Set<String> groupNames,
  Map<String, Set<String>> groupMembers = const {},
}) {
  if (groupNames.isEmpty) {
    return (selectedMap: selectedMap, currentGroupName: currentGroupName);
  }
  const builtins = {'DIRECT', 'REJECT', 'REJECT-DROP', 'PASS', 'GLOBAL'};
  bool keep(MapEntry<String, String> entry) {
    if (!groupNames.contains(entry.key)) return false;
    final members = groupMembers[entry.key];
    if (members == null || members.isEmpty) return true;
    return members.contains(entry.value) ||
        groupNames.contains(entry.value) ||
        builtins.contains(entry.value);
  }

  return (
    selectedMap: {
      for (final entry in selectedMap.entries)
        if (keep(entry)) entry.key: entry.value,
    },
    currentGroupName:
        currentGroupName != null && groupNames.contains(currentGroupName)
        ? currentGroupName
        : null,
  );
}

Future<({Set<String> names, Map<String, Set<String>> members})?>
_downloadedGroups(Profile profile) async {
  try {
    final file = await profile.file;
    final yaml = loadPlainYaml(await file.readAsString());
    return (names: proxyGroupNamesOf(yaml), members: proxyGroupMembersOf(yaml));
  } catch (_) {
    return null;
  }
}

@Riverpod(keepAlive: true)
class ProfilesAction extends _$ProfilesAction {
  CoreController get _core => ref.read(coreHandlerProvider);

  @override
  void build() {}

  void updateCurrentSelectedMap(String groupName, String proxyName) {
    final currentProfile = ref.read(currentProfileProvider);
    if (currentProfile != null &&
        currentProfile.selectedMap[groupName] != proxyName) {
      final selectedMap = Map<String, String>.from(currentProfile.selectedMap)
        ..[groupName] = proxyName;
      ref
          .read(profilesProvider.notifier)
          .put(currentProfile.copyWith(selectedMap: selectedMap));
    }
  }

  /// An empty [proxyName] forgets the group's pick.
  void setSelection(int profileId, String groupName, String proxyName) {
    final profile = ref.read(profilesProvider).getProfile(profileId);
    if (profile == null ||
        (profile.selectedMap[groupName] ?? '') == proxyName) {
      return;
    }
    final selectedMap = Map<String, String>.from(profile.selectedMap);
    if (proxyName.isEmpty) {
      selectedMap.remove(groupName);
    } else {
      selectedMap[groupName] = proxyName;
    }
    ref
        .read(profilesProvider.notifier)
        .put(profile.copyWith(selectedMap: selectedMap));
  }

  Future<void> deleteProfile(int id) async {
    await ref.read(profilesProvider.notifier).del(id);
    await clearEffect(id);
    final currentProfileId = ref.read(currentProfileIdProvider);
    if (currentProfileId == id) {
      final profiles = ref.read(profilesProvider);
      if (profiles.isNotEmpty) {
        final updateId = profiles.first.id;
        ref.read(currentProfileIdProvider.notifier).value = updateId;
      } else {
        ref.read(currentProfileIdProvider.notifier).value = null;
        unawaited(ref.read(setupActionProvider.notifier).setRunning(false));
      }
    }
  }

  Future<String?> validateConfigWithData(List<int> data) async {
    return _core.validateConfigWithData(data);
  }

  Future<void> autoUpdateProfiles() async {
    for (final id in [
      for (final profile in ref.read(profilesProvider)) profile.id,
    ]) {
      final profile = ref.read(profilesProvider).getProfile(id);
      if (profile == null || !profile.autoUpdate) continue;
      final isNotNeedUpdate = profile.lastUpdateDate
          ?.add(profile.autoUpdateDuration)
          .isBeforeNow;
      if (isNotNeedUpdate == false || profile.type != ProfileType.url) {
        continue;
      }
      try {
        await updateProfile(profile);
      } catch (e) {
        commonPrint.log(compactError(e), logLevel: LogLevel.warning);
      }
    }
  }

  void putProfile(Profile profile) {
    ref.read(profilesProvider.notifier).put(profile);
    if (ref.read(currentProfileIdProvider) != null) return;
    ref.read(currentProfileIdProvider.notifier).value = profile.id;
  }

  Future<List<Profile>> providerUsers(Profile profile) async {
    if (profile.type == ProfileType.custom) {
      return const [];
    }
    final users = await ref
        .read(clashProvidersActionProvider.notifier)
        .profilesReferencing(ProviderKind.proxy, profile.realLabel);
    return [
      for (final user in users)
        if (user.id != profile.id) user,
    ];
  }

  /// Where a profile's own group takes a name, the name stands for that group.
  Future<List<Profile>> proxyUsers(Set<String> names) async {
    final (ruleTargets, dialerTargets) = await (
      database.rulesDao.targetsNaming(names),
      database.proxyDialersDao.targetsNaming(names),
    ).wait;
    final users = <Profile>[];
    for (final profile in ref.read(profilesProvider)) {
      if (profile.type != ProfileType.custom) {
        continue;
      }
      final groups = await database.proxyGroupsDao.query(profile.id).get();
      final inUse = proxyNamesInUse(
        names.difference({for (final group in groups) group.name}),
        groups: groups,
        ruleTargets: ruleTargets[profile.id] ?? const {},
        dialerTargets: dialerTargets[profile.id] ?? const {},
        overrides: profile.overrides,
      );
      if (inUse.isNotEmpty) {
        users.add(profile);
      }
    }
    return users;
  }

  Future<Set<String>> groupsInUse(int profileId, Set<int> groupIds) async {
    final groups = await database.proxyGroupsDao.query(profileId).get();
    final names = {
      for (final group in groups)
        if (groupIds.contains(group.id)) group.name,
    };
    final (ruleTargets, dialerTargets) = await (
      database.rulesDao.targetsNaming(names),
      database.proxyDialersDao.targetsNaming(names),
    ).wait;
    return proxyNamesInUse(
      names,
      groups: groups.where((group) => !groupIds.contains(group.id)),
      ruleTargets: ruleTargets[profileId] ?? const {},
      dialerTargets: dialerTargets[profileId] ?? const {},
      overrides:
          ref.read(profilesProvider).getProfile(profileId)?.overrides ??
          const ProfileOverrides(),
    );
  }

  /// A non-current profile failing (a rotated-out panel token 403s on
  /// every refresh) is logged, never surfaced, and never stops the
  /// rest; only the current profile's failure reaches the caller.
  Future<void> updateProfiles() async {
    Object? currentError;
    StackTrace? currentStackTrace;
    for (final id in [
      for (final profile in ref.read(profilesProvider)) profile.id,
    ]) {
      final profile = ref.read(profilesProvider).getProfile(id);
      if (profile == null || profile.type != ProfileType.url) continue;
      try {
        await updateProfile(profile, showLoading: true);
      } catch (error, stackTrace) {
        commonPrint.log(
          'Updating profile ${profile.id} failed: ${compactError(error)}',
          logLevel: LogLevel.warning,
        );
        if (profile.id == ref.read(currentProfileIdProvider)) {
          currentError = error;
          currentStackTrace = stackTrace;
        }
      }
    }
    if (currentError != null) {
      Error.throwWithStackTrace(currentError, currentStackTrace!);
    }
  }

  Future<void> updateProfile(
    Profile profile, {
    bool showLoading = false,
  }) async {
    final operation = showLoading
        ? ref.read(updatingKeysProvider.notifier).start(profile.updatingKey)
        : null;
    try {
      ref.read(profilesProvider.notifier).put(profile);
      List<int>? beforeBytes;
      try {
        final beforeFile = await profile.file;
        beforeBytes = await beforeFile.exists()
            ? await beforeFile.readAsBytes()
            : null;
      } catch (_) {
        beforeBytes = null;
      }
      final updated = await profile.update(
        validate: (path, key) => _core.validateProfile(path, key),
      );
      // Identical subscription bytes: profile.update already skipped
      // the core validate; applying the same profile again would
      // still reload the running config every silent sync round.
      List<int> afterBytes = const [];
      try {
        afterBytes = await (await updated.file).readAsBytes();
      } catch (_) {}
      final unchanged =
          beforeBytes != null &&
          beforeBytes.length == afterBytes.length &&
          List.generate(
            beforeBytes.length,
            (i) => beforeBytes![i] == afterBytes[i],
          ).every((same) => same);
      // The download can take minutes; edits and deletes made meanwhile win.
      final latest = ref.read(profilesProvider).getProfile(profile.id);
      if (latest == null) {
        await clearEffect(profile.id);
        return;
      }
      final downloaded = await _downloadedGroups(updated);
      final pruned = downloaded == null
          ? (
              selectedMap: latest.selectedMap,
              currentGroupName: latest.currentGroupName,
            )
          : pruneStaleSelections(
              selectedMap: latest.selectedMap,
              currentGroupName: latest.currentGroupName,
              groupNames: downloaded.names,
              groupMembers: downloaded.members,
            );
      final newProfile = latest.copyWith(
        label: latest.label.takeFirstValid([updated.label]),
        subscriptionInfo: updated.subscriptionInfo,
        lastUpdateDate: updated.lastUpdateDate,
        selectedMap: pruned.selectedMap,
        currentGroupName: pruned.currentGroupName,
      );
      ref.read(profilesProvider.notifier).put(newProfile);
      if (unchanged) {
        return;
      }
      if (profile.id == ref.read(currentProfileIdProvider)) {
        ref
            .read(setupActionProvider.notifier)
            .applyProfileDebounce(silence: true);
      } else {
        final label = ref
            .read(profilesProvider.notifier)
            .labeled(newProfile)
            .realLabel;
        unawaited(
          ref.read(clashProvidersActionProvider.notifier).applyIfReferenced(
            ProviderKind.proxy,
            {label},
            force: true,
          ),
        );
      }
    } finally {
      if (operation != null) {
        ref
            .read(updatingKeysProvider.notifier)
            .stop(profile.updatingKey, operation);
      }
    }
  }

  /// 方案3五：文件导入分级（格式/过大/读取/校验）、导入前预览
  /// 节点数与组名确认、同名加来源后缀、成功后可设为当前。
  Future<void> addProfileFormFile() async {
    final platformFile = await globalState.safeRun(picker.pickerFile);
    if (platformFile == null) return;
    final Uint8List bytes;
    try {
      bytes = await platformFile.readBytes();
    } catch (_) {
      dialogs.showBanner(
        localizeZh(importFailureMessage(ImportFailure.readFailed)),
        level: BannerLevel.error,
      );
      return;
    }
    final gate = importFileGate(platformFile.name, bytes.length);
    if (gate != null) {
      dialogs.showBanner(
        localizeZh(importFailureMessage(gate)),
        level: BannerLevel.error,
      );
      return;
    }
    final isZip = platformFile.name.toLowerCase().endsWith('.zip');
    var previewText = 'zip 压缩包，导入时校验内部配置';
    if (!isZip) {
      final preview = importPreviewOf(utf8.decode(bytes, allowMalformed: true));
      previewText =
          '节点 ${preview.nodeCount} 个'
          '${preview.groupNames.isEmpty ? '' : '，组：${preview.groupNames.join('、')}'}';
      if (preview.nodeCount == 0 && preview.groupNames.isEmpty) {
        dialogs.showBanner(
          localizeZh(importFailureMessage(ImportFailure.formatUnknown)),
          level: BannerLevel.error,
        );
        return;
      }
    }
    final confirmed = await dialogs.showMessage(
      title: currentAppLocalizations.addProfile,
      message: TextSpan(
        text: localizeZh('导入「${platformFile.name}」？$previewText。导入不会覆盖账号权限组。'),
      ),
      confirmText: currentAppLocalizations.import,
    );
    if (confirmed != true) return;
    final label = importLabelWithSource(platformFile.name, {
      for (final profile in ref.read(profilesProvider)) profile.label,
    });
    globalState.navigatorKey.currentState?.popUntil((route) => route.isFirst);
    ref.read(currentPageLabelProvider.notifier).toProfiles();
    Profile? profile;
    try {
      profile = await globalState.loadingRun(
        tag: LoadingTag.profiles,
        () => _withAgeSecretKey(
          Profile.normal(label: label),
          (profile) => profile.saveFile(
            bytes,
            validate: (path, key) => _core.validateProfile(path, key),
          ),
        ),
        title: currentAppLocalizations.addProfile,
      );
    } catch (error) {
      dialogs.showBanner(
        localizeZh(
          importFailureMessage(
            ImportFailure.validateFailed,
            detail: compactError(error),
          ),
        ),
        level: BannerLevel.error,
      );
      return;
    }
    if (profile == null) return;
    putProfile(profile);
    final setCurrent = await dialogs.showMessage(
      title: currentAppLocalizations.addProfile,
      message: TextSpan(text: localizeZh('导入成功：$previewText。是否设为当前配置？')),
      confirmText: localizeZh('设为当前'),
      cancelText: localizeZh('稍后'),
    );
    if (setCurrent == true) {
      ref.read(currentProfileIdProvider.notifier).value = profile.id;
    }
  }

  int addCustomProfile(String label) {
    final profile = Profile.custom(label: label);
    putProfile(profile);
    return profile.id;
  }

  void touchProfile(int id) {
    final profile = ref.read(profilesProvider).getProfile(id);
    if (profile == null) return;
    ref
        .read(profilesProvider.notifier)
        .put(profile.copyWith(lastUpdateDate: DateTime.now()));
  }

  Future<CustomProfileImport> readCustomImport(
    int profileId,
    Uint8List bytes,
  ) async {
    final profiles = ref.read(profilesProvider);
    final (ruleProviders, proxies, groupNames) = await (
      database.clashProvidersDao.query().get(),
      database.customProxiesDao.query().get(),
      database.proxyGroupsDao.names(except: profileId).get(),
    ).wait;
    final CustomImportApp app = (
      profileLabels: {
        for (final profile in profiles) ...[profile.label, profile.realLabel],
      },
      profileSources: {
        for (final profile in profiles)
          if (profile.type == ProfileType.url)
            (url: profile.url, ageSecretKey: profile.ageSecretKey):
                profile.realLabel,
      },
      ruleProviderLabels: {
        for (final provider in ruleProviders) provider.label,
      },
      ruleProviderSources: {
        for (final provider in ruleProviders)
          if (provider.isRemote)
            (url: provider.url, ageSecretKey: ''): provider.label,
      },
      proxies: [for (final proxy in proxies) proxy.definition],
      groupNames: groupNames.toSet(),
    );
    try {
      return await compute(readCustomProfileImport, (bytes: bytes, app: app));
    } on CustomImportException catch (error) {
      final appLocalizations = currentAppLocalizations;
      throw MessageException(switch (error.issue) {
        CustomImportIssue.unreadable => appLocalizations.importConfigInvalid,
        CustomImportIssue.ruleType => appLocalizations.failedItem(
          error.item,
          appLocalizations.ruleTextInvalid,
        ),
        CustomImportIssue.entry => appLocalizations.failedItem(
          error.item,
          error.detail,
        ),
      });
    }
  }

  /// [config] replaces what [profileId] holds. The providers it adds are saved
  /// before the groups and rules naming them, and loaded afterwards; the
  /// future completes once they have loaded.
  Future<void> importCustomProfile(int profileId, CustomProfileImport config) {
    final profiles = ref.read(profilesProvider.notifier);
    final clashProviders = ref.read(clashProvidersProvider.notifier);
    final loads = <({String label, Future<void> Function() load})>[];
    for (final (:label, :url, :ageSecretKey, :content)
        in config.proxyProviders) {
      final profile = Profile.normal(
        label: label,
        url: url,
      ).copyWith(ageSecretKey: ageSecretKey);
      profiles.put(profile);
      loads.add((
        label: label,
        load: url.isNotEmpty
            ? () => updateProfile(profile, showLoading: true)
            : () async => profiles.put(
                await profile.saveFile(
                  utf8.encode(content),
                  validate: (path, key) => _core.validateProfile(path, key),
                ),
              ),
      ));
    }
    for (final (:label, :url, ageSecretKey: _, :content)
        in config.ruleProviders) {
      final provider = ClashProvider.create(label: label, url: url);
      clashProviders.put(provider);
      loads.add((
        label: label,
        load: url.isNotEmpty
            ? () => ref
                  .read(resourcesActionProvider.notifier)
                  .updateRuleProvider(provider)
            : () => ref
                  .read(clashProvidersActionProvider.notifier)
                  .putProvider(provider, content: utf8.encode(content)),
      ));
    }
    final customProxies = ref.read(customProxiesProvider.notifier);
    customProxies.putAll([
      for (final definition in config.proxies)
        CustomProxy.fromDefinition(definition),
    ]);
    final proxyIds = {
      for (final proxy in customProxies.value) proxy.name: proxy.id,
    };
    ref.read(proxyGroupsProvider(profileId).notifier).setAll([
      for (final group in config.proxyGroups) group.copyWith(id: snowflake.id),
    ]);
    ref.read(profileRulesProvider(profileId).notifier).setAll([
      for (final rule in config.rules) rule.copyWith(id: snowflake.id),
    ]);
    ref.read(proxyDialersProvider(profileId).notifier).setAll({
      for (final MapEntry(:key, :value) in config.dialers.entries)
        ?proxyIds[key]: value,
    });
    profiles.updateProfile(
      profileId,
      (profile) => profile.copyWith(overrides: config.overrides),
    );
    return globalState.batchRun(
      loads,
      (item) => item.load(),
      label: (item) => item.label,
      concurrency: maxConcurrentImports,
      tag: null,
    );
  }

  void _showProfiles() {
    if (globalState.navigatorKey.currentState?.canPop() ?? false) {
      globalState.navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
    ref.read(currentPageLabelProvider.notifier).value = PageLabel.profiles;
  }

  Future<void> addProfileFromLink(
    String link, {
    String? label,
    String ageSecretKey = '',
  }) async {
    _showProfiles();
    if (!link.isShareLink) {
      final duplicates = [
        for (final profile in ref.read(profilesProvider))
          if (profile.type == ProfileType.url &&
              sameSubscribeUrl(profile.url, link))
            profile,
      ];
      final existing =
          duplicates
              .where(
                (profile) => profile.id == ref.read(currentProfileIdProvider),
              )
              .firstOrNull ??
          duplicates.firstOrNull;
      if (existing != null) {
        await globalState.loadingRun(tag: LoadingTag.profiles, () async {
          await updateProfile(
            existing.copyWith(
              url: link,
              label: (label != null && label.isNotEmpty)
                  ? label
                  : existing.label,
              ageSecretKey: ageSecretKey.isNotEmpty
                  ? ageSecretKey
                  : existing.ageSecretKey,
            ),
          );
          for (final duplicate in duplicates) {
            if (duplicate.id != existing.id) {
              await _deleteSuperseded(duplicate.id, keepId: existing.id);
            }
          }
        }, title: currentAppLocalizations.addProfile);
        return;
      }
    }
    final profile = await globalState.loadingRun(
      tag: LoadingTag.profiles,
      () => link.isShareLink
          ? _fromShareLinks(Profile.normal(label: label), [link])
          : _withAgeSecretKey(
              Profile.normal(
                label: label,
                url: link,
              ).copyWith(ageSecretKey: ageSecretKey),
              _download,
            ),
      title: currentAppLocalizations.addProfile,
    );
    if (profile != null) {
      putProfile(profile);
    }
  }

  /// Imports or updates the profile for [link] without navigating away:
  /// an existing profile with the same URL (or [previousLink] after a
  /// subscription reset) is updated in place instead of duplicated.
  /// A panel link also governs its host: with no exact match a
  /// same-host panel profile is adopted and rewritten to [link] (its
  /// token rotated), and after a successful sync every other
  /// same-host panel profile is removed, so exactly one panel
  /// profile survives and no rotated-out copy 403s on each refresh.
  Future<Profile?> upsertProfileFromLink(
    String link, {
    String? label,
    String? previousLink,
    bool makeCurrent = false,
  }) async {
    final profiles = ref.read(profilesProvider);
    final currentId = ref.read(currentProfileIdProvider);
    Profile? pick(List<Profile> candidates) =>
        candidates.where((profile) => profile.id == currentId).firstOrNull ??
        candidates.firstOrNull;
    final matched = [
      for (final profile in profiles)
        if (profile.type == ProfileType.url &&
            (sameSubscribeUrl(profile.url, link) ||
                (previousLink != null &&
                    previousLink.isNotEmpty &&
                    sameSubscribeUrl(profile.url, previousLink))))
          profile,
    ];
    final adoptable = subscribeTokenOf(link) == null
        ? const <Profile>[]
        : stalePanelProfiles(
            profiles: profiles,
            subscribeUrl: link,
            keepId: -1,
          );
    final existing = pick(matched) ?? pick(adoptable);
    if (existing != null) {
      final target = existing.copyWith(
        url: link,
        // An explicit label wins over the stored one: the panel sync
        // passes the permission group name, and a stale plan-name label
        // from before must not survive it.
        label: (label != null && label.isNotEmpty) ? label : existing.label,
        autoUpdateDuration: xboardSubscriptionAutoUpdate,
      );
      await updateProfile(target);
      await _deleteStalePanelProfiles(link, keepId: existing.id);
      final updated = ref.read(profilesProvider).getProfile(existing.id);
      if (makeCurrent && updated != null) {
        _adoptAsCurrent(updated, link);
      }
      return updated;
    }
    final profile = await _withAgeSecretKey(
      Profile.normal(
        label: label,
        url: link,
      ).copyWith(autoUpdateDuration: xboardSubscriptionAutoUpdate),
      _download,
    );
    putProfile(profile);
    await _deleteStalePanelProfiles(link, keepId: profile.id);
    if (makeCurrent) {
      _adoptAsCurrent(profile, link);
    }
    return profile;
  }

  Future<void> _deleteStalePanelProfiles(
    String link, {
    required int keepId,
  }) async {
    if (subscribeTokenOf(link) == null) return;
    for (final stale in stalePanelProfiles(
      profiles: ref.read(profilesProvider),
      subscribeUrl: link,
      keepId: keepId,
    )) {
      await _deleteSuperseded(stale.id, keepId: keepId);
    }
  }

  /// Deletes a superseded copy; if it was current, the keeper (the
  /// same subscription, refreshed) takes its place instead of
  /// whatever profile happens to be first.
  Future<void> _deleteSuperseded(int id, {required int keepId}) async {
    final wasCurrent = ref.read(currentProfileIdProvider) == id;
    commonPrint.log(
      'Removing superseded profile $id, keeping $keepId',
      logLevel: LogLevel.info,
    );
    await deleteProfile(id);
    if (wasCurrent && ref.read(profilesProvider).getProfile(keepId) != null) {
      ref.read(currentProfileIdProvider.notifier).value = keepId;
      ref
          .read(setupActionProvider.notifier)
          .applyProfileDebounce(force: true, silence: true);
    }
  }

  /// Switches the current profile to a panel subscription when the
  /// conservative adoption rule allows it (never over a custom profile
  /// or a third-party subscription).
  void _adoptAsCurrent(Profile profile, String link) {
    final currentId = ref.read(currentProfileIdProvider);
    if (profile.id == currentId) return;
    final current = currentId == null
        ? null
        : ref.read(profilesProvider).getProfile(currentId);
    if (!shouldAdoptSubscriptionProfile(current: current, subscribeUrl: link)) {
      return;
    }
    ref.read(currentProfileIdProvider.notifier).value = profile.id;
    ref
        .read(setupActionProvider.notifier)
        .applyProfileDebounce(force: true, silence: true);
  }

  /// Ids are taken up front so the list keeps the order of [links]; the share
  /// links among them make up one profile, in the place of the first.
  Future<void> addProfilesFromLinks(List<String> links) async {
    _showProfiles();
    final shareLinks = [
      for (final link in links)
        if (link.isShareLink) link,
    ];
    await globalState.batchRun(
      [
        for (final link in links)
          if (!link.isShareLink)
            (profile: Profile.normal(url: link), shareLinks: const <String>[])
          else if (link == shareLinks.first)
            (profile: Profile.normal(), shareLinks: shareLinks),
      ],
      (item) async => putProfile(
        await (item.shareLinks.isEmpty
            ? _download(item.profile)
            : _fromShareLinks(item.profile, item.shareLinks)),
      ),
      label: (item) => item.shareLinks.firstOrNull ?? item.profile.url,
      concurrency: maxConcurrentImports,
      tag: LoadingTag.profiles,
    );
  }

  Future<Profile> _download(Profile profile) {
    return profile.update(
      validate: (path, key) => _core.validateProfile(path, key),
    );
  }

  Future<Profile> _withAgeSecretKey(
    Profile profile,
    Future<Profile> Function(Profile profile) save,
  ) async {
    try {
      return await save(profile);
    } on AgeSecretKeyRequiredException {
      final key = (await dialogs.showAgeSecretKeyInput())?.trim();
      if (key == null || key.isEmpty) {
        rethrow;
      }
      return save(profile.copyWith(ageSecretKey: key));
    }
  }

  Future<Profile> _fromShareLinks(Profile profile, List<String> links) async {
    final appLocalizations = currentAppLocalizations;
    final decoded = await _core.decodeShareLinks(links);
    final taken = {...reservedCustomProxyNames};
    final proxies = <Map<String, dynamic>>[];
    for (final (index, definitions) in decoded.indexed) {
      if (definitions.isEmpty) {
        throw MessageException(
          links.length == 1
              ? appLocalizations.shareLinksInvalid
              : appLocalizations.shareLinkUnreadable(links[index]),
        );
      }
      for (final definition in definitions) {
        final name = freeProxyName(linkProxyName(definition), taken);
        proxies.add({...definition, 'name': name});
      }
    }
    final first = proxies.first['name'] as String;
    final label = proxies.length == 1
        ? first
        : appLocalizations.proxiesProfileLabel(first, proxies.length);
    final config = await encodeYamlTask({'proxies': proxies});
    return profile
        .copyWith(label: profile.label.takeFirstValid([label]))
        .saveFile(
          utf8.encode(config),
          validate: (path, _) => _core.validateConfig(path),
        );
  }

  Future<void> addProfileFormQrCode() async {
    final url = await globalState.safeRun(picker.pickerConfigQRCode);
    if (url == null) return;
    unawaited(addProfileFromLink(url));
  }

  Future<void> clearEffect(int profileId) async {
    final profilePath = await appPath.getProfilePath(profileId.toString());
    final profileFile = File(profilePath);
    final isExists = await profileFile.exists();
    if (isExists) {
      await profileFile.safeDelete(recursive: true);
    }
    try {
      await _core.clearEffect(profileId);
    } catch (error) {
      commonPrint.log(
        'clearEffect($profileId) failed: $error',
        logLevel: coreFailureLogLevel(error),
      );
    }
  }
}
