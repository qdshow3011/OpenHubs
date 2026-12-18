// “为你推荐”问题（方案五第14项）：服务端可配置更新，客户端拉取
// 失败或未接入时用内置问题轮换，新建会话不空白、每批不重复。
// 服务端接口由另一路提供，接入时把拉取函数传给
// [aiLoadRecommendedQuestions] 即可，本文件不依赖 api_client。

import 'package:shtong/common/zh_hant_text.dart';

import 'ai_app_usage.dart';
import 'ai_internal_apps.dart';
import 'models.dart';

typedef AiRecommendedFetcher = Future<List<String>> Function();

const _aiRecommendedPoolZh = <String>[
  '帮我梳理今天值得关注的时事要点',
  '指导我建立个人知识库',
  '为什么黎曼猜想至今未被证明？',
  '用通俗的话解释量子计算',
  '帮我制定一周高效工作计划',
  '人工智能会怎样改变普通人的工作？',
  '帮我把一段文字改得更简洁有力',
  '推荐三本值得读的书，并说明理由',
  '怎样判断一家公司的投资价值？',
  '帮我规划一次三天的旅行行程',
  '解释一下通货膨胀对家庭理财的影响',
  '教我用费曼学习法学一个新概念',
  '帮我想五个短视频选题',
  '如何提高睡眠质量？',
  '用一句话讲清相对论的核心思想',
  '帮我写一封得体的商务邮件',
];

const _aiRecommendedPoolEn = <String>[
  'Summarize today\'s headlines for me',
  'Help me build a personal knowledge base',
  'Explain quantum computing in plain words',
  'Plan a productive week for me',
  'How will AI change everyday work?',
  'Recommend three books worth reading',
  'How do I judge a company\'s investment value?',
  'Plan a three-day trip for me',
];

List<String> _clean(List<String> raw, int count) {
  final seen = <String>{};
  return [
    for (final item in raw)
      if (item.trim().isNotEmpty && seen.add(item.trim())) item.trim(),
  ].take(count).toList();
}

/// 远程问题优先（去空去重取 [count] 条）；远程为空时按 [seed]
/// 轮换内置池，相邻 seed 给出不同批次。
List<String> aiRecommendedQuestions(
  int seed, {
  int count = 4,
  List<String>? remote,
  bool chinese = true,
}) {
  final fromRemote = _clean(remote ?? const [], count);
  if (fromRemote.isNotEmpty) {
    return [for (final question in fromRemote) localizeZh(question)];
  }
  final pool = chinese ? _aiRecommendedPoolZh : _aiRecommendedPoolEn;
  final start = (seed.abs() * count) % pool.length;
  return [
    for (var i = 0; i < count; i++) localizeZh(pool[(start + i) % pool.length]),
  ];
}

/// 拉取服务端推荐问题；无拉取函数、拉取失败或返回为空时
/// 一律回落内置轮换，永不空白。
Future<List<String>> aiLoadRecommendedQuestions({
  required int seed,
  int count = 4,
  bool chinese = true,
  AiRecommendedFetcher? fetcher,
}) async {
  if (fetcher != null) {
    try {
      final remote = await fetcher();
      final cleaned = _clean(remote, count);
      if (cleaned.isNotEmpty) return cleaned;
    } catch (_) {
      // 拉取失败走内置兜底，不打扰用户。
    }
  }
  return aiRecommendedQuestions(seed, count: count, chinese: chinese);
}

/// 方案十二第2/3项「为你推荐」: the recommended apps with a slogan,
/// one tappable line each straight into the app. Panel slogan /
/// recommend flag win; apps without a slogan never enter the area.
/// Order is the shared usage order （初始从新到旧、使用后按次数）,
/// identical to the 应用 list; the panel's recommend_sort no longer
/// reorders what the user's own usage decided.
List<XboardAiInternalApp> aiRecommendedApps(
  List<XboardAiInternalApp> apps, {
  List<XboardAiRecommendation>? server,
  Map<String, AiAppUsage> usage = const {},
}) {
  final byKey = {for (final app in apps) app.key: app};
  final shown = <XboardAiInternalApp>[];
  if (server != null) {
    for (final rec in server) {
      final app = byKey[rec.key];
      if (app == null) continue;
      shown.add(
        app.copyWith(
          slogan: rec.slogan.isEmpty ? app.slogan : rec.slogan,
          releasedAt: rec.releasedAt > 0 ? rec.releasedAt : app.releasedAt,
          keywords: rec.keywords.isEmpty ? app.keywords : rec.keywords,
        ),
      );
    }
  } else {
    for (final app in apps) {
      if (!app.recommended) continue;
      final slogan = app.slogan.isNotEmpty
          ? app.slogan
          : (aiInternalAppSlogans[app.key] ?? '');
      if (slogan.isEmpty) continue;
      shown.add(app.copyWith(slogan: slogan));
    }
  }
  // 服务端推荐行自带 use_count/last_used_at：与本机/账号 usage 合并
  // 后再排序，两处顺序一致（方案12第3项）。
  var effectiveUsage = usage;
  if (server != null) {
    effectiveUsage = aiMergeAppUsage(usage, {
      for (final rec in server)
        if (rec.usageCount > 0 || rec.lastUsedAt > 0)
          rec.key: AiAppUsage(
            count: rec.usageCount,
            lastUsedAt: rec.lastUsedAt,
          ),
    });
  }
  return aiSortAppsByUsage([
    for (final app in shown)
      if (app.slogan.isNotEmpty) app,
  ], effectiveUsage);
}
