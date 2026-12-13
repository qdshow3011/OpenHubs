import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/xboard/devices_view.dart';
import 'package:shtong/features/xboard/invite_view.dart';
import 'package:shtong/features/xboard/balance_view.dart';
import 'package:shtong/features/xboard/billing_view.dart';
import 'package:shtong/features/xboard/tickets_view.dart';
import 'package:shtong/features/xboard/nodes_view.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/features/xboard/view.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/state.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/ui/ui.dart';
import 'package:shtong/views/config/advanced.dart';
import 'package:shtong/views/config/dns.dart';
import 'package:shtong/views/config/general.dart';
import 'package:shtong/views/config/network.dart';
import 'package:shtong/views/config/rules.dart';
import 'package:shtong/views/connection/requests.dart';
import 'package:shtong/views/logs.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'diagnostics.dart';
import 'announcements_view.dart';
import 'logic.dart';

/// One entry page for the capabilities that already exist elsewhere:
/// local ports, TUN, rules/DNS, logs/connections, auto-pick, startup and
/// reconnect behaviour, diagnostics and exit status.
class FeatureHubView extends ConsumerWidget {
  const FeatureHubView({super.key});

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    dialogs.showBanner(currentAppLocalizations.copySuccess);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.appLocalizations;
    final config = ref.watch(patchClashConfigProvider);
    final running = ref.watch(isStartProvider);
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final selection = currentSelectionOf(
      mode: mode,
      groups: ref.watch(groupsProvider),
      selectedMap: ref.watch(selectedMapProvider),
    );
    final delay = selection == null
        ? null
        : ref.watch(delayProvider(proxyName: selection.node));
    final appSetting = ref.watch(appSettingProvider);
    final socksPort = config.socksPort == 0
        ? config.mixedPort
        : config.socksPort;
    final hasAutoGroup = ref
        .watch(groupsProvider)
        .any(
          (group) =>
              group.type == GroupType.URLTest ||
              group.type == GroupType.Fallback,
        );
    return Scaffold(
      title: l10n.featureHub,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            title: l10n.exitStatus,
            items: [
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.status),
                title: Text(
                  selection == null
                      ? l10n.noCurrentNode
                      : '${selection.group} · ${selection.node}',
                ),
                subtitle: Text(
                  [
                    running ? l10n.running : l10n.notRunning,
                    if (delay != null && delay > 0) '$delay ms',
                    mode.label,
                  ].join(' · '),
                ),
                onPressed: () => showDiagnosticsSheet(context),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.sparkle),
                title: Text(l10n.overseasAppSelection),
                subtitle: Text(l10n.overseasScenarioHint),
                widget: const XboardNodesView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.proxies),
                title: Text(l10n.xboardNodes),
                widget: const XboardNodesView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.account),
                title: Text(l10n.xboardAccount),
                widget: const XboardView(),
              ),
            ],
          ),
          generateSection(
            title: l10n.xboardAccount,
            items: [
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.sparkle),
                title: Text(l10n.mineBalanceRecharge),
                widget: const XboardBalanceView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.devices),
                title: Text(l10n.devices),
                widget: const XboardDevicesView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.link),
                title: Text(l10n.xboardInvite),
                widget: const XboardInviteView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.exchanges),
                title: Text(l10n.mineBilling),
                widget: const XboardBillingView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.info),
                title: Text(l10n.announcements),
                widget: const AnnouncementsView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.send),
                title: Text(l10n.xboardTickets),
                widget: const XboardTicketsView(),
              ),
            ],
          ),
          generateSection(
            title: l10n.localPortsCopy,
            items: [
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.link),
                title: Text(l10n.httpSocksPort),
                subtitle: Text('127.0.0.1:${config.mixedPort}'),
                trailing: const GlyphIcon(AppGlyphs.copy, size: 18),
                onPressed: () =>
                    unawaited(_copy('127.0.0.1:${config.mixedPort}')),
              ),
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.link),
                title: Text(l10n.socksPort),
                subtitle: Text('127.0.0.1:$socksPort'),
                trailing: const GlyphIcon(AppGlyphs.copy, size: 18),
                onPressed: () => unawaited(_copy('127.0.0.1:$socksPort')),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.settings),
                title: Text(l10n.port),
                subtitle: Text('${config.mixedPort}'),
                widget: const GeneralView(),
              ),
            ],
          ),
          generateSection(
            title: l10n.network,
            items: [
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.shuffle),
                title: Text(l10n.networkTakeover),
                subtitle: Text(l10n.tunPermissionHint),
                widget: BaseScaffold(
                  title: l10n.network,
                  body: const NetworkListView(),
                ),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.rules),
                title: Text(l10n.customRulesDns),
                widget: const AddedRulesView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.dns),
                title: const Text('DNS'),
                widget: const DnsView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.wrench),
                title: Text(l10n.advancedConfig),
                widget: const AdvancedConfigView(),
              ),
            ],
          ),
          generateSection(
            title: l10n.diagnostics,
            items: [
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.logs),
                title: Text(l10n.logs),
                widget: const LogsView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.connections),
                title: Text(l10n.realtimeLogsConnections),
                widget: const RequestsView(),
              ),
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.radar),
                title: Text(l10n.diagnostics),
                subtitle: Text(l10n.diagnosticsDesc),
                onPressed: () => showDiagnosticsSheet(context),
              ),
            ],
          ),
          generateSection(
            title: l10n.autoFailover,
            items: [
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.sparkle),
                title: Text(l10n.autoFailover),
                subtitle: Text(
                  '${hasAutoGroup ? l10n.enabled : l10n.disabled} · '
                  '${l10n.autoFailoverDesc}',
                ),
                onPressed: () =>
                    pushNestedPage<void>(context, const XboardNodesView()),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.settings),
                title: Text(l10n.bootAutoConnect),
                subtitle: Text(
                  system.isDesktop
                      ? '${l10n.autoLaunch}: ${appSetting.autoLaunch ? l10n.enabled : l10n.disabled} · '
                            '${l10n.autoRun}: ${appSetting.autoRun ? l10n.enabled : l10n.disabled}'
                      : '${l10n.autoRun}: ${appSetting.autoRun ? l10n.enabled : l10n.disabled}',
                ),
                widget: const GeneralView(),
              ),
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.refresh),
                title: Text(l10n.reconnectNetwork),
                subtitle: Text(l10n.reconnectNetworkDesc),
                onPressed: () => unawaited(
                  globalState.safeRun(
                    () async {
                      await ref
                          .read(xboardProvider.notifier)
                          .syncAccount()
                          .catchError((Object _) {});
                      final setup = ref.read(setupActionProvider.notifier);
                      if (ref.read(isStartProvider)) {
                        await setup.restartVpn();
                      } else {
                        await setup.setRunning(true);
                      }
                    },
                    silence: false,
                    title: l10n.reconnectNetwork,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
