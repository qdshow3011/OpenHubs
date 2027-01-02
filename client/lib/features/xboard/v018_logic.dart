// OpenHubs v0.2.18（第0项+一期）纯逻辑：官方域名、双入口
// failover、官网更新、同步失败明示、未连接探活、场景手工优先。
// UI/网络层只调用不重写口径。品牌全分离：只认 getopenhubs.com。

/// 面板主域名（新装默认）与备域名。
const panelPrimaryHost = 'www.getopenhubs.com';
const panelBackupHost = 'api2.getopenhubs.com';
const defaultPanelBaseUrlV018 = 'https://www.getopenhubs.com';

/// 官方域名顺序：api2（备入口）优先，www/aaa/裸域随后。
/// aaa 保留兼容存量已保存地址。
const officialHosts = [
  'api2.getopenhubs.com',
  'www.getopenhubs.com',
  'aaa.getopenhubs.com',
  'getopenhubs.com',
];

const panelHosts = {
  'www.getopenhubs.com',
  'api2.getopenhubs.com',
  'aaa.getopenhubs.com',
  'getopenhubs.com',
  // 存量订阅链接曾由 admin.open-hubs.com 下发, 认它才能换域重试。
  'admin.open-hubs.com',
};

bool isOfficialHost(String host) => panelHosts.contains(host);

/// 旧版默认后端误指其他产品个人中心，存量保存的
/// 旧域名地址是残留不是用户选择，迁移回 OpenHubs 主域名；
/// 已保存的 getopenhubs 地址（www/aaa/裸域/api2）一律不迁移。
bool isLegacyPanelHost(String host) =>
    host == 'getbesthubs.com' || host.endsWith('.getbesthubs.com');

String migratePanelBaseUrl(String saved) {
  final uri = Uri.tryParse(saved.trim());
  if (uri == null || uri.host.isEmpty) return defaultPanelBaseUrlV018;
  if (isLegacyPanelHost(uri.host)) return defaultPanelBaseUrlV018;
  return saved.trim();
}

/// 官网更新清单（独立清单文件，避免串版）。
List<String> latestJsonUrls() => [
  for (final host in officialHosts)
    'https://$host/downloads/latest-openhubs.json',
];

/// 官方域名下载候选：api2 优先，其余官方域名随后；
/// 非官方 URL 只回自身（可能带 token 的自填订阅不换域名）。
List<String> officialFallbackUrls(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || !panelHosts.contains(uri.host)) return [url];
  return [for (final host in officialHosts) uri.replace(host: host).toString()];
}

/// 可换域名重试的 HTTP 状态：网关/暂停类预期状态。
bool isRetryableHttpStatus(int? status) =>
    status == 502 || status == 503 || status == 504;

/// API 双入口：主 www（aaa/裸域存量地址同为主类）、备 api2。
/// 当前域名连接失败或 502/503/504 时切另一域名并记住一段
/// 时间；备域名失败切回主域名。每请求双域名各至多一次由
/// 调用方保证。用户自填面板地址不改写。
class ApiHostFailover {
  ApiHostFailover({this.remember = const Duration(minutes: 10)});

  final Duration remember;
  DateTime? _backupUntil;

  bool get onBackup =>
      _backupUntil != null && DateTime.now().isBefore(_backupUntil!);

  Uri rewrite(Uri uri) {
    if (!panelHosts.contains(uri.host)) return uri;
    if (onBackup) return uri.replace(host: panelBackupHost);
    return uri;
  }

  /// 标记当前活跃域名失败，返回是否已切换到另一域名。
  bool markActiveFailed(Uri uri) {
    if (!panelHosts.contains(uri.host)) return false;
    if (uri.host == panelBackupHost) {
      _backupUntil = null;
      return true;
    }
    if (onBackup) return false;
    _backupUntil = DateTime.now().add(remember);
    return true;
  }

