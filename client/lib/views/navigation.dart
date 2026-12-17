import 'package:shtong/common/app_flavor.dart';
import 'package:shtong/common/app_ports.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/xboard/ai_app_store_view.dart';
import 'package:shtong/features/xboard/ai_view.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/ui/icons/app_glyphs.dart';
import 'package:shtong/views/views.dart';

class Navigation implements NavigationPort {
  static Navigation? _instance;

  /// Pure VPN menu: 连接 / 我的. The full flavor keeps 首页 / 联网 /
  /// 应用 / 我的.
  @override
  List<NavigationItem> getItems({
    bool openLogs = false,
    bool hasProxies = false,
    bool capturing = false,
  }) {
    return [
      if (!isPureVpnFlavor)
        NavigationItem(
          glyph: AppGlyphs.home,
          label: PageLabel.ai,
          builder: (_) => const XboardAiView(),
        ),
      NavigationItem(
        glyph: AppGlyphs.dashboard,
        label: PageLabel.dashboard,
        builder: (_) => const HomeView(),
      ),
      if (!isPureVpnFlavor)
        NavigationItem(
          glyph: AppGlyphs.grid,
          label: PageLabel.apps,
          builder: (_) => const AiAppsTabView(),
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
