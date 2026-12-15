import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/l10n/l10n.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ai_chat_store.dart';
import 'models.dart';
import 'state.dart';

/// Two-line menu glyph for the store's top-left circular button,
/// matching the reference layout; the glyph set has no menu icon.
const _menuGlyph = Glyph([
  GlyphPolyline([GlyphVertex(4, 9, 1.6), GlyphVertex(20, 9, 1.6)]),
  GlyphPolyline([GlyphVertex(4, 15, 1.6), GlyphVertex(20, 15, 1.6)]),
]);

/// Built-in AI tools of this app, shown until (and alongside) the
/// admin-published 应用仓库 sync （方案九第5项）. Only tools that are
/// genuinely AI tools live here; memory, data, access and appearance
/// stay in AI 设置.
List<XboardAiStoreApp> aiBuiltInStoreApps(AppLocalizations l10n) => [
  XboardAiStoreApp(
    id: 'model_trial',
    name: l10n.aiSetModelTrial,
    icon: 'sparkle',
    color: '#7c5cff',
    action: 'model_trial',
    sort: 1,
  ),
  XboardAiStoreApp(
    id: 'assistants',
    name: l10n.aiSetAssistants,
    icon: 'puzzle',
    color: '#0a84ff',
    action: 'assistants',
    sort: 2,
  ),
  XboardAiStoreApp(
    id: 'tools',
    name: l10n.aiSetTools,
    icon: 'wrench',
    color: '#ff9500',
    action: 'tools',
    sort: 3,
  ),
  XboardAiStoreApp(
    id: 'web_search',
    name: l10n.aiToolWebSearch,
    description: l10n.aiToolWebSearchDesc,
    icon: 'search',
    color: '#30b0c7',
    action: 'web_search',
    sort: 4,
  ),
  XboardAiStoreApp(
    id: 'image_gen',
    name: l10n.aiToolImageGen,
    description: l10n.aiToolImageGenDesc,
    icon: 'photos',
    color: '#ff2d55',
    action: 'image_gen',
    sort: 5,
  ),
  XboardAiStoreApp(
    id: 'vision',
    name: l10n.aiToolImageUnderstanding,
    description: l10n.aiToolImageUnderstandingDesc,
    icon: 'eye',
    color: '#34c759',
    action: 'vision',
    sort: 6,
  ),
  XboardAiStoreApp(
    id: 'file_parse',
    name: l10n.aiToolFileParse,
    description: l10n.aiToolFileParseDesc,
    icon: 'file',
    color: '#af52de',
    action: 'file_parse',
    sort: 7,
  ),
  XboardAiStoreApp(
    id: 'voice',
    name: l10n.aiChatVoice,
    description: l10n.aiToolVoiceDesc,
    icon: 'mic',
    color: '#ff6482',
    action: 'voice',
    sort: 8,
  ),
];

/// Merges the synced store over the built-ins: a published app with
/// the same id or action replaces the built-in card (admin naming and
/// icon win), new published apps append in their sort order.
List<XboardAiStoreApp> mergeAiStoreApps(
  List<XboardAiStoreApp> builtIn,
  List<XboardAiStoreApp> synced,
) {
  final merged = [...builtIn];
  for (final app in synced) {
    final index = merged.indexWhere(
      (item) =>
          item.id == app.id ||
          (app.action.isNotEmpty && item.action == app.action),
    );
    if (index >= 0) {
      merged[index] = app;
    } else {
      merged.add(app);
    }
  }
  return merged;
}

Glyph aiStoreGlyph(String icon) => switch (icon.trim().toLowerCase()) {
  'sparkle' || 'model' || 'models' || 'ai' => AppGlyphs.sparkle,
  'puzzle' || 'assistant' || 'assistants' || 'plugin' => AppGlyphs.puzzle,
  'wrench' || 'tools' || 'tool' => AppGlyphs.wrench,
  'search' || 'web' || 'web_search' => AppGlyphs.search,
  'photos' || 'photo' || 'image' || 'image_gen' => AppGlyphs.photos,
  'eye' || 'vision' => AppGlyphs.eye,
  'file' || 'file_parse' || 'document' => AppGlyphs.importFile,
  'mic' || 'voice' => AppGlyphs.mic,
  'home' => AppGlyphs.home,
  'settings' || 'gear' => AppGlyphs.settings,
  'key' || 'access' => AppGlyphs.key,
  'memory' => AppGlyphs.memory,
  'data' || 'usage' => AppGlyphs.dataUsage,
  'palette' || 'appearance' => AppGlyphs.palette,
  'clock' || 'schedule' => AppGlyphs.clock,
  'sliders' || 'custom' => AppGlyphs.sliders,
  _ => AppGlyphs.grid,
};

