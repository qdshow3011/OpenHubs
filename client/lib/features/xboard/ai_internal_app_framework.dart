import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import 'package:shtong/features/quick_connect/auto_connect.dart';

import 'ai_app_usage.dart';
import 'ai_chat_store.dart';
import 'ai_common.dart';
import 'ai_internal_apps.dart';
import 'ai_markdown.dart';
import 'balance_view.dart';
import 'models.dart';
import 'state.dart';

/// Shared shell for the eight internal AI apps: top-center model
/// selector over the ten-model pool, trial/balance guards, human
/// errors with retry, and the history sheet. Each app page supplies
/// its body and bottom bar only.
abstract class AiInternalPage extends ConsumerStatefulWidget {
  const AiInternalPage({
    super.key,
    required this.app,
    required this.overview,
    required this.onClose,
    this.onBackToAi,
    this.onTabSelected,
    this.trialLocked = false,
    this.balanceCents,
  });

  final XboardAiInternalApp app;
  final XboardAiOverview overview;
  final VoidCallback onClose;

  /// 直达 AI应用页（方案第8项）: closes the whole 更多 stack, not
  /// just this app page. Null hides the button.
  final VoidCallback? onBackToAi;

  /// Bottom-menu tap （方案十二第5项）: the host closes this page
  /// (and any overlay stack) and lands on the tapped tab.
  final void Function(PageLabel page)? onTabSelected;
  final bool trialLocked;
  final int? balanceCents;
}

