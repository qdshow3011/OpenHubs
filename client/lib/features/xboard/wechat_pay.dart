import 'package:fluwx/fluwx.dart';

/// Universal link registered for the WeChat mobile app; the server
/// hosts the apple-app-site-association for this domain.
const _weChatUniversalLink = 'https://getopenhubs.com/app/';

final _fluwx = Fluwx();
String? _registeredAppId;

/// Launches WeChat APP payment with server-issued params.
/// Returns an error message to show, or null once WeChat is open;
/// the paid truth still comes from server order polling.
Future<String?> launchWeChatAppPay(Map<String, String> params) async {
  final appId = params['appid'] ?? '';
  if (appId.isEmpty) return '支付参数不完整，请重新发起支付';
  try {
    if (_registeredAppId != appId) {
      final registered = await _fluwx.registerApi(
        appId: appId,
        universalLink: _weChatUniversalLink,
      );
      if (!registered) return '微信支付初始化失败，请稍后重试';
      _registeredAppId = appId;
    }
    if (!await _fluwx.isWeChatInstalled) {
      return '未检测到微信，请安装微信后重试，或改用支付宝支付';
    }
    final launched = await _fluwx.pay(
      which: Payment(
        appId: appId,
        partnerId: params['partnerid'] ?? '',
        prepayId: params['prepayid'] ?? '',
        packageValue: params['package'] ?? 'Sign=WXPay',
        nonceStr: params['noncestr'] ?? '',
        timestamp: int.tryParse(params['timestamp'] ?? '') ?? 0,
        sign: params['sign'] ?? '',
      ),
    );
    return launched ? null : '调起微信失败，请重试，或改用支付宝支付';
  } catch (_) {
    return '调起微信失败，请重试，或改用支付宝支付';
  }
}
