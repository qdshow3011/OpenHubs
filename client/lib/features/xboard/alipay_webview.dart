import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// HTML that auto-submits the signed Alipay form inside the
/// WebView, so the cashier is the first page the user sees and
/// no intermediate page ever shows (v0.2.40).
String alipayFormHtml(String action, Map<String, String> fields) {
  String esc(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('"', '&quot;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
  final inputs = [
    for (final entry in fields.entries)
      '<input type="hidden" name="${esc(entry.key)}" '
          'value="${esc(entry.value)}">',
  ].join();
  return '<!DOCTYPE html><html><head><meta charset="utf-8">'
      '<meta name="viewport" content="width=device-width,'
      'initial-scale=1"></head><body>'
      '<form id="pay" method="post" action="${esc(action)}">'
      '$inputs</form>'
      '<script>document.getElementById("pay").submit();</script>'
      '</body></html>';
}

/// Same signed parameters as a GET URL, for the system-browser
/// fallback when the WebView cannot load the cashier.
String alipayFallbackUrl(String action, Map<String, String> fields) {
  final uri = Uri.parse(action);
  return uri
      .replace(queryParameters: {...uri.queryParameters, ...fields})
      .toString();
}

/// True when [url] is the cashier returning to the recharge page
/// marker the server issued with this order.
bool isAlipayReturnUrl(String url, String returnMarker) {
  if (returnMarker.isNotEmpty && url.contains(returnMarker)) {
    return true;
  }
  final uri = Uri.tryParse(url);
  return uri != null &&
      uri.path.endsWith('/recharge') &&
      uri.queryParameters.containsKey('out_trade_no');
}

/// Schemes the cashier uses to wake the Alipay app; anything that
/// is not a web page leaves the WebView through the system.
bool isExternalAppScheme(String url) {
  final scheme = Uri.tryParse(url)?.scheme.toLowerCase() ?? '';
  return scheme.isNotEmpty &&
      !const {'http', 'https', 'about', 'data', 'blob'}.contains(scheme);
}

/// Android intent:// wake-up links become their inner scheme URL
/// so url_launcher can hand them to the Alipay app.
String intentToSchemeUrl(String url) {
  if (!url.startsWith('intent://')) return url;
  final hash = url.indexOf('#Intent');
  if (hash < 0) return url;
  final rest = url.substring('intent://'.length, hash);
  final fragment = url.substring(hash);
  final match = RegExp(r'scheme=([^;]+)').firstMatch(fragment);
  if (match == null) return url;
  return '${match.group(1)}://$rest';
}

/// In-app Alipay cashier (v0.2.40). Pops with 'returned' when the
/// cashier navigates back to the recharge marker, 'fallback'
/// after handing the payment to the system browser, or null when
/// the user closes it. The recharge page checks the order and
/// refreshes in every case.
class AlipayWebViewPage extends StatefulWidget {
  const AlipayWebViewPage({
    super.key,
    this.formAction,
    this.formFields = const {},
    this.payUrl,
    this.returnMarker = '',
  });

  final String? formAction;
  final Map<String, String> formFields;
  final String? payUrl;
  final String returnMarker;

  @override
  State<AlipayWebViewPage> createState() => _AlipayWebViewPageState();
}

class _AlipayWebViewPageState extends State<AlipayWebViewPage> {
  late final WebViewController _controller;
  Timer? _slowTimer;
  var _finishedOnce = false;
  var _failed = false;
  var _slow = false;
  var _popped = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _onNavigationRequest,
          onPageFinished: (_) {
            _finishedOnce = true;
            _slowTimer?.cancel();
            if (mounted && (_failed || _slow)) {
              setState(() {
                _failed = false;
                _slow = false;
              });
            }
          },
          onWebResourceError: (error) {
            if ((error.isForMainFrame ?? false) && !_finishedOnce && mounted) {
              setState(() => _failed = true);
            }
          },
          onUrlChange: (change) {
            final url = change.url ?? '';
            if (isAlipayReturnUrl(url, widget.returnMarker)) {
              _pop('returned');
            }
          },
        ),
      );
    _load();
    _slowTimer = Timer(const Duration(seconds: 25), () {
      if (mounted && !_finishedOnce && !_failed) {
        setState(() => _slow = true);
      }
    });
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    super.dispose();
  }

  void _load() {
    final action = widget.formAction;
    if (action != null && widget.formFields.isNotEmpty) {
      unawaited(
        _controller.loadHtmlString(alipayFormHtml(action, widget.formFields)),
      );
    } else if (widget.payUrl != null) {
      unawaited(_controller.loadRequest(Uri.parse(widget.payUrl!)));
    }
  }

  void _pop(String result) {
    if (_popped || !mounted) return;
    _popped = true;
    Navigator.of(context).pop(result);
  }

  Future<NavigationDecision> _onNavigationRequest(
    NavigationRequest request,
  ) async {
    final url = request.url;
    if (isAlipayReturnUrl(url, widget.returnMarker)) {
      _pop('returned');
      return NavigationDecision.prevent;
    }
    if (isExternalAppScheme(url)) {
      // Wake the Alipay app; if it is not installed the cashier
      // page stays put and the user can still pay inside it.
      try {
        await launchUrl(
          Uri.parse(intentToSchemeUrl(url)),
          mode: LaunchMode.externalApplication,
        );
      } catch (_) {}
      return NavigationDecision.prevent;
    }
    return NavigationDecision.navigate;
  }

  String get _fallbackUrl {
    final action = widget.formAction;
    if (action != null && widget.formFields.isNotEmpty) {
      return alipayFallbackUrl(action, widget.formFields);
    }
    return widget.payUrl ?? '';
  }

  Future<void> _openInBrowser() async {
    final url = _fallbackUrl;
    if (url.isEmpty) return;
    var launched = false;
    try {
      launched = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      launched = false;
    }
    if (launched) _pop('fallback');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      title: localizeZh('支付宝网页支付'),
      body: Column(
        children: [
          if (_failed || _slow)
            generateSection(
              items: [
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.warning),
                  title: Text(
                    localizeZh(_failed ? '支付宝收银台载入失败' : '支付宝收银台载入较慢'),
                  ),
                  subtitle: Text(localizeZh('可改用系统浏览器打开收银台，支付后返回本页自动确认到账')),
                ),
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.openExternal),
                  title: Text(localizeZh('在浏览器打开')),
                  onPressed: () => unawaited(_openInBrowser()),
                ),
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.refresh),
                  title: Text(localizeZh('重新载入')),
                  onPressed: () {
                    setState(() {
                      _failed = false;
                      _slow = false;
                    });
                    _load();
                  },
                ),
              ],
            ),
          Expanded(child: WebViewWidget(controller: _controller)),
        ],
      ),
    );
  }
}
