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
import 'invite_view.dart';
import 'models.dart';
import 'state.dart';
import 'view.dart';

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

/// AI应用加速器（2026-12-22 定稿）：原「AI应用」页面整体改为商店页，
/// 式样照 Pickle Mini app store——活动横幅、精选推荐大卡、热门
/// 应用榜、新发现横滑大卡、新上架、分类热门榜，无底部菜单，
/// 娱乐等分类内容平铺。目录从后台注册表同步（分类/精选/
/// 上下架/排序后台可配），无免费额度、无额度包；用量按 Token
/// 扣同一余额。榜单按钮未用「开始」（安装并打开）、已用「打开」，
/// 长按可卸载。角色形象包在商店内余额购买。
class AiAppStoreView extends ConsumerStatefulWidget {
  /// Test seam for the Windows desktop layout on other hosts.
  static bool? windowsLayoutOverride;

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
  var _packs = const <XboardAiPersonaPack>[];
  String? _winCategory;
  var _winSection = 'all';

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
          if (page == PageLabel.ai) {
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
          if (!widget.asTab)
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                button: true,
                label: '返回',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onClose,
                  child: const SizedBox(
                    width: 44,
                    height: 40,
                    child: Center(
                      child: GlyphIcon(AppGlyphs.chevronBack, size: 24),
                    ),
                  ),
                ),
              ),
            ),
          if (trialLocked)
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
          Expanded(child: _flatBody(context)),
        ],
      ),
    );
  }

  Widget _flatBody(BuildContext context) {
    // 完善方案3第2项：首页取消搜索应用，货架平铺浏览.
    return _forYou(context);
  }

  Widget _forYou(BuildContext context) {
    final apps = _orderedApps;
    final newest = [...apps]
      ..sort((a, b) => aiAppReleasedRank(b).compareTo(aiAppReleasedRank(a)));
    if (AiAppStoreView.windowsLayoutOverride ?? Platform.isWindows) {
      return _windowsStore(context, apps, newest);
    }
    final children = <Widget>[
      _activityBanner(context),
      // 完善方案3第3项：精选推荐（图像生成）区块取消，图像应用
      // 仍在分类货架平铺中.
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
          _sectionTitle(context, entry.value),
          for (final (index, app)
              in apps.where((app) => app.category == entry.key).indexed)
            _row(context, app, rank: index + 1),
        ],
    ];
    return ListView(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 96 + context.bottomInset),
      children: children,
    );
  }

  Widget _activityBanner(BuildContext context) {
    // 完善方案3第2项：项目标题加大，括号邀请提示缩小可点.
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localizeZh('AI应用加速器'),
            style: AppTextStyle.custom(
              context,
              size: 30,
              leading: 36,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Semantics(
            button: true,
            label: localizeZh('邀请好友注册，双方各得7天+10GB'),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => unawaited(
                BaseNavigator.push(context, const XboardInviteView()),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      localizeZh('（邀请好友注册，双方各得7天+10GB）'),
                      style: AppTextStyle.custom(context, size: 13, leading: 18)
                          .copyWith(
                            color: context.colorScheme.primary,
                            decoration: TextDecoration.underline,
                          ),
                    ),
                    GlyphIcon(
                      AppGlyphs.chevronForward,
                      size: 14,
                      color: context.colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Windows 桌面式样（用户 2027-01-02 截图定版，参照腾讯
  /// 电脑管家式样与色彩，不抄商标素材）：浅蓝渐变玻璃拟态、
  /// 左侧窄图标导航、中间大标题与应用网格、右侧卡片区保留
  /// 应用分类；中间应用分类取消。仅布局，功能口径不变。
  static const _winInk = Color(0xff1b2a4a);
  static const _winSub = Color(0xff5b6b8c);
  static const _winAccent = Color(0xff2e7cf6);

  ShapeDecoration _winGlass({double radius = 20}) => ShapeDecoration(
    color: Colors.white.withValues(alpha: 0.72),
    shape: AppShape.all(radius),
    shadows: [
      BoxShadow(
        color: const Color(0xff7aa7e8).withValues(alpha: 0.16),
        blurRadius: 24,
        offset: const Offset(0, 8),
      ),
    ],
  );

  Widget _windowsStore(
    BuildContext context,
    List<XboardAiInternalApp> apps,
    List<XboardAiInternalApp> newest,
  ) {
    final categories = <(String?, String)>[
      (null, '全部应用'),
      for (final entry in aiStoreCategories.entries)
        if (apps.any((app) => app.category == entry.key))
          (entry.key, entry.value),
    ];
    var visible = _winCategory == null
        ? apps
        : apps.where((app) => app.category == _winCategory).toList();
    visible = switch (_winSection) {
      'hot' => visible.take(5).toList(),
      'new' => newest.where((app) => visible.contains(app)).take(5).toList(),
      'discovery' =>
        newest.where((app) => visible.contains(app)).take(6).toList(),
      _ => visible,
    };
    final sections = <(String, String, Glyph)>[
      ('all', '首页货架', AppGlyphs.home),
      ('hot', '热门应用', AppGlyphs.star),
      ('discovery', '新发现', AppGlyphs.sparkle),
      ('new', '新上架', AppGlyphs.addCircle),
    ];
    return Container(
      decoration: const ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xffd9e9ff), Color(0xffeaf2ff), Color(0xfff6f9ff)],
        ),
        shape: AppShape.none,
      ),
      child: Stack(
        children: [
          Positioned(
            top: -120,
            left: 180,
            child: Container(
              width: 340,
              height: 340,
              decoration: ShapeDecoration(
                gradient: RadialGradient(
                  colors: [
                    const Color(0xff8fc0ff).withValues(alpha: 0.55),
                    const Color(0xff8fc0ff).withValues(alpha: 0),
                  ],
                ),
                shape: AppShape.all(170),
              ),
            ),
          ),
          Positioned(
            bottom: -140,
            left: -60,
            child: Container(
              width: 300,
              height: 300,
              decoration: ShapeDecoration(
                gradient: RadialGradient(
                  colors: [
                    const Color(0xff9fe8d8).withValues(alpha: 0.45),
                    const Color(0xff9fe8d8).withValues(alpha: 0),
                  ],
                ),
                shape: AppShape.all(150),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _windowsRail(context, sections),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth > 1080;
                    final center = _windowsCenter(context, visible);
                    final right = _windowsRight(context, apps, categories);
                    if (!wide) {
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(24, 18, 24, 110),
                        children: [center, const SizedBox(height: 20), right],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(30, 20, 10, 110),
                            children: [center],
                          ),
                        ),
                        SizedBox(
                          width: 330,
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(14, 20, 24, 110),
                            children: [right],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _windowsRail(
    BuildContext context,
    List<(String, String, Glyph)> sections,
  ) {
    return Container(
      width: 96,
      padding: const EdgeInsets.fromLTRB(10, 20, 10, 96),
      child: Column(
        children: [
          const GlyphIcon(AppGlyphs.vpn, size: 30, color: _winInk),
          const SizedBox(height: 6),
          Text(
            localizeZh('OpenHubs'),
            style: AppTextStyle.custom(
              context,
              size: 12,
              leading: 16,
              weight: FontWeight.w700,
            ).copyWith(color: _winInk),
          ),
          const SizedBox(height: 34),
          for (final (key, label, glyph) in sections) ...[
            Semantics(
              button: true,
              selected: _winSection == key,
              label: localizeZh(label),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _winSection = key),
                child: Container(
                  width: 76,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: _winSection == key
                      ? _winGlass(radius: 16)
                      : const ShapeDecoration(shape: AppShape.none),
                  child: Column(
                    children: [
                      GlyphIcon(
                        glyph,
                        size: 24,
                        color: _winSection == key ? _winAccent : _winSub,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        localizeZh(label),
                        style:
                            AppTextStyle.custom(
                              context,
                              size: 12,
                              leading: 16,
                              weight: _winSection == key
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ).copyWith(
                              color: _winSection == key ? _winInk : _winSub,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _windowsCenter(
    BuildContext context,
    List<XboardAiInternalApp> visible,
  ) {
    Widget point(Glyph glyph, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          GlyphIcon(glyph, size: 17, color: _winSub),
          const SizedBox(width: 8),
          Text(
            localizeZh(text),
            style: AppTextStyle.custom(
              context,
              size: 14,
              leading: 19,
            ).copyWith(color: _winSub),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 26),
        Text(
          localizeZh('AI应用加速器'),
          style: AppTextStyle.custom(
            context,
            size: 36,
            leading: 43,
            weight: FontWeight.w700,
          ).copyWith(color: _winInk),
        ),
        const SizedBox(height: 6),
        Semantics(
          button: true,
          label: localizeZh('邀请好友注册，双方各得7天+10GB'),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => unawaited(
              BaseNavigator.push(context, const XboardInviteView()),
            ),
            child: Text(
              localizeZh('（邀请好友注册，双方各得7天+10GB）'),
              style: AppTextStyle.custom(context, size: 13, leading: 18)
                  .copyWith(
                    color: _winAccent,
                    decoration: TextDecoration.underline,
                  ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        point(AppGlyphs.sparkle, '大模型任选：顶级、性价比、免费、图像、视频'),
        point(AppGlyphs.tools, '常用软件一键接入，本地网关统一调用'),
        point(AppGlyphs.wifi, '联网与 AI，一个账号全搞定'),
        const SizedBox(height: 18),
        Semantics(
          button: true,
          label: localizeZh('AI对话'),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onClose,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
              decoration: ShapeDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xff3d8bff), Color(0xff2e7cf6)],
                ),
                shape: AppShape.all(20),
                shadows: [
                  BoxShadow(
                    color: _winAccent.withValues(alpha: 0.35),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const GlyphIcon(
                    AppGlyphs.sparkle,
                    size: 34,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          localizeZh('AI对话'),
                          style: AppTextStyle.custom(
                            context,
                            size: 23,
                            leading: 28,
                            weight: FontWeight.w700,
                          ).copyWith(color: Colors.white),
                        ),
                        Text(
                          localizeZh('顶级、性价比、免费、图像、视频大模型任选'),
                          style: AppTextStyle.footnote
                              .of(context)
                              .copyWith(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  const GlyphIcon(
                    AppGlyphs.chevronForward,
                    size: 24,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        _windowsGrid(context, visible),
        if (_packs.isNotEmpty) ...[
          _sectionTitle(context, '角色形象包'),
          for (final pack in _packs) _packRow(context, pack),
        ],
      ],
    );
  }

  Widget _windowsRight(
    BuildContext context,
    List<XboardAiInternalApp> apps,
    List<(String?, String)> categories,
  ) {
    final balance = _balanceCents;
    Widget cardTitle(String title) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        localizeZh(title),
        style: AppTextStyle.custom(
          context,
          size: 15,
          leading: 20,
          weight: FontWeight.w700,
        ).copyWith(color: _winInk),
      ),
    );
    Widget stat(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localizeZh(label),
            style: AppTextStyle.footnote.of(context).copyWith(color: _winSub),
          ),
          const SizedBox(height: 4),
          Text(
            localizeZh(value),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.custom(
              context,
              size: 22,
              leading: 27,
              weight: FontWeight.w700,
            ).copyWith(color: _winInk),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: _winGlass(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              cardTitle('账户状态'),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  stat('账户余额', balance == null ? '—' : formatCents(balance)),
                  stat('应用数量', '${apps.length}'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: _winGlass(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              cardTitle('应用分类'),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (key, label) in categories)
                    Semantics(
                      button: true,
                      selected: _winCategory == key,
                      label: localizeZh(label),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _winCategory = key),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
                          ),
                          decoration: ShapeDecoration(
                            color: _winCategory == key
                                ? _winAccent
                                : Colors.white.withValues(alpha: 0.85),
                            shape: AppShape.all(18),
                          ),
                          child: Text(
                            localizeZh(label),
                            style:
                                AppTextStyle.custom(
                                  context,
                                  size: 14,
                                  leading: 19,
                                  weight: _winCategory == key
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ).copyWith(
                                  color: _winCategory == key
                                      ? Colors.white
                                      : _winInk,
                                ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _windowsRanking(context, apps),
        const SizedBox(height: 16),
        Semantics(
          button: true,
          label: localizeZh('邀请好友'),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => unawaited(
              BaseNavigator.push(context, const XboardInviteView()),
            ),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: _winGlass(),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          localizeZh('邀请好友'),
                          style: AppTextStyle.custom(
                            context,
                            size: 16,
                            leading: 21,
                            weight: FontWeight.w700,
                          ).copyWith(color: _winInk),
                        ),
                        Text(
                          localizeZh('双方各得7天+10GB'),
                          style: AppTextStyle.footnote
                              .of(context)
                              .copyWith(color: _winSub),
                        ),
                      ],
                    ),
                  ),
                  const GlyphIcon(
                    AppGlyphs.chevronForward,
                    size: 20,
                    color: _winSub,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _windowsGrid(BuildContext context, List<XboardAiInternalApp> visible) {
    if (visible.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Text(
          localizeZh('该分类暂无应用'),
          style: AppTextStyle.body.of(context).copyWith(color: _winSub),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = constraints.maxWidth > 760
            ? 4
            : constraints.maxWidth > 520
            ? 3
            : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: visible.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: count,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            mainAxisExtent: 188,
          ),
          itemBuilder: (context, index) {
            final app = visible[index];
            return Semantics(
              button: true,
              label: app.name,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => unawaited(_open(app)),
                onLongPress: () => unawaited(_uninstall(app)),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: _winGlass(radius: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _appIcon(context, app, size: 56),
                      const SizedBox(height: 12),
                      Text(
                        localizeZh(app.name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.custom(
                          context,
                          size: 16,
                          leading: 21,
                          weight: FontWeight.w600,
                        ).copyWith(color: _winInk),
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Text(
                          localizeZh(app.description),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.footnote
                              .of(context)
                              .copyWith(color: _winSub),
                        ),
                      ),
                      _pillButton(context, app),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _windowsRanking(BuildContext context, List<XboardAiInternalApp> apps) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _winGlass(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localizeZh('热门排行榜'),
            style: AppTextStyle.custom(
              context,
              size: 15,
              leading: 20,
              weight: FontWeight.w700,
            ).copyWith(color: _winInk),
          ),
          const SizedBox(height: 8),
          for (final (index, app) in apps.take(5).indexed)
            _row(context, app, rank: index + 1),
        ],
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
              size: 19,
              leading: 24,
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
                      size: 15,
                      leading: 20,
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
                            size: 15,
                            leading: 20,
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
                    size: 15,
                    leading: 20,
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
                      title: Text(localizeZh('登录后使用AI应用加速器')),
                      subtitle: Text(localizeZh('登录或注册后，应用都在这里')),
                      onPressed: () => unawaited(
                        BaseNavigator.push(context, const XboardView()),
                      ),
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
