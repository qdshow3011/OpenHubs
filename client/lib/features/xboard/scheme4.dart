// 方案4（v0.2.44）纯逻辑：启动立即加载订阅、未连接探活判定、
// 未连接同步状态明示。UI/网络层只调用不重写口径。

/// 冷启动/登录后是否立即加载订阅：已登录即拉，与探活/自动连接
/// 并行；手动断开照拉（数据新鲜与连接开关解耦）；未登录不拉
/// （无 token），登录成功同一链立即触发。
bool shouldLoadSubscriptionNow({
  required bool authed,
  required bool manualDisconnected,
}) => authed;

/// 未连接探活判定：探活与连接开关解耦，核心探活模式启动、
/// 不接管系统流量；未登录/无节点先明示，不假报节点全挂。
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

/// 探活结论：全失败且面板也连不上是网络问题，不假报节点全挂；
/// 未连接也能测，结论不再要求先连接 VPN。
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

String _hhmm(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

/// 最近同步状态：时间与结果明示，未连接同步成功有据可查；
/// 失败带原因，不靠猜。同步不依赖 VPN 连接状态。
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
        ? '同步失败（$short），点按重试'
        : '最近同步 ${_hhmm(lastSyncAt)} 成功，其后同步失败（$short），点按重试';
  }
  if (lastSyncAt == null) return '尚未同步，点按立即同步';
  return '最近同步 ${_hhmm(lastSyncAt)} 成功';
}

/// 同步触发与连接解耦：启动/前台恢复/网络切换/定时/手动，
/// 未连接与已连接均照常；仅未登录不跑（无 token）。
bool shouldSyncNow({required bool authed, required bool connected}) => authed;
