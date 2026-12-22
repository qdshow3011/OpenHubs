import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// 方案十二第3项： one account's usage of one internal app.
/// [count] increments once per entry that completes an effective
/// operation; merely opening the page never counts.
class AiAppUsage {
  const AiAppUsage({this.count = 0, this.lastUsedAt = 0});

  final int count;
  final int lastUsedAt;

  Map<String, Object?> toJson() => {'count': count, 'last_used_at': lastUsedAt};
}

/// Built-in search keywords （方案十二第7项）; panel keywords add to
/// these, never replace the obvious words users type.
const aiInternalAppKeywords = <String, List<String>>{
  'image': ['生图', '画图', '图片生成', '海报', '头像', 'image', 'picture'],
  'translate': ['翻译', '英文', '中文', '日语', '韩语', 'translate'],
  'learn': ['识题', '解题', '作业', '题目', '数学', '拍照'],
  'ppt': ['做 PPT', '演示文稿', '幻灯片', '汇报', 'slides'],
  'data': ['表格', '数据', '统计', '图表', 'Excel', '分析'],
  'skydive': ['电脑', '操作电脑', '自动化', 'agent'],
  'writing': ['写作', '文案', '公文', '邮件', '文章', '润色'],
  'docqa': ['总结', '长文', '文档', '摘要', '问答'],
  'resume': ['简历', '面试', '求职', '岗位'],
  'contract': ['合同', '审查', '条款', '风险', '法务'],
  'code': ['代码', '编程', 'bug', '程序', '开发'],
  'travel': ['旅行', '旅游', '行程', '攻略', '机票', '酒店'],
  'recipe': ['菜谱', '做菜', '食谱', '烹饪', '食材'],
  'adcopy': ['广告', '文案', '标题', '卖点', '营销', '推广'],
};

/// Shelf order fallback when the panel reports no release time:
/// higher built-in sort counts as newer, matching the order the
/// apps shipped in （方案十二第3项 initial newest first).
int aiAppReleasedRank(XboardAiInternalApp app) =>
    app.releasedAt > 0 ? app.releasedAt : app.sort;

/// 方案十二第3项 ordering for the 应用 list:
/// used apps first by count, ties by most recent use, then unused
/// apps; inside every tie the newest release comes first.
int aiAppUsageCompare(
  XboardAiInternalApp a,
  XboardAiInternalApp b,
  Map<String, AiAppUsage> usage,
) {
  final usageA = usage[a.key] ?? const AiAppUsage();
  final usageB = usage[b.key] ?? const AiAppUsage();
  if (usageA.count != usageB.count) {
    return usageB.count.compareTo(usageA.count);
  }
  if (usageA.lastUsedAt != usageB.lastUsedAt) {
    return usageB.lastUsedAt.compareTo(usageA.lastUsedAt);
  }
  final byReleased = aiAppReleasedRank(b).compareTo(aiAppReleasedRank(a));
  if (byReleased != 0) return byReleased;
  return b.sort.compareTo(a.sort);
}

List<XboardAiInternalApp> aiSortAppsByUsage(
  List<XboardAiInternalApp> apps,
  Map<String, AiAppUsage> usage,
) {
  return [...apps]..sort((a, b) => aiAppUsageCompare(a, b, usage));
}

/// 方案十二第7项 instant filter: name, slogan, description or
/// keywords hit (case-insensitive, spaces ignored so 「做 PPT」
/// matches 「做PPT」); relative order is the caller's sort.
bool aiAppMatchesSearch(XboardAiInternalApp app, String query) {
  String squash(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'\s+'), '');
  final needle = squash(query.trim());
  if (needle.isEmpty) return true;
  final haystacks = [
    app.name,
    app.slogan,
    app.description,
    ...app.keywords,
    ...?aiInternalAppKeywords[app.key],
  ];
  return haystacks.any((item) => squash(item).contains(needle));
}

List<XboardAiInternalApp> aiFilterApps(
  List<XboardAiInternalApp> apps,
  String query,
) {
  return [
    for (final app in apps)
      if (aiAppMatchesSearch(app, query)) app,
  ];
}

