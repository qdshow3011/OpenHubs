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
    TokenGatewayController.instance.addListener(_onGatewayChanged);
    unawaited(_init());
  }

  @override
  void dispose() {
    TokenGatewayController.instance.removeListener(_onGatewayChanged);
    super.dispose();
  }

  void _onGatewayChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _init() async {
    unawaited(TokenGatewayController.instance.load());
    ref.read(xboardProvider.notifier).prewarmAiConnection();
    await ref.read(xboardProvider.notifier).init();
    if (!mounted || !ref.read(xboardProvider).authed) return;
    // Item 2: auto-connect on open, best node, manual node kept.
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
            _statusBar(context, state),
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
            style: AppTextStyle.title2.of(context, emphasized: true),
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
        generateSection(
          items: [
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.sparkle),
              title: Text(l10n.aiLoginFirst),
              subtitle: Text(l10n.aiLoginFirstDesc),
            ),
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.account),
              title: Text(l10n.aiGoAccount),
              onPressed: () {
                ref
                    .read(currentPageLabelProvider.notifier)
                    .toPage(PageLabel.mine);
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _content(BuildContext context, XboardState state) {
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
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.listInsets.margin,
            vertical: 4,
          ),
          child: Row(
            children: [
              _homeTab(context, 'AI应用商店', _showStore, () {
                setState(() => _showStore = true);
              }),
              const SizedBox(width: 8),
              _homeTab(context, 'AI对话', !_showStore, () {
                setState(() => _showStore = false);
              }),
            ],
          ),
        ),
        Expanded(
          child: _showStore
              ? AiAppStoreView(
                  asTab: true,
                  overview: overview,
                  onClose: () => setState(() => _showStore = false),
                )
              : AiChatTab(overview: overview, onRefresh: _refresh),
        ),
      ],
    );
  }

  Widget _homeTab(
    BuildContext context,
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: ShapeDecoration(
          color: selected
              ? context.colorScheme.primaryContainer
              : context.colorScheme.surfaceContainer,
          shape: AppShape.all(16),
        ),
        child: Text(
          localizeZh(label),
          style: AppTextStyle.subheadline.of(context, emphasized: selected),
        ),
      ),
    );
  }

  Widget _statusBar(BuildContext context, XboardState state) {
    final gateway = TokenGatewayController.instance;
    final connection = homeConnectionStateOf(
      isStart: ref.watch(isStartProvider),
      coreStatus: ref.watch(coreStatusProvider),
    );
    final vpnText = switch (connection) {
      HomeConnectionState.connected => '联网 已连接',
      HomeConnectionState.connecting => '联网 连接中',
      HomeConnectionState.disconnected => '联网 未连接',
    };
    final gatewayText = gateway.isIos
        ? '接入AI 云端配置'
        : gateway.running
        ? '接入AI 监听中'
        : gateway.selectedModelName.isEmpty
        ? '接入AI 未选模型'
        : '接入AI ${gateway.selectedModelName}';
    Widget chip(String text, PageLabel page) {
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => ref.read(currentPageLabelProvider.notifier).toPage(page),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: ShapeDecoration(
              color: context.colorScheme.surfaceContainer,
              shape: AppShape.all(12),
            ),
            child: Text(
              localizeZh(text),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.caption1.of(context),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.listInsets.margin,
        6,
        context.listInsets.margin,
        2,
      ),
      child: Row(
        children: [
          chip(vpnText, PageLabel.dashboard),
          const SizedBox(width: 8),
          chip(gatewayText, PageLabel.connectAi),
          const SizedBox(width: 8),
          chip(
            state.balanceCents == null
                ? '余额 --'
                : '余额 ${formatCents(state.balanceCents!)}',
            PageLabel.mine,
          ),
        ],
      ),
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
