import 'dart:async';
import 'dart:io' show Platform;

import 'package:shtong/common/common.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/quick_connect/scenario.dart';
import 'package:shtong/features/quick_connect/scene_model.dart';
import 'package:shtong/features/quick_connect/scene_verify.dart';
import 'package:shtong/features/quick_connect/state.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/views/proxies/card.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models.dart';
import 'state.dart';

/// App recommendations tab: popular AI apps with official per-platform
/// download URLs; opening one switches to its AI scene and verifies a
/// node first, so the app lands on the right route.
class AiAppsTab extends ConsumerStatefulWidget {
  const AiAppsTab({super.key, required this.overview});

  final XboardAiOverview overview;

  @override
  ConsumerState<AiAppsTab> createState() => _AiAppsTabState();
}

class _AiAppsTabState extends ConsumerState<AiAppsTab> {
  List<XboardAiAppRecommendation>? _fetched;
  final _expanded = <String>{};
  String? _linkingSlug;

  @override
  void initState() {
    super.initState();
    if (widget.overview.appRecommendations.isEmpty) {
      unawaited(_fetch());
    }
  }

  Future<void> _fetch() async {
    try {
      final apps = await ref
          .read(xboardProvider.notifier)
          .aiAppRecommendations();
      if (mounted && apps.isNotEmpty) setState(() => _fetched = apps);
    } catch (_) {
      // Built-in fallback below covers an older panel.
    }
  }

  List<XboardAiAppRecommendation> get _apps {
    if (widget.overview.appRecommendations.isNotEmpty) {
      return widget.overview.appRecommendations;
    }
    return _fetched ?? aiAppFallbackCatalog;
  }

  bool get _usingFallback =>
      widget.overview.appRecommendations.isEmpty && _fetched == null;

  String get _currentPlatform {
    if (kIsWeb) return 'web';
    if (Platform.isIOS) return 'ios';
    if (Platform.isAndroid) return 'android';
    if (Platform.isWindows) return 'windows';
    if (Platform.isMacOS) return 'macos';
    return 'web';
  }

  String _platformLabel(String platform) {
    return switch (platform) {
      'ios' => 'iOS',
      'android' => 'Android',
      'windows' => 'Windows',
      'macos' => 'macOS',
      _ => context.appLocalizations.aiAppPlatformWeb,
    };
  }

  AiApp _sceneAppFor(XboardAiAppRecommendation app) {
    return switch (app.sceneKey) {
      'ai.chatgpt' => AiApp.chatgpt,
      'ai.claude' => AiApp.claude,
      'ai.muse' => AiApp.muse,
      'ai.gemini' => AiApp.gemini,
      _ => AiApp.general,
    };
  }

