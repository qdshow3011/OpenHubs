import 'dart:async';
import 'dart:convert';

import 'package:shtong/common/boot_record.dart';
import 'package:shtong/common/common.dart';
import 'package:shtong/common/system_dns.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/models/models.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Preferences {
  static Preferences? _instance;
  var _store = ResolveOnce(_open);

  Future<bool> get isInit async => await _store.value != null;

  Preferences._internal();

  static Future<SharedPreferences?> _open() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  @visibleForTesting
  Future<void> rebind() async {
    _store = ResolveOnce(_open);
    await _store.value;
  }

  factory Preferences() {
    _instance ??= Preferences._internal();
    return _instance!;
  }

  Future<int> getVersion() async {
    final preferences = await _store.value;
    return preferences?.getInt('version') ?? 0;
  }

  Future<void> setVersion(int version) async {
    final preferences = await _store.value;
    await preferences?.setInt('version', version);
  }

  Future<int> getUpgradeVersion() async {
    final preferences = await _store.value;
    return preferences?.getInt('upgradeVersion') ?? 0;
  }

  Future<void> setUpgradeVersion(int version) async {
    final preferences = await _store.value;
    await preferences?.setInt('upgradeVersion', version);
  }

  Future<void> saveShareState(SharedState shareState) async {
    final preferences = await _store.value;
    await preferences?.setString('sharedState', json.encode(shareState));
  }

  /// The md5 of the config.yaml the Core last accepted, which is also what
  /// the Android service applies when it starts without Flutter.
  Future<String?> getAppliedConfigMd5() async {
    final preferences = await _store.value;
    return preferences?.getString(appliedConfigMd5Key);
  }

  Future<void> saveAppliedConfigMd5(String? md5) async {
    final preferences = await _store.value;
    if (md5 == null) {
      await preferences?.remove(appliedConfigMd5Key);
    } else {
      await preferences?.setString(appliedConfigMd5Key, md5);
    }
  }

  /// Xboard panel credentials. The Sanctum auth token and the subscription
  /// token are kept under separate keys and never mixed: the auth token
  /// calls /api/v1/user/*, the subscription token only fetches /s/{token}.
  Future<String?> getXboardBaseUrl() async {
    final preferences = await _store.value;
    return preferences?.getString('xboardBaseUrl');
  }

  Future<void> saveXboardBaseUrl(String? baseUrl) async {
    final preferences = await _store.value;
    if (baseUrl == null) {
      await preferences?.remove('xboardBaseUrl');
    } else {
      await preferences?.setString('xboardBaseUrl', baseUrl);
    }
  }

  Future<String?> getXboardEmail() async {
    final preferences = await _store.value;
    return preferences?.getString('xboardEmail');
  }

  Future<void> saveXboardEmail(String? email) async {
    final preferences = await _store.value;
    if (email == null) {
      await preferences?.remove('xboardEmail');
    } else {
      await preferences?.setString('xboardEmail', email);
    }
  }

  Future<String?> getXboardAuthData() async {
    final preferences = await _store.value;
    return preferences?.getString('xboardAuthData');
  }

  Future<void> saveXboardAuthData(String? authData) async {
    final preferences = await _store.value;
    if (authData == null) {
      await preferences?.remove('xboardAuthData');
    } else {
      await preferences?.setString('xboardAuthData', authData);
    }
  }

  Future<String?> getXboardSubscribeToken() async {
    final preferences = await _store.value;
    return preferences?.getString('xboardSubscribeToken');
  }

  Future<void> saveXboardSubscribeToken(String? token) async {
    final preferences = await _store.value;
    if (token == null) {
      await preferences?.remove('xboardSubscribeToken');
    } else {
      await preferences?.setString('xboardSubscribeToken', token);
    }
  }

  Future<String?> getXboardDeviceId() async {
    final preferences = await _store.value;
    return preferences?.getString('xboardDeviceId');
  }

  Future<void> saveXboardDeviceId(String deviceId) async {
    final preferences = await _store.value;
    await preferences?.setString('xboardDeviceId', deviceId);
  }

  /// Cumulative per-node, per-day traffic totals, as encoded by
  /// [TrafficAccumulator]. Bytes only, no credentials.
  Future<String?> getXboardTrafficTotals() async {
    final preferences = await _store.value;
    return preferences?.getString('xboardTrafficTotals');
  }

  Future<void> saveXboardTrafficTotals(String encoded) async {
    final preferences = await _store.value;
    await preferences?.setString('xboardTrafficTotals', encoded);
  }

  Future<void> clearXboardAuth() async {
    final preferences = await _store.value;
    await preferences?.remove('xboardEmail');
    await preferences?.remove('xboardAuthData');
    await preferences?.remove('xboardSubscribeToken');
  }

  /// Favorite and recent proxy names for the node list. Names only, kept
  /// apart from every credential above.
  Future<List<String>?> getFavoriteProxies() async {
    final preferences = await _store.value;
    return preferences?.getStringList('favoriteProxies');
  }

  Future<void> saveFavoriteProxies(List<String> names) async {
    final preferences = await _store.value;
    await preferences?.setStringList('favoriteProxies', names);
  }

  Future<List<String>?> getRecentProxies() async {
    final preferences = await _store.value;
    return preferences?.getStringList('recentProxies');
  }

  Future<void> saveRecentProxies(List<String> names) async {
    final preferences = await _store.value;
    await preferences?.setStringList('recentProxies', names);
  }

  Future<String?> getOverseasScenario() async {
    final preferences = await _store.value;
    return preferences?.getString('overseasScenario');
  }

  Future<void> saveOverseasScenario(String key) async {
    final preferences = await _store.value;
    await preferences?.setString('overseasScenario', key);
  }

  Future<String?> getAiApp() async {
    final preferences = await _store.value;
    return preferences?.getString('aiApp');
  }

  Future<void> saveAiApp(String key) async {
    final preferences = await _store.value;
    await preferences?.setString('aiApp', key);
  }

  Future<String?> getAiTask() async {
    final preferences = await _store.value;
    return preferences?.getString('aiTask');
  }

  Future<void> saveAiTask(String key) async {
    final preferences = await _store.value;
    await preferences?.setString('aiTask', key);
  }

  /// Per-scene node memory as one JSON string:
  /// {scene: {node, manual, verifiedAt}}. Names and times only.
  Future<String?> getSceneNodeMemory() async {
    final preferences = await _store.value;
    return preferences?.getString('sceneNodeMemory');
  }

  Future<void> saveSceneNodeMemory(String encoded) async {
    final preferences = await _store.value;
    await preferences?.setString('sceneNodeMemory', encoded);
  }

  /// The one focused node name (方案八第4项): the single current node
  /// every surface reads, persisted so a restart keeps the same focus.
  Future<String?> getFocusedNode() async {
    final preferences = await _store.value;
    return preferences?.getString('focusedNode');
  }

  Future<void> saveFocusedNode(String? name) async {
    final preferences = await _store.value;
    if (name == null || name.isEmpty) {
      await preferences?.remove('focusedNode');
    } else {
      await preferences?.setString('focusedNode', name);
    }
  }

  /// Local node edits as one JSON string {nodeName: {field: value}}
  /// (方案八第7项). Kept outside the subscription profile file, so a
  /// subscription update never overwrites them.
  Future<String?> getNodeOverrides() async {
    final preferences = await _store.value;
    return preferences?.getString('nodeOverrides');
  }

  Future<void> saveNodeOverrides(String encoded) async {
    final preferences = await _store.value;
    await preferences?.setString('nodeOverrides', encoded);
  }

  /// Cached AI overview JSON (model board + prices) so the trial list
  /// paints before the startup sync lands and survives a failed sync.
  Future<String?> getAiOverviewCache() async {
    final preferences = await _store.value;
    return preferences?.getString('aiOverviewCache');
  }

  Future<void> saveAiOverviewCache(String encoded) async {
    final preferences = await _store.value;
    await preferences?.setString('aiOverviewCache', encoded);
  }

  /// Cached AI 应用仓库 JSON (方案九第5项） so the store paints its
  /// last synced apps before the panel answers, and keeps them when
  /// the sync fails.
  Future<String?> getAiAppStoreCache() async {
    final preferences = await _store.value;
    return preferences?.getString('aiAppStoreCache');
  }

  Future<void> saveAiAppStoreCache(String encoded) async {
    final preferences = await _store.value;
    await preferences?.setString('aiAppStoreCache', encoded);
  }

  Future<Map<String, Object?>?> getConfigMap() async {
    try {
      final preferences = await _store.value;
      final configString = preferences?.getString(configKey);
      if (configString == null) return null;
      final Map<String, Object?>? configMap = json.decode(configString);
      return configMap;
    } catch (e) {
      commonPrint.log(
        'getConfigMap error ${e.toString()}',
        logLevel: LogLevel.warning,
      );
      return null;
    }
  }

  Future<Map<String, Object?>?> getClashConfigMap() async {
    try {
      final preferences = await _store.value;
      final clashConfigString = preferences?.getString(clashConfigKey);
      if (clashConfigString == null) return null;
      return json.decode(clashConfigString);
    } catch (e) {
      commonPrint.log(
        'getClashConfigMap error ${e.toString()}',
        logLevel: LogLevel.warning,
      );
      return null;
    }
  }

  Future<void> clearClashConfig() async {
    try {
      final preferences = await _store.value;
      await preferences?.remove(clashConfigKey);
      return;
    } catch (e) {
      commonPrint.log(
        'clearClashConfig error ${e.toString()}',
        logLevel: LogLevel.warning,
      );
      return;
    }
  }

  Future<Config?> getConfig() async {
    final configMap = await getConfigMap();
    if (configMap == null) {
      return null;
    }
    return Config.fromJson(configMap);
  }

  Future<bool> saveConfig(Config config) async {
    final preferences = await _store.value;
    return preferences?.setString(configKey, json.encode(config)) ?? false;
  }

  Future<SystemDnsRecord?> getSystemDnsRecord() async {
    try {
      final sharedPreferencesIns = await _store.value;
      final raw = sharedPreferencesIns?.getString(systemDnsRecordKey);
      if (raw == null) {
        return null;
      }
      return SystemDnsRecord.fromJson(json.decode(raw));
    } catch (e) {
      commonPrint.log(
        'getSystemDnsRecord error ${e.toString()}',
        logLevel: LogLevel.warning,
      );
      return null;
    }
  }

  Future<void> clearSystemDnsRecord() async {
    final sharedPreferencesIns = await _store.value;
    await sharedPreferencesIns?.remove(systemDnsRecordKey);
  }

  Future<BootRecord?> getBootRecord() async {
    try {
      final sharedPreferencesIns = await _store.value;
      final raw = sharedPreferencesIns?.getString(bootRecordKey);
      if (raw == null) {
        return null;
      }
      return BootRecord.fromJson(json.decode(raw));
    } catch (e) {
      commonPrint.log(
        'getBootRecord error ${e.toString()}',
        logLevel: LogLevel.warning,
      );
      return null;
    }
  }

  Future<void> saveBootRecord(BootRecord record) async {
    final sharedPreferencesIns = await _store.value;
    await sharedPreferencesIns?.setString(bootRecordKey, json.encode(record));
  }

  Future<void> clearPreferences() async {
    final sharedPreferencesIns = await _store.value;
    await sharedPreferencesIns?.clear();
  }
}

final preferences = Preferences();
