import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'ai_internal_apps.dart';

/// 方案2第6项 应用仓库化：本机安装状态。
///
/// 应用目录（名称/注释/程序）从管理后台同步，安装与否记在本机：
/// 未安装的应用在应用页显示「安装」，安装后可打开使用并显示
/// 「卸载」；卸载后不可打开。七个内置应用此前一直可用，首次
/// 进入时默认已安装（不让存量用户突然打不开），后台新添加的
/// 应用默认未安装，由用户点「安装」。
class AiAppInstallStore {
  static const _key = 'besthubs.ai.appInstall.v1';

  /// Pure defaulting rule, split out for tests: no record yet means
  /// the built-ins count as installed and everything else does not;
  /// once a record exists it is the whole truth.
  static Set<String> resolveInstalled(Set<String>? recorded) =>
      recorded ?? {...aiInternalAppKeys};

  static bool isInstalled(Set<String> installed, String key) =>
      installed.contains(key);

  Future<Set<String>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return resolveInstalled(null);
      final decoded = jsonDecode(raw);
      if (decoded is! List) return resolveInstalled(null);
      return resolveInstalled({
        for (final item in decoded)
          if (item is String && item.isNotEmpty) item,
      });
    } catch (_) {
      return resolveInstalled(null);
    }
  }

  Future<Set<String>> setInstalled(String key, bool installed) async {
    final current = {...await load()};
    if (installed) {
      current.add(key);
    } else {
      current.remove(key);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(current.toList()..sort()));
    } catch (_) {}
    return current;
  }
}