  /// Switches to the app's AI scene with a verified node, then opens the
  /// download. A failed pick keeps the current connection and still
  /// opens the link; nothing fails silently.
  Future<void> _openApp(XboardAiAppRecommendation app, String url) async {
    final l10n = context.appLocalizations;
    if (_linkingSlug != null) return;
    setState(() => _linkingSlug = app.slug);
    var linked = false;
    try {
      linked = await _linkScene(app);
    } catch (_) {
      linked = false;
    }
    if (!mounted) return;
    setState(() => _linkingSlug = null);
    dialogs.showBanner(
      linked ? l10n.aiAppSceneLinked(app.name) : l10n.aiAppSceneFailed,
      level: linked ? BannerLevel.info : BannerLevel.warning,
    );
    final opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      dialogs.showBanner(l10n.aiAppOpenFailed, level: BannerLevel.warning);
    }
  }

  Future<bool> _linkScene(XboardAiAppRecommendation app) async {
    final aiApp = _sceneAppFor(app);
    final previousScenario = ref.read(overseasScenarioProvider);
    final previousApp = ref.read(aiAppProvider);
    final delayMap = ref.read(delayDataSourceProvider);
    final catalog = buildNodeCatalog(
      groups: ref.read(groupsProvider),
      selectedMap: ref.read(selectedMapProvider),
      panelNodes: ref.read(xboardProvider).servers,
      delays: {for (final byName in delayMap.values) ...byName},
      marks: ref.read(proxyMarksProvider),
    );
    final ranked = rankScenarioNodes(
      catalog,
      OverseasScenario.ai,
      demoted: ref.read(sceneVerifyProvider).demotedNames(),
    );
    final group = scenarioGroupFor(
      ref.read(groupsProvider),
      OverseasScenario.ai,
      app: aiApp,
    );
    if (ranked.isEmpty || group == null) return false;
    if (!ref.read(isStartProvider)) {
      var started = false;
      try {
        started = await ref.read(setupActionProvider.notifier).setRunning(true);
      } catch (_) {
        started = false;
      }
      if (!mounted) return false;
      if (!started && !ref.read(isStartProvider)) return false;
    }
    final result = await verifySceneNodes(
      candidates: ranked,
      probeUrl: sceneProbeUrl(OverseasScenario.ai, aiApp),
      probe: (node, url) => ref
          .read(proxiesActionProvider.notifier)
          .probeProxy(proxyName: node.name, testUrl: url),
    );
    if (!mounted) return false;
    final verify = ref.read(sceneVerifyProvider.notifier);
    for (final attempt in result.tried) {
      if (!attempt.passed) verify.recordFailure(attempt.nodeName);
    }
    final node = result.node;
    if (node == null) {
      ref.read(overseasScenarioProvider.notifier).select(previousScenario);
      ref.read(aiAppProvider.notifier).select(previousApp);
      return false;
    }
    verify.recordSuccess(node.name, at: result.verifiedAt);
    ref.read(aiAppProvider.notifier).select(aiApp);
    ref.read(overseasScenarioProvider.notifier).select(OverseasScenario.ai);
    selectGroupProxy(
      ref,
      groupName: group.name,
      groupType: group.type,
      proxyName: node.name,
    );
    final overview = ref.read(xboardProvider).aiOverview;
    if (overview != null) {
      final pick = pickSceneModel(
        models: overview.chatModels,
        scenario: OverseasScenario.ai,
        app: aiApp,
        task: ref.read(aiTaskProvider),
        sceneModels: overview.sceneModels,
      );
      if (pick != null) {
        ref.read(sceneModelPickProvider.notifier).apply(pick);
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final current = _currentPlatform;
    return ListView(
      padding: context.listInsets.page().copyWith(
        top: context.sectionsTopPadding,
        bottom: 20 + context.bottomInset,
      ),
      children: [
        if (_usingFallback)
          generateSection(
            items: [
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.info),
                title: Text(l10n.aiAppFallbackNote),
              ),
            ],
          ),
        for (final app in _apps) _appSection(context, app, current),
      ],
    );
  }

  Widget _appSection(
    BuildContext context,
    XboardAiAppRecommendation app,
    String current,
  ) {
    final l10n = context.appLocalizations;
    final currentUrl = app.downloads[current] ?? app.downloads['web'];
    final others = [
      for (final platform in aiAppPlatforms)
        if (platform != current && app.downloads[platform] != null) platform,
    ];
    final expanded = _expanded.contains(app.slug);
    return generateSection(
      title: app.name,
      items: [
        DecorationListItem(
          leading: const GlyphIcon(AppGlyphs.sparkle),
          title: Text(
            app.company.isEmpty ? app.name : '${app.name} · ${app.company}',
          ),
          subtitle: Text(
            [
              if (app.tagline.isNotEmpty) app.tagline,
              if (app.regionNote.isNotEmpty)
                '${l10n.aiAppRegion}: ${app.regionNote}',
            ].join('\n'),
          ),
        ),
        if (currentUrl != null)
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.cloudDownload),
            title: Text(
              '${l10n.aiAppDownload} · ${_platformLabel(current)}'
              ' (${l10n.aiAppCurrentPlatform})',
            ),
            subtitle: Text(currentUrl),
            trailing: _linkingSlug == app.slug
                ? Text(l10n.sceneVerifying)
                : null,
            onPressed: _linkingSlug == null
                ? () => unawaited(_openApp(app, currentUrl))
                : null,
          ),
        if (others.isNotEmpty)
          DecorationListItem(
            leading: GlyphIcon(
              expanded ? AppGlyphs.chevronUp : AppGlyphs.chevronDown,
            ),
            title: Text(l10n.aiAppOtherPlatforms),
            onPressed: () => setState(() {
              if (expanded) {
                _expanded.remove(app.slug);
              } else {
                _expanded.add(app.slug);
              }
            }),
          ),
        if (expanded)
          for (final platform in others)
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.openExternal),
              title: Text(
                '${l10n.aiAppDownload} · ${_platformLabel(platform)}',
              ),
              subtitle: Text(app.downloads[platform]!),
              onPressed: _linkingSlug == null
                  ? () => unawaited(_openApp(app, app.downloads[platform]!))
                  : null,
            ),
      ],
    );
  }
}

