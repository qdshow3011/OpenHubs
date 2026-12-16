import 'dart:async';
import 'dart:io';

import 'package:shtong/common/common.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  'search' => const Color(0xff30b0c7),
  'translate' => const Color(0xff0a84ff),
  'learn' => const Color(0xff34c759),
  'ppt' => const Color(0xffff9500),
  'data' => const Color(0xffaf52de),
  'skydive' => const Color(0xff7c5cff),
  'words' => const Color(0xff00a2a8),
  _ => const Color(0xff0a84ff),
};

/// 「更多」指向的内部应用列表：只展示 BestHubs 自己开发的八个
/// 应用，无外部链接、无资讯；旧外部条目缓存与置顶在打开时清除。
/// 服务端不可达/旧服务端时用本地内置八应用兜底，不白屏。
class AiAppStoreView extends ConsumerStatefulWidget {
  const AiAppStoreView({
    super.key,
    required this.onClose,
    required this.overview,
    this.initialAppKey,
  });

  final VoidCallback onClose;
  final XboardAiOverview overview;

  /// Open straight into one app (drawer 图像 entry).
  final String? initialAppKey;

  @override
  ConsumerState<AiAppStoreView> createState() => _AiAppStoreViewState();
}

class _AiAppStoreViewState extends ConsumerState<AiAppStoreView> {
  var _apps = aiBuiltInInternalApps();
  bool? _trialLocked;
  int? _balanceCents;
  XboardAiInternalApp? _openApp;

  bool get _isDesktop =>
      Platform.isMacOS || Platform.isWindows || Platform.isLinux;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialAppKey;
    if (initial != null) {
      for (final app in _apps) {
        if (app.key == initial) _openApp = app;
      }
    }
    unawaited(_load());
  }

  Future<void> _load() async {
    // Clear the old external-entry cache and pins so no residue of
    // the former store can surface again.
    try {
      await Preferences().clearAiAppStoreCache();
      await AiChatStore().savePrefs({'pinnedStoreApps': const <String>[]});
    } catch (_) {}
    final result = await ref.read(xboardProvider.notifier).aiInternalApps();
    if (!mounted || result == null) return;
    setState(() {
      _apps = aiMergeInternalApps(result.apps);
      _trialLocked = result.trialLocked;
      _balanceCents = result.balanceCents;
      final open = _openApp;
      if (open != null) {
        for (final app in _apps) {
          if (app.key == open.key) _openApp = app;
        }
      }
    });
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
          if (widget.initialAppKey != null) {
            widget.onClose();
          } else {
            setState(() => _openApp = null);
          }
        },
        // 直达 AI应用页： skip the list, close the whole stack.
        onBackToAi: widget.onClose,
      );
    }
    // 方案第8项： list ground matches the phone screen ground.
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 20, 6),
            child: Row(
              children: [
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
                ),
                Text(
                  '更多',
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
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [for (final app in _apps) _card(context, app)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, XboardAiInternalApp app) {
    final desktopBlocked = app.desktopOnly && !_isDesktop;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Semantics(
        button: !desktopBlocked,
        label: app.name,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: desktopBlocked
              ? () => dialogs.showBanner(
                  'Skydive 请到电脑端使用',
                  level: BannerLevel.warning,
                )
              : () => setState(() => _openApp = app),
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
                        app.name,
                        style:
                            AppTextStyle.custom(
                              context,
                              size: 18,
                              leading: 23,
                              weight: FontWeight.w600,
                            ).copyWith(
                              color: desktopBlocked
                                  ? context.colorScheme.onSurfaceVariant
                                  : context.colorScheme.onSurface,
                            ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        desktopBlocked ? '请到电脑端使用' : app.description,
                        style: AppTextStyle.footnote
                            .of(context)
                            .copyWith(
                              color: context.colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                if (!desktopBlocked)
                  GlyphIcon(
                    AppGlyphs.chevronForward,
                    size: 20,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
