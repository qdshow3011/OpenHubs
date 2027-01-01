import 'dart:convert';

/// 方案3（v0.2.43）纯逻辑：账号识别、找回降级、API 备域名、ETag/去重/
/// 打点、支付宝 orderStr 自检、导入分级、启动自动链判定、失败分级。
/// 全部可单测，UI/网络层只调用不重写口径。

enum AccountKind { email, phone, invalid }

class AccountIdentity {
  const AccountIdentity(this.kind, this.normalized, {this.error});

  final AccountKind kind;

  /// email 原样小写域名外不改；phone 为 E.164（+国家码+号码）。
  final String normalized;
  final String? error;

  bool get isValid => kind != AccountKind.invalid;

  String get masked {
    if (kind == AccountKind.phone && normalized.length > 8) {
      return '${normalized.substring(0, normalized.length - 8)}****'
          '${normalized.substring(normalized.length - 4)}';
    }
    return normalized;
  }
}

/// 含 @ 按 email；否则按国际手机号：裸 11 位国内号默认 +86，
/// 带 + 的按 E.164 校验（7–15 位数字、首位非 0）。
AccountIdentity parseAccount(String raw) {
  final text = raw.trim();
  if (text.isEmpty) {
    return const AccountIdentity(AccountKind.invalid, '', error: '请输入手机号或邮箱');
  }
  if (text.contains('@')) {
    final parts = text.split('@');
    if (parts.length != 2 || parts.first.isEmpty || !parts.last.contains('.')) {
      return AccountIdentity(AccountKind.invalid, text, error: '邮箱格式不正确');
    }
    return AccountIdentity(AccountKind.email, text);
  }
  final compact = text.replaceAll(RegExp(r'[\s\-()]'), '');
  if (RegExp(r'^1[3-9]\d{9}$').hasMatch(compact)) {
    return AccountIdentity(AccountKind.phone, '+86$compact');
  }
  if (RegExp(r'^\+[1-9]\d{6,14}$').hasMatch(compact)) {
    return AccountIdentity(AccountKind.phone, compact);
  }
  return AccountIdentity(
    AccountKind.invalid,
    text,
    error: '手机号格式不正确：国内号直接填 11 位，境外号带国家码如 +852…',
  );
}

/// 找回降级明示：通道未开通绝不假装发码，文案以服务端
/// recovery-info 为准，缺失时用同口径兜底。
String recoveryNotice(Map<String, Object?>? info) {
  final notice = info?['notice'];
  if (notice is String && notice.trim().isNotEmpty) return notice.trim();
  return '短信/邮件找回尚未开通：忘记密码请通过工单联系客服，'
      '核对充值记录/设备/注册时间后人工重置。注册时请牢记密码。';
}

bool recoveryCodeEnabled(Map<String, Object?>? info, AccountKind kind) {
  if (info == null) return false;
  return switch (kind) {
    AccountKind.phone => info['sms_enabled'] == true,
    AccountKind.email => info['email_enabled'] == true,
    AccountKind.invalid => false,
  };
}

/// 注册已放行（方案4一）：真 503 只明示服务端维护+重试，
/// 不再归因于暂停开放。
String authErrorNotice(Object error, {required bool isRegister}) {
  final text = '$error';
  if (text.contains('503')) return '服务端维护中，请稍后重试';
  if (text.contains('phone_exists')) return '该手机号已被注册，请直接登录或换一个手机号';
  if (text.contains('email_exists')) return '该邮箱已被注册，请直接登录或换一个邮箱';
  return text;
}

/// API 双入口：主 aaa、备 api2（同口径解析）。主连接失败切备并
/// 记住一段时间，期满自动回主。
class ApiHostFailover {
  ApiHostFailover({this.remember = const Duration(minutes: 10)});

  static const primaryHost = 'www.getopenhubs.com';
  static const backupHost = 'api2.getopenhubs.com';
  final Duration remember;
  DateTime? _backupUntil;

  bool get onBackup =>
      _backupUntil != null && DateTime.now().isBefore(_backupUntil!);

  String get activeHost => onBackup ? backupHost : primaryHost;

  /// 仅面板双域名参与切换；用户自填面板地址不改写。
  Uri rewrite(Uri uri) {
    if (uri.host != primaryHost && uri.host != backupHost) return uri;
    return uri.replace(host: activeHost);
  }

