const appFlavorName = String.fromEnvironment(
  'APP_FLAVOR',
  defaultValue: 'besthubs',
);

const isPureVpnFlavor = appFlavorName != 'openhubs';

const pureVpnBundleId = 'com.getbesthubs.vpn';
const pureVpnTunnelBundleId = 'com.getbesthubs.vpn.PacketTunnel';
const pureVpnAppGroupId = 'group.com.getbesthubs.vpn';

const sharedAccountNote =
    '同一账号、同一余额、同一权限组与节点在 BestHubs 与 OpenHubs 间共享；'
    '一处充值两处可用，设备上限按账号计算，不按 App 分别计算。';

const connectionExclusionNote =
    '同一时刻系统只能运行一个 VPN 连接。若 OpenHubs 或其他 VPN 正在连接，'
    '在此启动连接将接管并断开原连接；反之亦然。';

const pureVpnPrivacyTitle = '隐私与数据明示';

const pureVpnPrivacyContent =
    '使用或购买前请先了解我们收集什么、为什么收集：\n'
    '1. 账号数据：邮箱、登录凭证的校验信息、余额与充值/扣费流水、邀请关系，'
    '用于登录、计费与客服。\n'
    '2. 连接与流量数据：所选节点、连接时间、上下行流量字节数（以客户端统计为源上报）、'
    '节点延迟测试结果，用于提供连接、按流量计费（¥0.35/GB×节点倍率）与故障排查。\n'
    '3. 设备数据：设备标识、平台与最近活跃时间，用于执行按账号计算的设备上限。\n'
    '4. 我们不收集你的浏览内容、访问的网站内容、DNS 查询内容或通信内容，'
    '不做广告跟踪。\n'
    '我们承诺不向第三方出售、使用或披露上述数据；仅在提供服务所必需的范围内'
    '（如支付渠道完成充值、节点服务器转发你的加密流量）处理数据，'
    '或在法律要求时依法提供。\n'
    '你可以在「我的」查看余额、流水、流量统计与设备列表，并可移除设备、退出登录；'
    '删除账号或导出数据可通过客服工单申请。';
