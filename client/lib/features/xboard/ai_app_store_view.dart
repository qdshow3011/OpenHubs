import 'dart:async';
import 'dart:io';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ai_app_install.dart';
import 'ai_app_usage.dart';
import 'ai_common.dart';
import 'ai_chat_store.dart';
import 'ai_internal_apps.dart';
import 'ai_internal_apps_view.dart';
import 'models.dart';
import 'state.dart';

Glyph aiInternalAppGlyph(String icon) => switch (icon.trim().toLowerCase()) {
  'photos' || 'photo' || 'image' => AppGlyphs.photos,
  'search' => AppGlyphs.search,
  'language' || 'translate' => AppGlyphs.language,
  'sparkle' || 'learn' => AppGlyphs.camera,
  'book' || 'words' => AppGlyphs.language,
  'layers' || 'ppt' || 'slides' => AppGlyphs.layers,
  'data' || 'chart' => AppGlyphs.dataUsage,
  'devices' || 'desktop' || 'skydive' => AppGlyphs.devices,
  _ => AppGlyphs.grid,
};

Color aiInternalAppColor(String key) => switch (key) {
  'image' => const Color(0xffff2d55),
  'translate' => const Color(0xff0a84ff),
  'learn' => const Color(0xff34c759),
  'ppt' => const Color(0xffff9500),
  'data' => const Color(0xffaf52de),
  'skydive' => const Color(0xff7c5cff),
  'words' => const Color(0xff00a2a8),
  _ => const Color(0xff0a84ff),
};

/// 应用页（方案2第6项 应用仓库化）: the catalog syncs from the
/// panel registry — built-ins plus admin-added programs, name and
/// 注释 as stored there. Each card shows 安装 when not installed
/// and 卸载 once installed; only installed apps open. Order is the shared usage
/// order （初始从新到旧、使用后按次数）, a search box filters by
/// name/slogan/keywords without disturbing that order, and the
/// list never re-sorts under the user's finger — it reorders when
/// they come back from an app. As a tab （菜单「应用」) the shell
/// supplies the bottom menu; as an overlay from 首页 it carries a
/// back row instead.
class AiAppStoreView extends ConsumerStatefulWidget {
  const AiAppStoreView({
    super.key,
    required this.onClose,
    required this.overview,
    this.initialAppKey,
    this.asTab = false,
  });

  final VoidCallback onClose;
  final XboardAiOverview overview;

  /// Open straight into one app （为你推荐/抽屉图像直达）.
  final String? initialAppKey;
  final bool asTab;

  @override
  ConsumerState<AiAppStoreView> createState() => _AiAppStoreViewState();
}

class _AiAppStoreViewState extends ConsumerState<AiAppStoreView> {
  var _apps = aiBuiltInInternalApps();
  var _installed = AiAppInstallStore.resolveInstalled(null);
  var _usage = const <String, AiAppUsage>{};
  List<String>? _orderedKeys;
  bool? _trialLocked;
  int? _balanceCents;
  XboardAiInternalApp? _openApp;
  final _searchController = TextEditingController();

