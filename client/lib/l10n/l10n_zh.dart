// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get rule => '规则';

  @override
  String get rules => '规则';

  @override
  String get global => '全局';

  @override
  String get direct => '直连';

  @override
  String get dashboard => '仪表盘';

  @override
  String get proxies => '代理';

  @override
  String get profile => '配置';

  @override
  String get profiles => '配置';

  @override
  String get tools => '工具';

  @override
  String get logs => '日志';

  @override
  String get resources => '资源';

  @override
  String get trafficUsage => '流量统计';

  @override
  String get networkSpeed => '网络速度';

  @override
  String get outboundMode => '出站模式';

  @override
  String get serviceStatus => '服务状态';

  @override
  String get serviceRestricted => '访问受限';

  @override
  String get serviceAvailable => '可用';

  @override
  String get serviceUnavailable => '不可用';

  @override
  String get serviceFailed => '检测失败';

  @override
  String get serviceDisallowedIsp => '不允许的 ISP';

  @override
  String get serviceBlocked => '已被封禁';

  @override
  String get serviceUnsupportedRegion => '地区不支持';

  @override
  String get serviceOriginalsOnly => '仅限自制内容';

  @override
  String get serviceComingSoon => '即将上线';

  @override
  String get servicePending => '待检测';

  @override
  String get serviceManage => '管理服务';

  @override
  String get serviceCheckAll => '全部检测';

  @override
  String get upload => '上传';

  @override
  String get download => '下载';

  @override
  String get usedTraffic => '已用流量';

  @override
  String get totalTraffic => '总流量';

  @override
  String get expireTime => '到期时间';

  @override
  String get nullProfileDesc => '添加一个配置文件后即可开始使用';

  @override
  String get settings => '设置';

  @override
  String get language => '语言';

  @override
  String get defaultText => '默认';

  @override
  String get more => '更多';

  @override
  String get other => '其他';

  @override
  String get about => '关于';

  @override
  String get en => '英语';

  @override
  String get es => '西班牙语';

  @override
  String get fr => '法语';

  @override
  String get ja => '日语';

  @override
  String get ko => '韩语';

  @override
  String get ru => '俄语';

  @override
  String get zhCN => '中文简体';

  @override
  String get zhHant => '中文繁体';

  @override
  String get theme => '主题';

  @override
  String get extend => '扩展';

  @override
  String get runtimeConfig => '运行时配置';

  @override
  String get allowLan => '局域网代理';

  @override
  String get tun => '虚拟网卡';

  @override
  String get tunDesc => '虚拟网卡仅在管理员模式生效。';

  @override
  String get minimizeOnExit => '退出时最小化';

  @override
  String get autoLaunch => '自启动';

  @override
  String get silentLaunch => '静默启动';

  @override
  String get autoRun => '启动后自动连接';

  @override
  String get autoRunDesc => '启动后自动连接会在打开应用时启动代理。';

  @override
  String get logcat => '日志捕获';

  @override
  String get logcatDesc => '关闭日志捕获会隐藏日志入口。';

  @override
  String get autoCheckUpdate => '自动检查更新';

  @override
  String get updateChannel => '更新渠道';

  @override
  String get updateChannelStable => '正式版';

  @override
  String get updateChannelPre => '预览版';

  @override
  String get checkCertificate => '校验 TLS 证书';

  @override
  String get checkCertificateDesc => '关闭证书校验后，订阅和备份可能遭中间人攻击。';

  @override
  String get accessControl => '访问控制';

  @override
  String get edit => '编辑';

  @override
  String get confirm => '确定';

  @override
  String get update => '更新';

  @override
  String get add => '添加';

  @override
  String get save => '保存';

  @override
  String get delete => '删除';

  @override
  String get seconds => '秒';

  @override
  String get qrcode => '二维码';

  @override
  String get qrcodeDesc => '扫描二维码获取配置文件';

  @override
  String get url => 'URL';

  @override
  String get link => '链接';

  @override
  String get file => '文件';

  @override
  String get name => '名称';

  @override
  String get profileNameNullValidationDesc => '请输入配置名称';

  @override
  String get rename => '重命名';

  @override
  String get profileUrlNullValidationDesc => '请输入配置URL';

  @override
  String get profileUrlInvalidValidationDesc => '请输入有效配置URL';

  @override
  String get autoUpdate => '自动更新';

  @override
  String get autoUpdateInterval => '自动更新间隔';

  @override
  String get profileAutoUpdateIntervalNullValidationDesc => '请输入自动更新间隔时间';

  @override
  String get profileAutoUpdateIntervalInvalidValidationDesc => '请输入有效间隔时间格式';

  @override
  String get themeMode => '主题模式';

  @override
  String get themeColor => '主题色彩';

  @override
  String get preview => '预览';

  @override
  String get auto => '自动';

  @override
  String get light => '浅色';

  @override
  String get dark => '深色';

  @override
  String get importFromLink => '从链接导入';

  @override
  String get sendFromPhone => '从手机发送';

  @override
  String get sendFromPhoneTip => '用手机相机扫描二维码，在打开的页面里粘贴链接。两台设备需要连在同一个网络。';

  @override
  String get sendFromPhoneNoNetwork => '这台设备没有连接局域网';

  @override
  String get sendFromPhonePermissionDenied =>
      '从手机接收链接需要「附近的设备」权限，BestHubs 才能访问局域网。请在应用设置中开启。';

  @override
  String get sendFromPhonePageTitle => '把链接发送到 BestHubs';

  @override
  String get sendFromPhonePageHint => '订阅链接或代理分享链接';

  @override
  String get send => '发送';

  @override
  String get sendFromPhonePageSent => '已发送，请在另一台设备上确认导入。';

  @override
  String get sendFromPhoneConfirmTitle => '导入手机发来的链接？';

  @override
  String get shareQrcodeTip => '在另一台设备上用 BestHubs 扫码即可导入此配置。';

  @override
  String get qrcodeTooLongTip => '链接过长，无法生成二维码，请改用“复制链接”。';

  @override
  String get submit => '提交';

  @override
  String createProfileFromUrlTip(Object url) {
    return '是否要通过 $url 创建配置？';
  }

  @override
  String get create => '创建';

  @override
  String get pleaseUploadValidQrcode => '请上传有效的二维码';

  @override
  String get blacklistMode => '黑名单模式';

  @override
  String get whitelistMode => '白名单模式';

  @override
  String get selectAll => '全选';

  @override
  String get cancelSelectAll => '取消全选';

  @override
  String get appAccessControl => '应用访问控制';

  @override
  String get accessControlAllowDesc => '只允许选中应用进入VPN';

  @override
  String get accessControlNotAllowDesc => '选中应用将会被排除在VPN之外';

  @override
  String get accessControlDisabledDesc => '应用访问控制已关闭';

  @override
  String accessControlSelectedCount(num count) {
    return '已选 $count';
  }

  @override
  String get port => '端口';

  @override
  String get logLevel => '日志等级';

  @override
  String get show => '显示';

  @override
  String get exit => '退出';

  @override
  String get systemProxy => '系统代理';

  @override
  String get safeMode => '安全模式';

  @override
  String safeModeAppTitle(Object appName) {
    return '$appName（安全模式）';
  }

  @override
  String get project => '项目';

  @override
  String get core => '内核';

  @override
  String get tabAnimation => '选项卡动画';

  @override
  String get desc => '基于ClashMeta的多平台代理客户端，简单易用，开源无广告。';

  @override
  String get startVpn => '正在启动VPN…';

  @override
  String get stopVpn => '正在停止VPN…';

  @override
  String get localNetworkDeniedTip => '本地网络权限被拒绝：已改用 gvisor 栈，局域网无法访问。';

  @override
  String get compatible => '兼容模式';

  @override
  String get notSelectedTip => '当前代理组无法选中';

  @override
  String get changeProxyFailedTip => '切换代理失败，已恢复上一次的选择';

  @override
  String changeProxyFailedNotMember(Object proxy, Object group) {
    return '节点「$proxy」不在「$group」组内，未切换，已恢复上一次的选择。请同步订阅或换一个节点。';
  }

  @override
  String changeProxyFailedGroupMissing(Object group) {
    return '「$group」组已不存在，未切换，已恢复上一次的选择。请同步订阅后重试。';
  }

  @override
  String changeProxyFailedWithReason(Object reason) {
    return '切换代理失败（$reason），已恢复上一次的选择';
  }

  @override
  String get databaseWriteFailedTip => '保存更改失败，已回滚';

  @override
  String get tip => '提示';

  @override
  String get account => '账号';

  @override
  String get backup => '备份';

  @override
  String get backupSuccess => '备份成功';

  @override
  String get noInfo => '暂无信息';

  @override
  String get pleaseBindWebDAV => '请绑定WebDAV';

  @override
  String get bind => '绑定';

  @override
  String get connectivity => '连通性：';

  @override
  String get webDAVConfiguration => 'WebDAV配置';

  @override
  String get address => '地址';

  @override
  String get addressTip => '请输入有效的WebDAV地址';

  @override
  String get password => '密码';

  @override
  String get authentication => '认证';

  @override
  String get authenticationSystemProxyDesc => '认证启用时，系统代理不生效。';

  @override
  String get checkUpdate => '检查更新';

  @override
  String get discoverNewVersion => '发现新版本';

  @override
  String get checkUpdateError => '当前应用已经是最新版了';

  @override
  String get goDownload => '前往下载';

  @override
  String get unknown => '未知';

  @override
  String get country => '区域';

  @override
  String get search => '搜索';

  @override
  String get allowBypass => '允许应用绕过VPN';

  @override
  String get externalController => '外部控制器';

  @override
  String get externalControllerDesc => '外部控制器监听 9090 端口。';

  @override
  String get externalControllerSecret => '外部控制器密钥';

  @override
  String get ipv6Desc => '开启 IPv6 后才会接收 IPv6 流量。';

  @override
  String get app => '应用';

  @override
  String get general => '常规';

  @override
  String get startupAndBackground => '启动与后台';

  @override
  String get logsAndDiagnostics => '日志与诊断';

  @override
  String get userAgent => '用户代理';

  @override
  String get unifiedDelay => '统一延迟';

  @override
  String get tcpConcurrent => 'TCP并发';

  @override
  String get geodataLoader => 'Geo低内存模式';

  @override
  String get requests => '请求';

  @override
  String get recentRequests => '最近请求';

  @override
  String get alwaysFindProcess => '始终查找进程';

  @override
  String get init => '初始化';

  @override
  String get infiniteTime => '长期有效';

  @override
  String get connections => '连接';

  @override
  String get liveConnections => '实时连接';

  @override
  String get speed => '速度';

  @override
  String get closeActiveConnections => '关闭全部活动连接';

  @override
  String closeActiveConnectionsTip(int count) {
    return '关闭全部 $count 条活动连接？正在使用它们的应用会自行重连，进行中的下载或通话可能中断。';
  }

  @override
  String get connectionsAll => '全部';

  @override
  String get connectionsActive => '活动';

  @override
  String get connectionsFailed => '失败';

  @override
  String get connectionsDecrypted => '已解密';

  @override
  String get connectionRuleGlobal => '全局模式';

  @override
  String get connectionRuleNone => '未经规则';

  @override
  String get failureRefused => '连接被拒绝';

  @override
  String get failureUnreachable => '不可达';

  @override
  String get failureDns => 'DNS 解析失败';

  @override
  String get dnsNoSuchDomain => '域名不存在';

  @override
  String get dnsServerFailure => '上游出错';

  @override
  String get dnsRefused => '上游拒绝了查询';

  @override
  String get dnsTimedOut => '查询超时';

  @override
  String get dnsBlockedByRule => '被规则拦截';

  @override
  String get failureHandshake => '握手失败';

  @override
  String get failureOther => '其他错误';

  @override
  String get connectionClosed => '已关闭';

  @override
  String get timeline => '时间线';

  @override
  String get connectionInfo => '信息';

  @override
  String get decryption => '解密';

  @override
  String connectionRuleIndex(Object number) {
    return '第 $number 条';
  }

  @override
  String get handshake => '握手';

  @override
  String get now => '现在';

  @override
  String get mitmCertificateRefused => '客户端拒绝了证书';

  @override
  String get connectionEndLocal => '本地关闭';

  @override
  String get connectionEndRemote => '对端关闭';

  @override
  String get connectionEndFinished => '已结束';

  @override
  String get connectionEndReset => '被重置';

  @override
  String get connectionEndCore => '被核心关闭';

  @override
  String get fakeIpMapping => 'fake-ip 映射';

  @override
  String get dnsFromHosts => '来自 hosts';

  @override
  String get condition => '条件';

  @override
  String get addCondition => '添加条件';

  @override
  String get conditionField => '字段';

  @override
  String get conditionContains => '包含';

  @override
  String get conditionEquals => '等于';

  @override
  String get conditionTip =>
      '同一字段的条件满足其一即可，不同字段的都要满足。搜索框里也能这样写：host:github.com -app:slack';

  @override
  String get conditionNotContains => '不包含';

  @override
  String get conditionNotEquals => '不等于';

  @override
  String get editCondition => '编辑条件';

  @override
  String conditionValuesIn(String field) {
    return '当前连接里的$field';
  }

  @override
  String conditionShows(String count) {
    return '将筛出 $count 条连接';
  }

  @override
  String get conditionRows => '同一行满足其一，各行都要满足';

  @override
  String get clearAll => '清除全部';

  @override
  String get conditionOr => '或';

  @override
  String get selectConnection => '选择一条连接';

  @override
  String get selectConnectionHint => '这里会显示它的时间线、HTTP 请求和连接信息';

  @override
  String get selectDnsQuery => '选择一次查询';

  @override
  String get selectDnsQueryHint => '这里会显示它的应答、上游，以及相关的连接';

  @override
  String get relatedConnections => '相关的连接';

  @override
  String get upstream => '上游';

  @override
  String get dnsQueryFields => '查询';

  @override
  String dnsQueryAskedBy(String initiator) {
    return '$initiator发起';
  }

  @override
  String get dnsConditionTip => '同一字段的条件满足其一即可，不同字段的都要满足。';

  @override
  String dnsConditionValuesIn(String field) {
    return '当前查询里的$field';
  }

  @override
  String dnsConditionShows(String count) {
    return '将筛出 $count 次查询';
  }

  @override
  String get connectionPath => '链路';

  @override
  String get processPath => '进程路径';

  @override
  String get proxyNode => '节点';

  @override
  String get closingTime => '关闭时间';

  @override
  String processUid(int uid) {
    return 'UID $uid';
  }

  @override
  String get onlyThisApp => '只看此应用';

  @override
  String get onlyThisDomain => '只看此域名';

  @override
  String get hideThisHost => '隐藏此主机';

  @override
  String get copySummary => '复制摘要';

  @override
  String get copyDomain => '复制域名';

  @override
  String get copyAnswers => '复制应答';

  @override
  String get viewHttp => '查看 HTTP';

  @override
  String get inbound => '入站';

  @override
  String get intranetIP => '内网 IP';

  @override
  String get view => '查看';

  @override
  String get cut => '剪切';

  @override
  String get copy => '复制';

  @override
  String get clipboardWriteFailed => '无法复制到剪贴板，所选内容可能过大';

  @override
  String get paste => '粘贴';

  @override
  String get testUrl => '测速链接';

  @override
  String get delayTestTimeout => '延迟测试超时';

  @override
  String get sync => '同步';

  @override
  String get exclude => '从最近任务中隐藏';

  @override
  String get compact => '紧凑';

  @override
  String get tab => '标签页';

  @override
  String get list => '列表';

  @override
  String get delay => '延迟';

  @override
  String get style => '风格';

  @override
  String get size => '尺寸';

  @override
  String get sort => '排序';

  @override
  String get columns => '列数';

  @override
  String get proxyGroup => '策略组';

  @override
  String get go => '前往';

  @override
  String get externalLink => '外部链接';

  @override
  String get otherContributors => '其他贡献者';

  @override
  String get appIconDesign => '应用图标设计';

  @override
  String get autoCloseConnections => '自动关闭连接';

  @override
  String get onlyStatisticsProxy => '仅统计代理流量';

  @override
  String get showNotificationStopAction => '通知栏显示停止按钮';

  @override
  String get pureBlackMode => '纯黑模式';

  @override
  String get sidebar => '侧边栏';

  @override
  String get backgroundBlur => '背景模糊';

  @override
  String get liquidGlass => '液态玻璃';

  @override
  String get keepAliveIntervalDesc => 'TCP保持活动间隔';

  @override
  String get entries => '个条目';

  @override
  String get local => '本地';

  @override
  String get remote => '远程';

  @override
  String get mode => '模式';

  @override
  String get time => '时间';

  @override
  String get source => '来源';

  @override
  String get action => '操作';

  @override
  String get intelligentSelected => '智能选择';

  @override
  String get clipboardImport => '剪贴板导入';

  @override
  String get clipboardNoPackageNames => '剪贴板中没有有效的包名';

  @override
  String get clipboardExport => '导出剪贴板';

  @override
  String get layout => '布局';

  @override
  String get tight => '紧凑';

  @override
  String get standard => '标准';

  @override
  String get ultra => '极致';

  @override
  String get loose => '宽松';

  @override
  String get profilesSort => '配置排序';

  @override
  String get start => '启动';

  @override
  String get runTime => '运行时长';

  @override
  String get stop => '暂停';

  @override
  String get key => '键';

  @override
  String get value => '值';

  @override
  String get options => '选项';

  @override
  String get enabled => '已开启';

  @override
  String get disabled => '已关闭';

  @override
  String get loopback => 'UWP 回环解锁';

  @override
  String get providers => '外部资源';

  @override
  String get proxyProviders => '代理集';

  @override
  String get ruleProviders => '规则集';

  @override
  String get providerUrlTip => '仅支持远程资源';

  @override
  String get ruleSetEmptyTip => '规则集中没有可用的条目';

  @override
  String get ruleSetMixedTip => '规则集同时包含域名和 IP 段，无法判断类型';

  @override
  String get ruleSetInvalidTip => '无法读取该 mrs 文件';

  @override
  String get subscriptionInfo => '订阅信息';

  @override
  String get server => '服务器';

  @override
  String get ntpInterval => '同步间隔（分钟）';

  @override
  String get dialerProxy => '拨号代理';

  @override
  String get writeToSystem => '写入系统';

  @override
  String get writeToSystemDesc => '写入系统在 Android 上不生效。';

  @override
  String get sniffer => '域名嗅探';

  @override
  String get overrideDestination => '覆盖目标地址';

  @override
  String get forceDnsMapping => '强制DNS映射';

  @override
  String get parsePureIp => '解析纯IP';

  @override
  String get forceDomain => '强制嗅探域名';

  @override
  String get forceDomainDesc => '强制嗅探域名中的域名同样会被嗅探，其余已有域名的连接不嗅探。';

  @override
  String get skipDomain => '跳过域名';

  @override
  String get skipSrcAddress => '跳过来源地址';

  @override
  String get skipDstAddress => '跳过目标地址';

  @override
  String get sniffProtocols => '协议';

  @override
  String get ports => '端口';

  @override
  String get overrideEntries => '覆写项';

  @override
  String get addOverrideEntry => '添加覆写项';

  @override
  String get dnsOverrideDesc => '添加的项覆写 URL 和文件配置的 DNS。';

  @override
  String get settingEntries => '设置项';

  @override
  String get addSettingEntry => '添加设置项';

  @override
  String get profileSettingsDesc => '仅作用于当前配置，未添加的项使用默认值。';

  @override
  String get healthCheck => '健康检查';

  @override
  String get discardChanges => '是否放弃更改？';

  @override
  String get quickEdit => '快速编辑';

  @override
  String get status => '状态';

  @override
  String get statusDesc => '关闭 DNS 后将使用系统 DNS。';

  @override
  String get respectRules => '遵守规则';

  @override
  String get respectRulesDesc => '遵守规则需配置 Proxy Server Nameserver。';

  @override
  String get dnsMode => 'DNS模式';

  @override
  String get fakeipRange => 'Fake-IP范围';

  @override
  String get fakeipFilter => 'Fake-IP过滤';

  @override
  String get useHosts => '使用Hosts';

  @override
  String get useSystemHosts => '使用系统Hosts';

  @override
  String get fallbackFilter => 'Fallback过滤';

  @override
  String get domain => '域名';

  @override
  String get listenRoutingMark => '监听路由标记';

  @override
  String get listenRoutingMarkDesc => '监听路由标记仅在 Linux 生效。';

  @override
  String get ipv6Timeout => 'IPv6超时（毫秒）';

  @override
  String get cacheAlgorithm => '缓存算法';

  @override
  String get cacheMaxSize => '缓存大小';

  @override
  String get fakeipRange6 => 'Fake-IP范围（IPv6）';

  @override
  String get fakeipFilterMode => 'Fake-IP过滤模式';

  @override
  String get fakeipTtl => 'Fake-IP TTL';

  @override
  String get reset => '重置';

  @override
  String get actionView => '显示/隐藏';

  @override
  String get actionStart => '启动/停止';

  @override
  String get actionMode => '切换模式';

  @override
  String get actionProxy => '系统代理';

  @override
  String get actionTun => '虚拟网卡';

  @override
  String get actionRuleMode => '规则模式';

  @override
  String get actionGlobalMode => '全局模式';

  @override
  String get actionDirectMode => '直连模式';

  @override
  String get actionDelayTest => '测试全部延迟';

  @override
  String get actionUpdateProfiles => '更新全部配置';

  @override
  String get disclaimer => '免责声明';

  @override
  String get disclaimerDesc =>
      '在使用 BestHubs（以下简称“本软件”）前，请仔细阅读并充分理解本声明。点击“同意”表示你已阅读并理解以下内容；如不想继续，可点击“退出”。';

  @override
  String get disclaimerSoftwareTitle => '软件性质';

  @override
  String get disclaimerSoftwareContent =>
      '本软件是基于 Clash.Meta（mihomo）内核的开源网络代理客户端，仅提供配置管理、规则分流与流量转发等本地工具功能。';

  @override
  String get disclaimerNoServiceStatement =>
      '本软件自身不提供任何代理服务器、节点、订阅、机场或网络接入服务，也不与任何此类服务的提供者存在合作、代理或担保关系。';

  @override
  String get disclaimerUsageTitle => '使用说明';

  @override
  String get disclaimerUsageContent =>
      '任何人基于本软件开展的商业活动，包括付费分发、捆绑销售或作为商业服务的组成部分，均与本软件的开发者无关，开发者不为其提供背书、支持或担保。\n\n你须自行遵守所在国家或地区的法律法规，因违法使用本软件产生的后果由你自行承担。';

  @override
  String get disclaimerResponsibilityTitle => '用户责任';

  @override
  String get disclaimerResponsibilityContent =>
      '你应自行确认使用本软件在你所在国家或地区是合法的，并对使用本软件的全部行为及其后果独立承担法律责任。\n\n你导入的订阅、节点与配置由你自行选择和判断，其来源是否合法、内容是否安全、服务是否稳定，均由你与相关提供者自行负责。';

  @override
  String get disclaimerThirdPartyTitle => '第三方内容';

  @override
  String get disclaimerThirdPartyContent =>
      '订阅链接、配置文件、规则集、脚本、外部资源及外部链接均由第三方提供，开发者无法也不会对其合法性、准确性、安全性和可用性进行审查或担保。\n\n因使用第三方内容导致的数据泄露、财产损失、账号封禁或其他任何损失，由你与第三方自行解决，开发者不承担任何责任。';

  @override
  String get disclaimerWarrantyTitle => '无担保声明';

  @override
  String get disclaimerWarrantyContent =>
      '本软件按“现状”和“可用”的原则提供，不附带任何明示或默示的担保，包括但不限于适销性、特定用途适用性、不侵权以及持续可用、无错误、无安全漏洞的担保。\n\n开发者不保证本软件能满足你的需求，也不保证本软件的运行不会中断或不会出现错误。';

  @override
  String get disclaimerLiabilityTitle => '责任限制';

  @override
  String get disclaimerLiabilityContent =>
      '在适用法律允许的最大范围内，开发者及所有贡献者均不对因使用或无法使用本软件而产生的任何直接、间接、偶然、特殊、惩罚性或后果性损害承担责任，包括但不限于数据丢失、设备损坏、网络异常、业务中断、利润损失或因此引起的任何法律纠纷，即使已被告知发生此类损害的可能性。';

  @override
  String get disclaimerPrivacyTitle => '数据收集与隐私';

  @override
  String get disclaimerPrivacyContent =>
      '本软件不会收集或上传你的订阅地址、节点信息、配置内容、访问的网站、连接记录、流量内容和日志，这些数据仅保存在你的设备本地，开发者无法获取。\n\n本软件只会在你使用相应功能时访问外部网络，例如更新订阅时访问你提供的订阅地址、检查更新时访问 GitHub。\n\n本软件在所有平台上均未集成任何数据统计或崩溃上报服务。';

  @override
  String get disclaimerLicenseTitle => '开源协议';

  @override
  String get disclaimerLicenseContent =>
      '本软件以 GPL-3.0 协议开源，你可以依该协议运行、研究、修改和分发本软件；分发本软件或其修改版本时，须同样以 GPL-3.0 协议提供源代码并保留原有的版权声明。\n\n本软件包含的第三方组件（包括 Clash.Meta 内核）分别遵循其各自的开源协议。基于本软件修改或分发的版本所产生的任何问题，与原作者无关。';

  @override
  String get disclaimerChangesTitle => '声明变更';

  @override
  String get disclaimerChangesContent => '本声明可能随版本更新而修订，以每个版本附带的内容为准。';

  @override
  String get disclaimerAcceptTitle => '与开源协议的关系';

  @override
  String get disclaimerAcceptContent =>
      '本声明是对软件性质、风险与责任的说明，不是 GPL-3.0 之外的附加条款，也不限制该协议授予你的运行、复制、修改和分发等任何权利；两者不一致时，以 GPL-3.0 为准。';

  @override
  String get disclaimerRestateTitle => '复述声明';

  @override
  String get disclaimerRestateTip => '为确认你已知悉，请在下方输入框中完整复述以下声明：';

  @override
  String get disclaimerRestateHint => '在此输入上述声明';

  @override
  String get disclaimerRestateMismatch => '与声明内容不一致';

  @override
  String get disclaimerAcknowledgeTitle => '确认声明';

  @override
  String get disclaimerAcknowledgeTip => '为确认你已知悉，请阅读以下声明并勾选下方选项：';

  @override
  String get disclaimerAcknowledgeLabel => '我已阅读并理解此声明';

  @override
  String get agree => '同意';

  @override
  String get hotkeyManagement => '快捷键管理';

  @override
  String get hotkeyDesc => '全局快捷键在窗口隐藏时依然生效，点击操作即可录制组合键。';

  @override
  String get hotkeyNotSet => '未设置';

  @override
  String get pressKeyboard => '请按下组合键';

  @override
  String hotkeyNeedsModifier(Object modifiers) {
    return '至少包含 $modifiers 中的一个';
  }

  @override
  String hotkeyConflictWith(Object action) {
    return '已被“$action”使用，保存后将移到这里';
  }

  @override
  String get hotkeyUnavailable => '未能注册，可能已被其他应用占用';

  @override
  String get remove => '移除';

  @override
  String get noNetwork => '无网络';

  @override
  String get exportLogs => '导出日志';

  @override
  String get exportSuccess => '导出成功';

  @override
  String get iconStyle => '图标样式';

  @override
  String get iconStyleFilled => '色块';

  @override
  String get iconStylePlain => '纯图标';

  @override
  String get iconStyleHidden => '隐藏';

  @override
  String get filter => '筛选';

  @override
  String get hideTimeoutProxies => '隐藏超时代理';

  @override
  String get stackMode => '栈模式';

  @override
  String get network => '网络';

  @override
  String get bypassDomain => '排除域名';

  @override
  String get pacMode => 'PAC 模式';

  @override
  String get pacScript => 'PAC 脚本';

  @override
  String get bypassDomainDesc => '排除域名仅在系统代理启用时生效。';

  @override
  String get bypassLocalWindowsOnly => '仅 Windows：不带点的内网主机名';

  @override
  String get resetTip => '确定要重置吗？';

  @override
  String get icon => '图标';

  @override
  String get noData => '暂无数据';

  @override
  String get fontFamily => '字体';

  @override
  String get installedFonts => '已安装字体';

  @override
  String get toggle => '切换';

  @override
  String get system => '系统';

  @override
  String get routeAddress => '路由地址';

  @override
  String get interfaceNameMode => '出站网卡';

  @override
  String get interfaceNameModeClear => '清空';

  @override
  String get interfaceNameModeFollow => '跟随配置';

  @override
  String get interfaceNameModeCustom => '自定义';

  @override
  String get interfaceName => '网卡名称';

  @override
  String get copyEnvVar => '复制环境变量';

  @override
  String get memoryInfo => '内存信息';

  @override
  String get total => '总计';

  @override
  String get releaseMemory => '释放内存';

  @override
  String get memoryCoreHeapInuse => '堆内存使用中';

  @override
  String get memoryCoreHeapIdle => '堆内存空闲';

  @override
  String get memoryCoreStack => '协程栈';

  @override
  String get memoryCoreRuntime => '运行时开销';

  @override
  String get memoryCoreNotRunning => '内核未运行';

  @override
  String get memoryAppResident => '常驻内存';

  @override
  String get memoryAppShared => '应用及共享';

  @override
  String get memoryEstimateDesc => '基于进程常驻内存估算，可能与系统显示的数值不同。';

  @override
  String get memoryEstimateSharedDesc =>
      '内核与应用运行在同一进程，内核部分按运行时统计估算，其余计入应用及共享内存。';

  @override
  String get memoryReleased => '内存已释放';

  @override
  String memoryReleasedSize(Object size) {
    return '已释放 $size';
  }

  @override
  String get releaseMemoryFailed => '释放内存失败';

  @override
  String get dialog => '对话框';

  @override
  String get cancel => '取消';

  @override
  String get fileIsUpdate => '文件有修改，是否保存修改';

  @override
  String get profileHasUpdate => '配置文件已经修改，是否关闭自动更新？';

  @override
  String get hasCacheChange => '是否缓存修改';

  @override
  String get copySuccess => '复制成功';

  @override
  String get copyLink => '复制链接';

  @override
  String get exportFile => '导出文件';

  @override
  String get cacheCorrupt => '缓存已损坏，是否清空？';

  @override
  String get detectionTip => '依赖第三方api，仅供参考';

  @override
  String get listen => '监听';

  @override
  String get undo => '撤销';

  @override
  String get redo => '重做';

  @override
  String get lineWrap => '自动换行';

  @override
  String get none => '无';

  @override
  String get advancedConfig => '进阶配置';

  @override
  String get addRule => '添加规则';

  @override
  String get content => '内容';

  @override
  String get ruleTarget => '规则目标';

  @override
  String get exitDefault => '默认';

  @override
  String get customExit => '自定义出口';

  @override
  String get inputExitName => '输入出口名称';

  @override
  String get scriptFailed => '脚本运行失败';

  @override
  String get sourceIp => '源IP';

  @override
  String get noResolve => '不解析IP';

  @override
  String get saveChanges => '是否保存更改？';

  @override
  String get applyNow => '立即应用';

  @override
  String get applied => '已应用';

  @override
  String get cannotSave => '无法保存';

  @override
  String get navigationBarStyle => '底栏';

  @override
  String get floating => '悬浮';

  @override
  String get docked => '固定';

  @override
  String get slide => '滑动';

  @override
  String get fade => '淡入';

  @override
  String get pureBlack => '纯黑';

  @override
  String get customColor => '自定义颜色';

  @override
  String get colorStyle => '配色风格';

  @override
  String get grid => '网格';

  @override
  String get spectrum => '光谱';

  @override
  String get sliders => '滑块';

  @override
  String get hue => '色相';

  @override
  String get saturation => '饱和度';

  @override
  String get brightness => '亮度';

  @override
  String get hex => '十六进制';

  @override
  String get monochromeScheme => '单色';

  @override
  String get vividStyle => '鲜明';

  @override
  String get tintedStyle => '氛围';

  @override
  String get softStyle => '柔和';

  @override
  String get developerMode => '开发者模式';

  @override
  String get developerModeEnableTip => '开发者模式已启用。';

  @override
  String get messageTest => '消息测试';

  @override
  String get messageTestTip => '这是一条消息。';

  @override
  String get crashTest => '崩溃测试';

  @override
  String get crashDetected => '检测到崩溃';

  @override
  String crashDetectedTip(Object name) {
    return '应用连续两次未能完成启动。为打断崩溃循环，已取消选中配置 $name，并跳过本次自动配置，你可以随时重新选中它。';
  }

  @override
  String get launchInterrupted => '启动未完成';

  @override
  String get launchInterruptedTip => '应用上次在启动过程中意外退出。已跳过本次自动配置，你可以手动启动重试。';

  @override
  String get clearData => '清除数据';

  @override
  String get textScale => '文本缩放';

  @override
  String get textScalePreview => '应用内的文字将以这个大小显示';

  @override
  String get followSystem => '跟随系统';

  @override
  String get internet => '互联网';

  @override
  String get systemApp => '系统应用';

  @override
  String get noNetworkApp => '无网络应用';

  @override
  String get restoreStrategy => '恢复策略';

  @override
  String get restoreStrategyOverride => '覆盖';

  @override
  String get restoreStrategyCompatible => '兼容';

  @override
  String get logsTest => '日志测试';

  @override
  String emptyTip(Object label) {
    return '$label不能为空';
  }

  @override
  String urlTip(Object label) {
    return '$label必须为URL';
  }

  @override
  String get invalidLinkTip => '不是有效的订阅链接或代理分享链接';

  @override
  String numberTip(Object label) {
    return '$label必须为数字';
  }

  @override
  String numberRangeTip(Object label, Object min, Object max) {
    return '$label必须在 $min 到 $max 之间';
  }

  @override
  String get interval => '间隔';

  @override
  String existsTip(Object label) {
    return '$label当前已存在';
  }

  @override
  String maxLengthTip(Object label, Object max) {
    return '$label最多$max个字符';
  }

  @override
  String get singleImport => '单条导入';

  @override
  String get batchImport => '批量导入';

  @override
  String get batchUrlInputTip => '每行一个URL';

  @override
  String get batchLinkInputTip => '每行一个链接';

  @override
  String batchPreviewTip(Object count, Object skipped) {
    return '将添加 $count 项，跳过 $skipped 项已存在';
  }

  @override
  String lineIssueTip(Object line, Object message) {
    return '第 $line 行：$message';
  }

  @override
  String singleValueTip(Object label) {
    return '$label只能是一项';
  }

  @override
  String deleteTip(Object label) {
    return '确定删除当前$label吗？';
  }

  @override
  String deleteMultipTip(Object label) {
    return '确定删除选中的$label吗？';
  }

  @override
  String nullTip(Object label) {
    return '暂无$label';
  }

  @override
  String get script => '脚本';

  @override
  String get color => '颜色';

  @override
  String get unnamed => '未命名';

  @override
  String get pleaseEnterScriptName => '请输入脚本名称';

  @override
  String get mixedPort => '混合端口';

  @override
  String get socksPort => 'Socks端口';

  @override
  String get redirPort => 'Redir端口';

  @override
  String get tproxyPort => 'Tproxy端口';

  @override
  String portTip(Object label) {
    return '$label 必须在 1024 到 49151 之间';
  }

  @override
  String get portConflictTip => '请输入不同的端口';

  @override
  String get import => '导入';

  @override
  String get importFile => '通过文件导入';

  @override
  String get importUrl => '通过URL导入';

  @override
  String get startFromScratch => '从零开始';

  @override
  String details(Object label) {
    return '$label详情';
  }

  @override
  String get creationTime => '创建时间';

  @override
  String get process => '进程';

  @override
  String get host => '主机';

  @override
  String get destination => '目标地址';

  @override
  String get destinationGeoIP => '目标地理定位';

  @override
  String get destinationIPASN => '目标IP ASN';

  @override
  String get specialProxy => '特殊代理';

  @override
  String get specialRules => '特殊规则';

  @override
  String get remoteDestination => '远程目标';

  @override
  String get networkType => '网络类型';

  @override
  String get proxyChains => '代理链';

  @override
  String get log => '日志';

  @override
  String get connection => '连接';

  @override
  String get request => '请求';

  @override
  String get connected => '已连接';

  @override
  String get disconnected => '已断开';

  @override
  String get connecting => '连接中…';

  @override
  String get restartCoreTip => '您确定要重启核心吗？';

  @override
  String get forceRestartCoreTip => '您确定要强制重启核心吗？';

  @override
  String get dnsHijacking => 'DNS劫持';

  @override
  String get coreStatus => '核心状态';

  @override
  String get appendSystemDns => '追加系统DNS';

  @override
  String get editRule => '编辑规则';

  @override
  String get addedRules => '附加规则';

  @override
  String get addedRulesAfterScript => '在脚本之后插入，排在配置规则前面';

  @override
  String get controlGlobalAddedRules => '控制全局附加规则';

  @override
  String get quickActions => '快捷操作';

  @override
  String get rulePresetBlockQuic => '屏蔽 QUIC';

  @override
  String get rulePresetBlockStun => '屏蔽 STUN';

  @override
  String get rulePresetBlockDot => '屏蔽 DNS over TLS';

  @override
  String get rulePresetBlockLoopback => '防止代理回环';

  @override
  String get rulePresetSystemServicesDirect => 'Apple 与 Microsoft 直连';

  @override
  String get rulePresetBittorrentDirect => 'BT 下载直连';

  @override
  String get rulePresetLanDirect => '局域网直连';

  @override
  String get extendScript => '扩展脚本';

  @override
  String get goToConfigureScript => '前往配置脚本';

  @override
  String get goToConfigureAddedRules => '前往配置附加规则';

  @override
  String get editGlobalRules => '编辑全局规则';

  @override
  String get confirmForceCrashCore => '确定要强制崩溃核心？';

  @override
  String get confirmClearAllData => '确定要清除所有数据？';

  @override
  String get loading => '加载中…';

  @override
  String yearsAgo(num count) {
    return '$count 年前';
  }

  @override
  String monthsAgo(num count) {
    return '$count 个月前';
  }

  @override
  String daysAgo(num count) {
    return '$count 天前';
  }

  @override
  String hoursAgo(num count) {
    return '$count 小时前';
  }

  @override
  String minutesAgo(num count) {
    return '$count 分钟前';
  }

  @override
  String get justNow => '刚刚';

  @override
  String yearsAgoShort(num count) {
    return '$count 年前';
  }

  @override
  String monthsAgoShort(num count) {
    return '$count 个月前';
  }

  @override
  String daysAgoShort(num count) {
    return '$count 天前';
  }

  @override
  String hoursAgoShort(num count) {
    return '$count 小时前';
  }

  @override
  String minutesAgoShort(num count) {
    return '$count 分钟前';
  }

  @override
  String get noLongerRemind => '不再提示';

  @override
  String get turnOn => '开启';

  @override
  String get turnOff => '关闭';

  @override
  String get vpnConfigChangeDetected => 'VPN 相关配置已改动，点击重启';

  @override
  String get restart => '重启';

  @override
  String get speedStatistics => '网速统计';

  @override
  String get resetPageChangesTip => '当前页面存在更改，确定重置吗？';

  @override
  String get customProfile => '自定义';

  @override
  String get customResources => '自定义';

  @override
  String get unknownNetworkError => '未知网络错误';

  @override
  String get backupFromNewerVersion => '该备份来自更高版本的应用，请先更新应用再恢复';

  @override
  String get networkTimeoutError => '请求超时，请检查网络或代理后重试';

  @override
  String get networkHostLookupError => '无法解析服务器地址，请确认链接正确且 DNS 可用';

  @override
  String get monochromeIcon => '单色图标';

  @override
  String get networkConnectionError => '无法连接到服务器，请检查网络连接或代理设置';

  @override
  String get networkTlsError => '安全连接失败，服务器证书可能无效，或连接被拦截';

  @override
  String get networkCancelledError => '请求已取消';

  @override
  String networkAccessDeniedError(Object code) {
    return '服务器拒绝访问（HTTP $code），链接可能已过期或凭据有误';
  }

  @override
  String networkNotFoundError(Object code) {
    return '该地址下没有内容（HTTP $code），请确认链接是否正确';
  }

  @override
  String get networkRateLimitedError => '请求过于频繁（HTTP 429），请稍后再试';

  @override
  String networkServerError(Object code) {
    return '服务器出现问题（HTTP $code），请稍后再试';
  }

  @override
  String networkBadResponseError(Object code) {
    return '服务器拒绝了请求（HTTP $code）';
  }

  @override
  String networkRequestFailed(Object detail) {
    return '网络请求失败：$detail';
  }

  @override
  String get invalidBackupFile => '无效备份文件';

  @override
  String get pruneCache => '修剪缓存';

  @override
  String get backupAndRestore => '备份与恢复';

  @override
  String get restore => '恢复';

  @override
  String get restoreSuccess => '恢复成功';

  @override
  String get restoreOnlyConfig => '仅恢复配置文件';

  @override
  String get restoreAllData => '恢复所有数据';

  @override
  String get addProfile => '添加配置';

  @override
  String get delayTest => '延迟测试';

  @override
  String get proxyGroupEmpty => '策略组为空';

  @override
  String get confirmExitWindow => '确定要退出当前窗口吗？';

  @override
  String get optional => '可选';

  @override
  String get maxFailedTimes => '最大失败次数';

  @override
  String get testInterval => '测试间隔';

  @override
  String get excludeFilter => '排除筛选';

  @override
  String get expectedStatus => '预期状态';

  @override
  String get strategy => '策略';

  @override
  String get tolerance => '容差';

  @override
  String get inputProxyGroupName => '输入策略组名称';

  @override
  String get helperCorruptTip => 'Helper 服务不可用，无法启用 TUN 模式，请重新安装 BestHubs。';

  @override
  String get tunAuthorizationFailed => '虚拟网卡授权失败，已关闭。';

  @override
  String get sudoPasswordTitle => '输入 sudo 密码';

  @override
  String coreBlockedByPolicyTip(Object code) {
    return 'Windows 拒绝运行 BestHubsCore.exe（错误 $code）。智能应用控制、AppLocker 等应用控制策略会拦截未签名程序，请在该策略中放行 BestHubs 或关闭策略后重试。';
  }

  @override
  String get coreBlockedBySmartAppControlTip =>
      'Windows 智能应用控制拦截了未签名的 BestHubsCore.exe。请打开 Windows 安全中心 → 应用和浏览器控制 → 智能应用控制设置，选择「关闭」后重新启动 BestHubs。智能应用控制关闭后无法再开启，除非重装 Windows。';

  @override
  String get hideFromList => '从列表中隐藏';

  @override
  String get testWhenUsed => '使用时测试';

  @override
  String get disableUDP => '禁用UDP';

  @override
  String get confirmDeleteProxyGroup => '确定要删除当前策略组吗？';

  @override
  String get ruleEmpty => '规则为空';

  @override
  String get inputRuleContent => '输入规则内容';

  @override
  String get ruleSet => '规则集';

  @override
  String get selectRuleSet => '请选择规则集';

  @override
  String get splitStrategy => '分流策略';

  @override
  String get selectSplitStrategy => '请选择分流策略';

  @override
  String get noResolveHostname => '不解析主机名';

  @override
  String get matchSourceIp => '匹配来源IP';

  @override
  String get basicInfo => '基础信息';

  @override
  String get additionalParameters => '附加参数';

  @override
  String get proxyType => '代理类型';

  @override
  String get basicStrategy => '基础策略';

  @override
  String get editProxy => '编辑代理';

  @override
  String get addNodes => '添加节点';

  @override
  String get addProxyGroup => '添加策略组';

  @override
  String get editProxyGroup => '编辑策略组';

  @override
  String get iconUrl => '图标链接';

  @override
  String get iconRecords => '图标记录';

  @override
  String get custom => '自定义';

  @override
  String get ruleActionDomainDesc => '匹配完整域名';

  @override
  String get ruleActionDomainSuffixDesc => '匹配域名后缀';

  @override
  String get ruleActionDomainKeywordDesc => '匹配域名关键字';

  @override
  String get ruleActionDomainRegexDesc => '使用域名正则表达式匹配';

  @override
  String get ruleActionDomainWildcardDesc => '通配符匹配，仅支持*和?通配符';

  @override
  String get ruleActionGeositeDesc => '匹配 Geosite 内的域名';

  @override
  String get ruleActionIpCidrDesc => '匹配 IP 地址范围';

  @override
  String get ruleActionIpCidr6Desc => '匹配 IP 地址范围，IP-CIDR6 只是一个别名';

  @override
  String get ruleActionIpSuffixDesc => '匹配 IP 后缀范围';

  @override
  String get ruleActionIpAsnDesc => '匹配 IP 所属 ASN';

  @override
  String get ruleActionGeoipDesc => '匹配 IP 所属国家代码';

  @override
  String get ruleActionSrcGeoipDesc => '匹配来源 IP 所属国家代码';

  @override
  String get ruleActionSrcIpAsnDesc => '匹配来源 IP 所属 ASN';

  @override
  String get ruleActionSrcIpCidrDesc => '匹配来源 IP 地址范围';

  @override
  String get ruleActionSrcIpSuffixDesc => '匹配来源 IP 后缀范围';

  @override
  String get ruleActionDstPortDesc => '匹配请求目标端口范围';

  @override
  String get ruleActionSrcPortDesc => '匹配请求来源端口范围';

  @override
  String get ruleActionInPortDesc => '匹配入站端口';

  @override
  String get ruleActionInTypeDesc => '匹配入站类型';

  @override
  String get ruleActionInUserDesc => '匹配入站用户名，支持使用 / 分隔多个用户名';

  @override
  String get ruleActionInNameDesc => '匹配入站名称';

  @override
  String get ruleActionRematchNameDesc => '匹配重匹配名称，多个名称用/分隔';

  @override
  String get ruleActionProcessPathDesc => '使用完整进程路径匹配';

  @override
  String get ruleActionProcessPathRegexDesc => '使用进程路径正则表达式匹配';

  @override
  String get ruleActionProcessPathWildcardDesc => '使用进程路径通配符匹配，仅支持*和?通配符';

  @override
  String get ruleActionProcessNameDesc => '使用进程匹配，在Android平台可以匹配包名';

  @override
  String get ruleActionProcessNameRegexDesc => '使用进程名称正则表达式匹配，在Android平台可以匹配包名';

  @override
  String get ruleActionProcessNameWildcardDesc => '使用进程名称通配符匹配，仅支持*和?通配符';

  @override
  String get ruleActionUidDesc => '匹配 Linux USER ID';

  @override
  String get ruleActionNetworkDesc => '匹配TCP或者UDP';

  @override
  String get ruleActionDscpDesc => '匹配DSCP标记（仅限 tproxy udp 入站）';

  @override
  String get ruleActionRuleSetDesc => '引用规则集合，需配置rule-providers';

  @override
  String get ruleActionAndDesc => '逻辑规则 AND';

  @override
  String get ruleActionOrDesc => '逻辑规则 OR';

  @override
  String get ruleActionNotDesc => '逻辑规则 NOT';

  @override
  String get ruleActionSubRuleDesc => '匹配至子规则，需要注意括号的使用';

  @override
  String get ruleActionMatchDesc => '匹配所有请求，无需条件';

  @override
  String get contentNotEmpty => '内容不能为空';

  @override
  String get splitStrategyNotEmpty => '分流策略不能为空';

  @override
  String get timeout => '超时';

  @override
  String get delayFailed => '失败';

  @override
  String invalidSubRule(Object subRule) {
    return '$subRule 是一个无效的SUB_RULE';
  }

  @override
  String invalidPolicy(Object target) {
    return '$target 是一个无效的策略';
  }

  @override
  String invalidProxyProvider(Object providerName) {
    return '$providerName 是一个无效的代理集';
  }

  @override
  String invalidRuleSet(Object ruleSet) {
    return '$ruleSet 不是有效的规则集';
  }

  @override
  String get invalidNetworkContent => '仅支持 tcp 或 udp';

  @override
  String get invalidRangeContent => '请输入数字或范围，如 80 或 8000-9000，多个用 / 分隔';

  @override
  String get invalidDscpContent => 'DSCP 标记不能超过 63';

  @override
  String get invalidCidrContent => '请输入 CIDR 格式的 IP 段，如 192.168.0.0/16';

  @override
  String get invalidPortRangeContent => '请输入端口或范围，如 443 或 8000-9000';

  @override
  String get invalidHostContent => '请输入域名或 IP 地址';

  @override
  String get invalidListenContent => '请输入地址和端口，如 0.0.0.0:1053';

  @override
  String invalidProxy(Object proxyName) {
    return '$proxyName 是一个无效的代理';
  }

  @override
  String get locationPermissionRequired => '需要位置权限';

  @override
  String locationPermissionGuide(Object appName) {
    return '1. 打开 系统设置 > 隐私与安全性\n2. 选择 定位服务\n3. 在右侧列表中找到并勾选 $appName\n\n完成设置后，返回应用即可正常使用。感谢您的配合。';
  }

  @override
  String get prerequisites => '前置条件';

  @override
  String get ignoreBatteryOptimization => '忽略电池优化';

  @override
  String get locationPermission => '位置权限';

  @override
  String get locationPermissionDesc =>
      '根据系统要求，获取Wi-Fi名称需要您授予位置权限。Android 上请选择“始终允许”，否则应用在后台时无法获取 Wi-Fi 名称。';

  @override
  String get excludeSsids => '排除SSIDs';

  @override
  String get excludeSsidsDesc => '连接到被排除 SSID 的 Wi-Fi 时，将会自动切换应用运行状态。';

  @override
  String get ssidsEmpty => 'SSIDs为空';

  @override
  String get onDemand => '按需运行';

  @override
  String get locationPermissionDeniedMessage =>
      '位置权限已被拒绝，无法获取当前 Wi-Fi 名称。请前往系统设置手动开启位置权限。';

  @override
  String get addSsid => '添加SSID';

  @override
  String get editSsid => '编辑SSID';

  @override
  String get authorized => '已授权';

  @override
  String get tapToAuthorize => '点击授权';

  @override
  String get suspended => '挂起中…';

  @override
  String get resourceUpdateInterval => '自动更新间隔';

  @override
  String get resourceUpdateIntervalTip => '自动更新间隔必须大于0';

  @override
  String get hours => '小时';

  @override
  String get minutes => '分钟';

  @override
  String get geoResources => 'Geo';

  @override
  String geoSkipped(Object name) {
    return '$name 已是最新版本';
  }

  @override
  String geoUpdated(Object name) {
    return '$name 已更新';
  }

  @override
  String secondsCount(num count) {
    return '$count 秒';
  }

  @override
  String proxiesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label 个代理',
    );
    return '$_temp0';
  }

  @override
  String rulesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label 条规则',
    );
    return '$_temp0';
  }

  @override
  String proxyGroupsCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label 个策略组',
    );
    return '$_temp0';
  }

  @override
  String get changelogBreaking => '重大变更';

  @override
  String get changelogFeatures => '新功能';

  @override
  String get changelogFixes => '问题修复';

  @override
  String get changelogPerformance => '性能优化';

  @override
  String get changelogReverts => '已回滚';

  @override
  String get close => '关闭';

  @override
  String get back => '返回';

  @override
  String get minimize => '最小化';

  @override
  String get maximize => '最大化';

  @override
  String get unmaximize => '向下还原';

  @override
  String get pinWindow => '窗口置顶';

  @override
  String get unpinWindow => '取消置顶';

  @override
  String get exitFullScreen => '退出全屏';

  @override
  String get torch => '手电筒';

  @override
  String get pickFromAlbum => '从相册选择';

  @override
  String get scrollToSelected => '滚动到已选';

  @override
  String get showMore => '展开';

  @override
  String get showLess => '收起';

  @override
  String get previousMatch => '上一个匹配';

  @override
  String get nextMatch => '下一个匹配';

  @override
  String get clearSearch => '清除搜索';

  @override
  String get noSearchResults => '没有匹配的结果';

  @override
  String get noActiveConnections => '暂无活动连接';

  @override
  String get noFailedConnections => '暂无失败的连接';

  @override
  String get noFailedDnsQueries => '暂无失败的DNS查询';

  @override
  String get noCachedDnsQueries => '暂无命中缓存的DNS查询';

  @override
  String get noFailedHttpRequests => '暂无失败的 HTTP 请求';

  @override
  String get noRewrittenHttpRequests => '暂无改写过的 HTTP 请求';

  @override
  String get showPassword => '显示密码';

  @override
  String get hidePassword => '隐藏密码';

  @override
  String get authorize => '授权';

  @override
  String get installedAppsPermissionRequired => '需要读取应用列表权限';

  @override
  String get installedAppsPermissionDesc =>
      '当前系统在授权前不会提供已安装的应用列表，授权后即可配置分应用代理。';

  @override
  String get installedAppsPermissionDeniedMessage =>
      '读取应用列表权限已被拒绝，无法获取已安装的应用。请前往系统设置手动开启。';

  @override
  String get outboundIp => '出站 IP';

  @override
  String get ipAddress => 'IP 地址';

  @override
  String get ipQualityLevel => '等级';

  @override
  String get ipQualityGood => '优';

  @override
  String get ipQualityNormal => '普通';

  @override
  String get ipQualityRisky => '风险';

  @override
  String get ipType => '类型';

  @override
  String get ipTypeResidential => '住宅';

  @override
  String get ipTypeMobile => '移动网络';

  @override
  String get ipTypeBusiness => '商业';

  @override
  String get ipTypeHosting => '机房';

  @override
  String get ipFlags => '命中标记';

  @override
  String get ipFlagProxy => '代理';

  @override
  String get ipFlagVpn => 'VPN';

  @override
  String get ipFlagTor => 'Tor';

  @override
  String get ipFlagAbuser => '滥用记录';

  @override
  String get ipOrganization => '组织';

  @override
  String get ipAsn => 'ASN';

  @override
  String get ipQualitySource => '采用来源';

  @override
  String get ipQualitySources => '各来源';

  @override
  String get ipQualityFailed => '类型查询失败';

  @override
  String get ipQualityRetry => '重新查询';

  @override
  String get ipSourceNoType => '无法判定类型';

  @override
  String get ipSourceRateLimited => '限流';

  @override
  String get ipSourceIpMismatch => '出站 IP 不一致';

  @override
  String get hideIp => '隐藏 IP';

  @override
  String get editorUnavailable => '编辑器不可用';

  @override
  String get replace => '替换';

  @override
  String get replaceAll => '全部替换';

  @override
  String get cameraPermissionRequired => '需要相机权限';

  @override
  String get cameraPermissionDesc => '请在系统设置中允许访问相机以扫描二维码，或从相册选择二维码图片。';

  @override
  String get cameraUnavailable => '相机不可用';

  @override
  String get retry => '重试';

  @override
  String get invalidProfileQrcode => '该二维码不包含配置文件链接';

  @override
  String get dnsQueries => 'DNS查询';

  @override
  String get recordType => '记录类型';

  @override
  String get answers => '应答';

  @override
  String get responseCode => '响应码';

  @override
  String get error => '错误';

  @override
  String get initiator => '发起方';

  @override
  String get cache => '缓存';

  @override
  String get yes => '是';

  @override
  String get no => '否';

  @override
  String get nonTextProviderFile => '该外部资源不是文本文件';

  @override
  String get addCustomProxy => '添加代理';

  @override
  String get definitionNotMap => '配置必须是包含 name 和 type 的 YAML 映射';

  @override
  String get ruleTextInvalid => '规则必须以受支持的类型开头，例如 DOMAIN,example.com,DIRECT';

  @override
  String get ruleListInvalid =>
      '规则必须是 YAML 列表，每项一条规则，例如 - DOMAIN,example.com,DIRECT';

  @override
  String get shareLinksInvalid => '无法从链接中读取代理';

  @override
  String shareLinkUnreadable(Object link) {
    return '无法从 $link 中读取代理';
  }

  @override
  String proxiesProfileLabel(Object name, Object count) {
    return '$name 等 $count 个代理';
  }

  @override
  String get singleShareLinkOnly => '这里只能填写一条链接，多条请在列表的快速编辑中填写';

  @override
  String get username => '用户名';

  @override
  String get emptyFallback => '空组兜底';

  @override
  String get defaultSelected => '默认选中';

  @override
  String get hashByInUser => '按入站用户哈希';

  @override
  String get appProxiesEmpty => '暂无本地代理';

  @override
  String get nodes => '节点';

  @override
  String get localProxies => '本地代理';

  @override
  String get customIssueEmptyName => '名称为空';

  @override
  String customIssueReservedName(Object name) {
    return '$name 是内置策略名，不能在此使用';
  }

  @override
  String customIssueDuplicateName(Object name) {
    return '名称 $name 已被其他代理或策略组使用';
  }

  @override
  String customIssueCoreRejected(Object message) {
    return '内核无法解析该代理：$message';
  }

  @override
  String customIssueMissingProxies(Object names) {
    return '以下代理或策略不存在：$names';
  }

  @override
  String customIssueMissingProviders(Object names) {
    return '以下代理集不存在：$names';
  }

  @override
  String get customIssueNoProxySource => '未选择任何代理或代理集，内核会拒绝该策略组';

  @override
  String customIssueGroupLoop(Object path) {
    return '策略组之间存在循环引用：$path';
  }

  @override
  String customIssueInvalidEmptyFallback(Object name) {
    return '空组兜底只能是代理，$name 不存在或是策略组';
  }

  @override
  String customIssueInvalidFilter(Object name, Object message) {
    return '$name不是有效的正则：$message';
  }

  @override
  String customIssueMissingDialer(Object name) {
    return '拨号代理 $name 不存在';
  }

  @override
  String customIssueDialerLoop(Object proxy, Object target) {
    return '$proxy 经 $target 拨号，而 $target 又会回到 $proxy，形成环路';
  }

  @override
  String dialerProxyLoopStopped(Object name) {
    return '经 $name 拨号会绕回使用它的代理，连接已中止';
  }

  @override
  String customIssuesSummary(Object count) {
    return '$count 项存在问题，应用配置可能失败';
  }

  @override
  String providerInUse(Object label, Object profiles) {
    return '$label 仍被 $profiles 使用，删除后这些配置会异常。确定删除吗？';
  }

  @override
  String proxyGroupInUse(Object label) {
    return '$label 仍被当前配置的规则、策略组、拨号代理、DNS 或 NTP 引用，删除后这些引用会失效。确定删除吗？';
  }

  @override
  String proxiesRemovedTip(Object removed) {
    return '以下代理将被删除：$removed。改了名字的行按新代理处理，自定义配置中对被删除代理的引用会标为缺失。确定应用吗？';
  }

  @override
  String proxiesReplacedTip(Object removed, Object added) {
    return '以下代理将被删除：$removed。以下代理将新增：$added。改了名字的行按新代理处理，自定义配置中对被删除代理的引用会标为缺失。确定应用吗？';
  }

  @override
  String get fontSize => '大小';

  @override
  String get large => '大';

  @override
  String get extraLarge => '超大';

  @override
  String get switchProfile => '切换配置';

  @override
  String get lastUpdated => '上次更新';

  @override
  String get filters => '筛选';

  @override
  String get label => '标签';

  @override
  String get regex => '正则';

  @override
  String get matchCase => '区分大小写';

  @override
  String get iconSets => '图标集';

  @override
  String get invalidIconSet => '不是有效的图标集';

  @override
  String get recommendedIcons => '推荐';

  @override
  String get localImage => '本地图片';

  @override
  String get iconSetsEmptyTip => '暂无图标集，可在「自定义配置资源 → 图标集」中添加';

  @override
  String get outbound => '出站';

  @override
  String get strictRoute => '严格路由';

  @override
  String get congestionController => 'TCP 拥塞控制';

  @override
  String get congestionControllerDesc => 'TCP 拥塞控制仅在 mips 栈生效。';

  @override
  String get routeExcludeAddress => '排除路由地址';

  @override
  String get keepAliveIdle => 'TCP 保持活动空闲时间';

  @override
  String get disableKeepAlive => '禁用 TCP 保持活动';

  @override
  String get routingMark => '路由标记';

  @override
  String get strictRouteDesc => '关闭 IPv6 时，严格路由会阻断本机的 IPv6 连接。';

  @override
  String get initFailed => '启动失败';

  @override
  String get initFailedTip =>
      'BestHubs 启动时出错，无法继续运行。可以复制错误详情用于反馈；如果问题反复出现，清除数据后通常可以重新启动。';

  @override
  String get errorDetails => '错误详情';

  @override
  String get stackTrace => '堆栈信息';

  @override
  String get clearDataAndExitTip => '将删除所有配置、设置和本地数据，随后关闭应用。重新打开即可从头开始。';

  @override
  String clearDataFailed(Object detail) {
    return '清除数据失败：$detail';
  }

  @override
  String get bypassPrivateRoute => '绕过私有路由地址';

  @override
  String get disableIcmpForwarding => '禁用ICMP转发';

  @override
  String get disableIcmpForwardingDesc => '禁用 ICMP 转发后，ping 不再显示真实延迟。';

  @override
  String get excludeInterface => '排除网卡';

  @override
  String get includeInterface => '包含网卡';

  @override
  String get includeInterfaceDesc => '设置后排除网卡不再生效。';

  @override
  String get includeUid => '包含用户 ID';

  @override
  String get excludeUid => '排除用户 ID';

  @override
  String get excludeSrcPort => '排除源端口';

  @override
  String get excludeDstPort => '排除目标端口';

  @override
  String get udpTimeout => 'UDP 超时';

  @override
  String get udpTimeoutDesc => 'UDP 超时以秒为单位，仅在 gvisor、system 和 mixed 栈生效。';

  @override
  String get dnsHijackDesc => '未添加时劫持所有发往 53 端口的 DNS 请求（any:53）。';

  @override
  String get tunOverrideDesc => '添加的项覆写所有配置的设置，自定义配置自己的项优先。';

  @override
  String get generalOverrideDesc => '添加的项覆写所有配置的对应设置。';

  @override
  String get profileTunSettingsDesc => '仅作用于当前配置，优先于网络设置中的覆写项。';

  @override
  String settingsCount(num count) {
    return '$count 项设置';
  }

  @override
  String sectionsInEffect(Object count) {
    return '$count 项生效';
  }

  @override
  String itemsCount(num count) {
    return '$count 项';
  }

  @override
  String get additionalPrefix => '名称前缀';

  @override
  String get additionalSuffix => '名称后缀';

  @override
  String get skipCertVerify => '跳过证书验证';

  @override
  String get ipVersion => 'IP 版本';

  @override
  String get addFilters => '添加筛选';

  @override
  String failedItem(Object label, Object message) {
    return '$label：$message';
  }

  @override
  String failedCount(Object count) {
    return '$count 项失败，点击查看';
  }

  @override
  String get importConfigInvalid => '此文件不是可导入的配置';

  @override
  String get importConfigReplaceTip => '导入会替换此配置现有的策略组、规则和设置';

  @override
  String get networkName => '网络名称';

  @override
  String get networkSecret => '网络密码';

  @override
  String get peers => '初始节点';

  @override
  String get virtualIpv4 => '虚拟 IPv4';

  @override
  String get hostname => '主机名';

  @override
  String get exitNodes => '出口节点';

  @override
  String get cipher => '加密方式';

  @override
  String get protocol => '协议';

  @override
  String get protocolParam => '协议参数';

  @override
  String get obfs => '混淆';

  @override
  String get obfsParam => '混淆参数';

  @override
  String get obfsPassword => '混淆密码';

  @override
  String get obfsMode => '混淆模式';

  @override
  String get obfsHost => '混淆主机';

  @override
  String get plugin => '插件';

  @override
  String get pluginMode => '插件模式';

  @override
  String get pluginHost => '插件主机';

  @override
  String get pluginPath => '插件路径';

  @override
  String get pluginUsername => '插件用户名';

  @override
  String get pluginPassword => '插件密码';

  @override
  String get pluginCipher => '插件加密方式';

  @override
  String get privateKey => '私钥';

  @override
  String get publicKey => '公钥';

  @override
  String get privateKeyPassphrase => '私钥密码';

  @override
  String get preSharedKey => '预共享密钥';

  @override
  String get secretKey => '密钥';

  @override
  String get transport => '传输协议';

  @override
  String get uploadBandwidth => '上行带宽';

  @override
  String get downloadBandwidth => '下行带宽';

  @override
  String get protocolVersion => '协议版本';

  @override
  String get portHopping => '端口跳跃';

  @override
  String get hopInterval => '跳跃间隔';

  @override
  String get congestionControl => '拥塞控制';

  @override
  String get udpRelayMode => 'UDP 中继模式';

  @override
  String get allowedIps => '允许的 IP';

  @override
  String get remoteDnsResolve => '远程 DNS 解析';

  @override
  String get clientFingerprint => '客户端指纹';

  @override
  String get requestHeaders => '请求头';

  @override
  String transportHeaders(Object transport) {
    return '$transport 请求头';
  }

  @override
  String get required => '必填';

  @override
  String get ageSecretKey => 'age 私钥';

  @override
  String get ageEncryptedProfile => '配置已加密';

  @override
  String get ageSecretKeyRequiredTip => '该配置已用 age 加密，需要 age 私钥才能解密';

  @override
  String get currentOutboundDesc => '含启动键，不可移除';

  @override
  String get running => '运行中';

  @override
  String get root => 'Root';

  @override
  String get notRunning => '未运行';

  @override
  String trafficPeak(Object value) {
    return '峰值 $value';
  }

  @override
  String trafficTotal(Object value) {
    return '累计 $value';
  }

  @override
  String get ipQualityShort => '质量';

  @override
  String get ipTypeUnknown => '类型未知';

  @override
  String get tapIconToRetry => '点击图标重试';

  @override
  String get networkTakeover => '网络接管';

  @override
  String portValue(Object port) {
    return '端口 $port';
  }

  @override
  String serviceAbnormalCount(num count) {
    return '$count 项异常';
  }

  @override
  String get serviceAllAvailable => '全部可用';

  @override
  String get serviceShownOnDashboard => '显示在仪表盘';

  @override
  String groupTimeoutCount(Object count) {
    return '$count 超时';
  }

  @override
  String get groupCountUnit => '个';

  @override
  String groupCount(num count) {
    return '$count 个';
  }

  @override
  String get proxyGroupsAfterStart => '启动后在这里显示策略组';

  @override
  String get usedShort => '已用';

  @override
  String profileUpdatedAt(Object time) {
    return '更新于 $time';
  }

  @override
  String profileExpiresIn(Object date, num days) {
    return '$date 到期，剩余 $days 天';
  }

  @override
  String profileDaysLeft(num days) {
    return '剩余 $days 天';
  }

  @override
  String get target => '目标';

  @override
  String get outboundExit => '出口';

  @override
  String get duration => '时长';

  @override
  String get traffic => '流量';

  @override
  String get totalDownload => '下载总量';

  @override
  String get totalUpload => '上传总量';

  @override
  String get initiatorShort => '发起';

  @override
  String get result => '结果';

  @override
  String get elapsed => '耗时';

  @override
  String get connectionStats => '连接统计';

  @override
  String get connectionStatsDesc => '实时连接、最近请求、DNS查询';

  @override
  String get memoryInfoDesc => '应用与内核占用的内存';

  @override
  String get editDashboard => '编辑仪表盘';

  @override
  String get done => '完成';

  @override
  String get dashboardAddableSection => '可添加';

  @override
  String customImportDroppedSubRules(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '自定义配置不支持子规则，已丢弃 $label 条 SUB-RULE 规则',
    );
    return '$_temp0';
  }

  @override
  String get autoInclude => '自动包含';

  @override
  String get allReferencedProxies => '全部被引用的代理';

  @override
  String get allReferencedProxyProviders => '全部被引用的代理集';

  @override
  String get clearDnsCache => '清除DNS缓存';

  @override
  String get dnsCacheCleared => 'DNS缓存已清除';

  @override
  String get clearDnsCacheFailed => '清除DNS缓存失败';

  @override
  String get select => '选中';

  @override
  String get preferred => '首选';

  @override
  String get addToLocalProxies => '添加到本地代理';

  @override
  String addedToLocalProxies(Object name) {
    return '已将 $name 添加到本地代理';
  }

  @override
  String alreadyInLocalProxies(Object name) {
    return '本地代理中已有 $name';
  }

  @override
  String get mitm => 'MITM';

  @override
  String get httpsDecryption => 'HTTPS 解密';

  @override
  String get httpCapture => '抓包';

  @override
  String get httpCaptureNoHosts => '在“主机名”中添加主机后才会记录。';

  @override
  String get httpCaptureLimit => '最多记录条数';

  @override
  String get httpCaptureMemoryOnly => '仅保存在内存中';

  @override
  String get httpRequests => 'HTTP 请求';

  @override
  String httpRequestCount(int count) {
    return '$count 个 HTTP 请求';
  }

  @override
  String latestHttpRequest(String request) {
    return '最近一次 $request';
  }

  @override
  String get httpRequestsMissing => '抓包开启前发出或已被清除的请求不在列表中。';

  @override
  String get noHttpRequests => '还没有请求';

  @override
  String get noHttpRequestsHint => '这条连接已经解密，上面的 HTTP 请求会出现在这里';

  @override
  String get httpRequestCleared => '这条请求的记录已清除';

  @override
  String get httpCaptureOff => '抓包未开启';

  @override
  String get inProgress => '进行中';

  @override
  String get method => '方法';

  @override
  String get originalUrl => '原 URL';

  @override
  String get httpTiming => '耗时';

  @override
  String get httpWaiting => '等待响应';

  @override
  String get httpReceiving => '接收';

  @override
  String get requestBody => '请求体';

  @override
  String get response => '响应';

  @override
  String get responseBody => '响应体';

  @override
  String get responseHeaders => '响应头';

  @override
  String get matchedRules => '命中的规则';

  @override
  String get overview => '概览';

  @override
  String get viewAll => '查看全部';

  @override
  String get copyAsBase64 => '复制为 Base64';

  @override
  String get copyAsCurl => '复制为 cURL';

  @override
  String get closeConnection => '关闭连接';

  @override
  String get copyHost => '复制主机';

  @override
  String get copyDestination => '复制目标地址';

  @override
  String get copyRequest => '复制请求';

  @override
  String get copyResponse => '复制响应';

  @override
  String get copyResponseBody => '复制响应体';

  @override
  String get httpBodyProtobufGuess => '按 Protobuf 解析，没有 .proto：只有字段编号，类型是推测的。';

  @override
  String get exportHar => '导出 HAR';

  @override
  String get mitmAddRejectRule => '添加拒绝规则';

  @override
  String get mitmAddMapLocalRule => '添加本地映射规则';

  @override
  String get httpExportPrivateTitle => '包含隐私信息';

  @override
  String get httpExportPrivate => '请求里可能有 Cookie、令牌、密码和表单内容，分享前请确认内容和对象。';

  @override
  String get mitmRuleCopiedForStash => '这个模块是 Stash 覆写，规则已复制，请手动添加。';

  @override
  String get binaryData => '二进制数据';

  @override
  String get httpBodyNotKept => '内存紧张时未记录这段内容。';

  @override
  String get httpBodyTruncated => '只记录了这段内容的开头部分。';

  @override
  String httpBodyUndecoded(Object encoding) {
    return '无法解码 $encoding，显示的是传输时的原始数据。';
  }

  @override
  String get mitmEnableTip =>
      '开启后，BestHubs 能读取发往被解密主机的全部内容，包括 Cookie 和密码。请只为需要改写的主机开启。';

  @override
  String get generateCertificate => '生成证书';

  @override
  String get regenerateCertificate => '重新生成证书';

  @override
  String get regenerateCertificateTip =>
      '新证书会替换当前证书，BestHubs 会尽量把当前证书从本机信任的根证书中移除。信任当前证书的其他设备都需要安装新证书。';

  @override
  String get exportCertificate => '导出证书';

  @override
  String get installCertificate => '安装到系统';

  @override
  String get installCertificateSuccess => '证书已安装';

  @override
  String validUntil(Object date) {
    return '有效期至 $date';
  }

  @override
  String get mitmCertificateExportTip => '导出后在要解密的设备上信任此证书。';

  @override
  String get mitmTrustReady => '已信任';

  @override
  String get mitmTrustUntrusted => '未完全信任';

  @override
  String get mitmTrustNotInstalled => '未安装';

  @override
  String get mitmTrustChecking => '正在检查…';

  @override
  String get mitmCertificateAndroidReadyTip => '只有信任用户证书的应用（多为浏览器）会被解密。';

  @override
  String get mitmAndroidRootDesc => '未 root 时只解密信任用户证书的应用。';

  @override
  String get mitmCertificateLinuxTip => 'Flatpak 版浏览器需要手动导入导出的证书。';

  @override
  String mitmCertutilMissing(Object command) {
    return 'Chrome 和 Firefox 使用自己的证书库，需要 certutil：$command';
  }

  @override
  String mitmMissingStores(Object stores) {
    return '尚未加入：$stores';
  }

  @override
  String get httpRequestsReadFailed => '无法读取请求';

  @override
  String get requestBodyReadFailed => '无法读取请求体';

  @override
  String get responseBodyReadFailed => '无法读取响应体';

  @override
  String mitmGrpcOverLimit(Object size) {
    return '解压后超过 $size MB，显示压缩数据';
  }

  @override
  String mitmUntrustedStores(Object stores) {
    return '已安装但未信任：$stores';
  }

  @override
  String get mitmSystemStoreFailed => '无法把证书加入系统信任的根证书';

  @override
  String get mitmRootUntilReboot =>
      '未找到可保留证书的 Magisk、KernelSU 或 APatch，重启手机后需要重新安装。';

  @override
  String get mitmRootPendingReboot => '证书将在重启手机后生效。';

  @override
  String get mitmInstallSystemCaTip =>
      '检测到 root，证书将以 Magisk、KernelSU 或 APatch 模块“BestHubs MITM CA”加入系统信任的根证书。之后本机所有应用都会信任它，持有其私钥的人可以解密本机的 HTTPS 流量。如需撤销，可重新生成证书，或在 root 管理器中移除该模块并重启。若拒绝 root 授权，将改为安装用户证书。';

  @override
  String get mitmInstallUserCaTip =>
      '未检测到 root，证书只能安装为用户证书。只有信任用户证书的应用（多为浏览器）会被解密，其他应用访问列出的主机会失败，请不要列出它们的主机。Android 11 起需在系统设置中手动完成安装。';

  @override
  String mitmCertificateSavedTip(Object fileName) {
    return '已将 $fileName 保存到“下载”。请在系统设置的“安全 › 加密与凭据 › 安装证书 › CA 证书”中安装。';
  }

  @override
  String get openSettings => '打开设置';

  @override
  String mitmRemoveOldCertificateTip(Object name) {
    return '请在系统设置的“安全 › 加密与凭据 › 信任的凭据 › 用户”中移除旧证书 $name，再安装新证书。';
  }

  @override
  String mitmOldCertificateLeftTip(Object name) {
    return '无法移除旧证书 $name，请自行从信任的根证书中移除。';
  }

  @override
  String mitmOldSystemCertificateLeftTip(Object name) {
    return '旧证书 $name 仍在系统信任的证书中。请在 root 管理器中允许 BestHubs 使用 root 后重新生成，或在其中移除“BestHubs MITM CA”模块并重启。';
  }

  @override
  String get removeCertificate => '移除证书';

  @override
  String get removeCertificateSuccess => '已移除证书';

  @override
  String get mitmSystemStoreRemoveFailed => '无法把证书从系统信任的根证书中移除';

  @override
  String get mitmRemoveInSettings => '在系统设置中移除';

  @override
  String mitmRemoveUserCertificateTip(Object name) {
    return 'Android 不允许应用移除用户证书。请在“安全 › 加密与凭据 › 信任的凭据 › 用户”中移除 $name。';
  }

  @override
  String get mitmCannotRemove => '无法移除';

  @override
  String get mitmRemoveSystemCertificateTip =>
      '证书由 root 模块“BestHubs MITM CA”加入系统。请在 root 管理器中允许 BestHubs 使用 root 后再试，或在其中移除该模块并重启手机。';

  @override
  String get mitmDecryptHost => '解密此主机';

  @override
  String mitmDecryptHostTip(Object host) {
    return '要把 $host 加入主机名列表吗？之后 BestHubs 能读取发往它的内容，包括 Cookie 和密码。';
  }

  @override
  String get mitmClientRefusedCertificate => '客户端拒绝了证书。请安装证书；如果应用固定了证书，请排除此主机。';

  @override
  String get mitmExcludeHost => '排除解密';

  @override
  String mitmExcludeHostTip(Object host) {
    return '要把 -$host 加到主机名列表顶部吗？之后不再解密该主机。';
  }

  @override
  String get urlRewrite => 'URL 重写';

  @override
  String get headerRewrite => 'Header 重写';

  @override
  String get bodyRewrite => 'Body 重写';

  @override
  String get mapLocal => '本地映射';

  @override
  String get requestBodyMock => '请求体替换';

  @override
  String get clientSourceAddress => '客户端地址';

  @override
  String get skipVerifyHostname => '不校验证书的主机';

  @override
  String get mitmModules => '模块';

  @override
  String get mitmModule => '模块';

  @override
  String get mitmModuleInvalid =>
      '这不是 Surge 模块、Loon 插件、Quantumult X 片段或 Stash 覆写';

  @override
  String get arguments => '参数';

  @override
  String get mitmRoutingRules => '分流规则';

  @override
  String get mitmIgnoredLines => '忽略的行';

  @override
  String get mitmModuleRulesDesc => '先于配置自身的规则匹配。';

  @override
  String get mitmRequestRulesDesc =>
      'URL-REGEX 和 USER-AGENT 规则改作 URL 重写，HTTPS 只对主机名中的主机生效。';

  @override
  String mitmModuleSystemTip(Object system) {
    return '为 $system 编写，部分行可能不适用于本设备。';
  }

  @override
  String mitmModuleRequirementTip(Object requirement) {
    return '模块要求 $requirement，本设备不满足，可能无法按预期工作。';
  }

  @override
  String mitmExitModules(Object modules) {
    return '来自模块：$modules';
  }

  @override
  String get mitmModuleRiskTitle => '启用此模块？';

  @override
  String get mitmNetworkRisk => '启用时会覆盖下列网络设置。';

  @override
  String mitmSkipVerifyRisk(Object hosts) {
    return '开启后，将不再校验下列主机的服务器证书，冒充这些服务器的连接不会被发现：$hosts';
  }

  @override
  String mitmClientSourceRisk(Object addresses) {
    return '它只为这些客户端解密：$addresses。开启 TUN 时，本机应用经 TUN 地址连入 BestHubs，可能因此不再解密。';
  }

  @override
  String get mitmClientSourceTunTip => '开启 TUN 时，需包含 TUN 地址才能解密本机应用。';

  @override
  String get mitmNetworkChanges => '网络设置';

  @override
  String mitmChangeReplace(Object values) {
    return '替换为 $values';
  }

  @override
  String mitmChangeInsert(Object values) {
    return '在前面添加 $values';
  }

  @override
  String mitmChangeAppend(Object values) {
    return '添加 $values';
  }

  @override
  String get mitmChangeOverridesYours => '会盖过你的设置';

  @override
  String mitmChangeReplacedBy(Object module) {
    return '已被模块 $module 覆盖';
  }

  @override
  String mitmSkipSection(Object section) {
    return '不支持 [$section] 段';
  }

  @override
  String get mitmSkipSetting => '不支持此设置';

  @override
  String get mitmSkipScriptType => '不支持此类脚本';

  @override
  String get mitmSkipRule => '不支持此规则类型';

  @override
  String get mitmSkipHttpRulePolicy =>
      'URL-REGEX 和 USER-AGENT 规则只能用 REJECT 类策略';

  @override
  String get mitmSkipFinalRule => '模块的规则排在最前面，兜底规则会盖住后面的所有规则';

  @override
  String get mitmSkipDeviceRule => '这类规则依赖 BestHubs 读不到的设备或网络信息';

  @override
  String get mitmSkipRequirement => '这一行的使用条件在本设备上不满足';

  @override
  String get mitmSkipManagedCa => 'CA 证书由 BestHubs 管理，模块不能更改';

  @override
  String get mitmSkipProxies => '模块不能修改节点和策略组';

  @override
  String get mitmSkipAppOnly => '这是原 App 独有的功能，BestHubs 没有对应项';

  @override
  String get mitmSkipReflect => 'BestHubs 不能把数据包原路弹回';

  @override
  String get mitmSkipConditional => '不支持条件重写';

  @override
  String get mitmSkipSkipVerifyAll => '不会对全部主机关闭证书校验';

  @override
  String get mitmSkipRelativeData => '此行引用的文件不是附件，请改用 URL 或添加为附件';

  @override
  String get mitmSkipNotDownloaded => '其文件尚未下载';

  @override
  String get mitmSkipUnreadable => '无法识别此行';

  @override
  String get mitmAddLocalFile => '添加本地文件';

  @override
  String get mitmNewModule => '新建模块';

  @override
  String get mitmAttachments => '附件';

  @override
  String get mitmAttachmentsDesc => '行内按文件名引用附件，如 script-path=a.js。';

  @override
  String mitmFileTooLarge(Object size) {
    return '文件大于 $size MB';
  }

  @override
  String get mitmSkipDisabled => '已被参数关闭';

  @override
  String get mitmSkipEvent => '不支持此事件';

  @override
  String get mitmRunScript => '立即运行';

  @override
  String get mitmScriptCron => '定时';

  @override
  String get mitmScriptEvent => '事件';

  @override
  String get mitmScriptGeneric => '通用';

  @override
  String get mitmExcluded => '排除';

  @override
  String get mitmScriptNoOutput => '脚本已运行完毕，没有输出';

  @override
  String get mitmScriptRiskTitle => '运行此模块的脚本？';

  @override
  String get mitmModulesTurnedOff => '模块已关闭';

  @override
  String mitmModuleTurnedOffDesc(Object name) {
    return '$name 的更新带来了你未同意过的脚本或网络改动';
  }

  @override
  String mitmModulesTurnedOffDesc(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个模块的更新带来了你未同意过的脚本或网络改动',
    );
    return '$_temp0';
  }

  @override
  String get mitmScriptRisk =>
      '它的脚本能读取并修改所匹配主机的流量，包括 Cookie 和令牌，还能自行发送请求。只在信任其来源时开启。开启后，它之后的更新会直接生效。';

  @override
  String get mitmModuleUnreadableRisk => '无法读取模块文件，不清楚它会改动什么。只在信任其来源时开启。';

  @override
  String get skipServerCertVerify => '跳过服务器证书验证';

  @override
  String get blockQuic => '阻止 QUIC';

  @override
  String get http2 => 'HTTP/2';

  @override
  String get decryptUntrusted => '本机未信任时也解密';

  @override
  String invalidOfCount(Object invalid, Object total) {
    return '$total 条中 $invalid 条无效';
  }

  @override
  String get batchLineInputTip => '每行一项';

  @override
  String get downloadingUpdate => '正在下载更新';

  @override
  String get updateFailed => '更新失败';

  @override
  String get updateDownloadTest => '更新下载测试';

  @override
  String get liveStatusTest => '实时状态卡片测试';

  @override
  String get updateDownloadStarted => '已开始下载更新，可在首页查看进度';

  @override
  String get updateReady => '更新已就绪';

  @override
  String get updateReadyTip => '更新已下载，点击安装';

  @override
  String get stopUpdateDownloadTip => '要停止下载更新吗？';

  @override
  String get forceRestartCoreAsk => '强制重启核心？';

  @override
  String get forceRestartCoreAskDesc => '进行中的连接会断开';

  @override
  String get stopUpdateDownloadDesc => '已下载的部分会被删除';

  @override
  String get stopDownload => '停止';

  @override
  String get updateInstallFailed => '无法安装更新，可以前往发布页手动下载。';

  @override
  String get updateNotVerified => '下载的更新未通过校验。';

  @override
  String get updateRestartTip => 'BestHubs 将关闭以安装更新，完成后自动重新打开。';

  @override
  String get updateDownloadFailed => '无法下载更新。';

  @override
  String get updateFileMissing => '未找到更新文件，请在发布页手动下载。';

  @override
  String get defaultNameserverDesc => '用于解析其他 DNS 服务器的域名，只能填写 IP 地址。';

  @override
  String get nameserverDesc =>
      '默认使用的 DNS 服务器，如 223.5.5.5、tls://1.1.1.1、https://dns.google/dns-query。';

  @override
  String get fallbackDesc => 'Nameserver 的结果被 Fallback 过滤判定为污染时，改用这些服务器的结果。';

  @override
  String get proxyServerNameserverDesc => '仅用于解析代理服务器的域名。';

  @override
  String get proxyServerNameserverPolicyDesc =>
      '匹配的代理服务器域名改用此处指定的 DNS 服务器，优先于 Proxy Server Nameserver。';

  @override
  String get directNameserverDesc => '用于解析直连连接的域名。';

  @override
  String get nameserverPolicyDesc =>
      '匹配的域名改用此处指定的 DNS 服务器，优先于 Nameserver 和 Fallback。';

  @override
  String get fakeipFilterDesc =>
      '这些域名不使用 Fake-IP，返回真实 IP；过滤模式为 whitelist 时则只有它们使用 Fake-IP。';

  @override
  String get fallbackFilterGeositeDesc => '属于这些 GeoSite 分类的域名直接使用 Fallback 解析。';

  @override
  String get fallbackFilterIpcidrDesc =>
      'Nameserver 返回这些网段内的 IP 时，改用 Fallback 的结果。';

  @override
  String get fallbackFilterDomainDesc => '这些域名直接使用 Fallback 解析。';

  @override
  String get liveStatus => '实时状态';

  @override
  String get coreStopped => '核心已停止';

  @override
  String get coreStoppedDesc => '应用与核心的连接已断开';

  @override
  String coreStoppedWithReason(Object reason) {
    return '应用与核心的连接已断开：$reason';
  }

  @override
  String mixedPortReset(Object value, Object port) {
    return '混合端口不能是 $value，已恢复为 $port';
  }

  @override
  String get restartCore => '重启核心';

  @override
  String get installUpdate => '安装更新';

  @override
  String liveStatusPosition(Object index, Object count) {
    return '第 $index 项，共 $count 项';
  }

  @override
  String get coreStarting => '正在启动核心';

  @override
  String get coreStartingDesc => '正在连接核心';

  @override
  String get coreRunning => '核心运行中';

  @override
  String get coreRunningDesc => '应用已连接到核心';

  @override
  String get forceRestartCore => '强制重启';

  @override
  String get vpnPermissionNotGranted =>
      '未获得 VPN 权限，VPN 没有启动。其他应用设为始终开启的 VPN 时也会如此。';

  @override
  String get vpnServiceStartFailed => 'VPN 服务无法启动。';

  @override
  String get requestPath => '路径';

  @override
  String get statusCode => '状态码';

  @override
  String get contentKind => '类型';

  @override
  String get httpRewritten => '已改写';

  @override
  String get httpAnswerReject => '拒绝';

  @override
  String get httpAnswerRedirect => '重定向';

  @override
  String get httpAnswerScript => '脚本响应';

  @override
  String get httpBodyText => '文本';

  @override
  String get httpBodyImage => '图片';

  @override
  String get regexReplace => '正则替换';

  @override
  String get owningConnection => '所属连接';

  @override
  String get selectHttpRequest => '选择一个请求';

  @override
  String get selectHttpRequestHint => '这里会显示它的请求、响应和耗时';

  @override
  String httpConditionShows(String count) {
    return '将筛出 $count 个请求';
  }

  @override
  String httpConditionValuesIn(String field) {
    return '当前请求里的$field';
  }

  @override
  String get httpConditionTip => '同一字段的条件满足其一即可，不同字段的都要满足。';

  @override
  String get xboard => '账号';

  @override
  String get xboardPanelUrl => '服务地址';

  @override
  String get xboardPanelUrlHint => 'https://服务域名';

  @override
  String get xboardEmail => '邮箱';

  @override
  String get xboardPassword => '密码';

  @override
  String get xboardLogin => '登录';

  @override
  String get xboardRegister => '注册';

  @override
  String get xboardForgetPassword => '忘记密码';

  @override
  String get xboardLogout => '退出登录';

  @override
  String get xboardNotLoggedIn => '未登录';

  @override
  String get xboardAccount => '账号';

  @override
  String get xboardTraffic => '流量';

  @override
  String get xboardTrafficLog => '流量记录';

  @override
  String get xboardVpnUsage => '用量统计';

  @override
  String get xboardVpnUsageCycle => '本周期已用';

  @override
  String get xboardVpnUsageDaily => '近30日按天用量';

  @override
  String get xboardVpnUsageLoadFailed => '用量统计加载失败';

  @override
  String get xboardVpnUsageMonth => '本月已用';

  @override
  String get xboardVpnUsageByNode => '按节点（近30日）';

  @override
  String get xboardVpnUsageNoNodeData => '暂无节点上报数据';

  @override
  String get xboardVpnUsageRemaining => '剩余流量';

  @override
  String get xboardVpnUsageToday => '今日已用';

  @override
  String get xboardVpnUsageUnlimited => '不限量';

  @override
  String get xboardDeviceLimit => '设备数限制';

  @override
  String get xboardSpeedLimit => '限速';

  @override
  String get xboardBalance => '余额';

  @override
  String get xboardCommissionBalance => '佣金余额';

  @override
  String get xboardRecharge => '充值';

  @override
  String get xboardRechargeAmount => '充值金额';

  @override
  String get xboardCustomAmount => '自定义金额';

  @override
  String get xboardInvalidAmount => '请输入有效金额';

  @override
  String get xboardBalanceLogs => '余额流水';

  @override
  String get xboardBalanceLogsEmpty => '暂无余额流水';

  @override
  String get xboardBalancePay => '余额支付';

  @override
  String get xboardBalanceInsufficient => '余额不足';

  @override
  String get xboardShortfall => '差额';

  @override
  String get xboardRechargeShortfall => '充值差额';

  @override
  String get xboardContinueBalancePay => '继续余额支付';

  @override
  String get xboardPlan => '套餐';

  @override
  String get xboardNoPlan => '无套餐';

  @override
  String get xboardPlans => '套餐';

  @override
  String get xboardBuy => '购买';

  @override
  String get xboardPeriod => '周期';

  @override
  String get xboardPeriodMonthly => '包月';

  @override
  String get xboardPeriodQuarterly => '包季';

  @override
  String get xboardPeriodHalfYearly => '半年';

  @override
  String get xboardPeriodYearly => '包年';

  @override
  String get xboardPeriodTwoYearly => '两年';

  @override
  String get xboardPeriodThreeYearly => '三年';

  @override
  String get xboardPeriodOnetime => '一次性';

  @override
  String get xboardPeriodResetTraffic => '流量重置';

  @override
  String get xboardSoldOut => '已售罄';

  @override
  String get xboardOrders => '订单';

  @override
  String get xboardOrderStatusPending => '待支付';

  @override
  String get xboardOrderStatusProcessing => '开通中';

  @override
  String get xboardOrderStatusCancelled => '已取消';

  @override
  String get xboardOrderStatusCompleted => '已完成';

  @override
  String get xboardOrderStatusCredited => '已折抵';

  @override
  String get xboardOrderPay => '去支付';

  @override
  String get xboardOrderCheck => '查询状态';

  @override
  String get xboardOrderCancel => '取消订单';

  @override
  String get xboardOrderPaid => '已支付';

  @override
  String get xboardOrderUnpaid => '未支付';

  @override
  String get xboardPaymentMethod => '支付方式';

  @override
  String get xboardOpenPayment => '打开支付页面';

  @override
  String get xboardCopyPaymentLink => '复制支付链接';

  @override
  String get xboardNodes => '节点';

  @override
  String get xboardServerGroups => '配置节点组';

  @override
  String get xboardServerGroupsHint =>
      '展开节点组，勾选要使用的节点，可多选；不勾选则无节点。保存后自动刷新订阅生效。';

  @override
  String get xboardServerGroupsEmpty => '暂无可选节点组';

  @override
  String get xboardServerGroupsLoadFailed => '节点组加载失败，请稍后重试';

  @override
  String get xboardServerGroupsSaved => '已保存，订阅已刷新';

  @override
  String get xboardServerGroupsSavedRefreshFailed => '已保存，但订阅刷新失败，请手动刷新订阅';

  @override
  String get xboardServerGroupsSaveFailed => '保存失败，请稍后重试';

  @override
  String get xboardServerGroupsNoNodes => '该组暂无节点';

  @override
  String get xboardLoginNodeSyncFailed => '节点同步未完成，已保留原有节点，请稍后重试。';

  @override
  String get xboardNodeOnline => '在线';

  @override
  String get xboardNodeOffline => '离线';

  @override
  String get xboardNodeMetaOnly => '节点连接信息来自订阅，这里仅显示状态。';

  @override
  String get xboardNodesEmpty => '暂无节点，请同步后重试。';

  @override
  String get xboardTickets => '工单';

  @override
  String get xboardTicketNew => '新建工单';

  @override
  String get xboardTicketSubject => '主题';

  @override
  String get xboardTicketMessage => '内容';

  @override
  String get xboardTicketReply => '回复';

  @override
  String get xboardTicketClose => '关闭工单';

  @override
  String get xboardTicketOpen => '开启';

  @override
  String get xboardTicketClosed => '已关闭';

  @override
  String get xboardTicketEmpty => '暂无工单';

  @override
  String get xboardTicketLevelLow => '低';

  @override
  String get xboardTicketLevelMedium => '中';

  @override
  String get xboardTicketLevelHigh => '高';

  @override
  String get xboardInvite => '邀请';

  @override
  String get xboardInviteCode => '邀请码';

  @override
  String get xboardInviteGenerate => '生成邀请码';

  @override
  String get xboardInviteInvited => '已邀请';

  @override
  String get xboardInviteCommission => '佣金';

  @override
  String get xboardInviteRate => '佣金比例';

  @override
  String get xboardInviteCopy => '复制邀请码';

  @override
  String get xboardImportSubscription => '导入订阅';

  @override
  String get xboardImportSubscriptionDesc => '将面板订阅添加为配置。';

  @override
  String get xboardImported => '订阅已导入';

  @override
  String get xboardEmailCode => '邮箱验证码';

  @override
  String get xboardSendCode => '发送验证码';

  @override
  String get xboardInviteCodeOptional => '邀请码（可选）';

  @override
  String get xboardNewPassword => '新密码';

  @override
  String get xboardResetPassword => '重置密码';

  @override
  String get xboardRefresh => '刷新';

  @override
  String get xboardTotal => '合计';

  @override
  String get xboardHandlingFee => '手续费';

  @override
  String get xboardOrderNumber => '订单号';

  @override
  String get xboardCreatedAt => '创建时间';

  @override
  String get xboardLoginRequired => '请先登录面板';

  @override
  String get xboardPanelRequired => '请先填写面板地址';

  @override
  String get xboardInvalidPanelUrl => '请输入有效的服务地址（以 http:// 或 https:// 开头）';

  @override
  String get xboardUnlimited => '不限';

  @override
  String get xboardGuestPlans => '套餐（未登录）';

  @override
  String get xboardRate => '倍率';

  @override
  String get xboardLastCheck => '上次检测';

  @override
  String get xboardSend => '发送';

  @override
  String get xboardLevel => '级别';

  @override
  String get xboardYou => '我';

  @override
  String get xboardAdmin => '客服';

  @override
  String get xboardConfirmLogout => '退出面板登录？已导入的订阅配置保留。';

  @override
  String get xboardResetSubscription => '重置订阅';

  @override
  String get xboardResetSubscriptionTip => '重置后当前订阅链接立即失效。';

  @override
  String xboardLoggedInAs(String email) {
    return '已登录：$email';
  }

  @override
  String xboardResetDay(String days) {
    return '$days 天后重置';
  }

  @override
  String get xboardPasswordTooShort => '密码至少 8 位';

  @override
  String get xboardConfirmPassword => '确认密码';

  @override
  String get xboardPasswordMismatch => '两次输入的密码不一致';

  @override
  String get xboardOrderStatus => '状态';

  @override
  String get quickConnect => '一键连接';

  @override
  String get quickConnectDesc => '账号、模式、当前节点与诊断汇总在一处';

  @override
  String get modeSmartRouting => '智能分流';

  @override
  String get modeSmartRoutingDesc => '需要代理的流量走节点，其余直连。';

  @override
  String get modeGlobalProxy => '全局代理';

  @override
  String get modeGlobalProxyDesc => '全部流量都走所选节点。';

  @override
  String get modeDirectConnection => '直连';

  @override
  String get modeDirectConnectionDesc => '不使用代理节点。';

  @override
  String get manualSelection => '手动选择';

  @override
  String get manualSelectionDesc => '自己挑选节点。';

  @override
  String currentSelection(String group, String node) {
    return '$group · $node';
  }

  @override
  String get noCurrentNode => '暂无当前节点';

  @override
  String get accountSummarySignedOut => '未登录，登录后可导入订阅。';

  @override
  String get accountSummaryNoPlan => '已登录，但未找到有效套餐。';

  @override
  String accountSummaryPlan(String plan, String remaining, String expire) {
    return '$plan · 剩余 $remaining · 到期 $expire';
  }

  @override
  String get quickImportOrUpdate => '导入 / 更新订阅';

  @override
  String get quickLoginToImport => '登录导入';

  @override
  String get diagnostics => '一键诊断';

  @override
  String get diagnosticsDesc => '面板、订阅、节点、DNS、接管与本地端口';

  @override
  String get diagnosticPanel => '面板';

  @override
  String get diagnosticSubscription => '订阅';

  @override
  String get diagnosticNodeDelay => '当前节点延迟';

  @override
  String get diagnosticDns => 'DNS';

  @override
  String get diagnosticTakeover => '系统代理 / TUN';

  @override
  String get diagnosticLocalPorts => '本地端口';

  @override
  String get diagnosticReady => '正常';

  @override
  String get diagnosticAttention => '需处理';

  @override
  String get diagnosticUnknown => '尚未检测';

  @override
  String get diagnosticPanelReady => '已登录面板';

  @override
  String get diagnosticPanelLogin => '面板已填写，但未登录';

  @override
  String get diagnosticPanelMissingUrl => '未填写面板地址';

  @override
  String get diagnosticSubscriptionReady => '已有订阅配置';

  @override
  String get diagnosticSubscriptionMissing => '暂无订阅配置';

  @override
  String diagnosticDelayValue(String delay) {
    return '$delay ms';
  }

  @override
  String get diagnosticDelayUnknown => '测速后可确认节点状态';

  @override
  String get diagnosticDelayTimeout => '上次测速超时';

  @override
  String get diagnosticDnsOn => 'DNS 处理已开启';

  @override
  String get diagnosticDnsOff => 'DNS 处理已关闭';

  @override
  String diagnosticTakeoverValue(String systemProxy, String tun) {
    return '系统代理 $systemProxy · TUN $tun';
  }

  @override
  String diagnosticPortsValue(String mixed, String socks) {
    return 'HTTP/SOCKS5 $mixed · SOCKS $socks';
  }

  @override
  String get diagnosticNextLogin => '下一步：登录面板。';

  @override
  String get diagnosticNextImport => '下一步：导入或更新订阅。';

  @override
  String get diagnosticNextStart => '下一步：先启动连接，再重新诊断。';

  @override
  String get diagnosticNextDelayTest => '下一步：测速，或换一个节点。';

  @override
  String get diagnosticNextTakeover => '下一步：如需应用走代理，请开启系统代理或 TUN。';

  @override
  String get diagnosticNextDns => '下一步：如域名解析异常，请开启 DNS 处理。';

  @override
  String get diagnosticNextAllGood => '已检查项均正常。';

  @override
  String get favoriteProxy => '收藏节点';

  @override
  String get unfavoriteProxy => '取消收藏';

  @override
  String get favorite => '收藏';

  @override
  String get recentUse => '最近使用';

  @override
  String proxyRate(String rate) {
    return '倍率 $rate×';
  }

  @override
  String get sortRecommended => '推荐排序';

  @override
  String get sortByDelay => '按延迟';

  @override
  String get sortByRate => '按倍率';

  @override
  String get autoSelectNode => '自动选择';

  @override
  String get nodeMaintenance => '维护中';

  @override
  String get nodeNotInSubscription => '未在订阅中，同步后可用';

  @override
  String get nodeRateTrafficHint => '倍率越高，同样流量扣得越多；例如 2× 节点用 1 GB 按 2 GB 扣。';

  @override
  String get nodesEmptySignedOut => '还没登录。登录或注册后，节点会自动同步到这里。';

  @override
  String get nodesEmptyNoPlan => '已登录，但还没有有效套餐。购买套餐后节点会自动出现。';

  @override
  String get nodesEmptyNotSynced => '订阅还没同步成功。点右上角刷新重试，或到账号页重新同步。';

  @override
  String get nodesEmptyNoNodes => '后端暂时没有可用节点。请稍后刷新，或联系客服。';

  @override
  String get syncNow => '立即同步';

  @override
  String get syncFailedRetry => '同步失败，请检查网络后重试。';

  @override
  String configSyncDone(String time, int nodes, int groups) {
    return '已同步 $time：$nodes 个节点、$groups 个策略组';
  }

  @override
  String get configSyncOtherProfile => '订阅已更新，但当前使用的是其他配置，请在配置页切换为面板订阅';

  @override
  String get syncingAccount => '正在同步账号与订阅…';

  @override
  String get subscriptionExpired => '套餐已到期，续费后可继续使用。';

  @override
  String get subscriptionTrafficExhausted => '流量已用完，续费或重置流量后可继续使用。';

  @override
  String get subscriptionDeviceLimit => '在线设备超过上限，请退出其他设备。';

  @override
  String get announcements => '公告';

  @override
  String get announcementsEmpty => '暂无公告';

  @override
  String get devices => '设备管理';

  @override
  String get devicesEmpty => '暂无设备记录';

  @override
  String get devicesUnavailable => '当前面板未提供设备列表，可在面板网页端查看。';

  @override
  String get deviceRemove => '移除设备';

  @override
  String get currentDevice => '本机';

  @override
  String get advancedPanelSettings => '高级设置（面板地址）';

  @override
  String get panelPresetHint => '已预置服务地址，一般不用改；改错将无法登录。';

  @override
  String get registerOrLogin => '注册 / 登录';

  @override
  String get goBuyPlan => '去购买套餐';

  @override
  String get updateSubscription => '更新订阅';

  @override
  String get featureHub => '功能';

  @override
  String get localPortsCopy => '本地端口（点按复制）';

  @override
  String get httpSocksPort => 'HTTP / SOCKS5 混合端口';

  @override
  String get tunPermissionHint =>
      'TUN 接管全部流量，开启时系统会要求管理员或 VPN 权限；授权失败时请在系统设置中允许。';

  @override
  String get customRulesDns => '自定义规则 / DNS';

  @override
  String get realtimeLogsConnections => '实时日志 / 连接 / DNS 查询';

  @override
  String get autoFailover => '自动选优 / 故障切换';

  @override
  String get autoFailoverDesc => '订阅内的自动组会按延迟选优并在故障时切换；也可在这里立即自动选一个节点。';

  @override
  String get bootAutoConnect => '开机自动连接';

  @override
  String get reconnectNetwork => '断线重连 / 网络切换';

  @override
  String get reconnectNetworkDesc =>
      '网络切换时核心会收到通知并重建连接；睡眠唤醒后如未恢复，可在诊断页刷新或重新连接。';

  @override
  String get exitStatus => '出口状态';

  @override
  String get notYetSupported => '当前版本未提供此能力';

  @override
  String get nodeSelected => '已选择节点';

  @override
  String get accountEntries => '节点 / 账号 / 设置 / 诊断';

  @override
  String get overseasAppSelection => '境外应用选择';

  @override
  String get overseasScenarioGeneral => '普通跨境';

  @override
  String get overseasScenarioAi => 'AI 应用';

  @override
  String get overseasScenarioStreaming => '流媒体 / 视频';

  @override
  String get overseasScenarioSocial => '社交 / 通讯';

  @override
  String get overseasScenarioHint => 'AI应用自动排除香港、澳门和大陆节点';

  @override
  String get overseasScenarioNoEligible => '没有合格节点，未切换，避免误连港澳节点';

  @override
  String get overseasScenarioManualExcluded => '该节点不适用于当前 AI 应用，已按通用境外连接';

  @override
  String get aiModels => 'AI大模型';

  @override
  String get aiLoginFirst => '请先登录 BestHubs账号';

  @override
  String get aiLoginFirstDesc => 'AI额度、模型和应用密钥都归属你的 BestHubs账号。';

  @override
  String get aiGoAccount => '前往账号页';

  @override
  String get aiNoEntitlement => '尚未开通AI套餐';

  @override
  String get aiNoEntitlementDesc => '可选择AI单项套餐或组合套餐；AI单项不强制购买VPN。';

  @override
  String get aiViewPlans => '查看AI与组合套餐';

  @override
  String get aiQuota => 'AI额度';

  @override
  String get aiRemaining => '剩余额度';

  @override
  String get aiUsed => '已用';

  @override
  String get aiReserved => '预留中';

  @override
  String get aiExtraQuota => '超额包额度';

  @override
  String get aiKeyLimit => '应用密钥数';

  @override
  String get aiConcurrency => '并发';

  @override
  String get aiExpires => '到期时间';

  @override
  String get aiVpnTraffic => 'VPN流量';

  @override
  String get aiModel => '模型';

  @override
  String get aiModelSearch => '搜索模型';

  @override
  String get aiModelsEmpty => '暂无可用模型';

  @override
  String get aiChat => '内置对话';

  @override
  String get aiChatHint => '有问题，随便问';

  @override
  String get aiChatSend => '发送';

  @override
  String get aiChatEmpty => '选择模型后开始对话，历史仅保存在本机内存。';

  @override
  String get aiChatYou => '我';

  @override
  String get aiChatAssistant => 'AI';

  @override
  String get aiChatFailed => '对话失败';

  @override
  String get aiConnectApps => '接入其他应用';

  @override
  String get aiNewKey => '新建应用密钥';

  @override
  String get aiKeyName => '应用名称';

  @override
  String get aiKeyNameHint => '例如 Cursor';

  @override
  String get aiKeySubquota => '月度子额度（元，可选）';

  @override
  String get aiKeyCreate => '创建密钥';

  @override
  String get aiKeyCreatedOnce => '请立即复制：完整密钥只显示一次。';

  @override
  String get aiBaseUrl => 'Base URL';

  @override
  String get aiApiKey => 'API Key';

  @override
  String get aiCopyConfig => '复制完整配置';

  @override
  String get aiCopied => '已复制';

  @override
  String get aiKeysEmpty => '暂无应用密钥';

  @override
  String get aiKeyEnabled => '已启用';

  @override
  String get aiKeyDisabled => '已停用';

  @override
  String get aiKeyEnable => '启用';

  @override
  String get aiKeyDisable => '停用';

  @override
  String get aiKeyDelete => '删除';

  @override
  String get aiKeyLastUsed => '最近使用';

  @override
  String get aiUsage => '本月用量';

  @override
  String get aiUsageCost => '费用';

  @override
  String get aiUsageRequests => '请求数';

  @override
  String get aiUsageByModel => '按模型';

  @override
  String get aiUsageByKey => '按应用密钥';

  @override
  String get aiLoadFailed => 'AI信息加载失败，请刷新重试。';

  @override
  String get aiPlanTypeVpn => 'VPN单项';

  @override
  String get aiPlanTypeAi => 'AI单项';

  @override
  String get aiPlanTypeCombo => '组合套餐';

  @override
  String get aiPlanQuota => '每月AI额度';

  @override
  String get aiContextLength => '上下文';

  @override
  String get navLinkVpn => '一键连接';

  @override
  String get navNodeConfig => '节点配置';

  @override
  String get navSelectModel => 'AI应用';

  @override
  String get appDisplayTitle => 'BestHubs';

  @override
  String get navUserCenter => '用户中心';

  @override
  String get navSystemSettings => '系统设置';

  @override
  String get aiSectionModelSelect => '模型选择';

  @override
  String get aiSectionModelApps => '模型应用';

  @override
  String get aiSectionOneClick => '一键配置';

  @override
  String get aiTabModelsDesc => '从后端目录挑选模型，在这里直接对话试用。';

  @override
  String get aiTabAppsDesc => '新建虚拟密钥，把月额度分给各个应用使用。';

  @override
  String get aiTabOneClickDesc => '复制一份现成的配置，粘贴到常用软件就能连上。';

  @override
  String get aiModelDetailCopy => '复制备注';

  @override
  String get aiModelDetailUsage => '使用方法';

  @override
  String get aiModelDetailPrice => '价格';

  @override
  String get aiModelDetailRank => '目录排名';

  @override
  String get aiModelDetailContext => '上下文长度';

  @override
  String get aiModelDetailCapabilities => '能力';

  @override
  String get aiModelDetailInput => '输入';

  @override
  String get aiModelDetailOutput => '输出';

  @override
  String get aiModelDetailPerMillion => '/ 百万 tokens';

  @override
  String get aiModelDetailUpstreamPrice => 'OpenRouter 上游价';

  @override
  String get aiModelDetailNoPrice => '未标价';

  @override
  String get aiModelDetailFree => '免费';

  @override
  String get aiModelDetailUseChat => '在本页选中模型后可直接对话试用';

  @override
  String get aiModelDetailUseApps =>
      '其他应用：服务商选 OpenAI Compatible，填入 Base URL、新建的应用密钥与模型 ID';

  @override
  String get aiModelDetailUseOneClick => '一键配置页签可选模板复制配置';

  @override
  String get aiModelDetailProvider => '提供商';

  @override
  String get aiModelDetailModel => '模型';

  @override
  String get aiModelDetailTier => '价格档位';

  @override
  String get aiOneClickDesc => '选择应用复制配置文本，粘贴到对应软件即可；未新建密钥时使用占位符，请替换为你的应用密钥。';

  @override
  String get aiDefaultModel => '默认模型';

  @override
  String get aiSettingsSection => 'AI配置';

  @override
  String get aiSettingBaseUrl => 'AI接口地址';

  @override
  String get aiSettingDefaultModel => 'AI默认模型';

  @override
  String get aiSettingCatalog => 'AI模型目录';

  @override
  String get aiSettingKeys => 'AI应用密钥';

  @override
  String get aiSettingUsage => 'AI用量与额度';

  @override
  String get aiSettingOneClick => 'AI一键配置';

  @override
  String scenePickDone(String node, String model, String scenario) {
    return '已为$scenario选好节点 $node 与模型 $model';
  }

  @override
  String sceneModelPicked(String model) {
    return '已选模型 $model';
  }

  @override
  String get sceneReasonMapping => '场景推荐';

  @override
  String get sceneReasonTask => '按任务偏好';

  @override
  String get sceneReasonProvider => '同厂商模型';

  @override
  String get sceneReasonCheapest => '响应快、费用低';

  @override
  String get sceneReasonDefault => '默认模型';

  @override
  String get sceneSummary => '场景优选';

  @override
  String get sceneSummaryNode => '节点';

  @override
  String get sceneSummaryModel => '模型';

  @override
  String get sceneReapply => '重新优选模型';

  @override
  String get sceneManualOverride => '已手动更改模型，下次选场景时重新优选';

  @override
  String get sceneVerifying => '正在验证节点连通性…';

  @override
  String sceneVerifiedAt(String time) {
    return '已验证 $time';
  }

  @override
  String sceneVerifyAllFailed(String scenario) {
    return '「$scenario」暂无可用节点，已保留当前连接';
  }

  @override
  String get aiAppSelection => '选择 AI 应用';

  @override
  String get aiAppGeneral => '通用 AI';

  @override
  String get aiTaskSelection => '任务偏好';

  @override
  String get aiTaskDefault => '默认';

  @override
  String get aiTaskChat => '日常问答';

  @override
  String get aiTaskCoding => '编程';

  @override
  String get aiTaskTranslate => '翻译';

  @override
  String get aiTaskLongform => '读论文 / 长文';

  @override
  String get aiTaskWriting => '写作';

  @override
  String get aiTaskReview => '代码审查';

  @override
  String get aiQuotaWarning80 => '额度已用 80%，请留意余额';

  @override
  String get aiQuotaWarning95 => '额度已用 95%，即将停用';

  @override
  String get aiQuotaExhausted => 'AI 额度已用完，请购买超额包后继续使用';

  @override
  String get aiBuyOverage => '购买 AI 超额包';

  @override
  String aiModelAliases(String aliases) {
    return '别名：$aliases';
  }

  @override
  String get aiKeyAllowedModels => '可用模型（不限则全部可用）';

  @override
  String get aiKeyAllowedModelsShort => '可用模型：';

  @override
  String get aiKeyExpiresDays => '有效期（天，留空为长期）';

  @override
  String get aiKeyTest => '测试连接';

  @override
  String get aiKeyTestOk => '连接成功';

  @override
  String get aiKeyTestFailed => '连接失败';

  @override
  String get subscriptionBanned => '账号已被封禁，无法同步订阅';

  @override
  String get globalDirectSceneWarning => '全局模式当前为直连，场景优选不生效';

  @override
  String get sceneVerifiedExpired => '验证已过期';

  @override
  String get sceneManualNode => '已手动更改节点';

  @override
  String get sceneStartFailed => 'VPN 未能启动，已保留原场景与节点';

  @override
  String get coreNotStartedTip => '连接核心未启动，请先一键连接后再操作';

  @override
  String get aiKeySubquotaInvalid => '子额度输入无效，请输入大于 0 的金额（留空为不限额）';

  @override
  String get aiKeyExpiryInvalid => '有效期输入无效，请输入 1–3650 天（留空为长期）';

  @override
  String get aiKeyDeleteConfirm => '确定删除这个密钥吗？删除后无法恢复。';

  @override
  String get aiKeyShowSecret => '显示密钥';

  @override
  String get aiKeyHideSecret => '隐藏密钥';

  @override
  String get aiOneClickNoKey => '尚未创建密钥，请先在「连接应用」中创建密钥再复制配置';

  @override
  String get aiTabChat => '对话';

  @override
  String get aiTabModelConfig => '模型配置';

  @override
  String get aiTabAppRecommend => '应用推荐';

  @override
  String get aiTabChatDesc => '打开即自动配好模型，直接输入就能聊；点顶部模型名可换模型。';

  @override
  String get aiTabModelConfigDesc => '七家公司精选模型，配置方式与参数明示；虚拟密钥与一键配置也在本页。';

  @override
  String get aiTabAppRecommendDesc => '热门 AI 应用按平台给官方下载地址，点开同时切到对应场景优选。';

  @override
  String aiChatAutoConfigured(String model, String scene) {
    return '已自动配置：$model · $scene';
  }

  @override
  String aiChatSelectedConfigured(String model) {
    return '已选择并自动配置：$model';
  }

  @override
  String get aiChatAutoOption => '自动配置（按场景选模型）';

  @override
  String get aiChatPickModel => '选择大模型';

  @override
  String get aiChatSearchAll => '搜索全部模型';

  @override
  String get aiChatNew => '新会话';

  @override
  String get aiChatSessions => '会话';

  @override
  String get aiChatNoSessions => '还没有会话';

  @override
  String get aiChatToday => '今天';

  @override
  String get aiChatYesterday => '昨天';

  @override
  String get aiChatEarlier => '更早';

  @override
  String get aiChatDeleteSession => '删除会话';

  @override
  String get aiChatDeleteSessionConfirm => '确定删除这个会话吗？删除后无法恢复。';

  @override
  String get aiChatCopy => '复制';

  @override
  String get aiChatRegenerate => '重新生成';

  @override
  String get aiChatParams => '参数';

  @override
  String get aiChatPresetBalanced => '均衡';

  @override
  String get aiChatPresetCreative => '创意';

  @override
  String get aiChatPresetStrict => '严谨';

  @override
  String get aiChatAdvanced => '高级参数';

  @override
  String get aiChatTemperature => '温度';

  @override
  String get aiChatMaxOutput => '最大输出';

  @override
  String aiChatQuotaLeft(String amount) {
    return '剩余额度 $amount';
  }

  @override
  String get aiChatNoQuotaGuide => '额度不足或尚未开通 AI 权益，去商店开通或购买超额包后继续。';

  @override
  String get aiChatGoShop => '去商店';

  @override
  String get aiChatImageAdd => '添加图片';

  @override
  String get aiChatImageUnsupported => '当前模型不支持图片输入，请换支持视觉的模型。';

  @override
  String get aiChatImageDisabled => '图片输入已关闭（后台设置）。';

  @override
  String get aiChatImageAttached => '已附图片';

  @override
  String get aiChatImageRemove => '移除图片';

  @override
  String aiChatDowngraded(String model, String fallback) {
    return '$model 不可用，已降级为同公司均衡模型 $fallback';
  }

  @override
  String aiChatSceneChanged(String model) {
    return '场景已变化，已重新自动配置：$model';
  }

  @override
  String get aiChatPromptWrite => '帮我写：';

  @override
  String get aiChatPromptExplain => '解释一下：';

  @override
  String get aiChatPromptTranslate => '翻译成英文：';

  @override
  String get aiChatPromptCode => '帮我写代码：';

  @override
  String get aiChatThinking => '正在思考…';

  @override
  String get aiModelFeaturedEmpty => '该公司模型待同步';

  @override
  String get aiPriceTierFlagship => '旗舰';

  @override
  String get aiPriceTierStandard => '均衡';

  @override
  String get aiPriceTierEconomy => '经济';

  @override
  String get aiPriceTierFree => '免费';

  @override
  String get aiModelMaxOutput => '最大输出';

  @override
  String aiModelPriceCny(String input, String output) {
    return '输入 ¥$input / 输出 ¥$output 每百万 tokens';
  }

  @override
  String get aiUseInChat => '客户端内对话';

  @override
  String get aiUseInChatDesc => '零配置，点“去对话”自动配好即聊。';

  @override
  String get aiGoChat => '去对话';

  @override
  String get aiUseThirdParty => '接入第三方软件';

  @override
  String get aiUseThirdPartyDesc => 'Base URL、模型 ID 与虚拟密钥三件套；按软件复制完整配置文本。';

  @override
  String get aiUseApi => 'API 直调';

  @override
  String get aiUseApiDesc => '端点逐项标注是否支持，附 curl 示例。';

  @override
  String get aiEndpointSupported => '支持';

  @override
  String get aiEndpointUnsupported => '不支持';

  @override
  String get aiCurlExample => 'curl 示例';

  @override
  String get aiCopyText => '复制';

  @override
  String get aiSetDefaultModel => '设为对话默认';

  @override
  String aiDefaultModelSet(String model) {
    return '已设为对话默认：$model';
  }

  @override
  String get aiIsDefaultModel => '当前对话默认';

  @override
  String get aiParamTable => '参数';

  @override
  String get aiParamRange => '可调范围';

  @override
  String get aiParamConcurrency => '并发 / RPM';

  @override
  String get aiParamBilling => '扣费方式';

  @override
  String get aiParamBillingDesc => '预留后按实际用量结算';

  @override
  String get aiUserDefaultParams => '我的默认参数';

  @override
  String get aiUserDefaultParamsDesc => '对话自动采用，可在对话里临时调整。';

  @override
  String get aiSave => '保存';

  @override
  String get aiResetDefaults => '恢复模型默认';

  @override
  String get aiParamsSaved => '参数已保存';

  @override
  String get aiKeyEntryHint => '虚拟密钥在本页下半区新建；未新建时配置文本用占位符。';

  @override
  String get aiAllModels => '全部目录';

  @override
  String get aiFeaturedModels => '精选模型';

  @override
  String get aiCapVision => '视觉';

  @override
  String get aiCapTools => '工具调用';

  @override
  String get aiCapReasoning => '推理';

  @override
  String get aiCapStreaming => '流式';

  @override
  String get aiAppCurrentPlatform => '当前平台';

  @override
  String get aiAppOtherPlatforms => '其他平台';

  @override
  String get aiAppDownload => '下载 / 打开';

  @override
  String get aiAppPlatformWeb => '网页版';

  @override
  String aiAppSceneLinked(String app) {
    return '已切到 $app 场景并优选节点';
  }

  @override
  String get aiAppSceneFailed => '场景优选未成功，已保留当前连接，仍可打开下载。';

  @override
  String get aiAppOpenFailed => '无法打开链接';

  @override
  String get aiAppFallbackNote => '清单为内置兜底，联网后自动更新。';

  @override
  String get aiAppRegion => '地区可用性';

  @override
  String get aiUsageRange7 => '近7天';

  @override
  String get aiUsageRange30 => '近30天';

  @override
  String get aiUsageRangeMonth => '本月';

  @override
  String get aiUsageQuotaOverview => '额度总览';

  @override
  String get aiUsageRemaining => '剩余';

  @override
  String aiUsageUsedPercent(String percent) {
    return '已用 $percent%';
  }

  @override
  String get aiUsageAddon => '超额包';

  @override
  String aiUsageAddonRemaining(String amount) {
    return '超额包剩余 $amount';
  }

  @override
  String aiUsageAddonExpires(String date) {
    return '超额包到期 $date';
  }

  @override
  String get aiUsageDailyTrend => '每日消费';

  @override
  String aiUsageDayDetail(
    String date,
    String cost,
    String requests,
    String tokens,
  ) {
    return '$date：消费 $cost，$requests 次请求，$tokens tokens';
  }

  @override
  String get aiUsageByModelShare => '按模型占比';

  @override
  String get aiUsageBySource => '来源拆分';

  @override
  String get aiUsageSourceChat => '客户端对话';

  @override
  String get aiUsageSourceKey => '虚拟密钥';

  @override
  String get aiUsageTokenTrend => 'Token 趋势';

  @override
  String get aiUsageInputTokens => '输入';

  @override
  String get aiUsageOutputTokens => '输出';

  @override
  String get aiUsageForecast => '可用天数预测';

  @override
  String aiUsageForecastDays(String avg, String days, String date) {
    return '按近7日均耗 $avg/天，预计可用 $days 天（至 $date）';
  }

  @override
  String get aiUsageForecastNone => '近7日无消费，暂无法预测。';

  @override
  String get aiUsageMonthCompare => '本月 vs 上月';

  @override
  String get aiUsageThisMonth => '本月';

  @override
  String get aiUsageLastMonthSame => '上月同期';

  @override
  String get aiUsageLastMonthTotal => '上月整月';

  @override
  String aiUsageMonthChange(String percent) {
    return '较上月同期 $percent%';
  }

  @override
  String get aiUsageNoData => '暂无用量数据';

  @override
  String get aiUsageLoadFailed => '用量加载失败，点击重试';

  @override
  String aiUsagePeriodEnd(String date) {
    return '额度周期至 $date';
  }

  @override
  String get aiUsageTotalCost => '区间消费';

  @override
  String get aiUsageTotalTokens => '区间 Token';

  @override
  String get aiChatDefaultModelHint => '对话默认模型';

  @override
  String get advancedSettings => '高级设置';

  @override
  String get authEmailHint => '请输入邮箱';

  @override
  String get authPasswordHint => '请输入密码';

  @override
  String get authConfirmPasswordHint => '请再次输入密码';

  @override
  String get authCodeHint => '请输入邮箱验证码';

  @override
  String get authEmailInvalid => '请输入有效的邮箱地址';

  @override
  String get authToRegister => '还没有账号？去注册';

  @override
  String get authToLogin => '已有账号？去登录';

  @override
  String get scenePickTitle => '场景一键优选';

  @override
  String get scenePickAction => '一键优选';

  @override
  String get sceneGeneral => '普通跨境';

  @override
  String get sceneOfficeSocial => '办公社交';

  @override
  String get sceneSmart => '智能分流';

  @override
  String get sceneGlobal => '全局代理';

  @override
  String get sceneGlobalActive => '全局模式：全部流量走所选节点，不分流';

  @override
  String get sceneStreaming => '流媒体';

  @override
  String get sceneSocial => '社交通讯';

  @override
  String get scenePickLoginHint => '登录后使用场景优选';

  @override
  String get scenePickNotVerified => '未验证';

  @override
  String get scenePickNoNode => '暂无可用节点';

  @override
  String get navHome => '首页';

  @override
  String get navConfig => '配置';

  @override
  String get navMine => '我的';

  @override
  String get navConnect => '联网';

  @override
  String get navApps => '应用';

  @override
  String get homeRouteScene => '场景';

  @override
  String get homeRouteConfig => '配置';

  @override
  String get homeRouteProxy => '代理';

  @override
  String get homeConnectivityTest => '连通性测试';

  @override
  String get homeConnectivityTesting => '测试中';

  @override
  String get homeConnectivityCancel => '取消';

  @override
  String get homeConnectivityStepNode => '节点连通与延迟';

  @override
  String get homeConnectivityStepOverseas => '境外域名可达';

  @override
  String homeConnectivityNodeOk(String name, String ms) {
    return '$name 连通，延迟 $ms ms';
  }

  @override
  String homeConnectivityNodeFail(String name, String reason) {
    return '$name 连通失败：$reason';
  }

  @override
  String homeConnectivityOverseasOk(String ms) {
    return '境外域名可达，延迟 $ms ms';
  }

  @override
  String homeConnectivityOverseasFail(String reason) {
    return '境外域名不可达：$reason';
  }

  @override
  String get homeConnectivityNoNode => '未选择节点，请先选择节点后再测试';

  @override
  String get homeConnectivityCancelled => '已取消测试';

  @override
  String get homeConnectivityReasonTimeout => '超时未响应，节点可能不可用';

  @override
  String get homeConnectivityReasonNotConnected => '未连接，请打开连接开关后重试';

  @override
  String get homeNotConnected => '未连接';

  @override
  String get homeConnected => '已连接';

  @override
  String get homeNoNodes => '暂无节点，请先同步订阅。';

  @override
  String get configSubscription => '订阅与配置';

  @override
  String get configRulesRouting => '规则与分流';

  @override
  String get configVpnTraffic => 'VPN流量统计';

  @override
  String get configTokenTraffic => 'Token流量统计';

  @override
  String get configAiModel => 'AI模型配置';

  @override
  String get mineOverallUsage => '整体用量统计';

  @override
  String get usageMoreQuery => '更多查询';

  @override
  String get usageLast5Days => '最近五天';

  @override
  String get usageRange30 => '最近30天';

  @override
  String get usageRangeCustom => '自定义范围';

  @override
  String get usageExportCsv => '导出 CSV（复制）';

  @override
  String get subscriptionRenew => '续购';

  @override
  String get subscriptionExhausted => 'VPN流量已耗尽';

  @override
  String get tokenExhausted => 'Token额度已耗尽';

  @override
  String get ruleTest => '测试规则';

  @override
  String get ruleTestHint => '输入域名，如 example.com';

  @override
  String get ruleTestNoMatch => '无新增规则命中，由配置规则决定。';

  @override
  String get startupNoPlan => '尚未开通套餐，选择套餐后继续。';

  @override
  String get startupExpired => '套餐已到期，续购后继续。';

  @override
  String get startupExhausted => '流量已耗尽，续购后继续。';

  @override
  String get overallUsageDesc => 'VPN 与 AI 合并总览：趋势与占比。';

  @override
  String get configCurrentSubscription => '当前订阅';

  @override
  String get configUpdateSubscription => '更新订阅';

  @override
  String get aiModelSetupMethods => '其他软件配置方法（点按复制）';

  @override
  String get aiDrawerHistory => '历史会话';

  @override
  String get aiChatSearchSessions => '搜索会话';

  @override
  String get aiChatStop => '停止';

  @override
  String get aiChatEditResend => '编辑重发';

  @override
  String get aiChatAttach => '附件';

  @override
  String get aiChatFileAttached => '已附文件';

  @override
  String get aiChatVoice => '语音输入';

  @override
  String get aiChatVoiceUnsupported => '当前设备不支持语音输入，请使用键盘语音或手动输入。';

  @override
  String get aiChatReadAloud => '朗读';

  @override
  String get aiChatTemporary => '临时对话';

  @override
  String get aiChatTemporaryDesc => '本次对话不保存到历史，也不使用跨会话记忆。';

  @override
  String get aiToolWebSearch => '联网搜索';

  @override
  String get aiToolImageGen => '图片生成';

  @override
  String get aiToolProcess => '工具过程';

  @override
  String get aiSetModelTrial => '模型试用';

  @override
  String get aiSetModelTrialDesc => '点击模型即自动配置对话窗口，参数带入、上下文保留，直接输入试用。';

  @override
  String get aiSetAssistants => '应用助手';

  @override
  String get aiSetTools => '工具调用';

  @override
  String get aiSetMemory => '记忆';

  @override
  String get aiSetData => '数据';

  @override
  String get aiSetAccess => '接入';

  @override
  String get aiSetAppearance => '外观';

  @override
  String get aiCustomInstruction => '自定义指令';

  @override
  String get aiCustomInstructionHint => '例如：回答简洁，先给结论';

  @override
  String get aiAssistantNew => '新建助手';

  @override
  String get aiAssistantName => '助手名称';

  @override
  String get aiAssistantDesc => '一句话说明';

  @override
  String get aiAssistantPrompt => '系统提示词';

  @override
  String get aiAssistantUse => '使用此助手';

  @override
  String get aiAssistantCurrent => '当前助手';

  @override
  String get aiAssistantNone => '不使用助手';

  @override
  String get aiAssistantDeleteConfirm => '确定删除这个助手吗？';

  @override
  String get aiToolWebSearchDesc => '回答前联网检索并引用来源，按次计费走 AI 额度。';

  @override
  String get aiToolImageUnderstanding => '图片理解';

  @override
  String get aiToolImageUnderstandingDesc => '在输入框添加图片，视觉模型直接看图回答。';

  @override
  String get aiToolFileParse => '文件解析';

  @override
  String get aiToolFileParseDesc => '在输入框添加文本文件，内容随消息发送给模型。';

  @override
  String get aiToolImageGenDesc => '输入描述生成图片，按张计费走 AI 额度。';

  @override
  String get aiToolVoiceDesc => '语音输入与朗读（设备系统能力）。';

  @override
  String get aiToolPerUse => '每次约';

  @override
  String get aiToolPerImage => '每张约';

  @override
  String get aiMemoryEnabled => '跨会话记忆';

  @override
  String get aiMemoryDesc => '开启后记忆条目会在每次对话时提供给模型；临时对话不使用。';

  @override
  String get aiMemoryAdd => '添加记忆';

  @override
  String get aiMemoryHint => '例如：我住在香港，偏好简洁回答';

  @override
  String get aiMemoryEmpty => '还没有记忆条目';

  @override
  String get aiMemoryClear => '清除全部记忆';

  @override
  String get aiMemoryClearConfirm => '确定清除全部记忆吗？';

  @override
  String get aiDataExport => '导出历史';

  @override
  String get aiDataExportDesc => '复制全部会话 JSON 到剪贴板，可保存为文件备份。';

  @override
  String get aiDataImport => '导入历史';

  @override
  String get aiDataImportDesc => '粘贴此前导出的 JSON，合并到本机历史。';

  @override
  String get aiDataImportHint => '粘贴导出的 JSON';

  @override
  String get aiDataImported => '已导入会话';

  @override
  String get aiDataImportFailed => '导入失败：内容不是有效的历史 JSON。';

  @override
  String get aiDataClear => '清除全部历史';

  @override
  String get aiDataClearConfirm => '确定清除全部会话历史吗？删除后无法恢复。';

  @override
  String get aiDataTokenStats => 'Token流量统计';

  @override
  String get aiAppearanceTheme => '深浅主题';

  @override
  String get aiAppearanceFontSize => '字体大小';

  @override
  String get aiAppearanceDensity => '消息密度';

  @override
  String get aiAppearanceDensityCompact => '紧凑';

  @override
  String get aiAppearanceDensityComfortable => '舒适';

  @override
  String get aiAppearanceCodeTheme => '代码主题';

  @override
  String get aiAppearanceCodeAuto => '跟随主题';

  @override
  String get aiAppearanceCodeDark => '深色代码';

  @override
  String get aiAppearanceCodeLight => '浅色代码';

  @override
  String get aiAppearanceLanguageDesc => '语言在系统设置中切换，全局生效。';

  @override
  String get aiChatImageGenerating => '正在生成图片…';

  @override
  String get aiChatImageConnectionFailed => '连不上面板（连接超时或失败）：请检查当前节点与路由规则后重试。';

  @override
  String get aiChatImageReceiveTimeout => '生成超时：图片可能已生成并扣费，请先到用量页确认，再决定是否重试。';

  @override
  String get aiChatWebSearching => '正在联网搜索…';

  @override
  String get aiSaved => '已保存';

  @override
  String get authInvalidCredentials => '账号或密码不正确';

  @override
  String get authRateLimited => '尝试次数过多，请稍后再试';

  @override
  String get authAccountBanned => '账号已被停用，请联系客服';

  @override
  String get authValidationFailed => '请检查邮箱与密码格式';

  @override
  String get authEmailExists => '该邮箱已注册，请直接登录';

  @override
  String get authServerError => '服务器异常，请稍后再试';

  @override
  String get authInsufficientBalance => '余额不足，请充值（最低 100 元）';

  @override
  String get planDiscontinued => '套餐已取消，全部按余额按量扣费';

  @override
  String get homeScenePick => '场景优选';

  @override
  String get homeRoutingRule => '路由规则';

  @override
  String get homeScenePickFailedKeepNode => '优选失败，已保留原节点';

  @override
  String get homeAllNodes => '全部节点';

  @override
  String get accountStatusActive => '余额充足，按量扣费中';

  @override
  String get accountStatusTrial => '免费试用中，充值后可用全部节点与 AI';

  @override
  String get accountStatusInsufficient => '余额不足，请充值（最低 100 元）';

  @override
  String get accountStatusBanned => '账号已被停用';

  @override
  String get mineAccount => '账号';

  @override
  String get mineBalanceRecharge => '余额充值';

  @override
  String get mineBilling => '账单';

  @override
  String get mineBillingDesc => '充值、扣费与邀请奖励记录';

  @override
  String get mineInvite => '邀请好友';

  @override
  String get mineHelp => '帮助';

  @override
  String get configVpnStats => 'VPN统计';

  @override
  String get configTokenStats => 'Token统计';

  @override
  String get configTestRule => '测试规则';

  @override
  String get aiDrawerImages => '图像';

  @override
  String get aiDrawerChats => '聊天';

  @override
  String get aiDrawerNew => '新建';

  @override
  String get aiDrawerSearch => '查询会话';

  @override
  String get aiRenameSession => '重命名';

  @override
  String get aiEmptyGreeting => '今天想聊点什么？';

  @override
  String get aiPlusMenu => '添加';

  @override
  String get aiClosedFeatured => '闭源精选';

  @override
  String get aiOpenFeatured => '开源精选';

  @override
  String get aiKeyManagement => '密钥管理';

  @override
  String get aiNewAppKey => '新建应用密钥';

  @override
  String get aiKeyList => '密钥清单';

  @override
  String get aiAppKey => '应用密钥';

  @override
  String get aiCopyRemark => '复制备注';

  @override
  String get settingsAppearance => '外观';

  @override
  String get settingsNotifications => '通知';

  @override
  String get settingsVoice => '语音';

  @override
  String get settingsAccountSecurity => '账户安全与登录';

  @override
  String get settingsStorage => '存储';

  @override
  String get settingsDataManagement => '数据管理';

  @override
  String get settingsAbout => '关于与隐私声明';

  @override
  String get nodeDetail => '节点详情';

  @override
  String get aiDrawerHome => '首页';
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get rule => '規則';

  @override
  String get rules => '規則';

  @override
  String get global => '全域';

  @override
  String get direct => '直連';

  @override
  String get dashboard => '儀錶盤';

  @override
  String get proxies => '代理';

  @override
  String get profile => '設定';

  @override
  String get profiles => '設定';

  @override
  String get tools => '工具';

  @override
  String get logs => '日誌';

  @override
  String get resources => '資源';

  @override
  String get trafficUsage => '流量統計';

  @override
  String get networkSpeed => '網絡速度';

  @override
  String get outboundMode => '出站模式';

  @override
  String get serviceStatus => '服務狀態';

  @override
  String get serviceRestricted => '存取受限';

  @override
  String get serviceAvailable => '可用';

  @override
  String get serviceUnavailable => '不可用';

  @override
  String get serviceFailed => '檢測失敗';

  @override
  String get serviceDisallowedIsp => '不允許的 ISP';

  @override
  String get serviceBlocked => '已被封禁';

  @override
  String get serviceUnsupportedRegion => '地區不支援';

  @override
  String get serviceOriginalsOnly => '僅限自製內容';

  @override
  String get serviceComingSoon => '即將上線';

  @override
  String get servicePending => '待檢測';

  @override
  String get serviceManage => '管理服務';

  @override
  String get serviceCheckAll => '全部檢測';

  @override
  String get upload => '上載';

  @override
  String get download => '下載';

  @override
  String get usedTraffic => '已用流量';

  @override
  String get totalTraffic => '總流量';

  @override
  String get expireTime => '到期時間';

  @override
  String get nullProfileDesc => '新增一個設定檔案後即可開始使用';

  @override
  String get settings => '設定';

  @override
  String get language => '語言';

  @override
  String get defaultText => '預設';

  @override
  String get more => '更多';

  @override
  String get other => '其他';

  @override
  String get about => '關於';

  @override
  String get en => '英語';

  @override
  String get es => '西班牙語';

  @override
  String get fr => '法語';

  @override
  String get ja => '日語';

  @override
  String get ko => '韓語';

  @override
  String get ru => '俄語';

  @override
  String get zhCN => '中文簡體';

  @override
  String get zhHant => '中文繁體';

  @override
  String get theme => '主題';

  @override
  String get extend => '擴充';

  @override
  String get runtimeConfig => '執行時設定';

  @override
  String get allowLan => '局域網代理';

  @override
  String get tun => '虛擬網卡';

  @override
  String get tunDesc => '虛擬網卡僅在管理員模式生效。';

  @override
  String get minimizeOnExit => '退出時最小化';

  @override
  String get autoLaunch => '自啟動';

  @override
  String get silentLaunch => '靜默啟動';

  @override
  String get autoRun => '啟動後自動連接';

  @override
  String get autoRunDesc => '啟動後自動連接會在開啟應用時啟動代理。';

  @override
  String get logcat => '日誌捕獲';

  @override
  String get logcatDesc => '關閉日誌捕獲會隱藏日誌入口。';

  @override
  String get autoCheckUpdate => '自動檢查更新';

  @override
  String get updateChannel => '更新渠道';

  @override
  String get updateChannelStable => '正式版';

  @override
  String get updateChannelPre => '預覽版';

  @override
  String get checkCertificate => '校驗 TLS 證書';

  @override
  String get checkCertificateDesc => '關閉證書校驗後，訂閱和備份可能遭中間人攻擊。';

  @override
  String get accessControl => '存取控制';

  @override
  String get edit => '編輯';

  @override
  String get confirm => '確定';

  @override
  String get update => '更新';

  @override
  String get add => '新增';

  @override
  String get save => '儲存';

  @override
  String get delete => '刪除';

  @override
  String get seconds => '秒';

  @override
  String get qrcode => '二維碼';

  @override
  String get qrcodeDesc => '掃描二維碼獲取設定檔案';

  @override
  String get url => 'URL';

  @override
  String get link => '連結';

  @override
  String get file => '檔案';

  @override
  String get name => '名稱';

  @override
  String get profileNameNullValidationDesc => '請輸入設定名稱';

  @override
  String get rename => '重命名';

  @override
  String get profileUrlNullValidationDesc => '請輸入設定URL';

  @override
  String get profileUrlInvalidValidationDesc => '請輸入有效設定URL';

  @override
  String get autoUpdate => '自動更新';

  @override
  String get autoUpdateInterval => '自動更新間隔';

  @override
  String get profileAutoUpdateIntervalNullValidationDesc => '請輸入自動更新間隔時間';

  @override
  String get profileAutoUpdateIntervalInvalidValidationDesc => '請輸入有效間隔時間格式';

  @override
  String get themeMode => '主題模式';

  @override
  String get themeColor => '主題色彩';

  @override
  String get preview => '預覽';

  @override
  String get auto => '自動';

  @override
  String get light => '淺色';

  @override
  String get dark => '深色';

  @override
  String get importFromLink => '從連結匯入';

  @override
  String get sendFromPhone => '從手機傳送';

  @override
  String get sendFromPhoneTip => '用手機相機掃描二維碼，在開啟的頁面裡貼上連結。兩臺裝置需要連在同一個網絡。';

  @override
  String get sendFromPhoneNoNetwork => '這臺裝置沒有連接局域網';

  @override
  String get sendFromPhonePermissionDenied =>
      '從手機接收連結需要「附近的裝置」權限，BestHubs 才能存取局域網。請在應用設定中開啟。';

  @override
  String get sendFromPhonePageTitle => '把連結傳送到 BestHubs';

  @override
  String get sendFromPhonePageHint => '訂閱連結或代理分享連結';

  @override
  String get send => '傳送';

  @override
  String get sendFromPhonePageSent => '已傳送，請在另一臺裝置上確認匯入。';

  @override
  String get sendFromPhoneConfirmTitle => '匯入手機發來的連結？';

  @override
  String get shareQrcodeTip => '在另一臺裝置上用 BestHubs 掃碼即可匯入此設定。';

  @override
  String get qrcodeTooLongTip => '連結過長，無法生成二維碼，請改用「複製連結」。';

  @override
  String get submit => '提交';

  @override
  String createProfileFromUrlTip(Object url) {
    return '是否要通過 $url 建立設定？';
  }

  @override
  String get create => '建立';

  @override
  String get pleaseUploadValidQrcode => '請上載有效的二維碼';

  @override
  String get blacklistMode => '黑名單模式';

  @override
  String get whitelistMode => '白名單模式';

  @override
  String get selectAll => '全選';

  @override
  String get cancelSelectAll => '取消全選';

  @override
  String get appAccessControl => '應用存取控制';

  @override
  String get accessControlAllowDesc => '只允許選中應用進入VPN';

  @override
  String get accessControlNotAllowDesc => '選中應用將會被排除在VPN之外';

  @override
  String get accessControlDisabledDesc => '應用存取控制已關閉';

  @override
  String accessControlSelectedCount(num count) {
    return '已選 $count';
  }

  @override
  String get port => '連接埠';

  @override
  String get logLevel => '日誌等級';

  @override
  String get show => '顯示';

  @override
  String get exit => '退出';

  @override
  String get systemProxy => '系統代理';

  @override
  String get safeMode => '安全模式';

  @override
  String safeModeAppTitle(Object appName) {
    return '$appName（安全模式）';
  }

  @override
  String get project => '項目';

  @override
  String get core => '內核';

  @override
  String get tabAnimation => '選項卡動畫';

  @override
  String get desc => '基於ClashMeta的多平臺代理客戶端，簡單易用，開源無廣告。';

  @override
  String get startVpn => '正在啟動VPN…';

  @override
  String get stopVpn => '正在停止VPN…';

  @override
  String get localNetworkDeniedTip => '本地網絡權限被拒絕：已改用 gvisor 棧，局域網無法存取。';

  @override
  String get compatible => '兼容模式';

  @override
  String get notSelectedTip => '當前代理組無法選中';

  @override
  String get changeProxyFailedTip => '切換代理失敗，已恢復上一次的選擇';

  @override
  String changeProxyFailedNotMember(Object proxy, Object group) {
    return '節點「$proxy」不在「$group」組內，未切換，已恢復上一次的選擇。請同步訂閱或換一個節點。';
  }

  @override
  String changeProxyFailedGroupMissing(Object group) {
    return '「$group」組已不存在，未切換，已恢復上一次的選擇。請同步訂閱後重試。';
  }

  @override
  String changeProxyFailedWithReason(Object reason) {
    return '切換代理失敗（$reason），已恢復上一次的選擇';
  }

  @override
  String get databaseWriteFailedTip => '儲存更改失敗，已回滾';

  @override
  String get tip => '提示';

  @override
  String get account => '賬戶';

  @override
  String get backup => '備份';

  @override
  String get backupSuccess => '備份成功';

  @override
  String get noInfo => '暫無資訊';

  @override
  String get pleaseBindWebDAV => '請綁定WebDAV';

  @override
  String get bind => '綁定';

  @override
  String get connectivity => '連通性：';

  @override
  String get webDAVConfiguration => 'WebDAV設定';

  @override
  String get address => '地址';

  @override
  String get addressTip => '請輸入有效的WebDAV地址';

  @override
  String get password => '密碼';

  @override
  String get authentication => '認證';

  @override
  String get authenticationSystemProxyDesc => '認證啟用時，系統代理不生效。';

  @override
  String get checkUpdate => '檢查更新';

  @override
  String get discoverNewVersion => '發現新版本';

  @override
  String get checkUpdateError => '當前應用已經是最新版了';

  @override
  String get goDownload => '前往下載';

  @override
  String get unknown => '未知';

  @override
  String get country => '區域';

  @override
  String get search => '搜尋';

  @override
  String get allowBypass => '允許應用繞過VPN';

  @override
  String get externalController => '外部控制器';

  @override
  String get externalControllerDesc => '外部控制器監聽 9090 連接埠。';

  @override
  String get externalControllerSecret => '外部控制器密鑰';

  @override
  String get ipv6Desc => '開啟 IPv6 後才會接收 IPv6 流量。';

  @override
  String get app => '應用';

  @override
  String get general => '常規';

  @override
  String get startupAndBackground => '啟動與背景';

  @override
  String get logsAndDiagnostics => '日誌與診斷';

  @override
  String get userAgent => '用戶代理';

  @override
  String get unifiedDelay => '統一延遲';

  @override
  String get tcpConcurrent => 'TCP並發';

  @override
  String get geodataLoader => 'Geo低記憶體模式';

  @override
  String get requests => '請求';

  @override
  String get recentRequests => '最近請求';

  @override
  String get alwaysFindProcess => '始終尋找程序';

  @override
  String get init => '初始化';

  @override
  String get infiniteTime => '長期有效';

  @override
  String get connections => '連接';

  @override
  String get liveConnections => '實時連接';

  @override
  String get speed => '速度';

  @override
  String get closeActiveConnections => '關閉全部活動連接';

  @override
  String closeActiveConnectionsTip(int count) {
    return '關閉全部 $count 條活動連接？正在使用它們的應用會自行重新連接，進行中的下載或通話可能中斷。';
  }

  @override
  String get connectionsAll => '全部';

  @override
  String get connectionsActive => '活動';

  @override
  String get connectionsFailed => '失敗';

  @override
  String get connectionsDecrypted => '已解密';

  @override
  String get connectionRuleGlobal => '全域模式';

  @override
  String get connectionRuleNone => '未經規則';

  @override
  String get failureRefused => '連接被拒絕';

  @override
  String get failureUnreachable => '不可達';

  @override
  String get failureDns => 'DNS 解析失敗';

  @override
  String get dnsNoSuchDomain => '域名不存在';

  @override
  String get dnsServerFailure => '上遊出錯';

  @override
  String get dnsRefused => '上遊拒絕了查詢';

  @override
  String get dnsTimedOut => '查詢逾時';

  @override
  String get dnsBlockedByRule => '被規則攔截';

  @override
  String get failureHandshake => '握手失敗';

  @override
  String get failureOther => '其他錯誤';

  @override
  String get connectionClosed => '已關閉';

  @override
  String get timeline => '時間線';

  @override
  String get connectionInfo => '資訊';

  @override
  String get decryption => '解密';

  @override
  String connectionRuleIndex(Object number) {
    return '第 $number 條';
  }

  @override
  String get handshake => '握手';

  @override
  String get now => '現在';

  @override
  String get mitmCertificateRefused => '客戶端拒絕了證書';

  @override
  String get connectionEndLocal => '本地關閉';

  @override
  String get connectionEndRemote => '對端關閉';

  @override
  String get connectionEndFinished => '已結束';

  @override
  String get connectionEndReset => '被重設';

  @override
  String get connectionEndCore => '被核心關閉';

  @override
  String get fakeIpMapping => 'fake-ip 映射';

  @override
  String get dnsFromHosts => '來自 hosts';

  @override
  String get condition => '條件';

  @override
  String get addCondition => '新增條件';

  @override
  String get conditionField => '字段';

  @override
  String get conditionContains => '包含';

  @override
  String get conditionEquals => '等於';

  @override
  String get conditionTip =>
      '同一字段的條件滿足其一即可，不同字段的都要滿足。搜尋框裡也能這樣寫：host:github.com -app:slack';

  @override
  String get conditionNotContains => '不包含';

  @override
  String get conditionNotEquals => '不等於';

  @override
  String get editCondition => '編輯條件';

  @override
  String conditionValuesIn(String field) {
    return '當前連接裡的$field';
  }

  @override
  String conditionShows(String count) {
    return '將篩出 $count 條連接';
  }

  @override
  String get conditionRows => '同一行滿足其一，各行都要滿足';

  @override
  String get clearAll => '清除全部';

  @override
  String get conditionOr => '或';

  @override
  String get selectConnection => '選擇一條連接';

  @override
  String get selectConnectionHint => '這裡會顯示它的時間線、HTTP 請求和連接資訊';

  @override
  String get selectDnsQuery => '選擇一次查詢';

  @override
  String get selectDnsQueryHint => '這裡會顯示它的應答、上遊，以及相關的連接';

  @override
  String get relatedConnections => '相關的連接';

  @override
  String get upstream => '上遊';

  @override
  String get dnsQueryFields => '查詢';

  @override
  String dnsQueryAskedBy(String initiator) {
    return '$initiator發起';
  }

  @override
  String get dnsConditionTip => '同一字段的條件滿足其一即可，不同字段的都要滿足。';

  @override
  String dnsConditionValuesIn(String field) {
    return '當前查詢裡的$field';
  }

  @override
  String dnsConditionShows(String count) {
    return '將篩出 $count 次查詢';
  }

  @override
  String get connectionPath => '鏈路';

  @override
  String get processPath => '程序路徑';

  @override
  String get proxyNode => '節點';

  @override
  String get closingTime => '關閉時間';

  @override
  String processUid(int uid) {
    return 'UID $uid';
  }

  @override
  String get onlyThisApp => '只看此應用';

  @override
  String get onlyThisDomain => '只看此域名';

  @override
  String get hideThisHost => '隱藏此主機';

  @override
  String get copySummary => '複製摘要';

  @override
  String get copyDomain => '複製域名';

  @override
  String get copyAnswers => '複製應答';

  @override
  String get viewHttp => '檢視 HTTP';

  @override
  String get inbound => '入站';

  @override
  String get intranetIP => '內網 IP';

  @override
  String get view => '檢視';

  @override
  String get cut => '剪下';

  @override
  String get copy => '複製';

  @override
  String get clipboardWriteFailed => '無法複製到剪貼板，所選內容可能過大';

  @override
  String get paste => '貼上';

  @override
  String get testUrl => '測速連結';

  @override
  String get delayTestTimeout => '延遲測試逾時';

  @override
  String get sync => '同步';

  @override
  String get exclude => '從最近工作中隱藏';

  @override
  String get compact => '緊湊';

  @override
  String get tab => '標籤頁';

  @override
  String get list => '清單';

  @override
  String get delay => '延遲';

  @override
  String get style => '風格';

  @override
  String get size => '尺寸';

  @override
  String get sort => '排序';

  @override
  String get columns => '列數';

  @override
  String get proxyGroup => '策略群組';

  @override
  String get go => '前往';

  @override
  String get externalLink => '外部連結';

  @override
  String get otherContributors => '其他貢獻者';

  @override
  String get appIconDesign => '應用圖示設計';

  @override
  String get autoCloseConnections => '自動關閉連接';

  @override
  String get onlyStatisticsProxy => '僅統計代理流量';

  @override
  String get showNotificationStopAction => '通知欄顯示停止按鈕';

  @override
  String get pureBlackMode => '純黑模式';

  @override
  String get sidebar => '側邊欄';

  @override
  String get backgroundBlur => '背景模糊';

  @override
  String get liquidGlass => '液態玻璃';

  @override
  String get keepAliveIntervalDesc => 'TCP保持活動間隔';

  @override
  String get entries => '個條目';

  @override
  String get local => '本地';

  @override
  String get remote => '遠程';

  @override
  String get mode => '模式';

  @override
  String get time => '時間';

  @override
  String get source => '來源';

  @override
  String get action => '操作';

  @override
  String get intelligentSelected => '智能選擇';

  @override
  String get clipboardImport => '剪貼板匯入';

  @override
  String get clipboardNoPackageNames => '剪貼板中沒有有效的包名';

  @override
  String get clipboardExport => '匯出剪貼板';

  @override
  String get layout => '版面';

  @override
  String get tight => '緊湊';

  @override
  String get standard => '標準';

  @override
  String get ultra => '極致';

  @override
  String get loose => '寬鬆';

  @override
  String get profilesSort => '設定排序';

  @override
  String get start => '啟動';

  @override
  String get runTime => '執行時長';

  @override
  String get stop => '暫停';

  @override
  String get key => '鍵';

  @override
  String get value => '值';

  @override
  String get options => '選項';

  @override
  String get enabled => '已開啟';

  @override
  String get disabled => '已關閉';

  @override
  String get loopback => 'UWP 迴環解鎖';

  @override
  String get providers => '外部資源';

  @override
  String get proxyProviders => '代理集';

  @override
  String get ruleProviders => '規則集';

  @override
  String get providerUrlTip => '僅支援遠程資源';

  @override
  String get ruleSetEmptyTip => '規則集中沒有可用的條目';

  @override
  String get ruleSetMixedTip => '規則集同時包含域名和 IP 段，無法判斷類型';

  @override
  String get ruleSetInvalidTip => '無法讀取該 mrs 檔案';

  @override
  String get subscriptionInfo => '訂閱資訊';

  @override
  String get server => '伺服器';

  @override
  String get ntpInterval => '同步間隔（分鐘）';

  @override
  String get dialerProxy => '撥號代理';

  @override
  String get writeToSystem => '寫入系統';

  @override
  String get writeToSystemDesc => '寫入系統在 Android 上不生效。';

  @override
  String get sniffer => '域名嗅探';

  @override
  String get overrideDestination => '覆蓋目標地址';

  @override
  String get forceDnsMapping => '強制DNS映射';

  @override
  String get parsePureIp => '解析純IP';

  @override
  String get forceDomain => '強制嗅探域名';

  @override
  String get forceDomainDesc => '強制嗅探域名中的域名同樣會被嗅探，其餘已有域名的連接不嗅探。';

  @override
  String get skipDomain => '跳過域名';

  @override
  String get skipSrcAddress => '跳過來源地址';

  @override
  String get skipDstAddress => '跳過目標地址';

  @override
  String get sniffProtocols => '協定';

  @override
  String get ports => '連接埠';

  @override
  String get overrideEntries => '覆寫項';

  @override
  String get addOverrideEntry => '新增覆寫項';

  @override
  String get dnsOverrideDesc => '新增的項覆寫 URL 和檔案設定的 DNS。';

  @override
  String get settingEntries => '設定項';

  @override
  String get addSettingEntry => '新增設定項';

  @override
  String get profileSettingsDesc => '僅作用於當前設定，未新增的項使用預設值。';

  @override
  String get healthCheck => '健康檢查';

  @override
  String get discardChanges => '是否放棄更改？';

  @override
  String get quickEdit => '快速編輯';

  @override
  String get status => '狀態';

  @override
  String get statusDesc => '關閉 DNS 後將使用系統 DNS。';

  @override
  String get respectRules => '遵守規則';

  @override
  String get respectRulesDesc => '遵守規則需設定 Proxy Server Nameserver。';

  @override
  String get dnsMode => 'DNS模式';

  @override
  String get fakeipRange => 'Fake-IP範圍';

  @override
  String get fakeipFilter => 'Fake-IP過濾';

  @override
  String get useHosts => '使用Hosts';

  @override
  String get useSystemHosts => '使用系統Hosts';

  @override
  String get fallbackFilter => 'Fallback過濾';

  @override
  String get domain => '域名';

  @override
  String get listenRoutingMark => '監聽路由標記';

  @override
  String get listenRoutingMarkDesc => '監聽路由標記僅在 Linux 生效。';

  @override
  String get ipv6Timeout => 'IPv6逾時（毫秒）';

  @override
  String get cacheAlgorithm => '快取算法';

  @override
  String get cacheMaxSize => '快取大小';

  @override
  String get fakeipRange6 => 'Fake-IP範圍（IPv6）';

  @override
  String get fakeipFilterMode => 'Fake-IP過濾模式';

  @override
  String get fakeipTtl => 'Fake-IP TTL';

  @override
  String get reset => '重設';

  @override
  String get actionView => '顯示/隱藏';

  @override
  String get actionStart => '啟動/停止';

  @override
  String get actionMode => '切換模式';

  @override
  String get actionProxy => '系統代理';

  @override
  String get actionTun => '虛擬網卡';

  @override
  String get actionRuleMode => '規則模式';

  @override
  String get actionGlobalMode => '全域模式';

  @override
  String get actionDirectMode => '直連模式';

  @override
  String get actionDelayTest => '測試全部延遲';

  @override
  String get actionUpdateProfiles => '更新全部設定';

  @override
  String get disclaimer => '免責聲明';

  @override
  String get disclaimerDesc =>
      '在使用 BestHubs（以下簡稱「本軟件」）前，請仔細閱讀並充分理解本聲明。點擊「同意」表示你已閱讀並理解以下內容；如不想繼續，可點擊「退出」。';

  @override
  String get disclaimerSoftwareTitle => '軟件性質';

  @override
  String get disclaimerSoftwareContent =>
      '本軟件是基於 Clash.Meta（mihomo）內核的開源網絡代理客戶端，僅提供設定管理、規則分流與流量轉發等本地工具功能。';

  @override
  String get disclaimerNoServiceStatement =>
      '本軟件自身不提供任何代理伺服器、節點、訂閱、機場或網絡接入服務，也不與任何此類服務的提供者存在合作、代理或擔保關係。';

  @override
  String get disclaimerUsageTitle => '使用說明';

  @override
  String get disclaimerUsageContent =>
      '任何人基於本軟件開展的商業活動，包括付費分發、捆綁銷售或作為商業服務的組成部分，均與本軟件的開發者無關，開發者不為其提供背書、支援或擔保。\n\n你須自行遵守所在國家或地區的法律法規，因違法使用本軟件產生的後果由你自行承擔。';

  @override
  String get disclaimerResponsibilityTitle => '用戶責任';

  @override
  String get disclaimerResponsibilityContent =>
      '你應自行確認使用本軟件在你所在國家或地區是合法的，並對使用本軟件的全部行為及其後果獨立承擔法律責任。\n\n你匯入的訂閱、節點與設定由你自行選擇和判斷，其來源是否合法、內容是否安全、服務是否穩定，均由你與相關提供者自行負責。';

  @override
  String get disclaimerThirdPartyTitle => '第三方內容';

  @override
  String get disclaimerThirdPartyContent =>
      '訂閱連結、設定檔案、規則集、指令碼、外部資源及外部連結均由第三方提供，開發者無法也不會對其合法性、準確性、安全性和可用性進行審查或擔保。\n\n因使用第三方內容導致的數據泄露、財產損失、賬戶封禁或其他任何損失，由你與第三方自行解決，開發者不承擔任何責任。';

  @override
  String get disclaimerWarrantyTitle => '無擔保聲明';

  @override
  String get disclaimerWarrantyContent =>
      '本軟件按「現狀」和「可用」的原則提供，不附帶任何明示或默示的擔保，包括但不限於適銷性、特定用途適用性、不侵權以及持續可用、無錯誤、無安全漏洞的擔保。\n\n開發者不保證本軟件能滿足你的需求，也不保證本軟件的執行不會中斷或不會出現錯誤。';

  @override
  String get disclaimerLiabilityTitle => '責任限制';

  @override
  String get disclaimerLiabilityContent =>
      '在適用法律允許的最大範圍內，開發者及所有貢獻者均不對因使用或無法使用本軟件而產生的任何直接、間接、偶然、特殊、懲罰性或後果性損害承擔責任，包括但不限於數據丟失、裝置損壞、網絡異常、業務中斷、利潤損失或因此引起的任何法律糾紛，即使已被告知發生此類損害的可能性。';

  @override
  String get disclaimerPrivacyTitle => '數據收集與私隱';

  @override
  String get disclaimerPrivacyContent =>
      '本軟件不會收集或上載你的訂閱地址、節點資訊、設定內容、存取的網站、連接記錄、流量內容和日誌，這些數據僅儲存在你的裝置本地，開發者無法獲取。\n\n本軟件只會在你使用相應功能時存取外部網絡，例如更新訂閱時存取你提供的訂閱地址、檢查更新時存取 GitHub。\n\n本軟件在所有平臺上均未集成任何數據統計或當機上報服務。';

  @override
  String get disclaimerLicenseTitle => '開源授權';

  @override
  String get disclaimerLicenseContent =>
      '本軟件以 GPL-3.0 協定開源，你可以依該協定執行、研究、修改和分發本軟件；分發本軟件或其修改版本時，須同樣以 GPL-3.0 協定提供源程式碼並保留原有的版權聲明。\n\n本軟件包含的第三方組件（包括 Clash.Meta 內核）分別遵循其各自的開源授權。基於本軟件修改或分發的版本所產生的任何問題，與原作者無關。';

  @override
  String get disclaimerChangesTitle => '聲明變更';

  @override
  String get disclaimerChangesContent => '本聲明可能隨版本更新而修訂，以每個版本附帶的內容為準。';

  @override
  String get disclaimerAcceptTitle => '與開源授權的關係';

  @override
  String get disclaimerAcceptContent =>
      '本聲明是對軟件性質、風險與責任的說明，不是 GPL-3.0 之外的附加條款，也不限制該協定授予你的執行、複製、修改和分發等任何權利；兩者不一致時，以 GPL-3.0 為準。';

  @override
  String get disclaimerRestateTitle => '複述聲明';

  @override
  String get disclaimerRestateTip => '為確認你已知悉，請在下方輸入框中完整複述以下聲明：';

  @override
  String get disclaimerRestateHint => '在此輸入上述聲明';

  @override
  String get disclaimerRestateMismatch => '與聲明內容不一致';

  @override
  String get disclaimerAcknowledgeTitle => '確認聲明';

  @override
  String get disclaimerAcknowledgeTip => '為確認你已知悉，請閱讀以下聲明並勾選下方選項：';

  @override
  String get disclaimerAcknowledgeLabel => '我已閱讀並理解此聲明';

  @override
  String get agree => '同意';

  @override
  String get hotkeyManagement => '快速鍵管理';

  @override
  String get hotkeyDesc => '全域快速鍵在視窗隱藏時依然生效，點擊操作即可錄製組合鍵。';

  @override
  String get hotkeyNotSet => '未設定';

  @override
  String get pressKeyboard => '請按下組合鍵';

  @override
  String hotkeyNeedsModifier(Object modifiers) {
    return '至少包含 $modifiers 中的一個';
  }

  @override
  String hotkeyConflictWith(Object action) {
    return '已被「$action」使用，儲存後將移到這裡';
  }

  @override
  String get hotkeyUnavailable => '未能註冊，可能已被其他應用佔用';

  @override
  String get remove => '移除';

  @override
  String get noNetwork => '無網絡';

  @override
  String get exportLogs => '匯出日誌';

  @override
  String get exportSuccess => '匯出成功';

  @override
  String get iconStyle => '圖示樣式';

  @override
  String get iconStyleFilled => '色塊';

  @override
  String get iconStylePlain => '純圖示';

  @override
  String get iconStyleHidden => '隱藏';

  @override
  String get filter => '篩選';

  @override
  String get hideTimeoutProxies => '隱藏逾時代理';

  @override
  String get stackMode => '棧模式';

  @override
  String get network => '網絡';

  @override
  String get bypassDomain => '排除域名';

  @override
  String get pacMode => 'PAC 模式';

  @override
  String get pacScript => 'PAC 指令碼';

  @override
  String get bypassDomainDesc => '排除域名僅在系統代理啟用時生效。';

  @override
  String get bypassLocalWindowsOnly => '僅 Windows：不帶點的內網主機名';

  @override
  String get resetTip => '確定要重設嗎？';

  @override
  String get icon => '圖示';

  @override
  String get noData => '暫無數據';

  @override
  String get fontFamily => '字型';

  @override
  String get installedFonts => '已安裝字型';

  @override
  String get toggle => '切換';

  @override
  String get system => '系統';

  @override
  String get routeAddress => '路由地址';

  @override
  String get interfaceNameMode => '出站網卡';

  @override
  String get interfaceNameModeClear => '清空';

  @override
  String get interfaceNameModeFollow => '跟隨設定';

  @override
  String get interfaceNameModeCustom => '自訂';

  @override
  String get interfaceName => '網卡名稱';

  @override
  String get copyEnvVar => '複製環境變數';

  @override
  String get memoryInfo => '記憶體資訊';

  @override
  String get total => '總計';

  @override
  String get releaseMemory => '釋放記憶體';

  @override
  String get memoryCoreHeapInuse => '堆記憶體使用中';

  @override
  String get memoryCoreHeapIdle => '堆記憶體空閒';

  @override
  String get memoryCoreStack => '協程棧';

  @override
  String get memoryCoreRuntime => '執行時開銷';

  @override
  String get memoryCoreNotRunning => '內核未執行';

  @override
  String get memoryAppResident => '常駐記憶體';

  @override
  String get memoryAppShared => '應用及共享';

  @override
  String get memoryEstimateDesc => '基於程序常駐記憶體估算，可能與系統顯示的數值不同。';

  @override
  String get memoryEstimateSharedDesc =>
      '內核與應用執行在同一程序，內核部分按執行時統計估算，其餘計入應用及共享記憶體。';

  @override
  String get memoryReleased => '記憶體已釋放';

  @override
  String memoryReleasedSize(Object size) {
    return '已釋放 $size';
  }

  @override
  String get releaseMemoryFailed => '釋放記憶體失敗';

  @override
  String get dialog => '對話框';

  @override
  String get cancel => '取消';

  @override
  String get fileIsUpdate => '檔案有修改，是否儲存修改';

  @override
  String get profileHasUpdate => '設定檔案已經修改，是否關閉自動更新？';

  @override
  String get hasCacheChange => '是否快取修改';

  @override
  String get copySuccess => '複製成功';

  @override
  String get copyLink => '複製連結';

  @override
  String get exportFile => '匯出檔案';

  @override
  String get cacheCorrupt => '快取已損壞，是否清空？';

  @override
  String get detectionTip => '依賴第三方api，僅供參考';

  @override
  String get listen => '監聽';

  @override
  String get undo => '撤銷';

  @override
  String get redo => '重做';

  @override
  String get lineWrap => '自動換行';

  @override
  String get none => '無';

  @override
  String get advancedConfig => '進階設定';

  @override
  String get addRule => '新增規則';

  @override
  String get content => '內容';

  @override
  String get ruleTarget => '規則目標';

  @override
  String get exitDefault => '預設';

  @override
  String get customExit => '自訂出口';

  @override
  String get inputExitName => '輸入出口名稱';

  @override
  String get scriptFailed => '指令碼執行失敗';

  @override
  String get sourceIp => '源IP';

  @override
  String get noResolve => '不解析IP';

  @override
  String get saveChanges => '是否儲存更改？';

  @override
  String get applyNow => '立即應用';

  @override
  String get applied => '已應用';

  @override
  String get cannotSave => '無法儲存';

  @override
  String get navigationBarStyle => '底欄';

  @override
  String get floating => '懸浮';

  @override
  String get docked => '固定';

  @override
  String get slide => '滑動';

  @override
  String get fade => '淡入';

  @override
  String get pureBlack => '純黑';

  @override
  String get customColor => '自訂顏色';

  @override
  String get colorStyle => '配色風格';

  @override
  String get grid => '網格';

  @override
  String get spectrum => '光譜';

  @override
  String get sliders => '滑塊';

  @override
  String get hue => '色相';

  @override
  String get saturation => '飽和度';

  @override
  String get brightness => '亮度';

  @override
  String get hex => '十六進制';

  @override
  String get monochromeScheme => '單色';

  @override
  String get vividStyle => '鮮明';

  @override
  String get tintedStyle => '氛圍';

  @override
  String get softStyle => '柔和';

  @override
  String get developerMode => '開發者模式';

  @override
  String get developerModeEnableTip => '開發者模式已啟用。';

  @override
  String get messageTest => '訊息測試';

  @override
  String get messageTestTip => '這是一條訊息。';

  @override
  String get crashTest => '當機測試';

  @override
  String get crashDetected => '檢測到當機';

  @override
  String crashDetectedTip(Object name) {
    return '應用連續兩次未能完成啟動。為打斷當機循環，已取消選中設定 $name，並跳過本次自動設定，你可以隨時重新選中它。';
  }

  @override
  String get launchInterrupted => '啟動未完成';

  @override
  String get launchInterruptedTip => '應用上次在啟動過程中意外退出。已跳過本次自動設定，你可以手動啟動重試。';

  @override
  String get clearData => '清除數據';

  @override
  String get textScale => '文字縮放';

  @override
  String get textScalePreview => '應用內的文字將以這個大小顯示';

  @override
  String get followSystem => '跟隨系統';

  @override
  String get internet => '互聯網';

  @override
  String get systemApp => '系統應用';

  @override
  String get noNetworkApp => '無網絡應用';

  @override
  String get restoreStrategy => '恢復策略';

  @override
  String get restoreStrategyOverride => '覆蓋';

  @override
  String get restoreStrategyCompatible => '兼容';

  @override
  String get logsTest => '日誌測試';

  @override
  String emptyTip(Object label) {
    return '$label不能為空';
  }

  @override
  String urlTip(Object label) {
    return '$label必須為URL';
  }

  @override
  String get invalidLinkTip => '不是有效的訂閱連結或代理分享連結';

  @override
  String numberTip(Object label) {
    return '$label必須為數字';
  }

  @override
  String numberRangeTip(Object label, Object min, Object max) {
    return '$label必須在 $min 到 $max 之間';
  }

  @override
  String get interval => '間隔';

  @override
  String existsTip(Object label) {
    return '$label當前已存在';
  }

  @override
  String maxLengthTip(Object label, Object max) {
    return '$label最多$max個字元';
  }

  @override
  String get singleImport => '單條匯入';

  @override
  String get batchImport => '批量匯入';

  @override
  String get batchUrlInputTip => '每行一個URL';

  @override
  String get batchLinkInputTip => '每行一個連結';

  @override
  String batchPreviewTip(Object count, Object skipped) {
    return '將新增 $count 項，跳過 $skipped 項已存在';
  }

  @override
  String lineIssueTip(Object line, Object message) {
    return '第 $line 行：$message';
  }

  @override
  String singleValueTip(Object label) {
    return '$label只能是一項';
  }

  @override
  String deleteTip(Object label) {
    return '確定刪除當前$label嗎？';
  }

  @override
  String deleteMultipTip(Object label) {
    return '確定刪除選中的$label嗎？';
  }

  @override
  String nullTip(Object label) {
    return '暫無$label';
  }

  @override
  String get script => '指令碼';

  @override
  String get color => '顏色';

  @override
  String get unnamed => '未命名';

  @override
  String get pleaseEnterScriptName => '請輸入指令碼名稱';

  @override
  String get mixedPort => '混合連接埠';

  @override
  String get socksPort => 'Socks連接埠';

  @override
  String get redirPort => 'Redir連接埠';

  @override
  String get tproxyPort => 'Tproxy連接埠';

  @override
  String portTip(Object label) {
    return '$label 必須在 1024 到 49151 之間';
  }

  @override
  String get portConflictTip => '請輸入不同的連接埠';

  @override
  String get import => '匯入';

  @override
  String get importFile => '通過檔案匯入';

  @override
  String get importUrl => '通過URL匯入';

  @override
  String get startFromScratch => '從零開始';

  @override
  String details(Object label) {
    return '$label詳情';
  }

  @override
  String get creationTime => '建立時間';

  @override
  String get process => '程序';

  @override
  String get host => '主機';

  @override
  String get destination => '目標地址';

  @override
  String get destinationGeoIP => '目標地理定位';

  @override
  String get destinationIPASN => '目標IP ASN';

  @override
  String get specialProxy => '特殊代理';

  @override
  String get specialRules => '特殊規則';

  @override
  String get remoteDestination => '遠程目標';

  @override
  String get networkType => '網絡類型';

  @override
  String get proxyChains => '代理鏈';

  @override
  String get log => '日誌';

  @override
  String get connection => '連接';

  @override
  String get request => '請求';

  @override
  String get connected => '已連接';

  @override
  String get disconnected => '已斷開';

  @override
  String get connecting => '連接中…';

  @override
  String get restartCoreTip => '您確定要重啟核心嗎？';

  @override
  String get forceRestartCoreTip => '您確定要強制重啟核心嗎？';

  @override
  String get dnsHijacking => 'DNS劫持';

  @override
  String get coreStatus => '核心狀態';

  @override
  String get appendSystemDns => '追加系統DNS';

  @override
  String get editRule => '編輯規則';

  @override
  String get addedRules => '附加規則';

  @override
  String get addedRulesAfterScript => '在指令碼之後插入，排在設定規則前面';

  @override
  String get controlGlobalAddedRules => '控制全域附加規則';

  @override
  String get quickActions => '快捷操作';

  @override
  String get rulePresetBlockQuic => '屏蔽 QUIC';

  @override
  String get rulePresetBlockStun => '屏蔽 STUN';

  @override
  String get rulePresetBlockDot => '屏蔽 DNS over TLS';

  @override
  String get rulePresetBlockLoopback => '防止代理迴環';

  @override
  String get rulePresetSystemServicesDirect => 'Apple 與 Microsoft 直連';

  @override
  String get rulePresetBittorrentDirect => 'BT 下載直連';

  @override
  String get rulePresetLanDirect => '局域網直連';

  @override
  String get extendScript => '擴充指令碼';

  @override
  String get goToConfigureScript => '前往設定指令碼';

  @override
  String get goToConfigureAddedRules => '前往設定附加規則';

  @override
  String get editGlobalRules => '編輯全域規則';

  @override
  String get confirmForceCrashCore => '確定要強制當機核心？';

  @override
  String get confirmClearAllData => '確定要清除所有數據？';

  @override
  String get loading => '加載中…';

  @override
  String yearsAgo(num count) {
    return '$count 年前';
  }

  @override
  String monthsAgo(num count) {
    return '$count 個月前';
  }

  @override
  String daysAgo(num count) {
    return '$count 天前';
  }

  @override
  String hoursAgo(num count) {
    return '$count 小時前';
  }

  @override
  String minutesAgo(num count) {
    return '$count 分鐘前';
  }

  @override
  String get justNow => '剛剛';

  @override
  String yearsAgoShort(num count) {
    return '$count 年前';
  }

  @override
  String monthsAgoShort(num count) {
    return '$count 個月前';
  }

  @override
  String daysAgoShort(num count) {
    return '$count 天前';
  }

  @override
  String hoursAgoShort(num count) {
    return '$count 小時前';
  }

  @override
  String minutesAgoShort(num count) {
    return '$count 分鐘前';
  }

  @override
  String get noLongerRemind => '不再提示';

  @override
  String get turnOn => '開啟';

  @override
  String get turnOff => '關閉';

  @override
  String get vpnConfigChangeDetected => 'VPN 相關設定已改動，點擊重啟';

  @override
  String get restart => '重啟';

  @override
  String get speedStatistics => '網速統計';

  @override
  String get resetPageChangesTip => '當前頁面存在更改，確定重設嗎？';

  @override
  String get customProfile => '自訂';

  @override
  String get customResources => '自訂';

  @override
  String get unknownNetworkError => '未知網絡錯誤';

  @override
  String get backupFromNewerVersion => '該備份來自更高版本的應用，請先更新應用再恢復';

  @override
  String get networkTimeoutError => '請求逾時，請檢查網絡或代理後重試';

  @override
  String get networkHostLookupError => '無法解析伺服器地址，請確認連結正確且 DNS 可用';

  @override
  String get monochromeIcon => '單色圖示';

  @override
  String get networkConnectionError => '無法連接到伺服器，請檢查網絡連接或代理設定';

  @override
  String get networkTlsError => '安全連接失敗，伺服器證書可能無效，或連接被攔截';

  @override
  String get networkCancelledError => '請求已取消';

  @override
  String networkAccessDeniedError(Object code) {
    return '伺服器拒絕存取（HTTP $code），連結可能已過期或憑據有誤';
  }

  @override
  String networkNotFoundError(Object code) {
    return '該地址下沒有內容（HTTP $code），請確認連結是否正確';
  }

  @override
  String get networkRateLimitedError => '請求過於頻繁（HTTP 429），請稍後再試';

  @override
  String networkServerError(Object code) {
    return '伺服器出現問題（HTTP $code），請稍後再試';
  }

  @override
  String networkBadResponseError(Object code) {
    return '伺服器拒絕了請求（HTTP $code）';
  }

  @override
  String networkRequestFailed(Object detail) {
    return '網絡請求失敗：$detail';
  }

  @override
  String get invalidBackupFile => '無效備份檔案';

  @override
  String get pruneCache => '修剪快取';

  @override
  String get backupAndRestore => '備份與恢復';

  @override
  String get restore => '恢復';

  @override
  String get restoreSuccess => '恢復成功';

  @override
  String get restoreOnlyConfig => '僅恢復設定檔案';

  @override
  String get restoreAllData => '恢復所有數據';

  @override
  String get addProfile => '新增設定';

  @override
  String get delayTest => '延遲測試';

  @override
  String get proxyGroupEmpty => '策略群組為空';

  @override
  String get confirmExitWindow => '確定要退出當前視窗嗎？';

  @override
  String get optional => '可選';

  @override
  String get maxFailedTimes => '最大失敗次數';

  @override
  String get testInterval => '測試間隔';

  @override
  String get excludeFilter => '排除篩選';

  @override
  String get expectedStatus => '預期狀態';

  @override
  String get strategy => '策略';

  @override
  String get tolerance => '容差';

  @override
  String get inputProxyGroupName => '輸入策略群組名稱';

  @override
  String get helperCorruptTip => 'Helper 服務不可用，無法啟用 TUN 模式，請重新安裝 BestHubs。';

  @override
  String get tunAuthorizationFailed => '虛擬網卡授權失敗，已關閉。';

  @override
  String get sudoPasswordTitle => '輸入 sudo 密碼';

  @override
  String coreBlockedByPolicyTip(Object code) {
    return 'Windows 拒絕執行 BestHubsCore.exe（錯誤 $code）。智能應用控制、AppLocker 等應用控制策略會攔截未簽署程式，請在該策略中放行 BestHubs 或關閉策略後重試。';
  }

  @override
  String get coreBlockedBySmartAppControlTip =>
      'Windows 智能應用控制攔截了未簽署的 BestHubsCore.exe。請開啟 Windows 安全中心 → 應用和瀏覽器控制 → 智能應用控制設定，選擇「關閉」後重新啟動 BestHubs。智能應用控制關閉後無法再開啟，除非重裝 Windows。';

  @override
  String get hideFromList => '從清單中隱藏';

  @override
  String get testWhenUsed => '使用時測試';

  @override
  String get disableUDP => '停用UDP';

  @override
  String get confirmDeleteProxyGroup => '確定要刪除當前策略群組嗎？';

  @override
  String get ruleEmpty => '規則為空';

  @override
  String get inputRuleContent => '輸入規則內容';

  @override
  String get ruleSet => '規則集';

  @override
  String get selectRuleSet => '請選擇規則集';

  @override
  String get splitStrategy => '分流策略';

  @override
  String get selectSplitStrategy => '請選擇分流策略';

  @override
  String get noResolveHostname => '不解析主機名';

  @override
  String get matchSourceIp => '符合來源IP';

  @override
  String get basicInfo => '基礎資訊';

  @override
  String get additionalParameters => '附加參數';

  @override
  String get proxyType => '代理類型';

  @override
  String get basicStrategy => '基礎策略';

  @override
  String get editProxy => '編輯代理';

  @override
  String get addNodes => '新增節點';

  @override
  String get addProxyGroup => '新增策略群組';

  @override
  String get editProxyGroup => '編輯策略群組';

  @override
  String get iconUrl => '圖示連結';

  @override
  String get iconRecords => '圖示記錄';

  @override
  String get custom => '自訂';

  @override
  String get ruleActionDomainDesc => '符合完整域名';

  @override
  String get ruleActionDomainSuffixDesc => '符合域名副檔名';

  @override
  String get ruleActionDomainKeywordDesc => '符合域名關鍵字';

  @override
  String get ruleActionDomainRegexDesc => '使用域名正則表示式符合';

  @override
  String get ruleActionDomainWildcardDesc => '通配符符合，僅支援*和?通配符';

  @override
  String get ruleActionGeositeDesc => '符合 Geosite 內的域名';

  @override
  String get ruleActionIpCidrDesc => '符合 IP 地址範圍';

  @override
  String get ruleActionIpCidr6Desc => '符合 IP 地址範圍，IP-CIDR6 只是一個別名';

  @override
  String get ruleActionIpSuffixDesc => '符合 IP 副檔名範圍';

  @override
  String get ruleActionIpAsnDesc => '符合 IP 所屬 ASN';

  @override
  String get ruleActionGeoipDesc => '符合 IP 所屬國家程式碼';

  @override
  String get ruleActionSrcGeoipDesc => '符合來源 IP 所屬國家程式碼';

  @override
  String get ruleActionSrcIpAsnDesc => '符合來源 IP 所屬 ASN';

  @override
  String get ruleActionSrcIpCidrDesc => '符合來源 IP 地址範圍';

  @override
  String get ruleActionSrcIpSuffixDesc => '符合來源 IP 副檔名範圍';

  @override
  String get ruleActionDstPortDesc => '符合請求目標連接埠範圍';

  @override
  String get ruleActionSrcPortDesc => '符合請求來源連接埠範圍';

  @override
  String get ruleActionInPortDesc => '符合入站連接埠';

  @override
  String get ruleActionInTypeDesc => '符合入站類型';

  @override
  String get ruleActionInUserDesc => '符合入站用戶名，支援使用 / 分隔多個用戶名';

  @override
  String get ruleActionInNameDesc => '符合入站名稱';

  @override
  String get ruleActionRematchNameDesc => '符合重符合名稱，多個名稱用/分隔';

  @override
  String get ruleActionProcessPathDesc => '使用完整程序路徑符合';

  @override
  String get ruleActionProcessPathRegexDesc => '使用程序路徑正則表示式符合';

  @override
  String get ruleActionProcessPathWildcardDesc => '使用程序路徑通配符符合，僅支援*和?通配符';

  @override
  String get ruleActionProcessNameDesc => '使用程序符合，在Android平臺可以符合包名';

  @override
  String get ruleActionProcessNameRegexDesc => '使用程序名稱正則表示式符合，在Android平臺可以符合包名';

  @override
  String get ruleActionProcessNameWildcardDesc => '使用程序名稱通配符符合，僅支援*和?通配符';

  @override
  String get ruleActionUidDesc => '符合 Linux USER ID';

  @override
  String get ruleActionNetworkDesc => '符合TCP或者UDP';

  @override
  String get ruleActionDscpDesc => '符合DSCP標記（僅限 tproxy udp 入站）';

  @override
  String get ruleActionRuleSetDesc => '引用規則集合，需設定rule-providers';

  @override
  String get ruleActionAndDesc => '邏輯規則 AND';

  @override
  String get ruleActionOrDesc => '邏輯規則 OR';

  @override
  String get ruleActionNotDesc => '邏輯規則 NOT';

  @override
  String get ruleActionSubRuleDesc => '符合至子規則，需要注意括號的使用';

  @override
  String get ruleActionMatchDesc => '符合所有請求，無需條件';

  @override
  String get contentNotEmpty => '內容不能為空';

  @override
  String get splitStrategyNotEmpty => '分流策略不能為空';

  @override
  String get timeout => '逾時';

  @override
  String get delayFailed => '失敗';

  @override
  String invalidSubRule(Object subRule) {
    return '$subRule 是一個無效的SUB_RULE';
  }

  @override
  String invalidPolicy(Object target) {
    return '$target 是一個無效的策略';
  }

  @override
  String invalidProxyProvider(Object providerName) {
    return '$providerName 是一個無效的代理集';
  }

  @override
  String invalidRuleSet(Object ruleSet) {
    return '$ruleSet 不是有效的規則集';
  }

  @override
  String get invalidNetworkContent => '僅支援 tcp 或 udp';

  @override
  String get invalidRangeContent => '請輸入數字或範圍，如 80 或 8000-9000，多個用 / 分隔';

  @override
  String get invalidDscpContent => 'DSCP 標記不能超過 63';

  @override
  String get invalidCidrContent => '請輸入 CIDR 格式的 IP 段，如 192.168.0.0/16';

  @override
  String get invalidPortRangeContent => '請輸入連接埠或範圍，如 443 或 8000-9000';

  @override
  String get invalidHostContent => '請輸入域名或 IP 地址';

  @override
  String get invalidListenContent => '請輸入地址和連接埠，如 0.0.0.0:1053';

  @override
  String invalidProxy(Object proxyName) {
    return '$proxyName 是一個無效的代理';
  }

  @override
  String get locationPermissionRequired => '需要位置權限';

  @override
  String locationPermissionGuide(Object appName) {
    return '1. 開啟 系統設定 > 私隱與安全性\n2. 選擇 定位服務\n3. 在右側清單中找到並勾選 $appName\n\n完成設定後，返回應用即可正常使用。感謝您的配合。';
  }

  @override
  String get prerequisites => '前置條件';

  @override
  String get ignoreBatteryOptimization => '忽略電池優化';

  @override
  String get locationPermission => '位置權限';

  @override
  String get locationPermissionDesc =>
      '根據系統要求，獲取Wi-Fi名稱需要您授予位置權限。Android 上請選擇「始終允許」，否則應用在背景時無法獲取 Wi-Fi 名稱。';

  @override
  String get excludeSsids => '排除SSIDs';

  @override
  String get excludeSsidsDesc => '連接到被排除 SSID 的 Wi-Fi 時，將會自動切換應用執行狀態。';

  @override
  String get ssidsEmpty => 'SSIDs為空';

  @override
  String get onDemand => '按需執行';

  @override
  String get locationPermissionDeniedMessage =>
      '位置權限已被拒絕，無法獲取當前 Wi-Fi 名稱。請前往系統設定手動開啟位置權限。';

  @override
  String get addSsid => '新增SSID';

  @override
  String get editSsid => '編輯SSID';

  @override
  String get authorized => '已授權';

  @override
  String get tapToAuthorize => '點擊授權';

  @override
  String get suspended => '掛起中…';

  @override
  String get resourceUpdateInterval => '自動更新間隔';

  @override
  String get resourceUpdateIntervalTip => '自動更新間隔必須大於0';

  @override
  String get hours => '小時';

  @override
  String get minutes => '分鐘';

  @override
  String get geoResources => 'Geo';

  @override
  String geoSkipped(Object name) {
    return '$name 已是最新版本';
  }

  @override
  String geoUpdated(Object name) {
    return '$name 已更新';
  }

  @override
  String secondsCount(num count) {
    return '$count 秒';
  }

  @override
  String proxiesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label 個代理',
    );
    return '$_temp0';
  }

  @override
  String rulesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label 條規則',
    );
    return '$_temp0';
  }

  @override
  String proxyGroupsCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label 個策略群組',
    );
    return '$_temp0';
  }

  @override
  String get changelogBreaking => '重大變更';

  @override
  String get changelogFeatures => '新功能';

  @override
  String get changelogFixes => '問題修復';

  @override
  String get changelogPerformance => '效能優化';

  @override
  String get changelogReverts => '已回滾';

  @override
  String get close => '關閉';

  @override
  String get back => '返回';

  @override
  String get minimize => '最小化';

  @override
  String get maximize => '最大化';

  @override
  String get unmaximize => '向下還原';

  @override
  String get pinWindow => '視窗置頂';

  @override
  String get unpinWindow => '取消置頂';

  @override
  String get exitFullScreen => '退出全屏';

  @override
  String get torch => '手電筒';

  @override
  String get pickFromAlbum => '從相冊選擇';

  @override
  String get scrollToSelected => '捲動到已選';

  @override
  String get showMore => '展開';

  @override
  String get showLess => '收起';

  @override
  String get previousMatch => '上一個符合';

  @override
  String get nextMatch => '下一個符合';

  @override
  String get clearSearch => '清除搜尋';

  @override
  String get noSearchResults => '沒有符合的結果';

  @override
  String get noActiveConnections => '暫無活動連接';

  @override
  String get noFailedConnections => '暫無失敗的連接';

  @override
  String get noFailedDnsQueries => '暫無失敗的DNS查詢';

  @override
  String get noCachedDnsQueries => '暫無命中快取的DNS查詢';

  @override
  String get noFailedHttpRequests => '暫無失敗的 HTTP 請求';

  @override
  String get noRewrittenHttpRequests => '暫無改寫過的 HTTP 請求';

  @override
  String get showPassword => '顯示密碼';

  @override
  String get hidePassword => '隱藏密碼';

  @override
  String get authorize => '授權';

  @override
  String get installedAppsPermissionRequired => '需要讀取應用清單權限';

  @override
  String get installedAppsPermissionDesc =>
      '當前系統在授權前不會提供已安裝的應用清單，授權後即可設定分應用代理。';

  @override
  String get installedAppsPermissionDeniedMessage =>
      '讀取應用清單權限已被拒絕，無法獲取已安裝的應用。請前往系統設定手動開啟。';

  @override
  String get outboundIp => '出站 IP';

  @override
  String get ipAddress => 'IP 地址';

  @override
  String get ipQualityLevel => '等級';

  @override
  String get ipQualityGood => '優';

  @override
  String get ipQualityNormal => '普通';

  @override
  String get ipQualityRisky => '風險';

  @override
  String get ipType => '類型';

  @override
  String get ipTypeResidential => '住宅';

  @override
  String get ipTypeMobile => '移動網絡';

  @override
  String get ipTypeBusiness => '商業';

  @override
  String get ipTypeHosting => '機房';

  @override
  String get ipFlags => '命中標記';

  @override
  String get ipFlagProxy => '代理';

  @override
  String get ipFlagVpn => 'VPN';

  @override
  String get ipFlagTor => 'Tor';

  @override
  String get ipFlagAbuser => '濫用記錄';

  @override
  String get ipOrganization => '組織';

  @override
  String get ipAsn => 'ASN';

  @override
  String get ipQualitySource => '採用來源';

  @override
  String get ipQualitySources => '各來源';

  @override
  String get ipQualityFailed => '類型查詢失敗';

  @override
  String get ipQualityRetry => '重新查詢';

  @override
  String get ipSourceNoType => '無法判定類型';

  @override
  String get ipSourceRateLimited => '限流';

  @override
  String get ipSourceIpMismatch => '出站 IP 不一致';

  @override
  String get hideIp => '隱藏 IP';

  @override
  String get editorUnavailable => '編輯器不可用';

  @override
  String get replace => '替換';

  @override
  String get replaceAll => '全部替換';

  @override
  String get cameraPermissionRequired => '需要相機權限';

  @override
  String get cameraPermissionDesc => '請在系統設定中允許存取相機以掃描二維碼，或從相冊選擇二維碼圖片。';

  @override
  String get cameraUnavailable => '相機不可用';

  @override
  String get retry => '重試';

  @override
  String get invalidProfileQrcode => '該二維碼不包含設定檔案連結';

  @override
  String get dnsQueries => 'DNS查詢';

  @override
  String get recordType => '記錄類型';

  @override
  String get answers => '應答';

  @override
  String get responseCode => '響應碼';

  @override
  String get error => '錯誤';

  @override
  String get initiator => '發起方';

  @override
  String get cache => '快取';

  @override
  String get yes => '是';

  @override
  String get no => '否';

  @override
  String get nonTextProviderFile => '該外部資源不是文字檔案';

  @override
  String get addCustomProxy => '新增代理';

  @override
  String get definitionNotMap => '設定必須是包含 name 和 type 的 YAML 映射';

  @override
  String get ruleTextInvalid => '規則必須以受支援的類型開頭，例如 DOMAIN,example.com,DIRECT';

  @override
  String get ruleListInvalid =>
      '規則必須是 YAML 清單，每項一條規則，例如 - DOMAIN,example.com,DIRECT';

  @override
  String get shareLinksInvalid => '無法從連結中讀取代理';

  @override
  String shareLinkUnreadable(Object link) {
    return '無法從 $link 中讀取代理';
  }

  @override
  String proxiesProfileLabel(Object name, Object count) {
    return '$name 等 $count 個代理';
  }

  @override
  String get singleShareLinkOnly => '這裡只能填寫一條連結，多條請在清單的快速編輯中填寫';

  @override
  String get username => '用戶名';

  @override
  String get emptyFallback => '空組兜底';

  @override
  String get defaultSelected => '預設選中';

  @override
  String get hashByInUser => '按入站用戶哈希';

  @override
  String get appProxiesEmpty => '暫無本地代理';

  @override
  String get nodes => '節點';

  @override
  String get localProxies => '本地代理';

  @override
  String get customIssueEmptyName => '名稱為空';

  @override
  String customIssueReservedName(Object name) {
    return '$name 是內置策略名，不能在此使用';
  }

  @override
  String customIssueDuplicateName(Object name) {
    return '名稱 $name 已被其他代理或策略群組使用';
  }

  @override
  String customIssueCoreRejected(Object message) {
    return '內核無法解析該代理：$message';
  }

  @override
  String customIssueMissingProxies(Object names) {
    return '以下代理或策略不存在：$names';
  }

  @override
  String customIssueMissingProviders(Object names) {
    return '以下代理集不存在：$names';
  }

  @override
  String get customIssueNoProxySource => '未選擇任何代理或代理集，內核會拒絕該策略群組';

  @override
  String customIssueGroupLoop(Object path) {
    return '策略群組之間存在循環引用：$path';
  }

  @override
  String customIssueInvalidEmptyFallback(Object name) {
    return '空組兜底只能是代理，$name 不存在或是策略群組';
  }

  @override
  String customIssueInvalidFilter(Object name, Object message) {
    return '$name不是有效的正則：$message';
  }

  @override
  String customIssueMissingDialer(Object name) {
    return '撥號代理 $name 不存在';
  }

  @override
  String customIssueDialerLoop(Object proxy, Object target) {
    return '$proxy 經 $target 撥號，而 $target 又會回到 $proxy，形成環路';
  }

  @override
  String dialerProxyLoopStopped(Object name) {
    return '經 $name 撥號會繞回使用它的代理，連接已中止';
  }

  @override
  String customIssuesSummary(Object count) {
    return '$count 項存在問題，應用設定可能失敗';
  }

  @override
  String providerInUse(Object label, Object profiles) {
    return '$label 仍被 $profiles 使用，刪除後這些設定會異常。確定刪除嗎？';
  }

  @override
  String proxyGroupInUse(Object label) {
    return '$label 仍被當前設定的規則、策略群組、撥號代理、DNS 或 NTP 引用，刪除後這些引用會失效。確定刪除嗎？';
  }

  @override
  String proxiesRemovedTip(Object removed) {
    return '以下代理將被刪除：$removed。改了名字的行按新代理處理，自訂設定中對被刪除代理的引用會標為缺失。確定應用嗎？';
  }

  @override
  String proxiesReplacedTip(Object removed, Object added) {
    return '以下代理將被刪除：$removed。以下代理將新增：$added。改了名字的行按新代理處理，自訂設定中對被刪除代理的引用會標為缺失。確定應用嗎？';
  }

  @override
  String get fontSize => '大小';

  @override
  String get large => '大';

  @override
  String get extraLarge => '超大';

  @override
  String get switchProfile => '切換設定';

  @override
  String get lastUpdated => '上次更新';

  @override
  String get filters => '篩選';

  @override
  String get label => '標籤';

  @override
  String get regex => '正則';

  @override
  String get matchCase => '區分大小寫';

  @override
  String get iconSets => '圖示集';

  @override
  String get invalidIconSet => '不是有效的圖示集';

  @override
  String get recommendedIcons => '推薦';

  @override
  String get localImage => '本地圖片';

  @override
  String get iconSetsEmptyTip => '暫無圖示集，可在「自訂設定資源 → 圖示集」中新增';

  @override
  String get outbound => '出站';

  @override
  String get strictRoute => '嚴格路由';

  @override
  String get congestionController => 'TCP 擁塞控制';

  @override
  String get congestionControllerDesc => 'TCP 擁塞控制僅在 mips 棧生效。';

  @override
  String get routeExcludeAddress => '排除路由地址';

  @override
  String get keepAliveIdle => 'TCP 保持活動空閒時間';

  @override
  String get disableKeepAlive => '停用 TCP 保持活動';

  @override
  String get routingMark => '路由標記';

  @override
  String get strictRouteDesc => '關閉 IPv6 時，嚴格路由會阻斷本機的 IPv6 連接。';

  @override
  String get initFailed => '啟動失敗';

  @override
  String get initFailedTip =>
      'BestHubs 啟動時出錯，無法繼續執行。可以複製錯誤詳情用於回饋；如果問題反覆出現，清除數據後通常可以重新啟動。';

  @override
  String get errorDetails => '錯誤詳情';

  @override
  String get stackTrace => '堆棧資訊';

  @override
  String get clearDataAndExitTip => '將刪除所有設定、設定和本地數據，隨後關閉應用。重新開啟即可從頭開始。';

  @override
  String clearDataFailed(Object detail) {
    return '清除數據失敗：$detail';
  }

  @override
  String get bypassPrivateRoute => '繞過私有路由地址';

  @override
  String get disableIcmpForwarding => '停用ICMP轉發';

  @override
  String get disableIcmpForwardingDesc => '停用 ICMP 轉發後，ping 不再顯示真實延遲。';

  @override
  String get excludeInterface => '排除網卡';

  @override
  String get includeInterface => '包含網卡';

  @override
  String get includeInterfaceDesc => '設定後排除網卡不再生效。';

  @override
  String get includeUid => '包含用戶 ID';

  @override
  String get excludeUid => '排除用戶 ID';

  @override
  String get excludeSrcPort => '排除源連接埠';

  @override
  String get excludeDstPort => '排除目標連接埠';

  @override
  String get udpTimeout => 'UDP 逾時';

  @override
  String get udpTimeoutDesc => 'UDP 逾時以秒為單位，僅在 gvisor、system 和 mixed 棧生效。';

  @override
  String get dnsHijackDesc => '未新增時劫持所有發往 53 連接埠的 DNS 請求（any:53）。';

  @override
  String get tunOverrideDesc => '新增的項覆寫所有設定的設定，自訂設定自己的項優先。';

  @override
  String get generalOverrideDesc => '新增的項覆寫所有設定的對應設定。';

  @override
  String get profileTunSettingsDesc => '僅作用於當前設定，優先於網絡設定中的覆寫項。';

  @override
  String settingsCount(num count) {
    return '$count 項設定';
  }

  @override
  String sectionsInEffect(Object count) {
    return '$count 項生效';
  }

  @override
  String itemsCount(num count) {
    return '$count 項';
  }

  @override
  String get additionalPrefix => '名稱前綴';

  @override
  String get additionalSuffix => '名稱副檔名';

  @override
  String get skipCertVerify => '跳過證書驗證';

  @override
  String get ipVersion => 'IP 版本';

  @override
  String get addFilters => '新增篩選';

  @override
  String failedItem(Object label, Object message) {
    return '$label：$message';
  }

  @override
  String failedCount(Object count) {
    return '$count 項失敗，點擊檢視';
  }

  @override
  String get importConfigInvalid => '此檔案不是可匯入的設定';

  @override
  String get importConfigReplaceTip => '匯入會替換此設定現有的策略群組、規則和設定';

  @override
  String get networkName => '網絡名稱';

  @override
  String get networkSecret => '網絡密碼';

  @override
  String get peers => '初始節點';

  @override
  String get virtualIpv4 => '虛擬 IPv4';

  @override
  String get hostname => '主機名';

  @override
  String get exitNodes => '出口節點';

  @override
  String get cipher => '加密方式';

  @override
  String get protocol => '協定';

  @override
  String get protocolParam => '協定參數';

  @override
  String get obfs => '混淆';

  @override
  String get obfsParam => '混淆參數';

  @override
  String get obfsPassword => '混淆密碼';

  @override
  String get obfsMode => '混淆模式';

  @override
  String get obfsHost => '混淆主機';

  @override
  String get plugin => '插件';

  @override
  String get pluginMode => '插件模式';

  @override
  String get pluginHost => '插件主機';

  @override
  String get pluginPath => '插件路徑';

  @override
  String get pluginUsername => '插件用戶名';

  @override
  String get pluginPassword => '插件密碼';

  @override
  String get pluginCipher => '插件加密方式';

  @override
  String get privateKey => '私鑰';

  @override
  String get publicKey => '公鑰';

  @override
  String get privateKeyPassphrase => '私鑰密碼';

  @override
  String get preSharedKey => '預共享密鑰';

  @override
  String get secretKey => '密鑰';

  @override
  String get transport => '傳輸協定';

  @override
  String get uploadBandwidth => '上行頻寬';

  @override
  String get downloadBandwidth => '下行頻寬';

  @override
  String get protocolVersion => '協定版本';

  @override
  String get portHopping => '連接埠跳躍';

  @override
  String get hopInterval => '跳躍間隔';

  @override
  String get congestionControl => '擁塞控制';

  @override
  String get udpRelayMode => 'UDP 中繼模式';

  @override
  String get allowedIps => '允許的 IP';

  @override
  String get remoteDnsResolve => '遠程 DNS 解析';

  @override
  String get clientFingerprint => '客戶端指紋';

  @override
  String get requestHeaders => '請求頭';

  @override
  String transportHeaders(Object transport) {
    return '$transport 請求頭';
  }

  @override
  String get required => '必填';

  @override
  String get ageSecretKey => 'age 私鑰';

  @override
  String get ageEncryptedProfile => '設定已加密';

  @override
  String get ageSecretKeyRequiredTip => '該設定已用 age 加密，需要 age 私鑰才能解密';

  @override
  String get currentOutboundDesc => '含啟動鍵，不可移除';

  @override
  String get running => '執行中';

  @override
  String get root => 'Root';

  @override
  String get notRunning => '未執行';

  @override
  String trafficPeak(Object value) {
    return '峯值 $value';
  }

  @override
  String trafficTotal(Object value) {
    return '累計 $value';
  }

  @override
  String get ipQualityShort => '質素';

  @override
  String get ipTypeUnknown => '類型未知';

  @override
  String get tapIconToRetry => '點擊圖示重試';

  @override
  String get networkTakeover => '網絡接管';

  @override
  String portValue(Object port) {
    return '連接埠 $port';
  }

  @override
  String serviceAbnormalCount(num count) {
    return '$count 項異常';
  }

  @override
  String get serviceAllAvailable => '全部可用';

  @override
  String get serviceShownOnDashboard => '顯示在儀錶盤';

  @override
  String groupTimeoutCount(Object count) {
    return '$count 逾時';
  }

  @override
  String get groupCountUnit => '個';

  @override
  String groupCount(num count) {
    return '$count 個';
  }

  @override
  String get proxyGroupsAfterStart => '啟動後在這裡顯示策略群組';

  @override
  String get usedShort => '已用';

  @override
  String profileUpdatedAt(Object time) {
    return '更新於 $time';
  }

  @override
  String profileExpiresIn(Object date, num days) {
    return '$date 到期，剩餘 $days 天';
  }

  @override
  String profileDaysLeft(num days) {
    return '剩餘 $days 天';
  }

  @override
  String get target => '目標';

  @override
  String get outboundExit => '出口';

  @override
  String get duration => '時長';

  @override
  String get traffic => '流量';

  @override
  String get totalDownload => '下載總量';

  @override
  String get totalUpload => '上載總量';

  @override
  String get initiatorShort => '發起';

  @override
  String get result => '結果';

  @override
  String get elapsed => '耗時';

  @override
  String get connectionStats => '連接統計';

  @override
  String get connectionStatsDesc => '實時連接、最近請求、DNS查詢';

  @override
  String get memoryInfoDesc => '應用與內核佔用的記憶體';

  @override
  String get editDashboard => '編輯儀錶盤';

  @override
  String get done => '完成';

  @override
  String get dashboardAddableSection => '可新增';

  @override
  String customImportDroppedSubRules(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '自訂設定不支援子規則，已丟棄 $label 條 SUB-RULE 規則',
    );
    return '$_temp0';
  }

  @override
  String get autoInclude => '自動包含';

  @override
  String get allReferencedProxies => '全部被引用的代理';

  @override
  String get allReferencedProxyProviders => '全部被引用的代理集';

  @override
  String get clearDnsCache => '清除DNS快取';

  @override
  String get dnsCacheCleared => 'DNS快取已清除';

  @override
  String get clearDnsCacheFailed => '清除DNS快取失敗';

  @override
  String get select => '選中';

  @override
  String get preferred => '首選';

  @override
  String get addToLocalProxies => '新增到本地代理';

  @override
  String addedToLocalProxies(Object name) {
    return '已將 $name 新增到本地代理';
  }

  @override
  String alreadyInLocalProxies(Object name) {
    return '本地代理中已有 $name';
  }

  @override
  String get mitm => 'MITM';

  @override
  String get httpsDecryption => 'HTTPS 解密';

  @override
  String get httpCapture => '抓包';

  @override
  String get httpCaptureNoHosts => '在「主機名」中新增主機後才會記錄。';

  @override
  String get httpCaptureLimit => '最多記錄條數';

  @override
  String get httpCaptureMemoryOnly => '僅儲存在記憶體中';

  @override
  String get httpRequests => 'HTTP 請求';

  @override
  String httpRequestCount(int count) {
    return '$count 個 HTTP 請求';
  }

  @override
  String latestHttpRequest(String request) {
    return '最近一次 $request';
  }

  @override
  String get httpRequestsMissing => '抓包開啟前發出或已被清除的請求不在清單中。';

  @override
  String get noHttpRequests => '還沒有請求';

  @override
  String get noHttpRequestsHint => '這條連接已經解密，上面的 HTTP 請求會出現在這裡';

  @override
  String get httpRequestCleared => '這條請求的記錄已清除';

  @override
  String get httpCaptureOff => '抓包未開啟';

  @override
  String get inProgress => '進行中';

  @override
  String get method => '方法';

  @override
  String get originalUrl => '原 URL';

  @override
  String get httpTiming => '耗時';

  @override
  String get httpWaiting => '等待響應';

  @override
  String get httpReceiving => '接收';

  @override
  String get requestBody => '請求體';

  @override
  String get response => '響應';

  @override
  String get responseBody => '響應體';

  @override
  String get responseHeaders => '響應頭';

  @override
  String get matchedRules => '命中的規則';

  @override
  String get overview => '概覽';

  @override
  String get viewAll => '檢視全部';

  @override
  String get copyAsBase64 => '複製為 Base64';

  @override
  String get copyAsCurl => '複製為 cURL';

  @override
  String get closeConnection => '關閉連接';

  @override
  String get copyHost => '複製主機';

  @override
  String get copyDestination => '複製目標地址';

  @override
  String get copyRequest => '複製請求';

  @override
  String get copyResponse => '複製響應';

  @override
  String get copyResponseBody => '複製響應體';

  @override
  String get httpBodyProtobufGuess => '按 Protobuf 解析，沒有 .proto：只有字段編號，類型是推測的。';

  @override
  String get exportHar => '匯出 HAR';

  @override
  String get mitmAddRejectRule => '新增拒絕規則';

  @override
  String get mitmAddMapLocalRule => '新增本地映射規則';

  @override
  String get httpExportPrivateTitle => '包含私隱資訊';

  @override
  String get httpExportPrivate => '請求裡可能有 Cookie、令牌、密碼和表單內容，分享前請確認內容和對象。';

  @override
  String get mitmRuleCopiedForStash => '這個模塊是 Stash 覆寫，規則已複製，請手動新增。';

  @override
  String get binaryData => '二進制數據';

  @override
  String get httpBodyNotKept => '記憶體緊張時未記錄這段內容。';

  @override
  String get httpBodyTruncated => '只記錄了這段內容的開頭部分。';

  @override
  String httpBodyUndecoded(Object encoding) {
    return '無法解碼 $encoding，顯示的是傳輸時的原始數據。';
  }

  @override
  String get mitmEnableTip =>
      '開啟後，BestHubs 能讀取發往被解密主機的全部內容，包括 Cookie 和密碼。請只為需要改寫的主機開啟。';

  @override
  String get generateCertificate => '生成證書';

  @override
  String get regenerateCertificate => '重新生成證書';

  @override
  String get regenerateCertificateTip =>
      '新證書會替換當前證書，BestHubs 會儘量把當前證書從本機信任的根證書中移除。信任當前證書的其他裝置都需要安裝新證書。';

  @override
  String get exportCertificate => '匯出證書';

  @override
  String get installCertificate => '安裝到系統';

  @override
  String get installCertificateSuccess => '證書已安裝';

  @override
  String validUntil(Object date) {
    return '有效期至 $date';
  }

  @override
  String get mitmCertificateExportTip => '匯出後在要解密的裝置上信任此證書。';

  @override
  String get mitmTrustReady => '已信任';

  @override
  String get mitmTrustUntrusted => '未完全信任';

  @override
  String get mitmTrustNotInstalled => '未安裝';

  @override
  String get mitmTrustChecking => '正在檢查…';

  @override
  String get mitmCertificateAndroidReadyTip => '只有信任用戶證書的應用（多為瀏覽器）會被解密。';

  @override
  String get mitmAndroidRootDesc => '未 root 時只解密信任用戶證書的應用。';

  @override
  String get mitmCertificateLinuxTip => 'Flatpak 版瀏覽器需要手動匯入匯出的證書。';

  @override
  String mitmCertutilMissing(Object command) {
    return 'Chrome 和 Firefox 使用自己的證書庫，需要 certutil：$command';
  }

  @override
  String mitmMissingStores(Object stores) {
    return '尚未加入：$stores';
  }

  @override
  String get httpRequestsReadFailed => '無法讀取請求';

  @override
  String get requestBodyReadFailed => '無法讀取請求體';

  @override
  String get responseBodyReadFailed => '無法讀取響應體';

  @override
  String mitmGrpcOverLimit(Object size) {
    return '解壓後超過 $size MB，顯示壓縮數據';
  }

  @override
  String mitmUntrustedStores(Object stores) {
    return '已安裝但未信任：$stores';
  }

  @override
  String get mitmSystemStoreFailed => '無法把證書加入系統信任的根證書';

  @override
  String get mitmRootUntilReboot =>
      '未找到可保留證書的 Magisk、KernelSU 或 APatch，重啟手機後需要重新安裝。';

  @override
  String get mitmRootPendingReboot => '證書將在重啟手機後生效。';

  @override
  String get mitmInstallSystemCaTip =>
      '檢測到 root，證書將以 Magisk、KernelSU 或 APatch 模塊「BestHubs MITM CA」加入系統信任的根證書。之後本機所有應用都會信任它，持有其私鑰的人可以解密本機的 HTTPS 流量。如需撤銷，可重新生成證書，或在 root 管理器中移除該模塊並重啟。若拒絕 root 授權，將改為安裝用戶證書。';

  @override
  String get mitmInstallUserCaTip =>
      '未檢測到 root，證書只能安裝為用戶證書。只有信任用戶證書的應用（多為瀏覽器）會被解密，其他應用存取列出的主機會失敗，請不要列出它們的主機。Android 11 起需在系統設定中手動完成安裝。';

  @override
  String mitmCertificateSavedTip(Object fileName) {
    return '已將 $fileName 儲存到「下載」。請在系統設定的「安全 › 加密與憑據 › 安裝證書 › CA 證書」中安裝。';
  }

  @override
  String get openSettings => '開啟設定';

  @override
  String mitmRemoveOldCertificateTip(Object name) {
    return '請在系統設定的「安全 › 加密與憑據 › 信任的憑據 › 用戶」中移除舊證書 $name，再安裝新證書。';
  }

  @override
  String mitmOldCertificateLeftTip(Object name) {
    return '無法移除舊證書 $name，請自行從信任的根證書中移除。';
  }

  @override
  String mitmOldSystemCertificateLeftTip(Object name) {
    return '舊證書 $name 仍在系統信任的證書中。請在 root 管理器中允許 BestHubs 使用 root 後重新生成，或在其中移除「BestHubs MITM CA」模塊並重啟。';
  }

  @override
  String get removeCertificate => '移除證書';

  @override
  String get removeCertificateSuccess => '已移除證書';

  @override
  String get mitmSystemStoreRemoveFailed => '無法把證書從系統信任的根證書中移除';

  @override
  String get mitmRemoveInSettings => '在系統設定中移除';

  @override
  String mitmRemoveUserCertificateTip(Object name) {
    return 'Android 不允許應用移除用戶證書。請在「安全 › 加密與憑據 › 信任的憑據 › 用戶」中移除 $name。';
  }

  @override
  String get mitmCannotRemove => '無法移除';

  @override
  String get mitmRemoveSystemCertificateTip =>
      '證書由 root 模塊「BestHubs MITM CA」加入系統。請在 root 管理器中允許 BestHubs 使用 root 後再試，或在其中移除該模塊並重啟手機。';

  @override
  String get mitmDecryptHost => '解密此主機';

  @override
  String mitmDecryptHostTip(Object host) {
    return '要把 $host 加入主機名清單嗎？之後 BestHubs 能讀取發往它的內容，包括 Cookie 和密碼。';
  }

  @override
  String get mitmClientRefusedCertificate => '客戶端拒絕了證書。請安裝證書；如果應用固定了證書，請排除此主機。';

  @override
  String get mitmExcludeHost => '排除解密';

  @override
  String mitmExcludeHostTip(Object host) {
    return '要把 -$host 加到主機名清單頂部嗎？之後不再解密該主機。';
  }

  @override
  String get urlRewrite => 'URL 重寫';

  @override
  String get headerRewrite => 'Header 重寫';

  @override
  String get bodyRewrite => 'Body 重寫';

  @override
  String get mapLocal => '本地映射';

  @override
  String get requestBodyMock => '請求體替換';

  @override
  String get clientSourceAddress => '客戶端地址';

  @override
  String get skipVerifyHostname => '不校驗證書的主機';

  @override
  String get mitmModules => '模塊';

  @override
  String get mitmModule => '模塊';

  @override
  String get mitmModuleInvalid =>
      '這不是 Surge 模塊、Loon 插件、Quantumult X 片段或 Stash 覆寫';

  @override
  String get arguments => '參數';

  @override
  String get mitmRoutingRules => '分流規則';

  @override
  String get mitmIgnoredLines => '忽略的行';

  @override
  String get mitmModuleRulesDesc => '先於設定自身的規則符合。';

  @override
  String get mitmRequestRulesDesc =>
      'URL-REGEX 和 USER-AGENT 規則改作 URL 重寫，HTTPS 只對主機名中的主機生效。';

  @override
  String mitmModuleSystemTip(Object system) {
    return '為 $system 編寫，部分行可能不適用於本裝置。';
  }

  @override
  String mitmModuleRequirementTip(Object requirement) {
    return '模塊要求 $requirement，本裝置不滿足，可能無法按預期工作。';
  }

  @override
  String mitmExitModules(Object modules) {
    return '來自模塊：$modules';
  }

  @override
  String get mitmModuleRiskTitle => '啟用此模塊？';

  @override
  String get mitmNetworkRisk => '啟用時會覆蓋下列網絡設定。';

  @override
  String mitmSkipVerifyRisk(Object hosts) {
    return '開啟後，將不再校驗下列主機的伺服器證書，冒充這些伺服器的連接不會被發現：$hosts';
  }

  @override
  String mitmClientSourceRisk(Object addresses) {
    return '它只為這些客戶端解密：$addresses。開啟 TUN 時，本機應用經 TUN 地址連入 BestHubs，可能因此不再解密。';
  }

  @override
  String get mitmClientSourceTunTip => '開啟 TUN 時，需包含 TUN 地址才能解密本機應用。';

  @override
  String get mitmNetworkChanges => '網絡設定';

  @override
  String mitmChangeReplace(Object values) {
    return '替換為 $values';
  }

  @override
  String mitmChangeInsert(Object values) {
    return '在前面新增 $values';
  }

  @override
  String mitmChangeAppend(Object values) {
    return '新增 $values';
  }

  @override
  String get mitmChangeOverridesYours => '會蓋過你的設定';

  @override
  String mitmChangeReplacedBy(Object module) {
    return '已被模塊 $module 覆蓋';
  }

  @override
  String mitmSkipSection(Object section) {
    return '不支援 [$section] 段';
  }

  @override
  String get mitmSkipSetting => '不支援此設定';

  @override
  String get mitmSkipScriptType => '不支援此類指令碼';

  @override
  String get mitmSkipRule => '不支援此規則類型';

  @override
  String get mitmSkipHttpRulePolicy =>
      'URL-REGEX 和 USER-AGENT 規則只能用 REJECT 類策略';

  @override
  String get mitmSkipFinalRule => '模塊的規則排在最前面，兜底規則會蓋住後面的所有規則';

  @override
  String get mitmSkipDeviceRule => '這類規則依賴 BestHubs 讀不到的裝置或網絡資訊';

  @override
  String get mitmSkipRequirement => '這一行的使用條件在本裝置上不滿足';

  @override
  String get mitmSkipManagedCa => 'CA 證書由 BestHubs 管理，模塊不能更改';

  @override
  String get mitmSkipProxies => '模塊不能修改節點和策略群組';

  @override
  String get mitmSkipAppOnly => '這是原 App 獨有的功能，BestHubs 沒有對應項';

  @override
  String get mitmSkipReflect => 'BestHubs 不能把數據包原路彈回';

  @override
  String get mitmSkipConditional => '不支援條件重寫';

  @override
  String get mitmSkipSkipVerifyAll => '不會對全部主機關閉證書校驗';

  @override
  String get mitmSkipRelativeData => '此行引用的檔案不是附件，請改用 URL 或新增為附件';

  @override
  String get mitmSkipNotDownloaded => '其檔案尚未下載';

  @override
  String get mitmSkipUnreadable => '無法辨識此行';

  @override
  String get mitmAddLocalFile => '新增本地檔案';

  @override
  String get mitmNewModule => '新增模塊';

  @override
  String get mitmAttachments => '附件';

  @override
  String get mitmAttachmentsDesc => '行內按檔案名引用附件，如 script-path=a.js。';

  @override
  String mitmFileTooLarge(Object size) {
    return '檔案大於 $size MB';
  }

  @override
  String get mitmSkipDisabled => '已被參數關閉';

  @override
  String get mitmSkipEvent => '不支援此事件';

  @override
  String get mitmRunScript => '立即執行';

  @override
  String get mitmScriptCron => '定時';

  @override
  String get mitmScriptEvent => '事件';

  @override
  String get mitmScriptGeneric => '通用';

  @override
  String get mitmExcluded => '排除';

  @override
  String get mitmScriptNoOutput => '指令碼已執行完畢，沒有輸出';

  @override
  String get mitmScriptRiskTitle => '執行此模塊的指令碼？';

  @override
  String get mitmModulesTurnedOff => '模塊已關閉';

  @override
  String mitmModuleTurnedOffDesc(Object name) {
    return '$name 的更新帶來了你未同意過的指令碼或網絡改動';
  }

  @override
  String mitmModulesTurnedOffDesc(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個模塊的更新帶來了你未同意過的指令碼或網絡改動',
    );
    return '$_temp0';
  }

  @override
  String get mitmScriptRisk =>
      '它的指令碼能讀取並修改所符合主機的流量，包括 Cookie 和令牌，還能自行傳送請求。只在信任其來源時開啟。開啟後，它之後的更新會直接生效。';

  @override
  String get mitmModuleUnreadableRisk => '無法讀取模塊檔案，不清楚它會改動什麼。只在信任其來源時開啟。';

  @override
  String get skipServerCertVerify => '跳過伺服器證書驗證';

  @override
  String get blockQuic => '阻止 QUIC';

  @override
  String get http2 => 'HTTP/2';

  @override
  String get decryptUntrusted => '本機未信任時也解密';

  @override
  String invalidOfCount(Object invalid, Object total) {
    return '$total 條中 $invalid 條無效';
  }

  @override
  String get batchLineInputTip => '每行一項';

  @override
  String get downloadingUpdate => '正在下載更新';

  @override
  String get updateFailed => '更新失敗';

  @override
  String get updateDownloadTest => '更新下載測試';

  @override
  String get liveStatusTest => '實時狀態卡片測試';

  @override
  String get updateDownloadStarted => '已開始下載更新，可在主頁檢視進度';

  @override
  String get updateReady => '更新已就緒';

  @override
  String get updateReadyTip => '更新已下載，點擊安裝';

  @override
  String get stopUpdateDownloadTip => '要停止下載更新嗎？';

  @override
  String get forceRestartCoreAsk => '強制重啟核心？';

  @override
  String get forceRestartCoreAskDesc => '進行中的連接會斷開';

  @override
  String get stopUpdateDownloadDesc => '已下載的部分會被刪除';

  @override
  String get stopDownload => '停止';

  @override
  String get updateInstallFailed => '無法安裝更新，可以前往發布頁手動下載。';

  @override
  String get updateNotVerified => '下載的更新未通過校驗。';

  @override
  String get updateRestartTip => 'BestHubs 將關閉以安裝更新，完成後自動重新開啟。';

  @override
  String get updateDownloadFailed => '無法下載更新。';

  @override
  String get updateFileMissing => '未找到更新檔案，請在發布頁手動下載。';

  @override
  String get defaultNameserverDesc => '用於解析其他 DNS 伺服器的域名，只能填寫 IP 地址。';

  @override
  String get nameserverDesc =>
      '預設使用的 DNS 伺服器，如 223.5.5.5、tls://1.1.1.1、https://dns.google/dns-query。';

  @override
  String get fallbackDesc => 'Nameserver 的結果被 Fallback 過濾判定為污染時，改用這些伺服器的結果。';

  @override
  String get proxyServerNameserverDesc => '僅用於解析代理伺服器的域名。';

  @override
  String get proxyServerNameserverPolicyDesc =>
      '符合的代理伺服器域名改用此處指定的 DNS 伺服器，優先於 Proxy Server Nameserver。';

  @override
  String get directNameserverDesc => '用於解析直連連接的域名。';

  @override
  String get nameserverPolicyDesc =>
      '符合的域名改用此處指定的 DNS 伺服器，優先於 Nameserver 和 Fallback。';

  @override
  String get fakeipFilterDesc =>
      '這些域名不使用 Fake-IP，返回真實 IP；過濾模式為 whitelist 時則只有它們使用 Fake-IP。';

  @override
  String get fallbackFilterGeositeDesc => '屬於這些 GeoSite 分類的域名直接使用 Fallback 解析。';

  @override
  String get fallbackFilterIpcidrDesc =>
      'Nameserver 返回這些網段內的 IP 時，改用 Fallback 的結果。';

  @override
  String get fallbackFilterDomainDesc => '這些域名直接使用 Fallback 解析。';

  @override
  String get liveStatus => '實時狀態';

  @override
  String get coreStopped => '核心已停止';

  @override
  String get coreStoppedDesc => '應用與核心的連接已斷開';

  @override
  String coreStoppedWithReason(Object reason) {
    return '應用與核心的連接已斷開：$reason';
  }

  @override
  String mixedPortReset(Object value, Object port) {
    return '混合連接埠不能是 $value，已恢復為 $port';
  }

  @override
  String get restartCore => '重啟核心';

  @override
  String get installUpdate => '安裝更新';

  @override
  String liveStatusPosition(Object index, Object count) {
    return '第 $index 項，共 $count 項';
  }

  @override
  String get coreStarting => '正在啟動核心';

  @override
  String get coreStartingDesc => '正在連接核心';

  @override
  String get coreRunning => '核心執行中';

  @override
  String get coreRunningDesc => '應用已連接到核心';

  @override
  String get forceRestartCore => '強制重啟';

  @override
  String get vpnPermissionNotGranted =>
      '未獲得 VPN 權限，VPN 沒有啟動。其他應用設為始終開啟的 VPN 時也會如此。';

  @override
  String get vpnServiceStartFailed => 'VPN 服務無法啟動。';

  @override
  String get requestPath => '路徑';

  @override
  String get statusCode => '狀態碼';

  @override
  String get contentKind => '類型';

  @override
  String get httpRewritten => '已改寫';

  @override
  String get httpAnswerReject => '拒絕';

  @override
  String get httpAnswerRedirect => '重定向';

  @override
  String get httpAnswerScript => '指令碼響應';

  @override
  String get httpBodyText => '文字';

  @override
  String get httpBodyImage => '圖片';

  @override
  String get regexReplace => '正則替換';

  @override
  String get owningConnection => '所屬連接';

  @override
  String get selectHttpRequest => '選擇一個請求';

  @override
  String get selectHttpRequestHint => '這裡會顯示它的請求、響應和耗時';

  @override
  String httpConditionShows(String count) {
    return '將篩出 $count 個請求';
  }

  @override
  String httpConditionValuesIn(String field) {
    return '當前請求裡的$field';
  }

  @override
  String get httpConditionTip => '同一字段的條件滿足其一即可，不同字段的都要滿足。';

  @override
  String get xboard => '賬戶';

  @override
  String get xboardPanelUrl => '服務地址';

  @override
  String get xboardPanelUrlHint => 'https://服務域名';

  @override
  String get xboardEmail => '電郵';

  @override
  String get xboardPassword => '密碼';

  @override
  String get xboardLogin => '登入';

  @override
  String get xboardRegister => '註冊';

  @override
  String get xboardForgetPassword => '忘記密碼';

  @override
  String get xboardLogout => '登出';

  @override
  String get xboardNotLoggedIn => '未登入';

  @override
  String get xboardAccount => '賬戶';

  @override
  String get xboardTraffic => '流量';

  @override
  String get xboardTrafficLog => '流量記錄';

  @override
  String get xboardVpnUsage => '用量統計';

  @override
  String get xboardVpnUsageCycle => '本周期已用';

  @override
  String get xboardVpnUsageDaily => '近30日按天用量';

  @override
  String get xboardVpnUsageLoadFailed => '用量統計加載失敗';

  @override
  String get xboardVpnUsageMonth => '本月已用';

  @override
  String get xboardVpnUsageByNode => '按節點（近30日）';

  @override
  String get xboardVpnUsageNoNodeData => '暫無節點上報數據';

  @override
  String get xboardVpnUsageRemaining => '剩餘流量';

  @override
  String get xboardVpnUsageToday => '今日已用';

  @override
  String get xboardVpnUsageUnlimited => '不限量';

  @override
  String get xboardDeviceLimit => '裝置數限制';

  @override
  String get xboardSpeedLimit => '限速';

  @override
  String get xboardBalance => '餘額';

  @override
  String get xboardCommissionBalance => '佣金餘額';

  @override
  String get xboardRecharge => '增值';

  @override
  String get xboardRechargeAmount => '增值金額';

  @override
  String get xboardCustomAmount => '自訂金額';

  @override
  String get xboardInvalidAmount => '請輸入有效金額';

  @override
  String get xboardBalanceLogs => '餘額流水';

  @override
  String get xboardBalanceLogsEmpty => '暫無餘額流水';

  @override
  String get xboardBalancePay => '餘額付款';

  @override
  String get xboardBalanceInsufficient => '餘額不足';

  @override
  String get xboardShortfall => '差額';

  @override
  String get xboardRechargeShortfall => '增值差額';

  @override
  String get xboardContinueBalancePay => '繼續餘額付款';

  @override
  String get xboardPlan => '套餐';

  @override
  String get xboardNoPlan => '無套餐';

  @override
  String get xboardPlans => '套餐';

  @override
  String get xboardBuy => '購買';

  @override
  String get xboardPeriod => '周期';

  @override
  String get xboardPeriodMonthly => '包月';

  @override
  String get xboardPeriodQuarterly => '包季';

  @override
  String get xboardPeriodHalfYearly => '半年';

  @override
  String get xboardPeriodYearly => '包年';

  @override
  String get xboardPeriodTwoYearly => '兩年';

  @override
  String get xboardPeriodThreeYearly => '三年';

  @override
  String get xboardPeriodOnetime => '一次性';

  @override
  String get xboardPeriodResetTraffic => '流量重設';

  @override
  String get xboardSoldOut => '已售罄';

  @override
  String get xboardOrders => '訂單';

  @override
  String get xboardOrderStatusPending => '待付款';

  @override
  String get xboardOrderStatusProcessing => '開通中';

  @override
  String get xboardOrderStatusCancelled => '已取消';

  @override
  String get xboardOrderStatusCompleted => '已完成';

  @override
  String get xboardOrderStatusCredited => '已折抵';

  @override
  String get xboardOrderPay => '去付款';

  @override
  String get xboardOrderCheck => '查詢狀態';

  @override
  String get xboardOrderCancel => '取消訂單';

  @override
  String get xboardOrderPaid => '已付款';

  @override
  String get xboardOrderUnpaid => '未付款';

  @override
  String get xboardPaymentMethod => '付款方式';

  @override
  String get xboardOpenPayment => '開啟付款頁面';

  @override
  String get xboardCopyPaymentLink => '複製付款連結';

  @override
  String get xboardNodes => '節點';

  @override
  String get xboardServerGroups => '配置節點組';

  @override
  String get xboardServerGroupsHint =>
      '展開節點組，勾選要使用的節點，可多選；不勾選則無節點。儲存後自動重新整理訂閱生效。';

  @override
  String get xboardServerGroupsEmpty => '暫無可選節點組';

  @override
  String get xboardServerGroupsLoadFailed => '節點組載入失敗，請稍後再試';

  @override
  String get xboardServerGroupsSaved => '已儲存，訂閱已重新整理';

  @override
  String get xboardServerGroupsSavedRefreshFailed => '已儲存，但訂閱重新整理失敗，請手動重新整理訂閱';

  @override
  String get xboardServerGroupsSaveFailed => '儲存失敗，請稍後再試';

  @override
  String get xboardServerGroupsNoNodes => '該組暫無節點';

  @override
  String get xboardLoginNodeSyncFailed => '節點同步未完成，已保留原有節點，請稍後重試。';

  @override
  String get xboardNodeOnline => '線上';

  @override
  String get xboardNodeOffline => '離線';

  @override
  String get xboardNodeMetaOnly => '節點連接資訊來自訂閱，這裡僅顯示狀態。';

  @override
  String get xboardNodesEmpty => '暫無節點，請同步後重試。';

  @override
  String get xboardTickets => '工單';

  @override
  String get xboardTicketNew => '新增工單';

  @override
  String get xboardTicketSubject => '主題';

  @override
  String get xboardTicketMessage => '內容';

  @override
  String get xboardTicketReply => '回復';

  @override
  String get xboardTicketClose => '關閉工單';

  @override
  String get xboardTicketOpen => '開啟';

  @override
  String get xboardTicketClosed => '已關閉';

  @override
  String get xboardTicketEmpty => '暫無工單';

  @override
  String get xboardTicketLevelLow => '低';

  @override
  String get xboardTicketLevelMedium => '中';

  @override
  String get xboardTicketLevelHigh => '高';

  @override
  String get xboardInvite => '邀請';

  @override
  String get xboardInviteCode => '邀請碼';

  @override
  String get xboardInviteGenerate => '生成邀請碼';

  @override
  String get xboardInviteInvited => '已邀請';

  @override
  String get xboardInviteCommission => '佣金';

  @override
  String get xboardInviteRate => '佣金比例';

  @override
  String get xboardInviteCopy => '複製邀請碼';

  @override
  String get xboardImportSubscription => '匯入訂閱';

  @override
  String get xboardImportSubscriptionDesc => '將面板訂閱新增為設定。';

  @override
  String get xboardImported => '訂閱已匯入';

  @override
  String get xboardEmailCode => '電郵驗證碼';

  @override
  String get xboardSendCode => '傳送驗證碼';

  @override
  String get xboardInviteCodeOptional => '邀請碼（可選）';

  @override
  String get xboardNewPassword => '新密碼';

  @override
  String get xboardResetPassword => '重設密碼';

  @override
  String get xboardRefresh => '重新整理';

  @override
  String get xboardTotal => '合計';

  @override
  String get xboardHandlingFee => '手續費';

  @override
  String get xboardOrderNumber => '訂單號';

  @override
  String get xboardCreatedAt => '建立時間';

  @override
  String get xboardLoginRequired => '請先登入面板';

  @override
  String get xboardPanelRequired => '請先填寫面板地址';

  @override
  String get xboardInvalidPanelUrl => '請輸入有效的服務地址（以 http:// 或 https:// 開頭）';

  @override
  String get xboardUnlimited => '不限';

  @override
  String get xboardGuestPlans => '套餐（未登入）';

  @override
  String get xboardRate => '倍率';

  @override
  String get xboardLastCheck => '上次檢測';

  @override
  String get xboardSend => '傳送';

  @override
  String get xboardLevel => '級別';

  @override
  String get xboardYou => '我';

  @override
  String get xboardAdmin => '客服';

  @override
  String get xboardConfirmLogout => '退出面板登入？已匯入的訂閱設定保留。';

  @override
  String get xboardResetSubscription => '重設訂閱';

  @override
  String get xboardResetSubscriptionTip => '重設後當前訂閱連結立即失效。';

  @override
  String xboardLoggedInAs(String email) {
    return '已登入：$email';
  }

  @override
  String xboardResetDay(String days) {
    return '$days 天后重設';
  }

  @override
  String get xboardPasswordTooShort => '密碼至少 8 位';

  @override
  String get xboardConfirmPassword => '確認密碼';

  @override
  String get xboardPasswordMismatch => '兩次輸入的密碼不一致';

  @override
  String get xboardOrderStatus => '狀態';

  @override
  String get quickConnect => '一鍵連接';

  @override
  String get quickConnectDesc => '賬戶、模式、當前節點與診斷匯總在一處';

  @override
  String get modeSmartRouting => '智能分流';

  @override
  String get modeSmartRoutingDesc => '需要代理的流量走節點，其餘直連。';

  @override
  String get modeGlobalProxy => '全域代理';

  @override
  String get modeGlobalProxyDesc => '全部流量都走所選節點。';

  @override
  String get modeDirectConnection => '直連';

  @override
  String get modeDirectConnectionDesc => '不使用代理節點。';

  @override
  String get manualSelection => '手動選擇';

  @override
  String get manualSelectionDesc => '自己挑選節點。';

  @override
  String currentSelection(String group, String node) {
    return '$group · $node';
  }

  @override
  String get noCurrentNode => '暫無當前節點';

  @override
  String get accountSummarySignedOut => '未登入，登入後可匯入訂閱。';

  @override
  String get accountSummaryNoPlan => '已登入，但未找到有效套餐。';

  @override
  String accountSummaryPlan(String plan, String remaining, String expire) {
    return '$plan · 剩餘 $remaining · 到期 $expire';
  }

  @override
  String get quickImportOrUpdate => '匯入 / 更新訂閱';

  @override
  String get quickLoginToImport => '登入匯入';

  @override
  String get diagnostics => '一鍵診斷';

  @override
  String get diagnosticsDesc => '面板、訂閱、節點、DNS、接管與本地連接埠';

  @override
  String get diagnosticPanel => '面板';

  @override
  String get diagnosticSubscription => '訂閱';

  @override
  String get diagnosticNodeDelay => '當前節點延遲';

  @override
  String get diagnosticDns => 'DNS';

  @override
  String get diagnosticTakeover => '系統代理 / TUN';

  @override
  String get diagnosticLocalPorts => '本地連接埠';

  @override
  String get diagnosticReady => '正常';

  @override
  String get diagnosticAttention => '需處理';

  @override
  String get diagnosticUnknown => '尚未檢測';

  @override
  String get diagnosticPanelReady => '已登入面板';

  @override
  String get diagnosticPanelLogin => '面板已填寫，但未登入';

  @override
  String get diagnosticPanelMissingUrl => '未填寫面板地址';

  @override
  String get diagnosticSubscriptionReady => '已有訂閱設定';

  @override
  String get diagnosticSubscriptionMissing => '暫無訂閱設定';

  @override
  String diagnosticDelayValue(String delay) {
    return '$delay ms';
  }

  @override
  String get diagnosticDelayUnknown => '測速後可確認節點狀態';

  @override
  String get diagnosticDelayTimeout => '上次測速逾時';

  @override
  String get diagnosticDnsOn => 'DNS 處理已開啟';

  @override
  String get diagnosticDnsOff => 'DNS 處理已關閉';

  @override
  String diagnosticTakeoverValue(String systemProxy, String tun) {
    return '系統代理 $systemProxy · TUN $tun';
  }

  @override
  String diagnosticPortsValue(String mixed, String socks) {
    return 'HTTP/SOCKS5 $mixed · SOCKS $socks';
  }

  @override
  String get diagnosticNextLogin => '下一步：登入面板。';

  @override
  String get diagnosticNextImport => '下一步：匯入或更新訂閱。';

  @override
  String get diagnosticNextStart => '下一步：先啟動連接，再重新診斷。';

  @override
  String get diagnosticNextDelayTest => '下一步：測速，或換一個節點。';

  @override
  String get diagnosticNextTakeover => '下一步：如需應用走代理，請開啟系統代理或 TUN。';

  @override
  String get diagnosticNextDns => '下一步：如域名解析異常，請開啟 DNS 處理。';

  @override
  String get diagnosticNextAllGood => '已檢查項均正常。';

  @override
  String get favoriteProxy => '收藏節點';

  @override
  String get unfavoriteProxy => '取消收藏';

  @override
  String get favorite => '收藏';

  @override
  String get recentUse => '最近使用';

  @override
  String proxyRate(String rate) {
    return '倍率 $rate×';
  }

  @override
  String get sortRecommended => '推薦排序';

  @override
  String get sortByDelay => '按延遲';

  @override
  String get sortByRate => '按倍率';

  @override
  String get autoSelectNode => '自動選擇';

  @override
  String get nodeMaintenance => '維護中';

  @override
  String get nodeNotInSubscription => '未在訂閱中，同步後可用';

  @override
  String get nodeRateTrafficHint => '倍率越高，同樣流量扣得越多；例如 2× 節點用 1 GB 按 2 GB 扣。';

  @override
  String get nodesEmptySignedOut => '還沒登入。登入或註冊後，節點會自動同步到這裡。';

  @override
  String get nodesEmptyNoPlan => '已登入，但還沒有有效套餐。購買套餐後節點會自動出現。';

  @override
  String get nodesEmptyNotSynced => '訂閱還沒同步成功。點右上角重新整理重試，或到賬戶頁重新同步。';

  @override
  String get nodesEmptyNoNodes => '後端暫時沒有可用節點。請稍後重新整理，或聯繫客服。';

  @override
  String get syncNow => '立即同步';

  @override
  String get syncFailedRetry => '同步失敗，請檢查網絡後重試。';

  @override
  String configSyncDone(String time, int nodes, int groups) {
    return '已同步 $time：$nodes 個節點、$groups 個策略群組';
  }

  @override
  String get configSyncOtherProfile => '訂閱已更新，但當前使用的是其他設定，請在設定頁切換為面板訂閱';

  @override
  String get syncingAccount => '正在同步賬戶與訂閱…';

  @override
  String get subscriptionExpired => '套餐已到期，續費後可繼續使用。';

  @override
  String get subscriptionTrafficExhausted => '流量已用完，續費或重設流量後可繼續使用。';

  @override
  String get subscriptionDeviceLimit => '線上裝置超過上限，請退出其他裝置。';

  @override
  String get announcements => '公告';

  @override
  String get announcementsEmpty => '暫無公告';

  @override
  String get devices => '裝置管理';

  @override
  String get devicesEmpty => '暫無裝置記錄';

  @override
  String get devicesUnavailable => '當前面板未提供裝置清單，可在面板網頁端檢視。';

  @override
  String get deviceRemove => '移除裝置';

  @override
  String get currentDevice => '本機';

  @override
  String get advancedPanelSettings => '高級設定（面板地址）';

  @override
  String get panelPresetHint => '已預置服務地址，一般不用改；改錯將無法登入。';

  @override
  String get registerOrLogin => '註冊 / 登入';

  @override
  String get goBuyPlan => '去購買套餐';

  @override
  String get updateSubscription => '更新訂閱';

  @override
  String get featureHub => '功能';

  @override
  String get localPortsCopy => '本地連接埠（點按複製）';

  @override
  String get httpSocksPort => 'HTTP / SOCKS5 混合連接埠';

  @override
  String get tunPermissionHint =>
      'TUN 接管全部流量，開啟時系統會要求管理員或 VPN 權限；授權失敗時請在系統設定中允許。';

  @override
  String get customRulesDns => '自訂規則 / DNS';

  @override
  String get realtimeLogsConnections => '實時日誌 / 連接 / DNS 查詢';

  @override
  String get autoFailover => '自動選優 / 故障切換';

  @override
  String get autoFailoverDesc => '訂閱內的自動組會按延遲選優並在故障時切換；也可在這裡立即自動選一個節點。';

  @override
  String get bootAutoConnect => '開機自動連接';

  @override
  String get reconnectNetwork => '斷線重新連接 / 網絡切換';

  @override
  String get reconnectNetworkDesc =>
      '網絡切換時核心會收到通知並重建連接；睡眠喚醒後如未恢復，可在診斷頁重新整理或重新連接。';

  @override
  String get exitStatus => '出口狀態';

  @override
  String get notYetSupported => '當前版本未提供此能力';

  @override
  String get nodeSelected => '已選擇節點';

  @override
  String get accountEntries => '節點 / 賬戶 / 設定 / 診斷';

  @override
  String get overseasAppSelection => '境外應用選擇';

  @override
  String get overseasScenarioGeneral => '普通跨境';

  @override
  String get overseasScenarioAi => 'AI 應用';

  @override
  String get overseasScenarioStreaming => '流媒體 / 影片';

  @override
  String get overseasScenarioSocial => '社交 / 通訊';

  @override
  String get overseasScenarioHint => 'AI應用自動排除香港、澳門和大陸節點';

  @override
  String get overseasScenarioNoEligible => '沒有合格節點，未切換，避免誤連港澳節點';

  @override
  String get overseasScenarioManualExcluded => '該節點不適用於當前 AI 應用，已按通用境外連接';

  @override
  String get aiModels => 'AI大模型';

  @override
  String get aiLoginFirst => '請先登入 BestHubs賬戶';

  @override
  String get aiLoginFirstDesc => 'AI額度、模型和應用密鑰都歸屬你的 BestHubs賬戶。';

  @override
  String get aiGoAccount => '前往賬戶頁';

  @override
  String get aiNoEntitlement => '尚未開通AI套餐';

  @override
  String get aiNoEntitlementDesc => '可選擇AI單項套餐或組合套餐；AI單項不強制購買VPN。';

  @override
  String get aiViewPlans => '檢視AI與組合套餐';

  @override
  String get aiQuota => 'AI額度';

  @override
  String get aiRemaining => '剩餘額度';

  @override
  String get aiUsed => '已用';

  @override
  String get aiReserved => '預留中';

  @override
  String get aiExtraQuota => '超額包額度';

  @override
  String get aiKeyLimit => '應用密鑰數';

  @override
  String get aiConcurrency => '並發';

  @override
  String get aiExpires => '到期時間';

  @override
  String get aiVpnTraffic => 'VPN流量';

  @override
  String get aiModel => '模型';

  @override
  String get aiModelSearch => '搜尋模型';

  @override
  String get aiModelsEmpty => '暫無可用模型';

  @override
  String get aiChat => '內置對話';

  @override
  String get aiChatHint => '有問題，隨便問';

  @override
  String get aiChatSend => '傳送';

  @override
  String get aiChatEmpty => '選擇模型後開始對話，歷史僅儲存在本機記憶體。';

  @override
  String get aiChatYou => '我';

  @override
  String get aiChatAssistant => 'AI';

  @override
  String get aiChatFailed => '對話失敗';

  @override
  String get aiConnectApps => '接入其他應用';

  @override
  String get aiNewKey => '新增應用密鑰';

  @override
  String get aiKeyName => '應用名稱';

  @override
  String get aiKeyNameHint => '例如 Cursor';

  @override
  String get aiKeySubquota => '月度子額度（元，可選）';

  @override
  String get aiKeyCreate => '建立密鑰';

  @override
  String get aiKeyCreatedOnce => '請立即複製：完整密鑰只顯示一次。';

  @override
  String get aiBaseUrl => 'Base URL';

  @override
  String get aiApiKey => 'API Key';

  @override
  String get aiCopyConfig => '複製完整設定';

  @override
  String get aiCopied => '已複製';

  @override
  String get aiKeysEmpty => '暫無應用密鑰';

  @override
  String get aiKeyEnabled => '已啟用';

  @override
  String get aiKeyDisabled => '已停用';

  @override
  String get aiKeyEnable => '啟用';

  @override
  String get aiKeyDisable => '停用';

  @override
  String get aiKeyDelete => '刪除';

  @override
  String get aiKeyLastUsed => '最近使用';

  @override
  String get aiUsage => '本月用量';

  @override
  String get aiUsageCost => '費用';

  @override
  String get aiUsageRequests => '請求數';

  @override
  String get aiUsageByModel => '按模型';

  @override
  String get aiUsageByKey => '按應用密鑰';

  @override
  String get aiLoadFailed => 'AI資訊加載失敗，請重新整理重試。';

  @override
  String get aiPlanTypeVpn => 'VPN單項';

  @override
  String get aiPlanTypeAi => 'AI單項';

  @override
  String get aiPlanTypeCombo => '組合套餐';

  @override
  String get aiPlanQuota => '每月AI額度';

  @override
  String get aiContextLength => '上下文';

  @override
  String get navLinkVpn => '一鍵連接';

  @override
  String get navNodeConfig => '節點設定';

  @override
  String get navSelectModel => 'AI應用';

  @override
  String get appDisplayTitle => 'BestHubs';

  @override
  String get navUserCenter => '用戶中心';

  @override
  String get navSystemSettings => '系統設定';

  @override
  String get aiSectionModelSelect => '模型選擇';

  @override
  String get aiSectionModelApps => '模型應用';

  @override
  String get aiSectionOneClick => '一鍵設定';

  @override
  String get aiTabModelsDesc => '從後端目錄挑選模型，在這裡直接對話試用。';

  @override
  String get aiTabAppsDesc => '新增虛擬密鑰，把月額度分給各個應用使用。';

  @override
  String get aiTabOneClickDesc => '複製一份現成的設定，貼上到常用軟件就能連上。';

  @override
  String get aiModelDetailCopy => '複製備註';

  @override
  String get aiModelDetailUsage => '使用方法';

  @override
  String get aiModelDetailPrice => '價錢';

  @override
  String get aiModelDetailRank => '目錄排名';

  @override
  String get aiModelDetailContext => '上下文長度';

  @override
  String get aiModelDetailCapabilities => '能力';

  @override
  String get aiModelDetailInput => '輸入';

  @override
  String get aiModelDetailOutput => '輸出';

  @override
  String get aiModelDetailPerMillion => '/ 百萬 tokens';

  @override
  String get aiModelDetailUpstreamPrice => 'OpenRouter 上遊價';

  @override
  String get aiModelDetailNoPrice => '未標價';

  @override
  String get aiModelDetailFree => '免費';

  @override
  String get aiModelDetailUseChat => '在本頁選中模型後可直接對話試用';

  @override
  String get aiModelDetailUseApps =>
      '其他應用：服務商選 OpenAI Compatible，填入 Base URL、新增的應用密鑰與模型 ID';

  @override
  String get aiModelDetailUseOneClick => '一鍵設定頁籤可選模板複製設定';

  @override
  String get aiModelDetailProvider => '提供商';

  @override
  String get aiModelDetailModel => '模型';

  @override
  String get aiModelDetailTier => '價錢檔位';

  @override
  String get aiOneClickDesc => '選擇應用複製設定文字，貼上到對應軟件即可；未新增密鑰時使用佔位符，請替換為你的應用密鑰。';

  @override
  String get aiDefaultModel => '預設模型';

  @override
  String get aiSettingsSection => 'AI設定';

  @override
  String get aiSettingBaseUrl => 'AI接口地址';

  @override
  String get aiSettingDefaultModel => 'AI預設模型';

  @override
  String get aiSettingCatalog => 'AI模型目錄';

  @override
  String get aiSettingKeys => 'AI應用密鑰';

  @override
  String get aiSettingUsage => 'AI用量與額度';

  @override
  String get aiSettingOneClick => 'AI一鍵設定';

  @override
  String scenePickDone(String node, String model, String scenario) {
    return '已為$scenario選好節點 $node 與模型 $model';
  }

  @override
  String sceneModelPicked(String model) {
    return '已選模型 $model';
  }

  @override
  String get sceneReasonMapping => '場景推薦';

  @override
  String get sceneReasonTask => '按工作喜好';

  @override
  String get sceneReasonProvider => '同廠商模型';

  @override
  String get sceneReasonCheapest => '響應快、費用低';

  @override
  String get sceneReasonDefault => '預設模型';

  @override
  String get sceneSummary => '場景優選';

  @override
  String get sceneSummaryNode => '節點';

  @override
  String get sceneSummaryModel => '模型';

  @override
  String get sceneReapply => '重新優選模型';

  @override
  String get sceneManualOverride => '已手動更改模型，下次選場景時重新優選';

  @override
  String get sceneVerifying => '正在驗證節點連通性…';

  @override
  String sceneVerifiedAt(String time) {
    return '已驗證 $time';
  }

  @override
  String sceneVerifyAllFailed(String scenario) {
    return '「$scenario」暫無可用節點，已保留當前連接';
  }

  @override
  String get aiAppSelection => '選擇 AI 應用';

  @override
  String get aiAppGeneral => '通用 AI';

  @override
  String get aiTaskSelection => '工作喜好';

  @override
  String get aiTaskDefault => '預設';

  @override
  String get aiTaskChat => '日常問答';

  @override
  String get aiTaskCoding => '編程';

  @override
  String get aiTaskTranslate => '翻譯';

  @override
  String get aiTaskLongform => '讀論文 / 長文';

  @override
  String get aiTaskWriting => '寫作';

  @override
  String get aiTaskReview => '程式碼審查';

  @override
  String get aiQuotaWarning80 => '額度已用 80%，請留意餘額';

  @override
  String get aiQuotaWarning95 => '額度已用 95%，即將停用';

  @override
  String get aiQuotaExhausted => 'AI 額度已用完，請購買超額包後繼續使用';

  @override
  String get aiBuyOverage => '購買 AI 超額包';

  @override
  String aiModelAliases(String aliases) {
    return '別名：$aliases';
  }

  @override
  String get aiKeyAllowedModels => '可用模型（不限則全部可用）';

  @override
  String get aiKeyAllowedModelsShort => '可用模型：';

  @override
  String get aiKeyExpiresDays => '有效期（天，留空為長期）';

  @override
  String get aiKeyTest => '測試連接';

  @override
  String get aiKeyTestOk => '連接成功';

  @override
  String get aiKeyTestFailed => '連接失敗';

  @override
  String get subscriptionBanned => '賬戶已被封禁，無法同步訂閱';

  @override
  String get globalDirectSceneWarning => '全域模式當前為直連，場景優選不生效';

  @override
  String get sceneVerifiedExpired => '驗證已過期';

  @override
  String get sceneManualNode => '已手動更改節點';

  @override
  String get sceneStartFailed => 'VPN 未能啟動，已保留原場景與節點';

  @override
  String get coreNotStartedTip => '連接核心未啟動，請先一鍵連接後再操作';

  @override
  String get aiKeySubquotaInvalid => '子額度輸入無效，請輸入大於 0 的金額（留空為不限額）';

  @override
  String get aiKeyExpiryInvalid => '有效期輸入無效，請輸入 1–3650 天（留空為長期）';

  @override
  String get aiKeyDeleteConfirm => '確定刪除這個密鑰嗎？刪除後無法恢復。';

  @override
  String get aiKeyShowSecret => '顯示密鑰';

  @override
  String get aiKeyHideSecret => '隱藏密鑰';

  @override
  String get aiOneClickNoKey => '尚未建立密鑰，請先在「連接應用」中建立密鑰再複製設定';

  @override
  String get aiTabChat => '對話';

  @override
  String get aiTabModelConfig => '模型設定';

  @override
  String get aiTabAppRecommend => '應用推薦';

  @override
  String get aiTabChatDesc => '開啟即自動配好模型，直接輸入就能聊；點頂部模型名可換模型。';

  @override
  String get aiTabModelConfigDesc => '七家公司精選模型，設定方式與參數明示；虛擬密鑰與一鍵設定也在本頁。';

  @override
  String get aiTabAppRecommendDesc => '熱門 AI 應用按平臺給官方下載地址，點開同時切到對應場景優選。';

  @override
  String aiChatAutoConfigured(String model, String scene) {
    return '已自動設定：$model · $scene';
  }

  @override
  String aiChatSelectedConfigured(String model) {
    return '已選擇並自動設定：$model';
  }

  @override
  String get aiChatAutoOption => '自動設定（按場景選模型）';

  @override
  String get aiChatPickModel => '選擇大模型';

  @override
  String get aiChatSearchAll => '搜尋全部模型';

  @override
  String get aiChatNew => '新會話';

  @override
  String get aiChatSessions => '會話';

  @override
  String get aiChatNoSessions => '還沒有會話';

  @override
  String get aiChatToday => '今天';

  @override
  String get aiChatYesterday => '昨天';

  @override
  String get aiChatEarlier => '更早';

  @override
  String get aiChatDeleteSession => '刪除會話';

  @override
  String get aiChatDeleteSessionConfirm => '確定刪除這個會話嗎？刪除後無法恢復。';

  @override
  String get aiChatCopy => '複製';

  @override
  String get aiChatRegenerate => '重新生成';

  @override
  String get aiChatParams => '參數';

  @override
  String get aiChatPresetBalanced => '均衡';

  @override
  String get aiChatPresetCreative => '創意';

  @override
  String get aiChatPresetStrict => '嚴謹';

  @override
  String get aiChatAdvanced => '高級參數';

  @override
  String get aiChatTemperature => '溫度';

  @override
  String get aiChatMaxOutput => '最大輸出';

  @override
  String aiChatQuotaLeft(String amount) {
    return '剩餘額度 $amount';
  }

  @override
  String get aiChatNoQuotaGuide => '額度不足或尚未開通 AI 權益，去商店開通或購買超額包後繼續。';

  @override
  String get aiChatGoShop => '去商店';

  @override
  String get aiChatImageAdd => '新增圖片';

  @override
  String get aiChatImageUnsupported => '當前模型不支援圖片輸入，請換支援視覺的模型。';

  @override
  String get aiChatImageDisabled => '圖片輸入已關閉（背景設定）。';

  @override
  String get aiChatImageAttached => '已附圖片';

  @override
  String get aiChatImageRemove => '移除圖片';

  @override
  String aiChatDowngraded(String model, String fallback) {
    return '$model 不可用，已降級為同公司均衡模型 $fallback';
  }

  @override
  String aiChatSceneChanged(String model) {
    return '場景已變化，已重新自動設定：$model';
  }

  @override
  String get aiChatPromptWrite => '幫我寫：';

  @override
  String get aiChatPromptExplain => '解釋一下：';

  @override
  String get aiChatPromptTranslate => '翻譯成英文：';

  @override
  String get aiChatPromptCode => '幫我寫程式碼：';

  @override
  String get aiChatThinking => '正在思考…';

  @override
  String get aiModelFeaturedEmpty => '該公司模型待同步';

  @override
  String get aiPriceTierFlagship => '旗艦';

  @override
  String get aiPriceTierStandard => '均衡';

  @override
  String get aiPriceTierEconomy => '經濟';

  @override
  String get aiPriceTierFree => '免費';

  @override
  String get aiModelMaxOutput => '最大輸出';

  @override
  String aiModelPriceCny(String input, String output) {
    return '輸入 ¥$input / 輸出 ¥$output 每百萬 tokens';
  }

  @override
  String get aiUseInChat => '客戶端內對話';

  @override
  String get aiUseInChatDesc => '零設定，點「去對話」自動配好即聊。';

  @override
  String get aiGoChat => '去對話';

  @override
  String get aiUseThirdParty => '接入第三方軟件';

  @override
  String get aiUseThirdPartyDesc => 'Base URL、模型 ID 與虛擬密鑰三件套；按軟件複製完整設定文字。';

  @override
  String get aiUseApi => 'API 直調';

  @override
  String get aiUseApiDesc => '端點逐項標註是否支援，附 curl 示例。';

  @override
  String get aiEndpointSupported => '支援';

  @override
  String get aiEndpointUnsupported => '不支援';

  @override
  String get aiCurlExample => 'curl 示例';

  @override
  String get aiCopyText => '複製';

  @override
  String get aiSetDefaultModel => '設為對話預設';

  @override
  String aiDefaultModelSet(String model) {
    return '已設為對話預設：$model';
  }

  @override
  String get aiIsDefaultModel => '當前對話預設';

  @override
  String get aiParamTable => '參數';

  @override
  String get aiParamRange => '可調範圍';

  @override
  String get aiParamConcurrency => '並發 / RPM';

  @override
  String get aiParamBilling => '扣費方式';

  @override
  String get aiParamBillingDesc => '預留後按實際用量結算';

  @override
  String get aiUserDefaultParams => '我的預設參數';

  @override
  String get aiUserDefaultParamsDesc => '對話自動採用，可在對話裡臨時調整。';

  @override
  String get aiSave => '儲存';

  @override
  String get aiResetDefaults => '恢復模型預設';

  @override
  String get aiParamsSaved => '參數已儲存';

  @override
  String get aiKeyEntryHint => '虛擬密鑰在本頁下半區新增；未新增時設定文字用佔位符。';

  @override
  String get aiAllModels => '全部目錄';

  @override
  String get aiFeaturedModels => '精選模型';

  @override
  String get aiCapVision => '視覺';

  @override
  String get aiCapTools => '工具調用';

  @override
  String get aiCapReasoning => '推理';

  @override
  String get aiCapStreaming => '流式';

  @override
  String get aiAppCurrentPlatform => '當前平臺';

  @override
  String get aiAppOtherPlatforms => '其他平臺';

  @override
  String get aiAppDownload => '下載 / 開啟';

  @override
  String get aiAppPlatformWeb => '網頁版';

  @override
  String aiAppSceneLinked(String app) {
    return '已切到 $app 場景並優選節點';
  }

  @override
  String get aiAppSceneFailed => '場景優選未成功，已保留當前連接，仍可開啟下載。';

  @override
  String get aiAppOpenFailed => '無法開啟連結';

  @override
  String get aiAppFallbackNote => '清單為內置兜底，聯網後自動更新。';

  @override
  String get aiAppRegion => '地區可用性';

  @override
  String get aiUsageRange7 => '近7天';

  @override
  String get aiUsageRange30 => '近30天';

  @override
  String get aiUsageRangeMonth => '本月';

  @override
  String get aiUsageQuotaOverview => '額度總覽';

  @override
  String get aiUsageRemaining => '剩餘';

  @override
  String aiUsageUsedPercent(String percent) {
    return '已用 $percent%';
  }

  @override
  String get aiUsageAddon => '超額包';

  @override
  String aiUsageAddonRemaining(String amount) {
    return '超額包剩餘 $amount';
  }

  @override
  String aiUsageAddonExpires(String date) {
    return '超額包到期 $date';
  }

  @override
  String get aiUsageDailyTrend => '每日消費';

  @override
  String aiUsageDayDetail(
    String date,
    String cost,
    String requests,
    String tokens,
  ) {
    return '$date：消費 $cost，$requests 次請求，$tokens tokens';
  }

  @override
  String get aiUsageByModelShare => '按模型佔比';

  @override
  String get aiUsageBySource => '來源拆分';

  @override
  String get aiUsageSourceChat => '客戶端對話';

  @override
  String get aiUsageSourceKey => '虛擬密鑰';

  @override
  String get aiUsageTokenTrend => 'Token 趨勢';

  @override
  String get aiUsageInputTokens => '輸入';

  @override
  String get aiUsageOutputTokens => '輸出';

  @override
  String get aiUsageForecast => '可用天數預測';

  @override
  String aiUsageForecastDays(String avg, String days, String date) {
    return '按近7日均耗 $avg/天，預計可用 $days 天（至 $date）';
  }

  @override
  String get aiUsageForecastNone => '近7日無消費，暫無法預測。';

  @override
  String get aiUsageMonthCompare => '本月 vs 上月';

  @override
  String get aiUsageThisMonth => '本月';

  @override
  String get aiUsageLastMonthSame => '上月同期';

  @override
  String get aiUsageLastMonthTotal => '上月整月';

  @override
  String aiUsageMonthChange(String percent) {
    return '較上月同期 $percent%';
  }

  @override
  String get aiUsageNoData => '暫無用量數據';

  @override
  String get aiUsageLoadFailed => '用量加載失敗，點擊重試';

  @override
  String aiUsagePeriodEnd(String date) {
    return '額度周期至 $date';
  }

  @override
  String get aiUsageTotalCost => '區間消費';

  @override
  String get aiUsageTotalTokens => '區間 Token';

  @override
  String get aiChatDefaultModelHint => '對話預設模型';

  @override
  String get advancedSettings => '高級設定';

  @override
  String get authEmailHint => '請輸入電郵';

  @override
  String get authPasswordHint => '請輸入密碼';

  @override
  String get authConfirmPasswordHint => '請再次輸入密碼';

  @override
  String get authCodeHint => '請輸入電郵驗證碼';

  @override
  String get authEmailInvalid => '請輸入有效的電郵地址';

  @override
  String get authToRegister => '還沒有賬戶？去註冊';

  @override
  String get authToLogin => '已有賬戶？去登入';

  @override
  String get scenePickTitle => '場景一鍵優選';

  @override
  String get scenePickAction => '一鍵優選';

  @override
  String get sceneGeneral => '普通跨境';

  @override
  String get sceneOfficeSocial => '辦公社交';

  @override
  String get sceneSmart => '智能分流';

  @override
  String get sceneGlobal => '全域代理';

  @override
  String get sceneGlobalActive => '全域模式：全部流量走所選節點，不分流';

  @override
  String get sceneStreaming => '流媒體';

  @override
  String get sceneSocial => '社交通訊';

  @override
  String get scenePickLoginHint => '登入後使用場景優選';

  @override
  String get scenePickNotVerified => '未驗證';

  @override
  String get scenePickNoNode => '暫無可用節點';

  @override
  String get navHome => '主頁';

  @override
  String get navConfig => '設定';

  @override
  String get navMine => '我的';

  @override
  String get navConnect => '聯網';

  @override
  String get navApps => '應用';

  @override
  String get homeRouteScene => '場景';

  @override
  String get homeRouteConfig => '設定';

  @override
  String get homeRouteProxy => '代理';

  @override
  String get homeConnectivityTest => '連通性測試';

  @override
  String get homeConnectivityTesting => '測試中';

  @override
  String get homeConnectivityCancel => '取消';

  @override
  String get homeConnectivityStepNode => '節點連通與延遲';

  @override
  String get homeConnectivityStepOverseas => '境外域名可達';

  @override
  String homeConnectivityNodeOk(String name, String ms) {
    return '$name 連通，延遲 $ms ms';
  }

  @override
  String homeConnectivityNodeFail(String name, String reason) {
    return '$name 連通失敗：$reason';
  }

  @override
  String homeConnectivityOverseasOk(String ms) {
    return '境外域名可達，延遲 $ms ms';
  }

  @override
  String homeConnectivityOverseasFail(String reason) {
    return '境外域名不可達：$reason';
  }

  @override
  String get homeConnectivityNoNode => '未選擇節點，請先選擇節點後再測試';

  @override
  String get homeConnectivityCancelled => '已取消測試';

  @override
  String get homeConnectivityReasonTimeout => '逾時未響應，節點可能不可用';

  @override
  String get homeConnectivityReasonNotConnected => '未連接，請開啟連接開關後重試';

  @override
  String get homeNotConnected => '未連接';

  @override
  String get homeConnected => '已連接';

  @override
  String get homeNoNodes => '暫無節點，請先同步訂閱。';

  @override
  String get configSubscription => '訂閱與設定';

  @override
  String get configRulesRouting => '規則與分流';

  @override
  String get configVpnTraffic => 'VPN流量統計';

  @override
  String get configTokenTraffic => 'Token流量統計';

  @override
  String get configAiModel => 'AI模型設定';

  @override
  String get mineOverallUsage => '整體用量統計';

  @override
  String get usageMoreQuery => '更多查詢';

  @override
  String get usageLast5Days => '最近五天';

  @override
  String get usageRange30 => '最近30天';

  @override
  String get usageRangeCustom => '自訂範圍';

  @override
  String get usageExportCsv => '匯出 CSV（複製）';

  @override
  String get subscriptionRenew => '續購';

  @override
  String get subscriptionExhausted => 'VPN流量已耗盡';

  @override
  String get tokenExhausted => 'Token額度已耗盡';

  @override
  String get ruleTest => '測試規則';

  @override
  String get ruleTestHint => '輸入域名，如 example.com';

  @override
  String get ruleTestNoMatch => '無新增規則命中，由設定規則決定。';

  @override
  String get startupNoPlan => '尚未開通套餐，選擇套餐後繼續。';

  @override
  String get startupExpired => '套餐已到期，續購後繼續。';

  @override
  String get startupExhausted => '流量已耗盡，續購後繼續。';

  @override
  String get overallUsageDesc => 'VPN 與 AI 合併總覽：趨勢與佔比。';

  @override
  String get configCurrentSubscription => '當前訂閱';

  @override
  String get configUpdateSubscription => '更新訂閱';

  @override
  String get aiModelSetupMethods => '其他軟件設定方法（點按複製）';

  @override
  String get aiDrawerHistory => '歷史會話';

  @override
  String get aiChatSearchSessions => '搜尋會話';

  @override
  String get aiChatStop => '停止';

  @override
  String get aiChatEditResend => '編輯重發';

  @override
  String get aiChatAttach => '附件';

  @override
  String get aiChatFileAttached => '已附檔案';

  @override
  String get aiChatVoice => '語音輸入';

  @override
  String get aiChatVoiceUnsupported => '當前裝置不支援語音輸入，請使用鍵盤語音或手動輸入。';

  @override
  String get aiChatReadAloud => '朗讀';

  @override
  String get aiChatTemporary => '臨時對話';

  @override
  String get aiChatTemporaryDesc => '本次對話不儲存到歷史，也不使用跨會話記憶。';

  @override
  String get aiToolWebSearch => '聯網搜尋';

  @override
  String get aiToolImageGen => '圖片生成';

  @override
  String get aiToolProcess => '工具過程';

  @override
  String get aiSetModelTrial => '模型試用';

  @override
  String get aiSetModelTrialDesc => '點擊模型即自動設定對話視窗，參數帶入、上下文保留，直接輸入試用。';

  @override
  String get aiSetAssistants => '應用助手';

  @override
  String get aiSetTools => '工具調用';

  @override
  String get aiSetMemory => '記憶';

  @override
  String get aiSetData => '數據';

  @override
  String get aiSetAccess => '接入';

  @override
  String get aiSetAppearance => '外觀';

  @override
  String get aiCustomInstruction => '自訂指令';

  @override
  String get aiCustomInstructionHint => '例如：回覆簡潔，先給結論';

  @override
  String get aiAssistantNew => '新增助手';

  @override
  String get aiAssistantName => '助手名稱';

  @override
  String get aiAssistantDesc => '一句話說明';

  @override
  String get aiAssistantPrompt => '系統提示詞';

  @override
  String get aiAssistantUse => '使用此助手';

  @override
  String get aiAssistantCurrent => '當前助手';

  @override
  String get aiAssistantNone => '不使用助手';

  @override
  String get aiAssistantDeleteConfirm => '確定刪除這個助手嗎？';

  @override
  String get aiToolWebSearchDesc => '回覆前聯網檢索並引用來源，按次計費走 AI 額度。';

  @override
  String get aiToolImageUnderstanding => '圖片理解';

  @override
  String get aiToolImageUnderstandingDesc => '在輸入框新增圖片，視覺模型直接看圖回覆。';

  @override
  String get aiToolFileParse => '檔案解析';

  @override
  String get aiToolFileParseDesc => '在輸入框新增文字檔案，內容隨訊息傳送給模型。';

  @override
  String get aiToolImageGenDesc => '輸入描述生成圖片，按張計費走 AI 額度。';

  @override
  String get aiToolVoiceDesc => '語音輸入與朗讀（裝置系統能力）。';

  @override
  String get aiToolPerUse => '每次約';

  @override
  String get aiToolPerImage => '每張約';

  @override
  String get aiMemoryEnabled => '跨會話記憶';

  @override
  String get aiMemoryDesc => '開啟後記憶條目會在每次對話時提供給模型；臨時對話不使用。';

  @override
  String get aiMemoryAdd => '新增記憶';

  @override
  String get aiMemoryHint => '例如：我住在香港，喜好簡潔回覆';

  @override
  String get aiMemoryEmpty => '還沒有記憶條目';

  @override
  String get aiMemoryClear => '清除全部記憶';

  @override
  String get aiMemoryClearConfirm => '確定清除全部記憶嗎？';

  @override
  String get aiDataExport => '匯出歷史';

  @override
  String get aiDataExportDesc => '複製全部會話 JSON 到剪貼板，可儲存為檔案備份。';

  @override
  String get aiDataImport => '匯入歷史';

  @override
  String get aiDataImportDesc => '貼上此前匯出的 JSON，合併到本機歷史。';

  @override
  String get aiDataImportHint => '貼上匯出的 JSON';

  @override
  String get aiDataImported => '已匯入會話';

  @override
  String get aiDataImportFailed => '匯入失敗：內容不是有效的歷史 JSON。';

  @override
  String get aiDataClear => '清除全部歷史';

  @override
  String get aiDataClearConfirm => '確定清除全部會話歷史嗎？刪除後無法恢復。';

  @override
  String get aiDataTokenStats => 'Token流量統計';

  @override
  String get aiAppearanceTheme => '深淺主題';

  @override
  String get aiAppearanceFontSize => '字型大小';

  @override
  String get aiAppearanceDensity => '訊息密度';

  @override
  String get aiAppearanceDensityCompact => '緊湊';

  @override
  String get aiAppearanceDensityComfortable => '舒適';

  @override
  String get aiAppearanceCodeTheme => '程式碼主題';

  @override
  String get aiAppearanceCodeAuto => '跟隨主題';

  @override
  String get aiAppearanceCodeDark => '深色程式碼';

  @override
  String get aiAppearanceCodeLight => '淺色程式碼';

  @override
  String get aiAppearanceLanguageDesc => '語言在系統設定中切換，全域生效。';

  @override
  String get aiChatImageGenerating => '正在生成圖片…';

  @override
  String get aiChatImageConnectionFailed => '連不上面板（連線逾時或失敗）：請檢查目前節點與路由規則後重試。';

  @override
  String get aiChatImageReceiveTimeout => '生成逾時：圖片可能已生成並扣費，請先到用量頁確認，再決定是否重試。';

  @override
  String get aiChatWebSearching => '正在聯網搜尋…';

  @override
  String get aiSaved => '已儲存';

  @override
  String get authInvalidCredentials => '賬戶或密碼不正確';

  @override
  String get authRateLimited => '嘗試次數過多，請稍後再試';

  @override
  String get authAccountBanned => '賬戶已被停用，請聯繫客服';

  @override
  String get authValidationFailed => '請檢查電郵與密碼格式';

  @override
  String get authEmailExists => '該電郵已註冊，請直接登入';

  @override
  String get authServerError => '伺服器異常，請稍後再試';

  @override
  String get authInsufficientBalance => '餘額不足，請增值（最低 100 元）';

  @override
  String get planDiscontinued => '套餐已取消，全部按餘額按量扣費';

  @override
  String get homeScenePick => '場景優選';

  @override
  String get homeRoutingRule => '路由規則';

  @override
  String get homeScenePickFailedKeepNode => '優選失敗，已保留原節點';

  @override
  String get homeAllNodes => '全部節點';

  @override
  String get accountStatusActive => '餘額充足，按量扣費中';

  @override
  String get accountStatusTrial => '免費試用中，增值後可用全部節點與 AI';

  @override
  String get accountStatusInsufficient => '餘額不足，請增值（最低 100 元）';

  @override
  String get accountStatusBanned => '賬戶已被停用';

  @override
  String get mineAccount => '賬戶';

  @override
  String get mineBalanceRecharge => '餘額增值';

  @override
  String get mineBilling => '賬單';

  @override
  String get mineBillingDesc => '增值、扣費與邀請獎勵記錄';

  @override
  String get mineInvite => '邀請好友';

  @override
  String get mineHelp => '幫助';

  @override
  String get configVpnStats => 'VPN統計';

  @override
  String get configTokenStats => 'Token統計';

  @override
  String get configTestRule => '測試規則';

  @override
  String get aiDrawerImages => '圖像';

  @override
  String get aiDrawerChats => '聊天';

  @override
  String get aiDrawerNew => '新增';

  @override
  String get aiDrawerSearch => '查詢會話';

  @override
  String get aiRenameSession => '重命名';

  @override
  String get aiEmptyGreeting => '今天想聊點什麼？';

  @override
  String get aiPlusMenu => '新增';

  @override
  String get aiClosedFeatured => '閉源精選';

  @override
  String get aiOpenFeatured => '開源精選';

  @override
  String get aiKeyManagement => '密鑰管理';

  @override
  String get aiNewAppKey => '新增應用密鑰';

  @override
  String get aiKeyList => '密鑰清單';

  @override
  String get aiAppKey => '應用密鑰';

  @override
  String get aiCopyRemark => '複製備註';

  @override
  String get settingsAppearance => '外觀';

  @override
  String get settingsNotifications => '通知';

  @override
  String get settingsVoice => '語音';

  @override
  String get settingsAccountSecurity => '賬戶安全與登入';

  @override
  String get settingsStorage => '儲存';

  @override
  String get settingsDataManagement => '數據管理';

  @override
  String get settingsAbout => '關於與私隱聲明';

  @override
  String get nodeDetail => '節點詳情';

  @override
  String get aiDrawerHome => '主頁';
}
