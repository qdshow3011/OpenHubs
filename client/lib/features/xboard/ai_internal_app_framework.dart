import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';

import 'package:shtong/features/quick_connect/auto_connect.dart';
import 'package:shtong/features/token_gateway/token_gateway_controller.dart';
import 'package:shtong/features/token_gateway/token_gateway_models.dart';

import 'ai_app_usage.dart';
import 'api_client.dart';
import 'ai_chat_store.dart';
import 'ai_composer_bar.dart';
import 'ai_internal_apps.dart';
import 'ai_markdown.dart';
import 'ai_shared_ui.dart';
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
  final _gateway = TokenGatewayController.instance;
  var _pickerOpen = false;

  XboardAiInternalApp get app => widget.app;

  /// 方案十一 1.8: a page may narrow which pooled models are
  /// selectable right now (search with images attached greys
  /// models without image input). Default: the pool's allowed.
  bool modelUsable(XboardAiAppModel row) => row.allowed;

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
    _gateway.addListener(_onGatewayChanged);
    unawaited(_gateway.load());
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

  void _onGatewayChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _gateway.removeListener(_onGatewayChanged);
    super.dispose();
  }

  String get selectedCategory {
    final id = _gateway.selectedModelId;
    if (id == null || id.isEmpty) return '';
    final fromList = _gateway.categories?.categoryOf(id) ?? '';
    return fromList.isNotEmpty ? fromList : _gateway.selectedCategory;
  }

  String get selectedModelName => _gateway.selectedModelName.isNotEmpty
      ? _gateway.selectedModelName
      : (model?.name ?? '选择模型');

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
    final gatewayId = _gateway.selectedModelId;
    if (picked == null && (gatewayId == null || gatewayId.isEmpty)) {
      setState(() => error = '当前没有可用于本应用的模型，请稍后再试。');
      return null;
    }
    final effectiveId = gatewayId != null && gatewayId.isNotEmpty
        ? gatewayId
        : picked!.id;
    final category = selectedCategory;
    setState(() {
      busy = true;
      error = null;
      status = runningStatus;
      _retry = () => unawaited(runInternalApp(input, options: options));
    });
    try {
      final notifier = ref.read(xboardProvider.notifier);
      final XboardAiAppRunResult result;
      if (category == 'image') {
        final image = await notifier.aiGenerateImage(input, model: effectiveId);
        result = XboardAiAppRunResult(
          appKey: app.key,
          model: effectiveId,
          costCents: image.costCents,
          text: image.text,
          images: image.images,
        );
      } else if (category == 'video') {
        setState(() => status = '视频生成中：已提交，正在排队…');
        var job = await notifier.aiGenerateVideo(
          input,
          model: effectiveId,
          durationSeconds: aiVideoDurationFromPrompt(input),
        );
        final deadline = DateTime.now().add(const Duration(minutes: 10));
        while (job.status != 'completed' &&
            job.status != 'failed' &&
            job.status != 'cancelled' &&
            job.status != 'expired' &&
            DateTime.now().isBefore(deadline)) {
          await Future<void>.delayed(const Duration(seconds: 5));
          if (!mounted) return null;
          job = await notifier.aiVideoStatus(job.jobId);
          if (mounted) {
            setState(
              () => status =
                  '视频生成中：${job.status == 'in_progress' ? '正在生成画面' : '排队中'}，请稍候…',
            );
          }
        }
        if (job.status != 'completed' || job.videoUrl.isEmpty) {
          throw XboardException(
            job.error.isNotEmpty
                ? '视频生成失败：${job.error}'
                : '视频生成未完成（${job.status}），请稍后重试；未完成不扣费。',
          );
        }
        result = XboardAiAppRunResult(
          appKey: app.key,
          model: effectiveId,
          costCents: job.costCents,
          text: '视频已生成：${job.videoUrl}',
        );
      } else {
        result = await notifier.aiRunInternalApp(
          app.key,
          model: effectiveId,
          input: input,
          options: options,
          sessionId: _entrySessionId,
        );
      }
      if (!mounted) return null;
      markEffectiveUse();
      // Skydive 每步规划不逐条入首页历史，任务结束时汇总一条
      // （ai_skydive_view 的 aiSkydiveHistoryText）。
      if (app.key != 'skydive') {
        unawaited(
          store.recordAppRun(
            sessionId: 'app:${app.key}:$_entrySessionId',
            appName: app.name,
            modelId: effectiveId,
            input: input,
            result: result,
          ),
        );
      }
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
        error = aiHumanFailure(failure);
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
    await _gateway.load();
    unawaited(
      _gateway.fetchCategories(panelBaseUrl: ref.read(xboardProvider).baseUrl),
    );
    if (mounted) setState(() => _pickerOpen = true);
  }

  Future<void> _onPickGatewayModel(GatewayModel picked, String category) async {
    setState(() {
      _pickerOpen = false;
      _storedModelId = picked.id;
    });
    await _gateway.selectModel(picked, category);
    await savePref('aiAppModel_${app.key}', picked.id);
    final pickedModel = widget.overview.modelById(picked.id);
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
                          child: Text('暂无历史记录', textAlign: TextAlign.center),
                        )
                      : SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final item in items)
                                AiHistoryRow(
                                  title: item.title.isEmpty
                                      ? app.name
                                      : item.title,
                                  subtitle: [
                                    if (item.model.isNotEmpty) item.model,
                                    if (item.createdAt.isNotEmpty)
                                      item.createdAt,
                                    if (item.costCents > 0)
                                      formatCents(item.costCents),
                                  ].join(' · '),
                                  onTap: () {
                                    Navigator.of(dialogContext).pop();
                                    onReuse(item);
                                  },
                                  trailing: GestureDetector(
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

  /// 文字框/内容框底色与底部文本输入框胶囊一致
  /// （[AiComposerStyle.fillColor]），不再纯白或与页面同色。
  Color get contentBoxColor => AiComposerStyle.fillColor(context);

  Widget appScaffold({
    required Widget body,
    Widget? bottom,
    VoidCallback? onHistory,
    List<Widget> actions = const [],
  }) {
    final picked = model;
    // 方案第8项： page ground matches the phone screen ground
    // (scaffold, follows light/dark), no surface tint block.
    // 点输入框与键盘外任意处立即隐藏键盘（各具体应用统一）。
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: aiDismissKeyboardOnTapOutside,
      child: Stack(
        children: [
          ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    context.listInsets.margin,
                    8,
                    context.listInsets.margin,
                    4,
                  ),
                  child: Row(
                    children: [
                      Semantics(
                        button: true,
                        label: localizeZh('返回'),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: widget.onClose,
                          child: const SizedBox(
                            width: 40,
                            height: 44,
                            child: Center(
                              child: GlyphIcon(AppGlyphs.chevronBack, size: 22),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Semantics(
                          button: true,
                          label: selectedModelName,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => unawaited(pickModel()),
                            child: SizedBox(
                              height: 44,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      selectedModelName,
                                      style: AppTextStyle.headline.of(context),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Transform.rotate(
                                    angle: _pickerOpen ? 3.14159 : 0,
                                    child: const GlyphIcon(
                                      AppGlyphs.chevronDown,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      for (final action in actions) action,
                      if (onHistory != null)
                        Semantics(
                          button: true,
                          label: localizeZh('历史记录'),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onHistory,
                            child: const SizedBox(
                              width: 40,
                              height: 44,
                              child: Center(
                                child: GlyphIcon(AppGlyphs.clock, size: 22),
                              ),
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 40, height: 44),
                    ],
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
          ),
          if (_pickerOpen)
            AiFiveCategoryModelPanel(
              categories: _gateway.categories,
              selectedId: _gateway.selectedModelId ?? picked?.id,
              categoriesError: _gateway.categoriesError,
              onSync: () => _gateway.fetchCategories(
                panelBaseUrl: ref.read(xboardProvider).baseUrl,
              ),
              onClose: () => setState(() => _pickerOpen = false),
              onPick: (model, category) =>
                  unawaited(_onPickGatewayModel(model, category)),
            ),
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

  /// Bottom menu: 首页/调用AI/联网/我的， same icons and words as
  /// every other page; a specific app page highlights 首页.
  Widget _tabBar() {
    final tabs = <(Glyph, String, PageLabel)>[
      (AppGlyphs.home, '首页', PageLabel.ai),
      (AppGlyphs.grid, '调用AI', PageLabel.connectAi),
      (AppGlyphs.wifi, '联网', PageLabel.dashboard),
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
                  selected: page == PageLabel.ai,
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
                        decoration: page == PageLabel.ai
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
                              fill: page == PageLabel.ai ? 1 : 0,
                              size: 24,
                              color: page == PageLabel.ai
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
                                    color: page == PageLabel.ai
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

  /// Bottom input: 方案2第11项统一胶囊式样（[AiComposerBar]，
  /// 与首页对话同一份大小/阴影描边/文字大小色彩），占位文字
  /// 用本应用的 placeholder 保留原意、居中灰色显示（取代方案一
  /// 第10项的无占位口径）。The send button stays visible (greyed
  /// while busy) because some apps act on attachments with an
  /// empty input.
  Widget inputBar({
    required TextEditingController controller,
    required VoidCallback onSend,
    List<Widget> leading = const [],
    String sendLabel = '发送',
    String? hintText,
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
      child: AiComposerBar(
        controller: controller,
        hintText: aiModalityHint(selectedCategory, hintText ?? app.placeholder),
        onSubmitted: (_) => onSend(),
        leading: leading,
        trailing: [
          AiComposerSendButton(label: sendLabel, onTap: busy ? null : onSend),
        ],
      ),
    );
  }

  Widget barIconButton(Glyph glyph, String label, VoidCallback? onTap) {
    return AiComposerIconButton(glyph: glyph, label: label, onTap: onTap);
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
                    : contentBoxColor,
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

/// 方案2第8项：默认先存相册；平台不支持/保存失败时回退文件保存，
/// 权限被拒则明示去系统设置开启，不假装已保存。
Future<bool> aiSaveImageToAlbum(List<int> bytes, String name) async {
  try {
    await Gal.putImageBytes(Uint8List.fromList(bytes), name: name);
    dialogs.showBanner('已保存到相册');
    return true;
  } on GalException catch (e) {
    if (e.type == GalExceptionType.permissionDenied) {
      dialogs.showBanner(
        '无法保存到相册，请在系统设置中允许相册权限后重试',
        level: BannerLevel.warning,
      );
      return false;
    }
    return aiSaveBytes(bytes, '$name.png');
  } catch (_) {
    return aiSaveBytes(bytes, '$name.png');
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
