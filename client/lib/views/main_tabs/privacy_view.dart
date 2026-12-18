import 'package:shtong/common/common.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

class PureVpnPrivacyView extends StatelessWidget {
  const PureVpnPrivacyView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      title: localizeZh(pureVpnPrivacyTitle),
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            items: [
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.lock),
                title: Text(localizeZh('账号与余额共享')),
                subtitle: Text(localizeZh(sharedAccountNote)),
              ),
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.info),
                title: Text(localizeZh('连接互斥')),
                subtitle: Text(localizeZh(connectionExclusionNote)),
              ),
            ],
          ),
          generateSection(
            title: localizeZh(pureVpnPrivacyTitle),
            items: [
              DecorationListItem(
                title: Text(localizeZh(pureVpnPrivacyContent)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