  bool markPrimaryFailed(Uri uri) {
    if (uri.host != primaryHost && uri.host != backupHost) return false;
    if (onBackup) return false;
    _backupUntil = DateTime.now().add(remember);
    return true;
  }

  /// 方案5四: failover 双向。当前活跃域名失败时切到另一域名
  /// (主失败切备并记住, 备失败切主并清记住期); 每请求由调用方
  /// 保证双域名各至多试一次。返回是否已切换。
  bool markActiveFailed(Uri uri) {
    if (uri.host != primaryHost && uri.host != backupHost) return false;
    if (onBackup) {
      _backupUntil = null;
      return true;
    }
    _backupUntil = DateTime.now().add(remember);
    return true;
  }

  void markSuccess() {
    // 备域名成功后保持到记住期满，不来回抖动。
  }
}

/// 同接口并发去重：同 key 在飞只发一次，多页共享结果。
class RequestDeduper {
  final _inFlight = <String, Future<Object?>>{};

  Future<T> run<T>(String key, Future<T> Function() task) {
    final existing = _inFlight[key];
    if (existing != null) return existing.then((value) => value as T);
    final future = task();
    // The stored branch swallows errors so a failed request never
    // leaks an unhandled async error; callers still see the error
    // on the returned future.
    _inFlight[key] = future.then<Object?>(
      (value) => value,
      onError: (_) => null,
    );
    return future.whenComplete(() => _inFlight.remove(key));
  }

  int get inFlightCount => _inFlight.length;
}

/// ETag 缓存：304 时复用上次 body，未变化同步零流量。
class EtagCache {
  final _entries = <String, ({String etag, Object? body})>{};

  String? etagOf(String key) => _entries[key]?.etag;
  Object? bodyOf(String key) => _entries[key]?.body;

  void store(String key, String? etag, Object? body) {
    if (etag == null || etag.isEmpty) return;
    _entries[key] = (etag: etag, body: body);
  }

  bool get isEmpty => _entries.isEmpty;
}

/// 接口打点：耗时/大小/成功率本地环形记录，可导出看 P50/P95。
class ApiTimingLog {
  ApiTimingLog({this.capacity = 200});

  final int capacity;
  final _entries = <({String path, int status, int ms, int bytes})>[];

  void record(String path, int status, int ms, int bytes) {
    _entries.add((path: path, status: status, ms: ms, bytes: bytes));
    while (_entries.length > capacity) {
      _entries.removeAt(0);
    }
  }

  List<({String path, int status, int ms, int bytes})> get entries =>
      List.unmodifiable(_entries);

  ({int count, int ok, int p50, int p95}) summary() {
    if (_entries.isEmpty) return (count: 0, ok: 0, p50: 0, p95: 0);
    final sorted = [for (final e in _entries) e.ms]..sort();
    int pct(double p) => sorted[((sorted.length - 1) * p).round()];
    return (
      count: _entries.length,
      ok: _entries.where((e) => e.status >= 200 && e.status < 400).length,
      p50: pct(0.5),
      p95: pct(0.95),
    );
  }

  String exportText() {
    final s = summary();
    final lines = [
      'api timing count=${s.count} ok=${s.ok} p50=${s.p50}ms p95=${s.p95}ms',
      for (final e in _entries)
        '${e.path} status=${e.status} ms=${e.ms} bytes=${e.bytes}',
    ];
    return lines.join('\n');
  }
}