/// Built-in nine-app fallback, mirroring the panel seed; the panel list
/// overrides it whenever it loads.
const aiAppFallbackCatalog = <XboardAiAppRecommendation>[
  XboardAiAppRecommendation(
    slug: 'chatgpt',
    name: 'ChatGPT',
    company: 'OpenAI',
    tagline: '通用对话与写作、编程助手，生态最全',
    downloads: {
      'ios': 'https://apps.apple.com/app/chatgpt/id6448311069',
      'android':
          'https://play.google.com/store/apps/details?id=com.openai.chatgpt',
      'windows': 'https://apps.microsoft.com/detail/9nt1r1c2hh7j',
      'macos': 'https://openai.com/chatgpt/download/',
      'web': 'https://chatgpt.com',
    },
    regionNote: 'iOS 需境外 Apple ID 下载；Android 需 Google Play；国内网络需加速',
    sceneKey: 'ai.chatgpt',
    sort: 10,
  ),
  XboardAiAppRecommendation(
    slug: 'claude',
    name: 'Claude',
    company: 'Anthropic',
    tagline: '长文写作与编程见长，回答克制严谨',
    downloads: {
      'ios': 'https://apps.apple.com/app/claude-by-anthropic/id6473753684',
      'android':
          'https://play.google.com/store/apps/details?id=com.anthropic.claude',
      'windows': 'https://claude.ai/download',
      'macos': 'https://claude.ai/download',
      'web': 'https://claude.ai',
    },
    regionNote: 'iOS 需境外 Apple ID 下载；Android 需 Google Play；国内网络需加速',
    sceneKey: 'ai.claude',
    sort: 20,
  ),
  XboardAiAppRecommendation(
    slug: 'gemini',
    name: 'Gemini',
    company: 'Google',
    tagline: '与 Google 生态打通，多模态与长上下文强',
    downloads: {
      'ios': 'https://apps.apple.com/app/google-gemini/id6477489729',
      'android':
          'https://play.google.com/store/apps/details?id=com.google.android.apps.bard',
      'web': 'https://gemini.google.com',
    },
    regionNote: 'iOS 需境外 Apple ID 下载；Android 需 Google Play；桌面端用网页版；国内网络需加速',
    sceneKey: 'ai.gemini',
    sort: 30,
  ),
  XboardAiAppRecommendation(
    slug: 'grok',
    name: 'Grok',
    company: 'xAI',
    tagline: '实时资讯与幽默风格，深度搜索好用',
    downloads: {
      'ios': 'https://apps.apple.com/app/grok/id6670324846',
      'android': 'https://play.google.com/store/apps/details?id=ai.x.grok',
      'web': 'https://grok.com',
    },
    regionNote: 'iOS 需境外 Apple ID 下载；Android 需 Google Play；桌面端用网页版；国内网络需加速',
    sceneKey: 'ai.general',
    sort: 40,
  ),
  XboardAiAppRecommendation(
    slug: 'copilot',
    name: 'Copilot',
    company: 'Microsoft',
    tagline: '与 Office/Windows 打通，办公场景顺手',
    downloads: {
      'ios': 'https://apps.apple.com/app/microsoft-copilot/id6472538445',
      'android':
          'https://play.google.com/store/apps/details?id=com.microsoft.copilot',
      'windows': 'https://apps.microsoft.com/detail/9nht9rb2f4hd',
      'macos': 'https://apps.apple.com/app/microsoft-copilot/id6472538445',
      'web': 'https://copilot.microsoft.com',
    },
    regionNote: 'iOS/macOS 需境外 Apple ID 下载；Android 需 Google Play；国内网络需加速',
    sceneKey: 'ai.general',
    sort: 50,
  ),
  XboardAiAppRecommendation(
    slug: 'perplexity',
    name: 'Perplexity',
    company: 'Perplexity AI',
    tagline: '带出处引用的 AI 搜索，查资料首选',
    downloads: {
      'ios': 'https://apps.apple.com/app/perplexity-ask-anything/id1668000334',
      'android':
          'https://play.google.com/store/apps/details?id=ai.perplexity.app.android',
      'windows': 'https://www.perplexity.ai/download',
      'macos': 'https://www.perplexity.ai/download',
      'web': 'https://www.perplexity.ai',
    },
    regionNote: 'iOS 需境外 Apple ID 下载；Android 需 Google Play；国内网络需加速',
    sceneKey: 'ai.general',
    sort: 60,
  ),
  XboardAiAppRecommendation(
    slug: 'deepseek',
    name: 'DeepSeek',
    company: '深度求索',
    tagline: '国产推理强手，深度思考模式出名',
    downloads: {
      'ios': 'https://apps.apple.com/app/deepseek-ai-assistant/id6737597349',
      'android':
          'https://play.google.com/store/apps/details?id=com.deepseek.chat',
      'web': 'https://chat.deepseek.com',
    },
    regionNote: '国内可直接下载使用；Android 也可从官网下载安装包；桌面端用网页版',
    sceneKey: 'ai.general',
    sort: 70,
  ),
  XboardAiAppRecommendation(
    slug: 'doubao',
    name: '豆包',
    company: '字节跳动',
    tagline: '中文日常助手，语音与图片玩法多',
    downloads: {
      'ios': 'https://apps.apple.com/cn/app/id6459478672',
      'android': 'https://www.doubao.com/download',
      'windows': 'https://www.doubao.com/download',
      'macos': 'https://www.doubao.com/download',
      'web': 'https://www.doubao.com/chat',
    },
    regionNote: '国内可直接下载使用',
    sceneKey: 'ai.general',
    sort: 80,
  ),
  XboardAiAppRecommendation(
    slug: 'kimi',
    name: 'Kimi',
    company: '月之暗面',
    tagline: '长文本阅读与文件解析见长',
    downloads: {
      'ios': 'https://apps.apple.com/cn/app/id6447119959',
      'android': 'https://www.kimi.com/download',
      'windows': 'https://www.kimi.com/download',
      'macos': 'https://www.kimi.com/download',
      'web': 'https://www.kimi.com',
    },
    regionNote: '国内可直接下载使用',
    sceneKey: 'ai.general',
    sort: 90,
  ),
];