Color aiStoreColor(String raw, String seed) {
  final hex = raw.trim().replaceFirst('#', '');
  if (hex.length == 6) {
    final value = int.tryParse(hex, radix: 16);
    if (value != null) return Color(0xff000000 | value);
  }
  const palette = [
    Color(0xff0a84ff),
    Color(0xff30b0c7),
    Color(0xff34c759),
    Color(0xffff9500),
    Color(0xffff2d55),
    Color(0xffaf52de),
    Color(0xff7c5cff),
    Color(0xffff6482),
  ];
  var hash = 0;
  for (final unit in seed.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return palette[hash % palette.length];
}

/// 应用仓库 (方案九第5项）: the AI 更多 page. Layout follows the
/// reference screenshot — circular menu/settings buttons on top, a
/// two-column grid of large rounded cards (title top-left, colored
/// icon bottom-left), the long-press pin hint, a rounded search box
/// and a bottom tab bar — with this app's own AI tools as content,
/// synced with the admin 应用仓库 when the panel serves it.
class AiAppStoreView extends ConsumerStatefulWidget {
  const AiAppStoreView({
    super.key,
    required this.onClose,
    required this.onOpenSettings,
    required this.onOpenTool,
    required this.onGoHome,
    required this.onOpenImages,
    this.onVoiceSearch,
  });

  /// Top-left menu button: back to the chat.
  final VoidCallback onClose;

  /// Top-right gear: AI 设置 (non-AI tools live there).
  final VoidCallback onOpenSettings;

  /// A built-in tool card was tapped (`model_trial`, `assistants`,
  /// `tools`, `web_search`, `image_gen`, `vision`, `file_parse`,
  /// `voice`).
  final void Function(String action) onOpenTool;
  final VoidCallback onGoHome;
  final VoidCallback onOpenImages;
  final VoidCallback? onVoiceSearch;

  @override
  ConsumerState<AiAppStoreView> createState() => _AiAppStoreViewState();
}

class _AiAppStoreViewState extends ConsumerState<AiAppStoreView> {
  final _store = AiChatStore();
  final _searchController = TextEditingController();
  var _synced = const <XboardAiStoreApp>[];
  var _pinned = const <String>[];
  var _query = '';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await _store.loadPrefs();
    final pinned = prefs['pinnedStoreApps'];
    if (mounted && pinned is List) {
      setState(() => _pinned = [for (final item in pinned) item.toString()]);
    }
    final apps = await ref.read(xboardProvider.notifier).aiAppStore();
    if (mounted && apps.isNotEmpty) setState(() => _synced = apps);
  }

  Future<void> _togglePin(XboardAiStoreApp app) async {
    final pinned = _pinned.contains(app.id)
        ? [
            for (final id in _pinned)
              if (id != app.id) id,
          ]
        : [..._pinned, app.id];
    setState(() => _pinned = pinned);
    await _store.savePrefs({'pinnedStoreApps': pinned});
    if (!mounted) return;
    dialogs.showBanner(
      pinned.contains(app.id)
          ? localizeZh('已置顶到标签栏：${app.name}')
          : localizeZh('已取消置顶：${app.name}'),
    );
  }

  void _open(XboardAiStoreApp app) {
    if (app.url.isNotEmpty) {
      final uri = Uri.tryParse(app.url);
      if (uri != null) {
        unawaited(launchUrl(uri, mode: LaunchMode.externalApplication));
        return;
      }
    }
    if (app.action.isNotEmpty) {
      widget.onOpenTool(app.action);
      return;
    }
    dialogs.showBanner(
      app.description.isEmpty ? app.name : '${app.name}：${app.description}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final apps = mergeAiStoreApps(aiBuiltInStoreApps(l10n), _synced);
    final query = _query.trim().toLowerCase();
    final visible = [
      for (final app in apps)
        if (query.isEmpty ||
            app.name.toLowerCase().contains(query) ||
            app.description.toLowerCase().contains(query))
          app,
    ];
    final pinnedApps = [
      for (final id in _pinned)
        for (final app in apps)
          if (app.id == id) app,
    ];
    return ColoredBox(
      color: context.colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Row(
              children: [
                _circleButton(
                  context,
                  glyph: _menuGlyph,
                  label: l10n.aiDrawerHome,
                  onTap: widget.onClose,
                ),
                const Spacer(),
                _circleButton(
                  context,
                  glyph: AppGlyphs.settings,
                  label: l10n.settings,
                  onTap: widget.onOpenSettings,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              children: [
                if (visible.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      l10n.aiModelsEmpty,
                      textAlign: TextAlign.center,
                      style: AppTextStyle.subheadline
                          .of(context)
                          .copyWith(
                            color: context.colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                for (var i = 0; i < visible.length; i += 2)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _card(context, visible[i])),
                        const SizedBox(width: 16),
                        Expanded(
                          child: i + 1 < visible.length
                              ? _card(context, visible[i + 1])
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
                  child: Text(
                    localizeZh('长按某个项目即可将其置顶到标签栏'),
                    textAlign: TextAlign.center,
                    style: AppTextStyle.subheadline
                        .of(context)
                        .copyWith(color: context.colorScheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          _searchBox(context),
          _tabBar(context, pinnedApps),
        ],
      ),
    );
  }

  Widget _circleButton(
    BuildContext context, {
    required Glyph glyph,
    required String label,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            color: context.colorScheme.surfaceContainer,
            shape: AppShape.all(24),
          ),
          child: GlyphIcon(glyph, size: 24),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, XboardAiStoreApp app) {
    final pinned = _pinned.contains(app.id);
    return Semantics(
      button: true,
      label: app.name,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _open(app),
        onLongPress: () => unawaited(_togglePin(app)),
        child: Container(
          height: 148,
          padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
          decoration: ShapeDecoration(
            color: context.colorScheme.surfaceContainerLowest,
            shape: AppShape.all(28).copyWith(
              side: BorderSide(color: context.colorScheme.outlineVariant),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      app.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.custom(
                        context,
                        size: 21,
                        leading: 26,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (pinned)
                    GlyphIcon(
                      AppGlyphs.checkCircle,
                      size: 18,
                      color: context.colorScheme.primary,
                    ),
                ],
              ),
              const Spacer(),
              GlyphIcon(
                aiStoreGlyph(app.icon),
                size: 40,
                color: aiStoreColor(app.color, app.id),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _searchBox(BuildContext context) {
    final l10n = context.appLocalizations;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: ShapeDecoration(
          color: context.colorScheme.surfaceContainer,
          shape: AppShape.all(28),
        ),
        child: Row(
          children: [
            const GlyphIcon(AppGlyphs.search, size: 24),
            Expanded(
              child: TextField(
                controller: _searchController,
                textAlign: TextAlign.center,
                autocorrect: false,
                style: AppTextStyle.custom(context, size: 17, leading: 22),
                decoration: InputDecoration.collapsed(
                  hintText: l10n.search,
                  hintStyle: AppTextStyle.custom(
                    context,
                    size: 17,
                    leading: 22,
                  ).copyWith(color: context.colorScheme.onSurfaceVariant),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Semantics(
              button: true,
              label: l10n.aiChatVoice,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap:
                    widget.onVoiceSearch ??
                    () => dialogs.showBanner(localizeZh('语音输入在对话页使用')),
                child: const SizedBox(
                  width: 40,
                  height: 56,
                  child: Center(child: GlyphIcon(AppGlyphs.mic, size: 24)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabBar(BuildContext context, List<XboardAiStoreApp> pinnedApps) {
    final l10n = context.appLocalizations;
    Widget tab({
      required Glyph glyph,
      required String label,
      required bool selected,
      required VoidCallback onTap,
    }) {
      return Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: 72,
            height: 52,
            alignment: Alignment.center,
            decoration: selected
                ? ShapeDecoration(
                    color: context.colorScheme.surfaceContainerHigh,
                    shape: AppShape.all(26),
                  )
                : null,
            child: GlyphIcon(
              glyph,
              size: 26,
              color: selected
                  ? context.colorScheme.onSurface
                  : context.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        10 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          tab(
            glyph: AppGlyphs.home,
            label: l10n.aiDrawerHome,
            selected: false,
            onTap: widget.onGoHome,
          ),
          tab(
            glyph: AppGlyphs.photos,
            label: l10n.aiDrawerImages,
            selected: false,
            onTap: widget.onOpenImages,
          ),
          for (final app in pinnedApps.take(2))
            tab(
              glyph: aiStoreGlyph(app.icon),
              label: app.name,
              selected: false,
              onTap: () => _open(app),
            ),
          tab(
            glyph: AppGlyphs.grid,
            label: localizeZh('应用仓库'),
            selected: true,
            onTap: () {},
          ),
        ],
      ),
    );
  }
}