  bool get _isDesktop =>
      Platform.isMacOS || Platform.isWindows || Platform.isLinux;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialAppKey;
    if (initial != null) {
      if (initial == 'search') {
        // 旧直达联网搜索： jump to the AI chat with the note.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          dialogs.showBanner(localizeZh('联网搜索已融入 AI 应用，直接提问即可联网'));
          widget.onClose();
        });
      } else if (aiInternalAppKeys.contains(initial)) {
        for (final app in _apps) {
          if (app.key == initial) _openApp = app;
        }
      }
    }
    unawaited(_load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (widget.asTab && _openApp != null) {
      final notifier = ref.read(aiDrawerOpenProvider.notifier);
      Future.microtask(() {
        try {
          notifier.set(false);
        } catch (_) {}
      });
    }
    super.dispose();
  }

  /// A specific app page carries its own bottom menu; hide the
  /// shell's while it is up so the two never stack.
  void _syncShellBar() {
    if (!widget.asTab) return;
    ref.read(aiDrawerOpenProvider.notifier).set(_openApp != null);
  }

  Future<void> _load() async {
    // Clear the old external-entry cache and pins so no residue of
    // the former store can surface again.
    try {
      await Preferences().clearAiAppStoreCache();
      await AiChatStore().savePrefs({'pinnedStoreApps': const <String>[]});
    } catch (_) {}
    final installed = await AiAppInstallStore().load();
    if (mounted) {
      setState(() => _installed = installed);
      final openNow = _openApp;
      if (openNow != null && !installed.contains(openNow.key)) {
        setState(() => _openApp = null);
        _syncShellBar();
        dialogs.showBanner(localizeZh('该应用尚未安装，请先点「安装」'));
      }
      final initial = widget.initialAppKey;
      if (initial != null &&
          initial != 'search' &&
          !aiInternalAppKeys.contains(initial) &&
          _openApp == null) {
        if (installed.contains(initial)) {
          for (final app in _apps) {
            if (app.key == initial) setState(() => _openApp = app);
          }
          _syncShellBar();
        } else {
          dialogs.showBanner(localizeZh('该应用尚未安装，请先点「安装」'));
        }
      }
    }
    final localUsage = await AiAppUsageStore().load();
    if (mounted) {
      setState(() {
        _usage = aiMergeAppUsage(localUsage, _usage);
        _orderedKeys = null;
      });
    }
    final pending = await AiAppUsageStore().pendingMergeItems();
    if (pending.isNotEmpty) {
      final ok = await ref
          .read(xboardProvider.notifier)
          .aiMergeAppUsage(pending);
      if (ok) await AiAppUsageStore().markAllMerged();
    }
    final result = await ref.read(xboardProvider.notifier).aiInternalApps();
    if (!mounted || result == null) return;
    setState(() {
      _apps = aiMergeInternalApps(result.apps);
      _usage = aiMergeAppUsage(_usage, aiUsageFromAppsResult(result));
      _orderedKeys = null;
      _trialLocked = result.trialLocked;
      _balanceCents = result.balanceCents;
      final open = _openApp;
      if (open != null) {
        for (final app in _apps) {
          if (app.key == open.key) _openApp = app;
        }
      } else {
        final initial = widget.initialAppKey;
        if (initial != null && _installed.contains(initial)) {
          for (final app in _apps) {
            if (app.key == initial) _openApp = app;
          }
        }
      }
    });
    _syncShellBar();
  }

  /// Sorted snapshot: recomputed on load and on return from an app,
  /// held steady while browsing so rows never jump.
  List<XboardAiInternalApp> get _orderedApps {
    final byKey = {for (final app in _apps) app.key: app};
    var keys = _orderedKeys;
    if (keys == null || keys.length != _apps.length) {
      keys = [for (final app in aiSortAppsByUsage(_apps, _usage)) app.key];
      _orderedKeys = keys;
    }
    return [for (final key in keys) ?byKey[key]];
  }

  Future<void> _backFromApp() async {
    final localUsage = await AiAppUsageStore().load();
    if (!mounted) return;
    setState(() {
      _usage = aiMergeAppUsage(localUsage, _usage);
      _orderedKeys = null;
      _openApp = null;
      _searchController.clear();
    });
    _syncShellBar();
  }

  void _open(XboardAiInternalApp app) {
    if (!_installed.contains(app.key)) {
      dialogs.showBanner(
        localizeZh('尚未安装，请先点「安装」'),
        level: BannerLevel.warning,
      );
      return;
    }
    if (app.desktopOnly && !_isDesktop) {
      dialogs.showBanner('${app.name} 请到电脑端使用', level: BannerLevel.warning);
      return;
    }
    setState(() => _openApp = app);
    _syncShellBar();
  }

  Future<void> _toggleInstall(XboardAiInternalApp app) async {
    final install = !_installed.contains(app.key);
    final updated = await AiAppInstallStore().setInstalled(app.key, install);
    if (!mounted) return;
    setState(() {
      _installed = updated;
      if (!install && _openApp?.key == app.key) _openApp = null;
    });
    _syncShellBar();
    dialogs.showBanner(install ? '${app.name} 已安装，点开即可使用' : '${app.name} 已卸载');
  }

  @override
  Widget build(BuildContext context) {
    final xboard = ref.watch(xboardProvider);
    final trialLocked = _trialLocked ?? xboard.aiLocked;
    final balanceCents = _balanceCents ?? xboard.balanceCents;
    final open = _openApp;
    if (open != null) {
      return aiInternalAppPage(
        app: open,
        overview: widget.overview,
        trialLocked: trialLocked,
        balanceCents: balanceCents,
        onClose: () {
          if (widget.initialAppKey != null && !widget.asTab) {
            widget.onClose();
          } else {
            unawaited(_backFromApp());
          }
        },
        // 直达首页： skip the list, close the whole stack.
        onBackToAi: widget.onClose,
        onTabSelected: (page) {
          if (page == PageLabel.apps) {
            unawaited(_backFromApp());
          } else {
            setState(() => _openApp = null);
            _syncShellBar();
            widget.onClose();
            ref.read(currentPageLabelProvider.notifier).toPage(page);
          }
        },
      );
    }
    final query = _searchController.text.trim();
    final visible = aiFilterApps(_orderedApps, query);
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 20, 6),
            child: Row(
              children: [
                if (!widget.asTab)
                  Semantics(
                    button: true,
                    label: '返回',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.onClose,
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: GlyphIcon(AppGlyphs.chevronBack, size: 24),
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 12),
                Text(
                  localizeZh('应用'),
                  style: AppTextStyle.custom(
                    context,
                    size: 20,
                    leading: 25,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: ShapeDecoration(
                color: context.colorScheme.surfaceContainer,
                shape: AppShape.all(23),
              ),
              child: Row(
                children: [
                  GlyphIcon(
                    AppGlyphs.search,
                    size: 20,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      autocorrect: false,
                      style: AppTextStyle.custom(
                        context,
                        size: 16,
                        leading: 21,
                      ),
                      decoration: InputDecoration.collapsed(
                        hintText: localizeZh('搜索应用'),
                        hintStyle: AppTextStyle.custom(
                          context,
                          size: 16,
                          leading: 21,
                        ).copyWith(color: context.colorScheme.onSurfaceVariant),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  if (query.isNotEmpty)
                    Semantics(
                      button: true,
                      label: localizeZh('清空搜索'),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _searchController.clear()),
                        child: const SizedBox(
                          width: 36,
                          height: 46,
                          child: Center(
                            child: GlyphIcon(AppGlyphs.close, size: 20),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (trialLocked)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                '试用期暂不可用，充值后即可使用全部应用',
                style: AppTextStyle.caption1
                    .of(context)
                    .copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
            ),
          Expanded(
            child: visible.isEmpty
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                    child: Column(
                      children: [
                        Text(
                          '${localizeZh('未找到相关应用')}「$query」',
                          textAlign: TextAlign.center,
                          style: AppTextStyle.body
                              .of(context)
                              .copyWith(
                                color: context.colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 12),
                        TonalButton(
                          size: TonalButtonSize.bar,
                          label: localizeZh('清空搜索'),
                          onPressed: () =>
                              setState(() => _searchController.clear()),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      8,
                      20,
                      24 +
                          context.bottomInset +
                          MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    children: [for (final app in visible) _card(context, app)],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, XboardAiInternalApp app) {
    final desktopBlocked = app.desktopOnly && !_isDesktop;
    final installed = _installed.contains(app.key);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Semantics(
        button: !desktopBlocked,
        label: app.name,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _open(app),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: ShapeDecoration(
              color: context.colorScheme.surfaceContainerLowest,
              shape: AppShape.all(22).copyWith(
                side: BorderSide(color: context.colorScheme.outlineVariant),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: aiInternalAppColor(
                      app.key,
                    ).withValues(alpha: desktopBlocked ? 0.35 : 0.14),
                    shape: AppShape.all(16),
                  ),
                  child: GlyphIcon(
                    aiInternalAppGlyph(app.icon),
                    size: 28,
                    color: aiInternalAppColor(
                      app.key,
                    ).withValues(alpha: desktopBlocked ? 0.45 : 1),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        localizeZh(app.name),
                        style:
                            AppTextStyle.custom(
                              context,
                              size: 17,
                              leading: 22,
                              weight: FontWeight.w600,
                            ).copyWith(
                              color: desktopBlocked
                                  ? context.colorScheme.onSurfaceVariant
                                  : context.colorScheme.onSurface,
                            ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        desktopBlocked
                            ? '请到电脑端使用'
                            : localizeZh(app.description),
                        style: AppTextStyle.footnote
                            .of(context)
                            .copyWith(
                              color: context.colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Semantics(
                  button: true,
                  label: localizeZh(installed ? '卸载' : '安装'),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => unawaited(_toggleInstall(app)),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: ShapeDecoration(
                        color: installed
                            ? context.colorScheme.surfaceContainer
                            : const Color(0xff0a84ff),
                        shape: AppShape.all(18),
                      ),
                      child: Text(
                        localizeZh(installed ? '卸载' : '安装'),
                        style: AppTextStyle.subheadline
                            .of(context)
                            .copyWith(
                              color: installed
                                  ? context.colorScheme.onSurface
                                  : const Color(0xffffffff),
                            ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 菜单「应用」tab （方案十二第5项）: loads the overview the app
/// pages need, then the shared list; the shell's bottom menu stays
/// visible under it with 应用 highlighted.
class AiAppsTabView extends ConsumerStatefulWidget {
  const AiAppsTabView({super.key});

  @override
  ConsumerState<AiAppsTabView> createState() => _AiAppsTabViewState();
}

class _AiAppsTabViewState extends ConsumerState<AiAppsTabView> {
  @override
  void initState() {
    super.initState();
    unawaited(_init());
  }

  Future<void> _init() async {
    await ref.read(xboardProvider.notifier).init().catchError((Object _) {});
    if (!mounted || !ref.read(xboardProvider).authed) return;
    await ref
        .read(xboardProvider.notifier)
        .refreshAiOverview()
        .catchError((Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(xboardProvider);
    final overview = state.aiOverview;
    return SafeArea(
      bottom: false,
      child: !state.authed
          ? ListView(
              padding: context.listInsets.page().copyWith(
                top: context.sectionsTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              children: [
                generateSection(
                  items: [
                    DecorationListItem(
                      leading: const GlyphIcon(AppGlyphs.grid),
                      title: Text(localizeZh('登录后使用应用')),
                      subtitle: Text(localizeZh('登录或注册后，七个应用都在这里')),
                      onPressed: () => ref
                          .read(currentPageLabelProvider.notifier)
                          .toPage(PageLabel.mine),
                    ),
                  ],
                ),
              ],
            )
          : overview == null
          ? const Center(child: Text('…'))
          : AiAppStoreView(
              asTab: true,
              overview: overview,
              onClose: () => ref
                  .read(currentPageLabelProvider.notifier)
                  .toPage(PageLabel.ai),
            ),
    );
  }
}
