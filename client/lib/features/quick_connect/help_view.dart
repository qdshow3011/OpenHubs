import 'package:shtong/common/common.dart';
import 'package:shtong/features/xboard/tickets_view.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/views/about.dart';
import 'package:shtong/views/logs.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'diagnostics.dart';

/// Help (plan3 item 14): client manual plus support; announcements
/// live on their own page, not here.
class HelpView extends StatelessWidget {
  const HelpView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    return Scaffold(
      title: l10n.mineHelp,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            items: [
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.info),
                title: Text(localizeZh('客户端使用手册')),
                widget: const ClientManualView(),
              ),
            ],
          ),
          generateSection(
            title: l10n.xboardAdmin,
            items: [
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.send),
                title: Text(l10n.xboardTickets),
                widget: const XboardTicketsView(),
              ),
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.radar),
                title: Text(l10n.diagnostics),
                onPressed: () => showDiagnosticsSheet(context),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.logs),
                title: Text(l10n.logs),
                widget: const LogsView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.info),
                title: Text(l10n.about),
                widget: const AboutView(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 客户端使用手册全文 (plan3 item 14).
class ClientManualView extends StatelessWidget {
  const ClientManualView({super.key});

  static const _sections = <(String, String)>[
    (
      '一、注册与登录',
      '打开客户端后注册或登录账号。登录后直接进入首页；新账号有免费试用，试用期只能使用 VPN，充值到账后 VPN 与 AI 全部开通，试用期即作废，无需重新登录。',
    ),
    (
      '二、连接 VPN',
      '点底部「联网」打开连接开关即可连接。联网页顶部可做节点连通与连通性测试；场景优选会自动挑当前场景最合适的节点，选中的节点前会打勾。须 VPN 的模型或应用会自动选有效节点连接，手工选节点后按手工节点走。',
    ),
    (
      '三、选择节点',
      '联网页节点列表不按地区分组，全部平铺，按延迟从低到高排序，收藏与最近使用的靠前；地区、倍率、在线状态和延迟都在节点行内。点任意节点即切换，勾随之移动；可用搜索框按名称或地区过滤。',
    ),
    (
      '四、首页与应用',
      '打开 APP 默认进「首页」AI 对话，直接提问即可；需要最新信息时自动联网检索，答复带出处，输入框旁可开关联网。试用期对话不展示，页面小字提示 Token 锁定并给充值入口。点底部「应用」是应用列表，可搜索，点任意应用直接进入。',
    ),
    (
      '五、我的与规则',
      '「我的」页有账号、余额充值、规则与分流、请求、资源，以及 VPN 统计和 Token 统计：VPN 统计看流量，Token 统计看用量与费用。',
    ),
    (
      '六、AI模型配置与密钥',
      '在「我的—AI模型配置」顶部管理密钥：新增密钥时应用名称自动生成（BH 打头，可改），可用模型在下拉里选全部或指定模型；密钥清单随时可查看并复制完整密钥，可启用、停用、编辑、删除。Base URL 与默认模型也在该区，复制后填到其他应用即可接入。默认模型自动选最便宜的，点任意模型可手工设为默认，也可一键恢复最便宜。',
    ),
    (
      '七、充值与计费',
      '按量扣费：VPN 流量与 Token 用量分别计费，从余额扣除。在「我的—余额充值」充值，最低 ¥100；余额不足时及时充值，以免连接或对话中断。',
    ),
    (
      '八、公告与帮助',
      '公告在「我的—公告」查看，列表只显示标题与发布时间，点开看全文，未读有红点。遇到问题先看本手册，再用帮助页的「一键诊断」，或通过客服工单联系我们。',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      title: localizeZh('客户端使用手册'),
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          for (final (title, body) in _sections)
            generateSection(
              title: localizeZh(title),
              items: [DecorationListItem(title: Text(localizeZh(body)))],
            ),
        ],
      ),
    );
  }
}