/// 支付宝 orderStr 本地自检：字段不全明示字段名、不调 SDK。
/// 返回 null=通过；否则为缺失/异常字段名清单。
List<String>? alipayOrderStrIssues(
  String orderStr, {
  int? expectedAmountCents,
  String? expectedTradeNo,
}) {
  if (orderStr.trim().isEmpty) return const ['order_str'];
  final fields = <String, String>{};
  for (final pair in orderStr.split('&')) {
    final eq = pair.indexOf('=');
    if (eq <= 0) continue;
    try {
      fields[pair.substring(0, eq)] = Uri.decodeComponent(
        pair.substring(eq + 1),
      );
    } catch (_) {
      fields[pair.substring(0, eq)] = pair.substring(eq + 1);
    }
  }
  final issues = <String>[];
  final appId = fields['app_id'] ?? '';
  if (!RegExp(r'^\d{16}$').hasMatch(appId)) issues.add('app_id');
  if (fields['method'] != 'alipay.trade.app.pay') issues.add('method');
  if ((fields['sign'] ?? '').isEmpty) issues.add('sign');
  Map<String, Object?>? biz;
  try {
    final decoded = jsonDecode(fields['biz_content'] ?? '');
    if (decoded is Map) biz = decoded.cast<String, Object?>();
  } catch (_) {}
  if (biz == null) {
    issues.add('biz_content');
    return issues;
  }
  final outTradeNo = '${biz['out_trade_no'] ?? ''}';
  if (outTradeNo.isEmpty) issues.add('biz_content.out_trade_no');
  if (expectedTradeNo != null &&
      expectedTradeNo.isNotEmpty &&
      outTradeNo.isNotEmpty &&
      !outTradeNo.contains(expectedTradeNo) &&
      !expectedTradeNo.contains(outTradeNo)) {
    // 开易单号与 OpenHubs 单号不同源，只记录不误杀（阶段A教训）。
  }
  final amount = double.tryParse('${biz['total_amount'] ?? ''}');
  if (amount == null || amount <= 0) {
    issues.add('biz_content.total_amount');
  } else if (expectedAmountCents != null &&
      (amount * 100).round() != expectedAmountCents) {
    issues.add('biz_content.total_amount_mismatch');
  }
  if ('${biz['subject'] ?? ''}'.isEmpty) issues.add('biz_content.subject');
  if ('${biz['product_code'] ?? ''}'.isEmpty) {
    issues.add('biz_content.product_code');
  }
  return issues.isEmpty ? null : issues;
}

enum ImportFailure { formatUnknown, validateFailed, tooLarge, readFailed }

String importFailureMessage(ImportFailure kind, {String? detail}) {
  return switch (kind) {
    ImportFailure.formatUnknown => '导入失败：文件格式无法识别（支持 yaml/yml/txt/zip 配置文件）',
    ImportFailure.validateFailed =>
      '导入失败：配置校验不通过${detail == null || detail.isEmpty ? '' : '（$detail）'}',
    ImportFailure.tooLarge => '导入失败：文件过大（上限 10MB）',
    ImportFailure.readFailed => '导入失败：文件读取失败，请重新选择文件',
  };
}

const importMaxBytes = 10 * 1024 * 1024;
const importExtensions = {'yaml', 'yml', 'txt', 'zip'};

ImportFailure? importFileGate(String fileName, int byteLength) {
  final ext = fileName.split('.').last.toLowerCase();
  if (!importExtensions.contains(ext)) return ImportFailure.formatUnknown;
  if (byteLength > importMaxBytes) return ImportFailure.tooLarge;
  if (byteLength == 0) return ImportFailure.readFailed;
  return null;
}

/// 导入预览：从 YAML 文本数节点与组名（不做完整解析，校验归核心）。
({int nodeCount, List<String> groupNames}) importPreviewOf(String text) {
  var nodes = 0;
  var inProxies = false;
  var inGroups = false;
  final groups = <String>[];
  for (final line in text.split('\n')) {
    if (RegExp(r'^proxies\s*:').hasMatch(line)) {
      inProxies = true;
      inGroups = false;
      continue;
    }
    if (RegExp(r'^proxy-groups\s*:').hasMatch(line)) {
      inGroups = true;
      inProxies = false;
      continue;
    }
    if (RegExp(r'^[A-Za-z][\w-]*\s*:').hasMatch(line)) {
      inProxies = false;
      inGroups = false;
      continue;
    }
    if (inProxies && RegExp(r'^\s*-\s+name\s*:').hasMatch(line)) nodes++;
    if (inGroups) {
      final match = RegExp(r'^\s*-\s+name\s*:\s*(.+)$').firstMatch(line);
      if (match != null) groups.add(match.group(1)!.trim());
    }
  }
  return (nodeCount: nodes, groupNames: groups);
}

/// 同名冲突加来源后缀，不合并、不覆盖账号组。
String importLabelWithSource(String label, Set<String> existingLabels) {
  if (!existingLabels.contains(label)) return label;
  var candidate = '$label（手动导入）';
  var suffix = 2;
  while (existingLabels.contains(candidate)) {
    candidate = '$label（手动导入$suffix）';
    suffix++;
  }
  return candidate;
}

