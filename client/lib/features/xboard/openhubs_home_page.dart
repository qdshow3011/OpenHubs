import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/quick_connect/auto_connect.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/quick_connect/scene_pick.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../token_gateway/token_gateway_controller.dart';
import 'ai_app_store_view.dart';
import 'ai_chat_view.dart';
import 'ai_common.dart';
import 'models.dart';
import 'balance_view.dart';
import 'state.dart';
import 'view.dart';

export 'ai_models_view.dart'
    show
        aiOneClickConfig,
        aiOneClickTemplates,
        parseAiKeyExpiryDays,
        parseAiKeySubquota;

/// 首页 (方案一第3/4项): new page; OpenHubs title, icon-only VPN
/// toggle top-right, AI conversation below, no 联网提示 (item 1).
class OpenHubsHomePage extends ConsumerStatefulWidget {
  const OpenHubsHomePage({super.key});

  @override
  ConsumerState<OpenHubsHomePage> createState() => _OpenHubsHomePageState();
}

class _OpenHubsHomePageState extends ConsumerState<OpenHubsHomePage> {
  String? _loadError;
  var _showStore = true;

  @override
  void initState() {
    super.initState();
    unawaited(_init());
  }

  Future<void> _init() async {
    unawaited(TokenGatewayController.instance.load());
    ref.read(xboardProvider.notifier).prewarmAiConnection();
    await ref.read(xboardProvider.notifier).init();
    if (!mounted || !ref.read(xboardProvider).authed) return;
    // 完善方案3第5项：冷启动默认断开，不自动联网.
    unawaited(ref.read(autoConnectProvider.notifier).startupAutoConnect());
    await _refresh();
  }