/// Merges panel usage with this device's local counts. The panel is
/// the account truth once it reports a key; a higher local count
/// (counted offline / before login) wins so merging never loses a
/// use, and the freshest last-used time stands.
Map<String, AiAppUsage> aiMergeAppUsage(
  Map<String, AiAppUsage> local,
  Map<String, AiAppUsage> remote,
) {
  final merged = {...local};
  for (final entry in remote.entries) {
    final mine = merged[entry.key];
    if (mine == null) {
      merged[entry.key] = entry.value;
    } else {
      merged[entry.key] = AiAppUsage(
        count: mine.count > entry.value.count ? mine.count : entry.value.count,
        lastUsedAt: mine.lastUsedAt > entry.value.lastUsedAt
            ? mine.lastUsedAt
            : entry.value.lastUsedAt,
      );
    }
  }
  return merged;
}

/// Usage carried on the app rows / beside the list in the panel
/// payload, as one map.
Map<String, AiAppUsage> aiUsageFromAppsResult(XboardAiAppsResult? result) {
  if (result == null) return const {};
  return {
    for (final app in result.apps)
      if (app.usageCount > 0 || app.lastUsedAt > 0)
        app.key: AiAppUsage(count: app.usageCount, lastUsedAt: app.lastUsedAt),
    for (final entry in result.usage.entries)
      if (entry.value.count > 0 || entry.value.lastUsedAt > 0)
        entry.key: AiAppUsage(
          count: entry.value.count,
          lastUsedAt: entry.value.lastUsedAt,
        ),
  };
}

/// Local usage counts: the pre-login / offline record, merged into
/// the account on login through the panel usage endpoint.
class AiAppUsageStore {
  static const _key = 'besthubs.ai.appUsage.v1';
  static const _mergedKey = 'besthubs.ai.appUsage.merged.v1';

  Future<Map<String, AiAppUsage>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return const {};
      final decoded = jsonDecode(raw);
      final map = xboardAsMap(decoded);
      if (map == null) return const {};
      return {
        for (final entry in map.entries)
          if (xboardAsMap(entry.value) case final row?)
            entry.key: AiAppUsage(
              count: xboardAsInt(row['count']),
              lastUsedAt: xboardAsEpochMs(row['last_used_at']),
            ),
      };
    } catch (_) {
      return const {};
    }
  }

  Future<Map<String, AiAppUsage>> recordUse(String appKey, {int? atMs}) async {
    final usage = {...await load()};
    final current = usage[appKey] ?? const AiAppUsage();
    usage[appKey] = AiAppUsage(
      count: current.count + 1,
      lastUsedAt: atMs ?? DateTime.now().millisecondsSinceEpoch,
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({
          for (final entry in usage.entries) entry.key: entry.value.toJson(),
        }),
      );
    } catch (_) {}
    return usage;
  }

  /// 已成功同步到账号的本机计数快照：merge 只传 local-merged 增量，
  /// 服务端累加口径下不重复双计。
  Future<Map<String, int>> loadMerged() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_mergedKey);
      if (raw == null || raw.isEmpty) return const {};
      final map = xboardAsMap(jsonDecode(raw));
      if (map == null) return const {};
      return {
        for (final entry in map.entries) entry.key: xboardAsInt(entry.value),
      };
    } catch (_) {
      return const {};
    }
  }

  Future<void> saveMerged(Map<String, int> merged) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_mergedKey, jsonEncode(merged));
    } catch (_) {}
  }

  /// 尚未合并到账号的增量（未登录/离线计数）。
  Future<List<({String key, int count, int lastUsedAtMs})>>
  pendingMergeItems() async {
    final local = await load();
    final merged = await loadMerged();
    return [
      for (final entry in local.entries)
        if (entry.value.count > (merged[entry.key] ?? 0))
          (
            key: entry.key,
            count: entry.value.count - (merged[entry.key] ?? 0),
            lastUsedAtMs: entry.value.lastUsedAt,
          ),
    ];
  }

  /// merge 成功后把快照推进到当前本机计数。
  Future<void> markAllMerged() async {
    final local = await load();
    await saveMerged({
      for (final entry in local.entries) entry.key: entry.value.count,
    });
  }

  /// 单次进入上报成功：快照只推进这 1 次（run/usage 同 session
  /// 服务端只计 1），此前未合并增量仍留待 merge，不被吞掉。
  Future<void> markMerged(String appKey) async {
    final merged = {...await loadMerged()};
    merged[appKey] = (merged[appKey] ?? 0) + 1;
    await saveMerged(merged);
  }
}
