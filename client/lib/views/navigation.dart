import 'package:shtong/common/app_ports.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/xboard/ai_app_store_view.dart';
import 'package:shtong/features/xboard/openhubs_home_page.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/ui/icons/app_glyphs.dart';
import 'package:shtong/views/views.dart';

class Navigation implements NavigationPort {
  static Navigation? _instance;

  /// Fixed order （方案2第1项）: 首页 (AI chat) / 应用 (app list) /
  /// 联网 (VPN) / 我的 (account + rules). The retired 配置 tab
  /// is gone; its content lives in 我的.
  @override
  List<NavigationItem> getItems({
    bool openLogs = false,
    bool hasProxies = false,
    bool capturing = false,
  }) {
    return [
      NavigationItem(
        glyph: AppGlyphs.home,
        label: PageLabel.ai,
        builder: (_) => const OpenHubsHomePage(),
      ),
      NavigationItem(
        glyph: AppGlyphs.grid,
        label: PageLabel.apps,
        builder: (_) => const AiAppsTabView(),
      ),
      // Wifi arcs vs the apps grid, clearly apart.
      NavigationItem(
        glyph: AppGlyphs.wifi,
        label: PageLabel.dashboard,
        builder: (_) => const HomeView(),
      ),
      NavigationItem(
        glyph: AppGlyphs.account,
        label: PageLabel.mine,
        builder: (_) => const MineView(),
      ),
      NavigationItem(
        glyph: AppGlyphs.logs,
        label: PageLabel.logs,
        builder: (_) => const LogsView(),
        modes: openLogs ? [NavigationItemMode.more] : [],
      ),
    ];
  }

  Navigation._internal();

  factory Navigation() {
    _instance ??= Navigation._internal();
    return _instance!;
  }
}

final navigation = Navigation();