  Future<void> _refresh() async {
    try {
      if (ref.read(xboardProvider).aiLocked) {
        await ref
            .read(xboardProvider.notifier)
            .refreshBalance()
            .catchError((Object _) {});
      }
      await ref.read(xboardProvider.notifier).refreshAiOverview();
      if (mounted) setState(() => _loadError = null);
    } catch (e) {
      if (mounted && ref.read(xboardProvider).aiOverview == null) {
        setState(
          () =>
              _loadError = userFacingErrorMessage(e, context.appLocalizations),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(xboardProvider);
    return aiSmallerText(
      context,
      SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _topBar(context),
            Expanded(
              child: NullStatusSwitcher(
                isLoading: !state.initialized,
                child: !state.authed
                    ? _loginFirst(context)
                    : _content(context, state),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.listInsets.margin,
        8,
        context.listInsets.margin,
        0,
      ),
      child: Row(
        children: [
          Text(
            appDisplayName,
            style: AppTextStyle.title3.of(context, emphasized: true),
          ),
          const Spacer(),
          const _VpnToggleButton(),
        ],
      ),
    );
  }

  Widget _loginFirst(BuildContext context) {
    final l10n = context.appLocalizations;
    return ListView(
      padding: context.listInsets.page().copyWith(
        top: context.sectionsTopPadding,
        bottom: 20 + context.bottomInset,
      ),
      children: [
        // 完善方案3第9项：宣传话语（定稿文案照用，不改字）.
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                localizeZh('OpenHubs — AI 应用加速器'),
                style: AppTextStyle.custom(
                  context,
                  size: 28,
                  leading: 34,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                localizeZh(
                  '一键连接，畅通全球。顶级、性价比、免费、图像、视频大模型任选，'
                  '常用软件一键接入；联网与 AI，一个账号全搞定。',
                ),
                style: AppTextStyle.custom(
                  context,
                  size: 16,
                  leading: 23,
                ).copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              Text(
                localizeZh('年订阅 ¥240 起 · 按量 ¥0.95/GB · 邀请好友双方各得 7 天+10GB'),
                style: AppTextStyle.footnote
                    .of(context)
                    .copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        generateSection(
          items: [
            // 完善方案3第8项：整行可点直达登录页面.
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.account),
              title: Text(
                l10n.aiLoginFirst,
                style: const TextStyle(decoration: TextDecoration.underline),
              ),
              subtitle: Text(l10n.aiLoginFirstDesc),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onPressed: () =>
                  unawaited(BaseNavigator.push(context, const XboardView())),
            ),
          ],
        ),
      ],
    );
  }

  Widget _content(BuildContext context, XboardState state) {
    final appOpen = ref.watch(aiDrawerOpenProvider);
    final l10n = context.appLocalizations;
    if (state.aiLocked) return _trialLocked(context, state);
    final overview = state.aiOverview;
    if (overview == null) {
      return ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            items: [
              if (_loadError != null)
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.warning),
                  title: Text(l10n.aiLoadFailed),
                  subtitle: Text(_loadError!),
                  onPressed: () => unawaited(_refresh()),
                )
              else
                DecorationListItem(title: Text(l10n.aiModels)),
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_loadError != null)
          generateSection(
            items: [
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.warning),
                title: Text(l10n.aiLoadFailed),
                subtitle: Text(_loadError!),
                onPressed: () => unawaited(_refresh()),
              ),
            ],
          ),
        if (state.accountStatus == 'insufficient_balance')
          generateSection(
            items: [
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.warning),
                title: Text(l10n.accountStatusInsufficient),
                subtitle: Text(
                  '${l10n.xboardBalance} '
                  '${formatCents(state.balanceCents ?? 0)}',
                ),
                widget: const XboardBalanceView(),
              ),
            ],
          ),
        Expanded(
          child: Stack(
            children: [
              IndexedStack(
                index: _showStore ? 0 : 1,
                children: [
                  AiAppStoreView(
                    asTab: true,
                    overview: overview,
                    onClose: () => setState(() => _showStore = false),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Semantics(
                          button: true,
                          label: localizeZh('返回'),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _showStore = true),
                            child: const SizedBox(
                              width: 44,
                              height: 36,
                              child: Center(
                                child: GlyphIcon(
                                  AppGlyphs.chevronBack,
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: AiChatTab(
                          overview: overview,
                          onRefresh: _refresh,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              // 完善方案3第1项：首页底部中央 AI对话按钮，悬浮于
              // 四页签之上居中；内容区已留安全边距.
              // AI对话按钮仅首页显示，进入具体应用后隐藏.
              if (_showStore && !appOpen)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 14 + context.bottomInset,
                  child: Center(
                    child: Semantics(
                      button: true,
                      label: localizeZh('AI对话'),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _showStore = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 26,
                            vertical: 14,
                          ),
                          decoration: ShapeDecoration(
                            color: context.colorScheme.primary,
                            shape: AppShape.all(28),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GlyphIcon(
                                AppGlyphs.sparkle,
                                size: 22,
                                color: context.colorScheme.onPrimary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                localizeZh('AI对话'),
                                style:
                                    AppTextStyle.custom(
                                      context,
                                      size: 17,
                                      leading: 22,
                                      weight: FontWeight.w600,
                                    ).copyWith(
                                      color: context.colorScheme.onPrimary,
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
      ],
    );
  }

  Widget _trialLocked(BuildContext context, XboardState state) {
    return ListView(
      padding: context.listInsets.page().copyWith(
        top: context.sectionsTopPadding,
        bottom: 20 + context.bottomInset,
      ),
      children: [
        generateSection(
          items: [
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.lock),
              title: Text(localizeZh('试用期 Token 功能锁定，充值后开通')),
              subtitle: Text(localizeZh('试用期仅 VPN；充值到账后 AI 对话与模型全部开通')),
            ),
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.addCircle),
              title: Text(localizeZh('充值开通')),
              subtitle: Text(
                localizeZh(
                  '最低充值 ${formatCents(state.rechargeMinCents)}，'
                  '到账后 VPN 与 AI 全部开通',
                ),
              ),
              onPressed: () async {
                await BaseNavigator.push(context, const XboardBalanceView());
                if (mounted) await _refresh();
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// Item 8: icon-only VPN switch; state shown by glyph and fill.
/// On picks the best node (manual node kept); off is a manual
/// disconnect auto-connect never overrides this session.
class _VpnToggleButton extends ConsumerWidget {
  const _VpnToggleButton();

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    final connection = homeConnectionStateOf(
      isStart: ref.read(isStartProvider),
      coreStatus: ref.read(coreStatusProvider),
    );
    if (connection != HomeConnectionState.disconnected) {
      ref.read(autoConnectProvider.notifier).markManualDisconnect();
      await _setRunning(context, ref, false);
      return;
    }
    ref.read(autoConnectProvider.notifier).markManualConnect();
    if (ref.read(patchClashConfigProvider).mode == Mode.direct) {
      ref.read(scenePickProvider.notifier).syncFocusSelection();
      await _setRunning(context, ref, true);
      return;
    }
    await ref
        .read(autoConnectProvider.notifier)
        .ensure(requiresVpn: true, targetLabel: 'VPN', confirmed: true);
  }

  Future<void> _setRunning(
    BuildContext context,
    WidgetRef ref,
    bool value,
  ) async {
    if (system.isAndroid) {
      ref
          .read(vpnSettingProvider.notifier)
          .update((state) => state.copyWith(enable: value));
      return;
    }
    final lifecycleReports =
        value && ref.read(coreStatusProvider) == CoreStatus.disconnected;
    try {
      await ref.read(setupActionProvider.notifier).setRunning(value);
    } catch (error) {
      if (context.mounted && !lifecycleReports) {
        dialogs.showBanner(error.toString(), level: BannerLevel.error);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connection = homeConnectionStateOf(
      isStart: ref.watch(isStartProvider),
      coreStatus: ref.watch(coreStatusProvider),
    );
    final connected = connection == HomeConnectionState.connected;
    final connecting = connection == HomeConnectionState.connecting;
    return Semantics(
      button: true,
      selected: connected || connecting,
      label: localizeZh(connected || connecting ? '关闭 VPN' : '开启 VPN'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => unawaited(_toggle(context, ref)),
        child: Container(
          width: 40,
          height: 40,
          decoration: ShapeDecoration(
            color: connected || connecting
                ? context.colorScheme.primaryContainer
                : context.colorScheme.surfaceContainer,
            shape: AppShape.all(20),
          ),
          child: Center(
            child: GlyphIcon(
              connecting
                  ? AppGlyphs.sync
                  : connected
                  ? AppGlyphs.vpn
                  : AppGlyphs.wifiOff,
              color: connected || connecting
                  ? context.colorScheme.primary
                  : context.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
