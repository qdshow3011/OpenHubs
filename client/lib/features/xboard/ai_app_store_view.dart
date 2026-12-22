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
  'book' => AppGlyphs.language,
  'layers' || 'ppt' || 'slides' => AppGlyphs.layers,
  'data' || 'chart' => AppGlyphs.dataUsage,
  'devices' || 'desktop' || 'skydive' => AppGlyphs.devices,
  'writing' || 'compose' || 'pen' => AppGlyphs.compose,
  'doc' || 'document' || 'book' => AppGlyphs.textShort,
  'resume' || 'account' || 'briefcase' => AppGlyphs.account,
  'contract' || 'gavel' || 'shield' => AppGlyphs.gavel,
  'code' => AppGlyphs.code,
  'travel' || 'locate' || 'plane' => AppGlyphs.locate,
  'recipe' || 'home' || 'chef' => AppGlyphs.home,
  'adcopy' || 'star' || 'megaphone' => AppGlyphs.star,
  'persona' || 'palette' => AppGlyphs.palette,
  _ => AppGlyphs.grid,
};

Color aiInternalAppColor(String key) => switch (key) {
  'image' => const Color(0xffff2d55),
  'translate' => const Color(0xff0a84ff),
  'learn' => const Color(0xff34c759),
  'ppt' => const Color(0xffff9500),
  'data' => const Color(0xffaf52de),
  'skydive' => const Color(0xff7c5cff),
  'writing' => const Color(0xff5856d6),
  'docqa' => const Color(0xff007aff),
  'resume' => const Color(0xff30b0c7),
  'contract' => const Color(0xff8e8e93),
  'code' => const Color(0xff1c1c1e),
  'travel' => const Color(0xff00c7be),
  'recipe' => const Color(0xffff6482),
  'adcopy' => const Color(0xffffcc00),
  _ => const Color(0xff0a84ff),
};

