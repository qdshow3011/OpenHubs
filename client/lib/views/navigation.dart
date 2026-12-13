import 'package:shtong/common/app_ports.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/xboard/ai_view.dart';
import 'package:shtong/features/xboard/view.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/ui/icons/app_glyphs.dart';
import 'package:shtong/views/views.dart';

class Navigation implements NavigationPort {
  static Navigation? _instance;

  @override
  List<NavigationItem> getItems({
    bool openLogs = false,
    bool hasProxies = false,
    bool capturing = false,
  }) {
    return [
      NavigationItem(
        glyph: AppGlyphs.dashboard,
        label: PageLabel.dashboard,
        builder: (_) => const DashboardView(),
      ),
      NavigationItem(
        glyph: AppGlyphs.proxies,
        label: PageLabel.proxies,
        builder: (_) => const NodeConfigView(),
      ),
      NavigationItem(
        glyph: AppGlyphs.sparkle,
        label: PageLabel.ai,
        builder: (_) => const XboardAiView(),
      ),
      NavigationItem(
        glyph: AppGlyphs.account,
        label: PageLabel.userCenter,
        builder: (_) => const XboardView(),
      ),
      NavigationItem(
        glyph: AppGlyphs.tools,
        label: PageLabel.tools,
        builder: (_) => const ToolsView(),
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
