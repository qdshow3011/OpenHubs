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

  static const pureSections = <(String, String)>[
    (
      '一、注册与登录',
      '打开 BestHubs 后注册或登录账号，登录后直接进入「连接」页。'
          '同一账号、同一余额、同一权限组与节点与 OpenHubs 共享，一处充值两处可用；'
          '设备上限按账号计算，不按 App 分别计算。新账号有免费试用流量，'
          '试用用完或到期后充值继续使用，充值到账后试用期即作废，无需重新登录。',
    ),
    (
      '二、连接 VPN',
      '在「连接」页第一行打开开关即可启动连接，关闭开关即取消连接；'
          '未连接时第一行只显示「未连接」，连接后显示所选节点、时长与上下行速率。'
          '路由规则可选智能分流（国内直连、境外走节点）、全局代理（全部走节点）或直连。'
          '同一时刻系统只能运行一个 VPN 连接：若 OpenHubs 或其他 VPN 正在连接，'
          '在此启动将接管并断开原连接，反之亦然。',
    ),
    (
      '三、场景优选与选择节点',
      '场景优选可选普通跨境或办公社交，会自动挑当前场景最合适的节点并验证连通；'
          '选中的节点在列表中钉住位置并打勾，其余节点按延迟从低到高排序。'
          '点任意节点即手工指定，手工选择优先，场景优选不会擅自改掉手工节点；'
          '可用搜索框按名称或地区过滤，点节点行右侧图标可查看或编辑节点。'
          '「连通性测试」会逐步测所选节点延迟与境外域名连通，结果以一段话呈现。',
    ),
    (
      '四、我的、规则与流量',
      '「我的」页有账号、余额充值、账单、邀请、公告、帮助与设置，'
          '以及规则、测试规则、规则集、配置、请求、资源与 VPN 流量统计。'
          '流量以客户端统计为源，按日期与按节点两种口径一致；'
          'VPN 流量按 ¥0.35/GB×节点倍率从余额扣除。',
    ),
    (
      '五、充值与计费',
      '按量扣费：只按 VPN 流量计费，从余额扣除。在「我的—余额充值」充值，'
          '最低 ¥100；余额不足时及时充值，以免连接中断。邀请好友充值可得返佣，'
          '返佣按账号计算，在哪个 App 充值都一样。',
    ),
    ('六、隐私与数据', pureVpnPrivacyContent),
    (
      '七、公告与帮助',
      '公告在「我的—公告」查看，列表只显示标题与发布时间，点开看全文。'
          '遇到问题先看本手册，再用帮助页的「一键诊断」，或通过客服工单联系我们。',
    ),
  ];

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
          for (final (title, body)
              in isPureVpnFlavor ? pureSections : _sections)
            generateSection(
              title: localizeZh(title),
              items: [DecorationListItem(title: Text(localizeZh(body)))],
            ),
        ],
      ),
    );
  }
}