  /// 失败后重试应去的域名：备失败回主，主失败去备。
  String retryHostFor(Uri failed) =>
      failed.host == panelBackupHost ? panelPrimaryHost : panelBackupHost;
}

/// 同步失败页面明示（不弹窗）：一律明示已保留上次数据。
String syncFailureNotice(Object? error) {
  final text = '$error';
  if (text.contains('connectionError') ||
      text.contains('connectionTimeout') ||
      text.contains('SocketException') ||
      text.contains('Failed host lookup')) {
    return '同步失败：网络连接不上服务器，已保留上次数据，点按重试';
  }
  if (text.contains('500') ||
      text.contains('502') ||
      text.contains('503') ||
      text.contains('504') ||
      text.contains('服务器维护中')) {
    return '同步失败：服务器暂时不可用，已保留上次数据，点按重试';
  }
  return '同步失败：已保留上次数据，点按重试';
}

String _hhmm(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

/// 配置/账号页同步状态明示：最近同步时间/同步中/失败原因。
String syncStatusText({
  required bool busy,
  required DateTime? lastSyncAt,
  required String? syncError,
}) {
  if (busy) return '正在同步…';
  final error = syncError?.trim() ?? '';
  if (error.isNotEmpty) {
    if (error.startsWith('同步失败')) {
      return lastSyncAt == null
          ? error
          : '最近同步 ${_hhmm(lastSyncAt)} 成功，其后$error';
    }
    final short = error.length > 60 ? '${error.substring(0, 60)}…' : error;
    return lastSyncAt == null
        ? '同步失败（$short），已保留上次数据，点按重试'
        : '最近同步 ${_hhmm(lastSyncAt)} 成功，其后同步失败（$short），已保留上次数据，点按重试';
  }
  if (lastSyncAt == null) return '尚未同步，点按立即同步';
  return '最近同步 ${_hhmm(lastSyncAt)} 成功';
}

/// 冷启动/登录后是否立即并行加载订阅：已登录即拉（缓存先行
/// 显示），手动断开照拉不自连；未登录不拉。
bool shouldLoadSubscriptionNow({
  required bool authed,
  required bool manualDisconnected,
}) => authed;

/// 同步与连接解耦：未连接照常同步，仅未登录不跑。
bool shouldSyncNow({required bool authed, required bool connected}) => authed;

/// 未连接探活判定：未登录/无节点先明示，不假报节点全挂。
enum ProbeGate { run, loginFirst, noNodes }

ProbeGate probeGate({required bool authed, required bool hasNodes}) {
  if (!authed) return ProbeGate.loginFirst;
  if (!hasNodes) return ProbeGate.noNodes;
  return ProbeGate.run;
}

String probeGateNotice(ProbeGate gate) => switch (gate) {
  ProbeGate.loginFirst => '请先登录，登录后可测试节点连通性',
  ProbeGate.noNodes => '暂无可用节点，订阅未加载，请刷新订阅或重新登录后重试',
  ProbeGate.run => '',
};

({String text, bool ok}) probeVerdict({
  required int measured,
  required bool hasNodes,
  required bool authed,
  bool? networkOk,
}) {
  final gate = probeGate(authed: authed, hasNodes: hasNodes);
  if (gate != ProbeGate.run) {
    return (text: probeGateNotice(gate), ok: false);
  }
  if (measured > 0) {
    return (text: '已测试全部 $measured 个节点，列表已按延迟从短到长排序', ok: true);
  }
  if (networkOk == false) {
    return (text: '网络不可用，节点连通性未测成；恢复网络后重试', ok: false);
  }
  return (text: '节点连通性测试未完成，请重试或换场景', ok: false);
}

/// traffic.reset 只在核心连接时发；未连接跳过不记 failed。
bool shouldResetCoreTraffic({required bool coreConnected}) => coreConnected;

/// 手工选场景后自动链是否还可继续：手工即取消。
bool autoChainMayContinue({required bool manualSceneChosen}) =>
    !manualSceneChosen;