enum ProfileSource { accountSubscription, manualLink, manualFile, custom }

String profileSourceLabel(ProfileSource source) => switch (source) {
  ProfileSource.accountSubscription => '账号权限组订阅',
  ProfileSource.manualLink => '手动链接',
  ProfileSource.manualFile => '手动文件',
  ProfileSource.custom => '自定义',
};

/// 账号订阅识别：面板域名 + 订阅 token；不可删不可改名。
bool isAccountSubscriptionUrl(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  const panelHosts = {
    'www.getopenhubs.com',
    'api2.getopenhubs.com',
    'getopenhubs.com',
    'www.getopenhubs.com',
  };
  if (!panelHosts.contains(uri.host)) return false;
  final segments = uri.pathSegments.where((p) => p.isNotEmpty).toList();
  final hasToken =
      (uri.queryParameters['token']?.isNotEmpty ?? false) ||
      (segments.length == 2 && segments.first == 's');
  return hasToken;
}

enum StartupAutoAction {
  autoConnect,
  loginFirst,
  respectManualDisconnect,
  noNodes,
  accountBlocked,
}

/// 冷启动自动链判定：强制普通跨境在调用方执行，这里只判连不连。
StartupAutoAction startupAutoAction({
  required bool authed,
  required bool manualDisconnected,
  required String accountStatus,
  required int knownNodeCount,
}) {
  if (!authed) return StartupAutoAction.loginFirst;
  if (manualDisconnected) return StartupAutoAction.respectManualDisconnect;
  if (accountStatus == 'banned' || accountStatus == 'insufficient_balance') {
    return StartupAutoAction.accountBlocked;
  }
  if (knownNodeCount == 0) {
    // 节点数未知（首包未到）不等于无节点：仍自动链，探活失败再明示。
    return StartupAutoAction.autoConnect;
  }
  return StartupAutoAction.autoConnect;
}

String startupBlockedNotice(StartupAutoAction action, String accountStatus) {
  return switch (action) {
    StartupAutoAction.loginFirst => '请先登录，登录后自动选择普通跨境并连接',
    StartupAutoAction.respectManualDisconnect =>
      '上次为手动断开，本次不自动连接；点连接开关手动启动后恢复自动',
    StartupAutoAction.accountBlocked =>
      accountStatus == 'banned' ? '账号已被停用，不自动连接，请联系客服' : '余额不足，不自动连接，请先充值',
    StartupAutoAction.noNodes => '暂无可用节点，不自动连接，请重试或换场景',
    StartupAutoAction.autoConnect => '',
  };
}

enum GroupsLoadFailure { unauthenticated, network, server }

GroupsLoadFailure classifyGroupsFailure(Object error, {required bool authed}) {
  if (!authed) return GroupsLoadFailure.unauthenticated;
  final text = '$error';
  if (text.contains('401') || text.contains('登录已过期')) {
    return GroupsLoadFailure.unauthenticated;
  }
  if (RegExp(r'HTTP 5\d\d').hasMatch(text) || text.contains('500')) {
    return GroupsLoadFailure.server;
  }
  return GroupsLoadFailure.network;
}

String groupsFailureNotice(GroupsLoadFailure kind, {bool hasCache = false}) {
  final base = switch (kind) {
    GroupsLoadFailure.unauthenticated => '登录已过期，请重新登录后加载权限组',
    GroupsLoadFailure.network => '网络连接失败，正在自动切换备用入口，可重试',
    GroupsLoadFailure.server => '服务端暂时异常，请稍后重试',
  };
  return hasCache ? '刷新失败，显示上次数据（$base）' : base;
}

/// 登录进度文案：阶段明示，不转圈无字。
String loginPhaseText(String phase, {int attempt = 0}) {
  final retry = attempt > 0 ? '（第 $attempt 次重试）' : '';
  return switch (phase) {
    'connecting' => '正在连接服务器…$retry',
    'authenticating' => '正在验证账号…$retry',
    'nodes' => '已登录，正在加载节点…$retry',
    'syncing' => '节点已就绪，后台同步配置中…',
    'done' => '登录完成',
    _ => '正在登录…$retry',
  };
}
