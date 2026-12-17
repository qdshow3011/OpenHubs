import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/features/quick_connect/announcements_view.dart';
import 'package:shtong/features/quick_connect/auto_connect.dart';
import 'package:shtong/features/quick_connect/help_view.dart';
import 'package:shtong/features/xboard/balance_view.dart';
import 'package:shtong/features/xboard/billing_view.dart';
import 'package:shtong/features/xboard/invite_view.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/features/xboard/view.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/views/tools.dart';

import 'config_view.dart';
import 'privacy_view.dart';

import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 我的 (方案十二第5项）: account entries first, then the 规则 area
/// merged from the retired 配置 tab, settings and logout. No
/// user-center submenu, no shop/plans.
class MineView extends ConsumerStatefulWidget {
  const MineView({super.key});

  @override
  ConsumerState<MineView> createState() => _MineViewState();
}

class _MineViewState extends ConsumerState<MineView> {
  @override
  void initState() {
    super.initState();
    unawaited(
      ref.read(xboardProvider.notifier).init().catchError((Object _) {}),
    );
  }

  String _statusText(BuildContext context, XboardState state) {
    final l10n = context.appLocalizations;
    if (!state.authed) return l10n.registerOrLogin;
    return switch (state.accountStatus) {
      'trial' => l10n.accountStatusTrial,
      'banned' => l10n.accountStatusBanned,
      'insufficient_balance' => l10n.accountStatusInsufficient,
      _ => l10n.accountStatusActive,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final state = ref.watch(xboardProvider);
    final announcements = state.announcements.length;
    return Scaffold(
      title: l10n.navMine,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            items: [
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.account),
                title: Text(
                  state.authed && state.email.isNotEmpty
                      ? state.email
                      : l10n.mineAccount,
                ),
                subtitle: Text(_statusText(context, state)),
                trailing: const GlyphIcon(AppGlyphs.chevronForward),
                onPressed: () =>
                    unawaited(BaseNavigator.push(context, const XboardView())),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.addCircle),
                title: Text(l10n.mineBalanceRecharge),
                subtitle: Text(
                  [
                    if (state.balanceCents == null)
                      l10n.accountStatusInsufficient
                    else
                      '${l10n.xboardBalance} ${formatCents(state.balanceCents!)}',
                    // 方案十： unit price + HKD from synced pricing.
                    localizeZh(xboardTrafficPriceLine(state.pricing)),
                  ].join(' · '),
                ),
                widget: const XboardBalanceView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.exchanges),
                title: Text(l10n.mineBilling),
                subtitle: Text(l10n.mineBillingDesc),
                widget: const XboardBillingView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.link),
                title: Text(l10n.mineInvite),
                widget: const XboardInviteView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.info),
                title: Text(l10n.announcements),
                trailing: announcements > 0 ? Text('$announcements') : null,
                widget: const AnnouncementsView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.info),
                title: Text(l10n.mineHelp),
                subtitle: Text(localizeZh('客户端使用手册与客服')),
                widget: const HelpView(),
              ),
              if (!isPureVpnFlavor)
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.dashboard),
                  title: Text(localizeZh('自动联网')),
                  subtitle: Text(
                    localizeZh('须 VPN 的模型/应用自动选有效节点连接；手工选节点后按手工走'),
                  ),
                  trailing: Switch(
                    value: ref.watch(autoConnectProvider).enabled,
                    onChanged: (value) => unawaited(
                      ref.read(autoConnectProvider.notifier).setEnabled(value),
                    ),
                  ),
                ),
              if (isPureVpnFlavor)
                ListItem.open(
                  leading: const GlyphIcon(AppGlyphs.lock),
                  title: Text(localizeZh(pureVpnPrivacyTitle)),
                  subtitle: Text(localizeZh('账号共享、连接互斥与数据收集说明')),
                  widget: const PureVpnPrivacyView(),
                ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.settings),
                title: Text(l10n.settings),
                widget: const ToolsView(),
              ),
              if (state.authed)
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.close),
                  title: Text(
                    l10n.xboardLogout,
                    style: TextStyle(color: context.colorScheme.error),
                  ),
                  onPressed: () =>
                      unawaited(ref.read(xboardProvider.notifier).logout()),
                ),
            ],
          ),
          if (!isPureVpnFlavor) ...configSections(context),
        ],
      ),
    );
  }
}