/// AI应用商店（2026-12-22 定稿）：原「AI应用」页面整体改为商店页，
/// 式样照 Pickle Mini app store——活动横幅、精选推荐大卡、热门
/// 应用榜、新发现横滑大卡、新上架、分类热门榜，底部悬浮导航
/// 为你推荐/娱乐/分类/搜索。目录从后台注册表同步（分类/精选/
/// 上下架/排序后台可配），无免费额度、无额度包；用量按 Token
/// 扣同一余额。榜单按钮未用「开始」（安装并打开）、已用「打开」，
/// 长按可卸载。角色形象包在商店内余额购买。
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

  /// Open straight into one app （抽屉图像直达）.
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
  var _tab = 0;
  var _packs = const <XboardAiPersonaPack>[];
  final _searchController = TextEditingController();

  bool get _isDesktop =>
      Platform.isMacOS || Platform.isWindows || Platform.isLinux;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialAppKey;
    if (initial != null) {
      if (initial == 'search') {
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

  void _syncShellBar() {
    if (!widget.asTab) return;
    ref.read(aiDrawerOpenProvider.notifier).set(_openApp != null);
  }

  Future<void> _load() async {
    try {
      await Preferences().clearAiAppStoreCache();
      await AiChatStore().savePrefs({'pinnedStoreApps': const <String>[]});
    } catch (_) {}
    final installed = await AiAppInstallStore().load();
    if (mounted) {
      setState(() => _installed = installed);
      final initial = widget.initialAppKey;
      if (initial != null &&
          initial != 'search' &&
          !aiInternalAppKeys.contains(initial) &&
          _openApp == null &&
          installed.contains(initial)) {
        for (final app in _apps) {
          if (app.key == initial) setState(() => _openApp = app);
        }
        _syncShellBar();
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
    if (mounted && result != null) {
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
        }
      });
      _syncShellBar();
    }
    await _loadPacks();
  }

  Future<void> _loadPacks() async {
    final result = await ref.read(xboardProvider.notifier).aiPersonaPacks();
    if (!mounted || result == null) return;
    setState(() {
      _packs = result.packs;
      _balanceCents = result.balanceCents ?? _balanceCents;
    });
  }

  List<XboardAiInternalApp> get _orderedApps {
    final byKey = {for (final app in _apps) app.key: app};
    var keys = _orderedKeys;
    if (keys == null || keys.length != _apps.length) {
      keys = [for (final app in aiSortAppsByUsage(_apps, _usage)) app.key];
      _orderedKeys = keys;
    }
    return [for (final key in keys) ?byKey[key]];
  }

  bool _used(XboardAiInternalApp app) =>
      (_usage[app.key]?.count ?? 0) > 0 || app.usageCount > 0;

  Future<void> _backFromApp() async {
    final localUsage = await AiAppUsageStore().load();
    if (!mounted) return;
    setState(() {
      _usage = aiMergeAppUsage(localUsage, _usage);
      _orderedKeys = null;
      _openApp = null;
    });
    _syncShellBar();
  }

  Future<void> _open(XboardAiInternalApp app) async {
    if (app.desktopOnly && !_isDesktop) {
      dialogs.showBanner('${app.name} 请到电脑端使用', level: BannerLevel.warning);
      return;
    }
    if (!_installed.contains(app.key)) {
      final updated = await AiAppInstallStore().setInstalled(app.key, true);
      if (!mounted) return;
      setState(() => _installed = updated);
    }
    if (!mounted) return;
    setState(() => _openApp = app);
    _syncShellBar();
  }

  Future<void> _uninstall(XboardAiInternalApp app) async {
    if (!_installed.contains(app.key)) return;
    final updated = await AiAppInstallStore().setInstalled(app.key, false);
    if (!mounted) return;
    setState(() => _installed = updated);
    dialogs.showBanner('${app.name} 已卸载，长按可重新开始');
  }

  Future<void> _buyPack(XboardAiPersonaPack pack) async {
    if (pack.owned) {
      await _activatePack(pack);
      return;
    }
    final price = (pack.priceCents / 100).toStringAsFixed(2);
    final choice = await dialogs.showCommonDialog<String>(
      child: Builder(
        builder: (dialogContext) => AlertDialog(
          title: localizeZh('购买形象包'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('buy'),
              child: Text(localizeZh('确认购买')),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(localizeZh('取消')),
            ),
          ],
          child: Text(
            localizeZh(
              '「${pack.name}」¥$price，从账户余额扣除（赠送账户余额可抵）。购买后可随时切换形象与语气。',
            ),
          ),
        ),
      ),
    );
    if (choice != 'buy' || !mounted) return;
    try {
      await ref.read(xboardProvider.notifier).aiBuyPersonaPack(pack.key);
      dialogs.showBanner(localizeZh('已购买「${pack.name}」'));
      await _loadPacks();
      await _activatePack(pack);
    } catch (error) {
      dialogs.showBanner(aiAppHumanError(error), level: BannerLevel.warning);
    }
  }

  Future<void> _activatePack(XboardAiPersonaPack pack) async {
    if (pack.active) return;
    try {
      await ref.read(xboardProvider.notifier).aiActivatePersonaPack(pack.key);
      dialogs.showBanner(localizeZh('已换上「${pack.name}」'));
      await _loadPacks();
    } catch (error) {
      dialogs.showBanner(aiAppHumanError(error), level: BannerLevel.warning);
    }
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
                  localizeZh('AI应用商店'),
                  style: AppTextStyle.custom(
                    context,
                    size: 20,
                    leading: 25,
                    weight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (balanceCents != null)
                  Text(
                    '${localizeZh('余额')} ¥${(balanceCents / 100).toStringAsFixed(2)}',
                    style: AppTextStyle.footnote
                        .of(context)
                        .copyWith(color: context.colorScheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          if (trialLocked)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                localizeZh('试用期暂不可用，充值后即可使用全部应用'),
                style: AppTextStyle.caption1
                    .of(context)
                    .copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
            ),
          Expanded(child: _tabBody(context)),
          _bottomNav(context),
        ],
      ),
    );
  }

  Widget _tabBody(BuildContext context) {
    return switch (_tab) {
      1 => _rankedList(
        context,
        title: '热门娱乐',
        apps: [
          for (final app in _orderedApps)
            if (app.category == 'fun' || app.category == 'culture') app,
        ],
      ),
      2 => _categories(context),
      3 => _search(context),
      _ => _forYou(context),
    };
  }

  Widget _forYou(BuildContext context) {
    final apps = _orderedApps;
    final featured =
        apps.where((app) => app.featured).firstOrNull ??
        (apps.isEmpty ? null : apps.first);
    final newest = [...apps]
      ..sort((a, b) => aiAppReleasedRank(b).compareTo(aiAppReleasedRank(a)));
    final children = <Widget>[
      _activityBanner(context),
      if (featured != null) _featuredCard(context, featured),
      _sectionTitle(context, '热门应用'),
      for (final (index, app) in apps.take(5).indexed)
        _row(context, app, rank: index + 1),
      _sectionTitle(context, '新发现'),
      SizedBox(
        height: 148,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final app in newest.take(6)) _discoveryCard(context, app),
          ],
        ),
      ),
      _sectionTitle(context, '新上架应用'),
      for (final app in newest.take(5)) _row(context, app),
      if (_packs.isNotEmpty) ...[
        _sectionTitle(context, '角色形象包'),
        for (final pack in _packs) _packRow(context, pack),
      ],
      for (final entry in aiStoreCategories.entries)
        if (apps.any((app) => app.category == entry.key)) ...[
          _sectionTitle(context, '${entry.value}热门'),
          for (final (index, app)
              in apps.where((app) => app.category == entry.key).take(5).indexed)
            _row(context, app, rank: index + 1),
        ],
    ];
    return ListView(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + context.bottomInset),
      children: children,
    );
  }

  Widget _rankedList(
    BuildContext context, {
    required String title,
    required List<XboardAiInternalApp> apps,
  }) {
    return ListView(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + context.bottomInset),
      children: [
        _sectionTitle(context, title),
        if (apps.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              localizeZh('暂无应用'),
              style: AppTextStyle.body
                  .of(context)
                  .copyWith(color: context.colorScheme.onSurfaceVariant),
            ),
          ),
        for (final (index, app) in apps.indexed)
          _row(context, app, rank: index + 1),
      ],
    );
  }

  Widget _categories(BuildContext context) {
    final apps = _orderedApps;
    return ListView(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + context.bottomInset),
      children: [
        _sectionTitle(context, '分类'),
        for (final entry in aiStoreCategories.entries)
          if (apps.any((app) => app.category == entry.key)) ...[
            _sectionTitle(context, entry.value),
            for (final (index, app)
                in apps.where((app) => app.category == entry.key).indexed)
              _row(context, app, rank: index + 1),
          ],
      ],
    );
  }

  Widget _search(BuildContext context) {
    final query = _searchController.text.trim();
    final visible = aiFilterApps(_orderedApps, query);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                    style: AppTextStyle.custom(context, size: 16, leading: 21),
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
        Expanded(
          child: visible.isEmpty
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                  child: Text(
                    '${localizeZh('未找到相关应用')}「$query」',
                    textAlign: TextAlign.center,
                    style: AppTextStyle.body
                        .of(context)
                        .copyWith(color: context.colorScheme.onSurfaceVariant),
                  ),
                )
              : ListView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    8,
                    20,
                    24 + context.bottomInset,
                  ),
                  children: [for (final app in visible) _row(context, app)],
                ),
        ),
      ],
    );
  }

  Widget _activityBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: ShapeDecoration(
        color: context.colorScheme.surfaceContainer,
        shape: AppShape.all(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  localizeZh('邀请活动'),
                  style: AppTextStyle.footnote
                      .of(context)
                      .copyWith(color: context.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 4),
                Text(
                  localizeZh('邀好友注册，双方各得 5GB'),
                  style: AppTextStyle.custom(
                    context,
                    size: 18,
                    leading: 23,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          GlyphIcon(
            AppGlyphs.star,
            size: 40,
            color: context.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  Widget _featuredCard(BuildContext context, XboardAiInternalApp app) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => unawaited(_open(app)),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: ShapeDecoration(
            color: context.colorScheme.surfaceContainerLow,
            shape: AppShape.all(24),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      localizeZh('精选推荐'),
                      style: AppTextStyle.footnote
                          .of(context)
                          .copyWith(
                            color: context.colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      localizeZh(app.name),
                      style: AppTextStyle.custom(
                        context,
                        size: 24,
                        leading: 29,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      localizeZh(
                        app.slogan.isEmpty ? app.description : app.slogan,
                      ),
                      style: AppTextStyle.subheadline
                          .of(context)
                          .copyWith(
                            color: context.colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 16),
                    _pillButton(context, app),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _appIcon(context, app, size: 72),
            ],
          ),
        ),
      ),
    );
  }

  Widget _discoveryCard(BuildContext context, XboardAiInternalApp app) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => unawaited(_open(app)),
        child: Container(
          width: 210,
          padding: const EdgeInsets.all(16),
          decoration: ShapeDecoration(
            color: context.colorScheme.surfaceContainerLow,
            shape: AppShape.all(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _appIcon(context, app, size: 44),
              const SizedBox(height: 10),
              Text(
                localizeZh(app.name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.custom(
                  context,
                  size: 16,
                  leading: 21,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                localizeZh(app.description),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.footnote
                    .of(context)
                    .copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 22, 0, 8),
      child: Row(
        children: [
          Text(
            localizeZh(title),
            style: AppTextStyle.custom(
              context,
              size: 21,
              leading: 26,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 4),
          GlyphIcon(
            AppGlyphs.chevronForward,
            size: 18,
            color: context.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  Widget _appIcon(
    BuildContext context,
    XboardAiInternalApp app, {
    double size = 52,
  }) {
    final blocked = app.desktopOnly && !_isDesktop;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        color: aiInternalAppColor(
          app.key,
        ).withValues(alpha: blocked ? 0.35 : 0.14),
        shape: AppShape.all(size * 0.3),
      ),
      child: GlyphIcon(
        aiInternalAppGlyph(app.icon),
        size: size * 0.54,
        color: aiInternalAppColor(
          app.key,
        ).withValues(alpha: blocked ? 0.45 : 1),
      ),
    );
  }

  Widget _pillButton(BuildContext context, XboardAiInternalApp app) {
    final label = _used(app) ? '打开' : '开始';
    return Semantics(
      button: true,
      label: localizeZh(label),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => unawaited(_open(app)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: ShapeDecoration(
            color: context.colorScheme.surfaceContainer,
            shape: AppShape.all(18),
          ),
          child: Text(
            localizeZh(label),
            style: AppTextStyle.subheadline.of(context),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, XboardAiInternalApp app, {int? rank}) {
    final blocked = app.desktopOnly && !_isDesktop;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Semantics(
        button: !blocked,
        label: app.name,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => unawaited(_open(app)),
          onLongPress: () => unawaited(_uninstall(app)),
          child: Row(
            children: [
              if (rank != null)
                SizedBox(
                  width: 28,
                  child: Text(
                    '$rank',
                    style: AppTextStyle.custom(
                      context,
                      size: 17,
                      leading: 22,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
              _appIcon(context, app),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      localizeZh(app.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          AppTextStyle.custom(
                            context,
                            size: 17,
                            leading: 22,
                            weight: FontWeight.w600,
                          ).copyWith(
                            color: blocked
                                ? context.colorScheme.onSurfaceVariant
                                : context.colorScheme.onSurface,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      blocked
                          ? localizeZh('请到电脑端使用')
                          : localizeZh(app.description),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.footnote
                          .of(context)
                          .copyWith(
                            color: context.colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _pillButton(context, app),
            ],
          ),
        ),
      ),
    );
  }

  Widget _packRow(BuildContext context, XboardAiPersonaPack pack) {
    final label = pack.active
        ? '使用中'
        : pack.owned
        ? '换上'
        : pack.priceCents <= 0
        ? '免费'
        : '¥${(pack.priceCents / 100).toStringAsFixed(2)}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: const Color(0xffaf52de).withValues(alpha: 0.14),
              shape: AppShape.all(16),
            ),
            child: const GlyphIcon(
              AppGlyphs.palette,
              size: 28,
              color: Color(0xffaf52de),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  localizeZh(pack.name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.custom(
                    context,
                    size: 17,
                    leading: 22,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  localizeZh(pack.description),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.footnote
                      .of(context)
                      .copyWith(color: context.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Semantics(
            button: !pack.active,
            label: localizeZh(label),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => unawaited(_buyPack(pack)),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                decoration: ShapeDecoration(
                  color: pack.active
                      ? context.colorScheme.surfaceContainerLow
                      : context.colorScheme.surfaceContainer,
                  shape: AppShape.all(18),
                ),
                child: Text(
                  localizeZh(label),
                  style: AppTextStyle.subheadline
                      .of(context)
                      .copyWith(
                        color: pack.active
                            ? context.colorScheme.onSurfaceVariant
                            : context.colorScheme.onSurface,
                      ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomNav(BuildContext context) {
    final items = <(Glyph, String)>[
      (AppGlyphs.grid, '为你推荐'),
      (AppGlyphs.puzzle, '娱乐'),
      (AppGlyphs.appsList, '分类'),
      (AppGlyphs.search, '搜索'),
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 6, 16, 10 + context.bottomInset),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: ShapeDecoration(
          color: context.colorScheme.surfaceContainerLow,
          shape: AppShape.all(30),
        ),
        child: Row(
          children: [
            for (final (index, item) in items.indexed)
              Expanded(
                child: Semantics(
                  button: true,
                  label: localizeZh(item.$2),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _tab = index),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: ShapeDecoration(
                        color: _tab == index
                            ? context.colorScheme.surfaceContainer
                            : const Color(0x00000000),
                        shape: AppShape.all(22),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GlyphIcon(
                            item.$1,
                            size: 22,
                            color: _tab == index
                                ? context.colorScheme.onSurface
                                : context.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            localizeZh(item.$2),
                            style: AppTextStyle.caption1
                                .of(context)
                                .copyWith(
                                  color: _tab == index
                                      ? context.colorScheme.onSurface
                                      : context.colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 菜单「商店」tab： loads the overview the app pages need, then
/// the store; the shell's bottom menu stays visible under it.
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
                      title: Text(localizeZh('登录后使用AI应用商店')),
                      subtitle: Text(localizeZh('登录或注册后，应用都在这里')),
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