abstract class AiInternalPageState<T extends AiInternalPage>
    extends ConsumerState<T> {
  final store = AiChatStore();
  var busy = false;
  String? error;
  String? status;
  int? lastCostCents;
  VoidCallback? _retry;
  String? _storedModelId;
  Map<String, Object?> prefs = const {};
  var _countedThisEntry = false;

  /// 同一次进入的标识：run 与 usage 上报共用，服务端只计 1 次。
  final String _entrySessionId =
      'entry-${DateTime.now().millisecondsSinceEpoch}-${identityHashCode(Object())}';
  var _autoRetried = false;

  XboardAiInternalApp get app => widget.app;

  /// 方案十一 1.8: a page may narrow which pooled models are
  /// selectable right now (search with images attached greys
  /// models without image input). Default: the pool's allowed.
  bool modelUsable(XboardAiAppModel row) => row.allowed;

  String get modelDisabledHint => '置灰模型不支持本应用；切换后会记住选择。';

  /// 英语背单词本体免费：试用锁定不拦本体，只拦 AI 功能
  /// （runInternalApp 仍按试用/余额守卫）。
  bool get bodyTrialExempt => false;

  bool get requireImageModel => app.key == 'learn';
  List<XboardAiAppModel> get pool =>
      aiAppModelPool(widget.app, widget.overview);
  XboardAiAppModel? get model => aiAppDefaultModel(
    widget.app,
    pool,
    storedId: _storedModelId,
    requireImage: requireImageModel,
  );

  bool get defaultNoFree => aiAppDefaultResolution(
    widget.app,
    pool,
    storedId: _storedModelId,
    requireImage: requireImageModel,
  ).noFree;
  bool get balanceBlocked =>
      widget.balanceCents != null && widget.balanceCents! <= 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPrefs());
    // 方案十二第6项： entering an app the panel marks 须 VPN
    // auto-connects a valid node; unannotated apps never trigger
    // it here (a connection failure retries through it instead).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ref
            .read(autoConnectProvider.notifier)
            .ensure(
              requiresVpn: app.requiresVpn,
              targetLabel: app.name,
              maxAttempts: widget.overview.tools.autoConnectMaxAttempts,
            ),
      );
    });
  }

  /// 方案十二第3项计数： one effective operation in this entry
  /// counts once, however many follow; opening alone never counts.
  void markEffectiveUse() {
    if (_countedThisEntry) return;
    _countedThisEntry = true;
    final now = DateTime.now().millisecondsSinceEpoch;
    unawaited(() async {
      await AiAppUsageStore().recordUse(app.key, atMs: now);
      final ok = await ref
          .read(xboardProvider.notifier)
          .aiRecordAppUsage(app.key, sessionId: _entrySessionId);
      // 上报成功快照推进 1；失败（未登录/离线）留增量登录后 merge。
      if (ok) await AiAppUsageStore().markMerged(app.key);
    }());
  }

  Future<void> _loadPrefs() async {
    final loaded = await store.loadPrefs();
    if (!mounted) return;
    setState(() {
      prefs = loaded;
      final stored = loaded['aiAppModel_${app.key}'];
      _storedModelId = stored is String ? stored : null;
    });
    onPrefsLoaded(loaded);
  }

  /// Page hook: restore per-app settings from the shared prefs map.
  void onPrefsLoaded(Map<String, Object?> prefs) {}

  Future<void> savePref(String key, Object? value) async {
    prefs = {...prefs, key: value};
    await store.savePrefs({key: value});
  }

  /// Runs the app on the panel. Returns null (with [error] set in
  /// plain language) on guard blocks and failures; [retry] replays
  /// the same call from the error note.
  Future<XboardAiAppRunResult?> runInternalApp(
    String input, {
    Map<String, Object?> options = const {},
    String? runningStatus,
  }) async {
    if (busy) return null;
    if (widget.trialLocked) {
      setState(() => error = '试用期暂不可用，充值后即可使用，本次未扣费。');
      return null;
    }
    if (balanceBlocked) {
      setState(() => error = '余额不足，请充值后再试，本次未扣费。');
      return null;
    }
    final picked = model;
    if (picked == null) {
      setState(() => error = '当前没有可用于本应用的模型，请稍后再试。');
      return null;
    }
    setState(() {
      busy = true;
      error = null;
      status = runningStatus;
      _retry = () => unawaited(runInternalApp(input, options: options));
    });
    try {
      final result = await ref
          .read(xboardProvider.notifier)
          .aiRunInternalApp(
            app.key,
            model: picked.id,
            input: input,
            options: options,
            sessionId: _entrySessionId,
          );
      if (!mounted) return null;
      markEffectiveUse();
      setState(() {
        busy = false;
        status = null;
        lastCostCents = result.costCents;
      });
      return result;
    } catch (failure) {
      if (!mounted) return null;
      // 方案十二第6项 by actual connectivity: a connection failure
      // while disconnected auto-connects once and retries the same
      // operation; the failed attempt itself never bills.
      final raw = failure.toString().toLowerCase();
      final connectionFailure =
          raw.contains('socket') ||
          raw.contains('connection') ||
          raw.contains('network') ||
          raw.contains('dioexception') ||
          raw.contains('连接失败');
      if (connectionFailure &&
          ref.read(autoConnectProvider).manual &&
          ref.read(isStartProvider)) {
        ref.read(autoConnectProvider.notifier).markManualBlocked(app.name);
      }
      if (connectionFailure && !_autoRetried && !ref.read(isStartProvider)) {
        _autoRetried = true;
        final connected = await ref
            .read(autoConnectProvider.notifier)
            .ensure(
              requiresVpn: true,
              targetLabel: app.name,
              maxAttempts: widget.overview.tools.autoConnectMaxAttempts,
            );
        if (!mounted) return null;
        if (connected) {
          setState(() => busy = false);
          return runInternalApp(
            input,
            options: options,
            runningStatus: runningStatus,
          );
        }
      }
      setState(() {
        busy = false;
        status = null;
        error = aiAppHumanError(failure);
      });
      return null;
    }
  }

  void setAppError(String message, {VoidCallback? retry}) {
    setState(() {
      error = message;
      _retry = retry;
    });
  }

  Future<void> pickModel() async {
    final current = model;
    final picked = await dialogs.showCommonDialog<String>(
      child: Builder(
        builder: (dialogContext) {
          Widget group(String category) {
            final rows = [
              for (final row in pool)
                if (row.category == category) row,
            ];
            if (rows.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                  child: Text(
                    aiModelGroupTitle(
                      aiAppCategoryLabel(category),
                      rows.length,
                    ),
                    style: AppTextStyle.footnote
                        .of(dialogContext)
                        .copyWith(
                          color: dialogContext.colorScheme.onSurfaceVariant,
                        ),
                  ),
                ),
                for (final row in rows)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (!modelUsable(row)) {
                        dialogs.showBanner(
                          row.allowed
                              ? '该模型不支持图片输入，请选择支持图片的模型'
                              : '该模型不支持${app.name}',
                          level: BannerLevel.warning,
                        );
                        return;
                      }
                      Navigator.of(dialogContext).pop(row.id);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 9,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              row.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyle.body
                                  .of(dialogContext)
                                  .copyWith(
                                    color: modelUsable(row)
                                        ? dialogContext.colorScheme.onSurface
                                        : dialogContext
                                              .colorScheme
                                              .onSurfaceVariant
                                              .withValues(alpha: 0.45),
                                  ),
                            ),
                          ),
                          if (row.priceHint.isNotEmpty)
                            Text(
                              row.priceHint,
                              style: AppTextStyle.caption1
                                  .of(dialogContext)
                                  .copyWith(
                                    color: dialogContext
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                          if (row.id == current?.id)
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: GlyphIcon(
                                AppGlyphs.check,
                                size: 18,
                                color: dialogContext.colorScheme.primary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          }

          return AlertDialog(
            title: '选择模型',
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('关闭'),
              ),
            ],
            child: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    group('top'),
                    group('open'),
                    group('free'),
                    const SizedBox(height: 8),
                    Text(
                      modelDisabledHint,
                      style: AppTextStyle.caption1
                          .of(dialogContext)
                          .copyWith(
                            color: dialogContext.colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _storedModelId = picked);
    await savePref('aiAppModel_${app.key}', picked);
    final pickedModel = widget.overview.modelById(picked);
    if (pickedModel?.requiresVpn == true) {
      unawaited(
        ref
            .read(autoConnectProvider.notifier)
            .ensure(
              requiresVpn: true,
              targetLabel: pickedModel!.name,
              maxAttempts: widget.overview.tools.autoConnectMaxAttempts,
            ),
      );
    }
  }

  /// History sheet: view, reuse, delete. An older panel without the
  /// endpoint reads as an empty history, never as a crash.
  Future<void> showHistory({
    required void Function(XboardAiAppHistoryItem item) onReuse,
  }) async {
    List<XboardAiAppHistoryItem> items;
    try {
      items = await ref
          .read(xboardProvider.notifier)
          .aiInternalAppHistory(app.key);
    } catch (_) {
      items = const [];
    }
    if (!mounted) return;
    await dialogs.showCommonDialog<void>(
      child: Builder(
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: '${app.name}历史',
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('关闭'),
                  ),
                ],
                child: SizedBox(
                  width: 520,
                  child: items.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            '暂无历史记录（删除只删记录，不退费）',
                            textAlign: TextAlign.center,
                          ),
                        )
                      : SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final item in items)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () {
                                            Navigator.of(dialogContext).pop();
                                            onReuse(item);
                                          },
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.title.isEmpty
                                                    ? app.name
                                                    : item.title,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTextStyle.subheadline
                                                    .of(context),
                                              ),
                                              Text(
                                                [
                                                  if (item.model.isNotEmpty)
                                                    item.model,
                                                  if (item.createdAt.isNotEmpty)
                                                    item.createdAt,
                                                  if (item.costCents > 0)
                                                    formatCents(item.costCents),
                                                ].join(' · '),
                                                style: AppTextStyle.caption1
                                                    .of(context)
                                                    .copyWith(
                                                      color: context
                                                          .colorScheme
                                                          .onSurfaceVariant,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () async {
                                          try {
                                            await ref
                                                .read(xboardProvider.notifier)
                                                .aiDeleteInternalAppHistory(
                                                  item.id,
                                                );
                                          } catch (_) {}
                                          setDialogState(() {
                                            items = [
                                              for (final entry in items)
                                                if (entry.id != item.id) entry,
                                            ];
                                          });
                                        },
                                        child: const SizedBox(
                                          width: 40,
                                          height: 40,
                                          child: Center(
                                            child: GlyphIcon(
                                              AppGlyphs.delete,
                                              size: 20,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget appScaffold({
    required Widget body,
    Widget? bottom,
    VoidCallback? onHistory,
    List<Widget> actions = const [],
  }) {
    final picked = model;
    // 方案第8项： page ground matches the phone screen ground
    // (scaffold, follows light/dark), no surface tint block.
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
            child: Row(
              children: [
                _iconButton(AppGlyphs.chevronBack, '返回', widget.onClose),
                Expanded(
                  child: Center(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => unawaited(pickModel()),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: ShapeDecoration(
                          color: context.colorScheme.surfaceContainer,
                          shape: AppShape.all(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 150),
                              child: Text(
                                picked?.name ?? '选择模型',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyle.subheadline.of(
                                  context,
                                  emphasized: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const GlyphIcon(AppGlyphs.chevronDown, size: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                for (final action in actions) action,
                // 方案十一 1.4: top right is the history icon only,
                // no text, no home icon (the bottom tab bar carries
                // the way back to AI应用）.
                if (onHistory != null)
                  _iconButton(AppGlyphs.clock, '历史记录', onHistory)
                else
                  const SizedBox(width: 44, height: 44),
              ],
            ),
          ),
          if (widget.trialLocked && !bodyTrialExempt)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: Text(
                '试用期暂不可用，充值后即可使用',
                textAlign: TextAlign.center,
                style: AppTextStyle.caption1
                    .of(context)
                    .copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
            ),
          if (defaultNoFree)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: Text(
                '当前无可用免费模型，已选最便宜的可用模型，将按量扣费。',
                textAlign: TextAlign.center,
                style: AppTextStyle.caption1
                    .of(context)
                    .copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
            ),
          Expanded(child: body),
          _autoConnectNote(),
          if (status != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: Row(
                children: [
                  const GlyphIcon(AppGlyphs.sync, size: 18),
                  const SizedBox(width: 10),
                  Expanded(child: Text(status!)),
                ],
              ),
            ),
          if (error != null) _errorNote(),
          ?bottom,
          // 方案十一 1.2/1.3: input sits on the tab bar's top edge;
          // the keyboard covers the bar while it floats the input.
          if (MediaQuery.viewInsetsOf(context).bottom == 0) _tabBar(),
        ],
      ),
    );
  }

  /// 方案十二第6项 process/failure line with its entries: retry,
  /// confirm, manual node page, restore auto, routing switch.
  Widget _autoConnectNote() {
    final auto = ref.watch(autoConnectProvider);
    final message = auto.message;
    if (message == null ||
        auto.phase == AutoConnectPhase.idle ||
        auto.phase == AutoConnectPhase.connected) {
      return const SizedBox.shrink();
    }
    final notifier = ref.read(autoConnectProvider.notifier);
    void goConnectPage() {
      final onTab = widget.onTabSelected;
      if (onTab != null) {
        onTab(PageLabel.dashboard);
      } else {
        widget.onBackToAi?.call();
        ref.read(currentPageLabelProvider.notifier).toPage(PageLabel.dashboard);
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localizeZh(message),
            style: AppTextStyle.footnote
                .of(context)
                .copyWith(color: context.colorScheme.onSurfaceVariant),
          ),
          Wrap(
            spacing: 6,
            children: [
              if (auto.connecting)
                TextButton(
                  onPressed: notifier.cancel,
                  child: Text(localizeZh('取消自动联网')),
                ),
              if (auto.phase == AutoConnectPhase.needsConfirm)
                TextButton(
                  onPressed: () => unawaited(notifier.confirmAndEnsure()),
                  child: Text(localizeZh('自动联网')),
                ),
              if (auto.phase == AutoConnectPhase.failed)
                TextButton(
                  onPressed: () => unawaited(notifier.confirmAndEnsure()),
                  child: Text(localizeZh('重试自动联网')),
                ),
              if (auto.phase == AutoConnectPhase.manualBlocked ||
                  auto.phase == AutoConnectPhase.failed ||
                  auto.phase == AutoConnectPhase.needsConfirm)
                TextButton(
                  onPressed: goConnectPage,
                  child: Text(localizeZh('去联网页手动选择')),
                ),
              if (auto.phase == AutoConnectPhase.manualBlocked)
                TextButton(
                  onPressed: () => unawaited(notifier.restoreAuto()),
                  child: Text(localizeZh('恢复自动联网')),
                ),
              if (auto.phase == AutoConnectPhase.directMode) ...[
                TextButton(
                  onPressed: () =>
                      unawaited(notifier.switchModeAndEnsure(Mode.rule)),
                  child: Text(localizeZh('切换智能分流')),
                ),
                TextButton(
                  onPressed: () =>
                      unawaited(notifier.switchModeAndEnsure(Mode.global)),
                  child: Text(localizeZh('切换全局代理')),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// Bottom menu （方案十二第5项）: 首页/联网/应用/我的， same icons,
  /// words and selected style as every other page; a specific app
  /// page highlights 应用 however it was entered.
  Widget _tabBar() {
    final tabs = <(Glyph, String, PageLabel)>[
      (AppGlyphs.home, '首页', PageLabel.ai),
      (AppGlyphs.dashboard, '联网', PageLabel.dashboard),
      (AppGlyphs.grid, '应用', PageLabel.apps),
      (AppGlyphs.account, '我的', PageLabel.mine),
    ];
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final margin = safeBottom * 0.4 > 8 ? safeBottom * 0.4 : 8.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.listInsets.margin + 4,
        2,
        context.listInsets.margin + 4,
        margin,
      ),
      child: Container(
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: ShapeDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(26),
          ),
        ),
        child: Row(
          children: [
            for (final (glyph, label, page) in tabs)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: page == PageLabel.apps,
                  label: localizeZh(label),
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      final onTab = widget.onTabSelected;
                      if (onTab != null) {
                        onTab(page);
                        return;
                      }
                      widget.onBackToAi?.call();
                      try {
                        ref
                            .read(currentPageLabelProvider.notifier)
                            .toPage(page);
                      } catch (_) {}
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Container(
                        height: 50,
                        decoration: page == PageLabel.apps
                            ? ShapeDecoration(
                                color:
                                    context.colorScheme.surfaceContainerHighest,
                                shape: AppShape.all(22),
                              )
                            : null,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            GlyphIcon(
                              glyph,
                              fill: page == PageLabel.apps ? 1 : 0,
                              size: 24,
                              color: page == PageLabel.apps
                                  ? context.colorScheme.onSurface
                                  : context.colorScheme.onSurfaceVariant,
                            ),
                            Text(
                              localizeZh(label),
                              style:
                                  AppTextStyle.custom(
                                    context,
                                    size: 11,
                                    leading: 14,
                                  ).copyWith(
                                    color: page == PageLabel.apps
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
              ),
          ],
        ),
      ),
    );
  }

  Widget _iconButton(Glyph glyph, String label, VoidCallback onTap) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(child: GlyphIcon(glyph, size: 24)),
        ),
      ),
    );
  }

  Widget _errorNote() {
    final message = error!;
    final needsRecharge = message.contains('余额不足') || message.contains('充值');
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              message,
              style: AppTextStyle.footnote
                  .of(context)
                  .copyWith(color: context.colorScheme.warning),
            ),
          ),
          if (needsRecharge)
            TextButton(
              onPressed: () => unawaited(
                BaseNavigator.push(context, const XboardBalanceView()),
              ),
              child: const Text('去充值'),
            ),
          if (_retry != null && !busy)
            TextButton(onPressed: _retry, child: const Text('重试')),
        ],
      ),
    );
  }

  /// Bottom input （方案十追加）: identical presentation to the
  /// AI应用 main chat composer — same capsule shape, border,
  /// background, shadow, button layout and text/placeholder sizes;
  /// only the placeholder wording is per app. The send button
  /// stays visible (greyed while busy) because some apps act on
  /// attachments with an empty input.
  Widget inputBar({
    required TextEditingController controller,
    required VoidCallback onSend,
    String? placeholder,
    List<Widget> leading = const [],
    String sendLabel = '发送',
  }) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    // 方案十一 1.3: resting, the capsule's bottom edge touches the
    // tab bar's top edge; with the keyboard up it floats on the
    // keyboard instead and the bar is covered.
    final bottomPad = keyboard > 0 ? keyboard + 8 : 6.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.listInsets.margin,
        6,
        context.listInsets.margin,
        bottomPad,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
        decoration: ShapeDecoration(
          color: context.colorScheme.surfaceContainerHigh,
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(
              color: context.colorScheme.outlineVariant,
              width: 1,
            ),
          ),
          shadows: [
            BoxShadow(
              color: const Color(0xff000000).withValues(alpha: 0.22),
              blurRadius: 18,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final item in leading) item,
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    TextField(
                      controller: controller,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.send,
                      textAlign: TextAlign.left,
                      textAlignVertical: TextAlignVertical.center,
                      style: AppTextStyle.body.of(context),
                      minLines: 1,
                      maxLines: 5,
                      decoration: const InputDecoration.collapsed(
                        hintText: null,
                      ),
                      onSubmitted: (_) => onSend(),
                    ),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: controller,
                      builder: (context, value, _) {
                        if (value.text.isNotEmpty) {
                          return const SizedBox.shrink();
                        }
                        return IgnorePointer(
                          child: Text(
                            placeholder ?? app.placeholder,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppTextStyle.body
                                .of(context)
                                .copyWith(
                                  color: context.colorScheme.onSurfaceVariant,
                                ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            Semantics(
              button: true,
              label: sendLabel,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: busy ? null : onSend,
                child: Container(
                  width: 40,
                  height: 40,
                  margin: const EdgeInsets.only(bottom: 2),
                  decoration: ShapeDecoration(
                    color: busy
                        ? context.colorScheme.surfaceContainerHigh
                        : const Color(0xff0a84ff),
                    shape: AppShape.all(20),
                  ),
                  child: Center(
                    child: GlyphIcon(
                      AppGlyphs.arrowUp,
                      size: 24,
                      color: busy
                          ? context.colorScheme.onSurfaceVariant
                          : const Color(0xffffffff),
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

  Widget barIconButton(Glyph glyph, String label, VoidCallback? onTap) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 44,
          child: Center(child: GlyphIcon(glyph, size: 27)),
        ),
      ),
    );
  }

  /// User turn: light-blue bubble, dark text （方案 1.2）.
  Widget userBubble(String text) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 560),
        margin: const EdgeInsets.only(left: 48, bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: const ShapeDecoration(
          color: AiBubbleColors.userBackground,
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.all(Radius.circular(22)),
          ),
        ),
        child: SelectableText(
          text,
          style: AppTextStyle.custom(
            context,
            size: 16.5,
            leading: 23,
          ).copyWith(color: AiBubbleColors.userText),
        ),
      ),
    );
  }

  /// AI turn: plain light ground, dark text, shared markdown colors.
  Widget replyBlock(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14, right: 24),
      child: AiMarkdown(text: text),
    );
  }

  Widget smallNote(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: AppTextStyle.caption1
            .of(context)
            .copyWith(color: context.colorScheme.onSurfaceVariant),
      ),
    );
  }

  Widget sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: Text(
        text,
        style: AppTextStyle.subheadline.of(context, emphasized: true),
      ),
    );
  }

  Widget choiceChips({
    required List<String> options,
    required String selected,
    required void Function(String value) onChanged,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(option),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: ShapeDecoration(
                color: option == selected
                    ? const Color(0xff0a84ff)
                    : context.colorScheme.surfaceContainer,
                shape: AppShape.all(18),
              ),
              child: Text(
                option,
                style: AppTextStyle.subheadline
                    .of(context)
                    .copyWith(
                      color: option == selected
                          ? const Color(0xffffffff)
                          : context.colorScheme.onSurface,
                    ),
              ),
            ),
          ),
      ],
    );
  }

  Widget actionButtons(List<(String, VoidCallback?)> actions) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (label, onPressed) in actions)
          TonalButton(
            size: TonalButtonSize.bar,
            label: label,
            onPressed: onPressed,
          ),
      ],
    );
  }

  Widget pageList(List<Widget> children) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      children: children,
    );
  }
}

/// System share for text; falls back to copy where no share sheet
/// exists, and says so instead of pretending.
Future<void> aiShareText(String text) async {
  try {
    await SharePlus.instance.share(ShareParams(text: text));
  } catch (_) {
    await dialogs.copy(text);
  }
}

Future<void> aiShareBytes(
  List<int> bytes,
  String fileName,
  String mimeType,
) async {
  try {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            Uint8List.fromList(bytes),
            name: fileName,
            mimeType: mimeType,
          ),
        ],
      ),
    );
  } catch (_) {
    dialogs.showBanner('当前平台无法打开系统分享，请改用保存文件', level: BannerLevel.warning);
  }
}

/// Save through the platform file dialog (相册/本地文件由系统选择）.
Future<bool> aiSaveBytes(List<int> bytes, String fileName) async {
  try {
    final uri = await picker.saveFile(fileName, Uint8List.fromList(bytes));
    if (uri != null) dialogs.showBanner('已保存：$fileName');
    return uri != null;
  } catch (_) {
    dialogs.showBanner('保存失败，请重试', level: BannerLevel.warning);
    return false;
  }
}
