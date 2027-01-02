import 'package:shtong/common/print.dart';
import 'package:tobias/tobias.dart';

import 'scheme3.dart';

/// Universal link registered for the app; the server hosts the
/// apple-app-site-association for this domain (same link WeChat
/// returns through). Alipay needs it to resume the app on iOS.
const _alipayUniversalLink = 'https://getopenhubs.com/app/';

/// URL scheme registered in Info.plist for the Alipay return.
const _alipayUrlScheme = 'openhubsalipay';

final _tobias = Tobias();

/// app_id carried by a signed orderStr, for SDK registration;
/// null when absent (registration is optional for payment).
String? alipayAppIdOf(String orderStr) {
  for (final pair in orderStr.split('&')) {
    final eq = pair.indexOf('=');
    if (eq <= 0) continue;
    if (pair.substring(0, eq) == 'app_id') {
      final value = Uri.decodeComponent(pair.substring(eq + 1));
      return value.isEmpty ? null : value;
    }
  }
  return null;
}

/// Whether an SDK result must only be resolved by order query,
/// never by placing a second order (8000 processing, 6004
/// unknown result).
bool alipayResultNeedsOrderQuery(Object? resultStatus) =>
    '$resultStatus' == '8000' || '$resultStatus' == '6004';

/// User-facing outcome of an Alipay SDK result, always naming
/// the resultStatus (and memo when the SDK sends one) instead
/// of a generic cannot-connect line (v0.2.42). Null only for
/// 9000 success; paid truth still comes from order polling.
String? alipayResultMessage(Object? resultStatus, {Object? memo}) {
  final status = '$resultStatus';
  final memoText = memo == null ? '' : '$memo'.trim();
  final detail = memoText.isEmpty
      ? '（支付宝返回 $status）'
      : '（支付宝返回 $status：$memoText）';
  return switch (status) {
    '9000' => null,
    '8000' => '支付宝正在处理$detail，正在查单确认到账，请勿重复支付',
    '6004' => '支付宝支付结果未知$detail，正在查单确认，请勿重复下单或重复支付',
    '6001' => '已取消支付宝支付$detail，可重新发起，或改用微信支付',
    '6002' => '支付宝网络连接出错$detail，请检查网络后重试，或改用微信支付',
    '4000' => '支付宝支付失败$detail，请改用微信支付，或稍后重试',
    _ => '支付宝支付未完成$detail，请改用微信支付，或稍后重试',
  };
}

/// Launches Alipay APP payment with the server-issued orderStr.
/// Returns a message to show, or null on SDK success; the
/// recharge page keeps polling the order either way, and an
/// unknown result is resolved by that query, never a new order.
typedef AlipayLaunchResult = ({
  String? message,
  String resultStatus,
  String memo,
  int elapsedMs,
});

/// 方案3七：orderStr 本地自检不过明示字段名、不调 SDK；
/// resultStatus/memo/耗时入本地日志并由调用方回传 client-result。
Future<AlipayLaunchResult> launchAlipayAppPay(
  String orderStr, {
  int? expectedAmountCents,
  String? expectedTradeNo,
}) async {
  final started = DateTime.now().millisecondsSinceEpoch;
  AlipayLaunchResult done(String? message, String status, [String memo = '']) {
    final elapsed = DateTime.now().millisecondsSinceEpoch - started;
    commonPrint.log(
      'alipay launch scheme=$_alipayUrlScheme resultStatus=$status memo=$memo elapsedMs=$elapsed',
    );
    return (
      message: message,
      resultStatus: status,
      memo: memo,
      elapsedMs: elapsed,
    );
  }

  final issues = alipayOrderStrIssues(
    orderStr,
    expectedAmountCents: expectedAmountCents,
    expectedTradeNo: expectedTradeNo,
  );
  if (issues != null) {
    return done(
      '支付宝支付参数自检未通过（字段：${issues.join('、')}），未调起支付宝，请改用微信支付，或稍后重试',
      'self_check_failed',
      issues.join(','),
    );
  }
  try {
    if (!await _tobias.isAliPayInstalled) {
      return done('未检测到支付宝，请安装支付宝后重试，或改用微信支付', 'not_installed');
    }
    final appId = alipayAppIdOf(orderStr);
    if (appId != null) {
      await _tobias.registerApp(appId, universalLink: _alipayUniversalLink);
    }
    final result = await _tobias.pay(
      orderStr,
      universalLink: _alipayUniversalLink,
    );
    final status = '${result['resultStatus'] ?? ''}';
    final memo = '${result['memo'] ?? result['result'] ?? ''}';
    return done(alipayResultMessage(status, memo: memo), status, memo);
  } catch (e) {
    commonPrint.log('alipay launch error: $e');
    return done('调起支付宝失败，请改用微信支付，或稍后重试', 'launch_error', '$e');
  }
}
