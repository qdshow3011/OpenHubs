import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:riverpod/riverpod.dart';
import 'package:shtong/common/exception.dart';
import 'package:shtong/common/zh_hant_text.dart';
import 'package:shtong/models/profile.dart';

import 'ai_web_chat.dart';
import 'latency_report.dart';
import 'models.dart';
import 'scheme3.dart' hide ApiHostFailover;
import 'v018_logic.dart';
import 'traffic_report.dart';

typedef LatencyReportClientFactory =
    XboardApiClient Function({required String baseUrl, String? authData});

/// Builds the panel client a latency report is sent through. Tests override
/// it with a client backed by a Dio that answers from fixtures.
final latencyReportClientFactoryProvider = Provider<LatencyReportClientFactory>(
  (ref) => XboardApiClient.new,
);

/// The User-Agent the panel sees on subscription fetches. `flclash` is the
/// keyword the panel's ClashMeta generator matches, so the panel answers
/// with Mihomo YAML; `shtong` identifies this client.
const xboardSubscriptionUserAgent = 'shtong/0.2.2 flclash';

/// The panel this build ships pointed at. Advanced settings can replace it;
/// a saved address always wins over this preset.
const defaultPanelBaseUrl = defaultPanelBaseUrlV018;

/// How long an AI generation may take before its first byte (plan4
/// item 4): Dio's receive timeout runs to the response headers, and a
/// reasoning model or an image routinely needs over the 30s the panel
/// calls get, which read as "cannot connect to the server".
const aiGenerationReceiveTimeout = Duration(minutes: 5);

/// Why an image generation failed, split where the user's next step
/// differs: never reached the panel, reached it but no answer came
/// back in time (it may still have generated and charged), or the
/// panel answered with an error of its own.
enum AiImageFailure { connection, receiveTimeout, other }

AiImageFailure aiImageFailureOf(Object error) {
  if (error is! DioException) return AiImageFailure.other;
  return switch (error.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.connectionError => AiImageFailure.connection,
    DioExceptionType.receiveTimeout ||
    DioExceptionType.transformTimeout => AiImageFailure.receiveTimeout,
    DioExceptionType.unknown when error.error is SocketException =>
      AiImageFailure.connection,
    _ => AiImageFailure.other,
  };
}

class XboardException implements ReasonedException {
  const XboardException(this.message, {this.reason, this.statusCode});

  @override
  final String message;

  /// Machine-readable panel reason (invalid_credentials, rate_limited,
  /// account_banned, validation_failed, email_exists, server_error,
  /// insufficient_balance, plan_discontinued, ...), when the panel sent one.
  @override
  final String? reason;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Panel error body -> exception carrying reason/message. Dio throws on
/// non-2xx before the envelope helpers ever see the body, which is how a
/// wrong password used to surface as a generic "server rejected" banner;
/// every request below funnels through here instead.
XboardException xboardExceptionFromBody(Object? body, {int? statusCode}) {
  if (statusCode != null && statusCode >= 500) {
    return XboardException(
      localizeZh('服务器维护中，请稍后再试'),
      reason: 'server_error',
      statusCode: statusCode,
    );
  }
  final decoded = _decodePanelBody(body);
  final map = xboardAsMap(decoded);
  if (map != null) {
    final data = xboardAsMap(map['data']);
    final error = xboardAsMap(map['error']);
    final message = _firstPanelText([
      map['message'],
      data?['message'],
      error?['message'],
      map['error'],
      _validationMessage(map['errors']),
    ]);
    final reason = _firstPanelText([
      map['reason'],
      data?['reason'],
      error?['reason'],
      // 服务端错误码在 error.code（如 402 web_search_insufficient_balance）
      error?['code'],
      map['code'],
    ]);
    if (statusCode == 401 &&
        (message.isEmpty ||
            message.toLowerCase().contains('unauthenticated'))) {
      return XboardException(
        localizeZh('登录已过期，请重新登录 (HTTP 401)'),
        reason: reason.isEmpty ? 'unauthorized' : reason,
        statusCode: statusCode,
      );
    }
    if (message.isNotEmpty || reason.isNotEmpty) {
      return XboardException(
        message.isEmpty ? reason : message,
        reason: reason.isEmpty ? null : reason,
        statusCode: statusCode,
      );
    }
    final status = map['status'];
    if (status != null) {
      return XboardException(
        'Panel request failed'
        '${statusCode == null ? '' : ' (HTTP $statusCode)'}, status: $status',
        statusCode: statusCode,
      );
    }
  }
  if (statusCode == 401) {
    return XboardException(
      localizeZh('登录已过期，请重新登录 (HTTP 401)'),
      reason: 'unauthorized',
      statusCode: 401,
    );
  }
  final base = statusCode == null
      ? 'Panel request failed'
      : 'Panel request failed (HTTP $statusCode)';
  final snippet = decoded is String ? _panelBodySnippet(decoded) : '';
  return XboardException(
    snippet.isEmpty ? base : '$base: $snippet',
    statusCode: statusCode,
  );
}

String _firstPanelText(List<Object?> values) {
  for (final value in values) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (value is num) return value.toString();
  }
  return '';
}

String _validationMessage(Object? errors) {
  if (errors is Map) {
    for (final value in errors.values) {
      final message = _validationMessage(value);
      if (message.isNotEmpty) return message;
    }
  }
  if (errors is List) {
    for (final value in errors) {
      final message = _validationMessage(value);
      if (message.isNotEmpty) return message;
    }
  }
  return errors is String ? errors.trim() : '';
}

/// Human-readable tail of a non-JSON panel body (an HTML error page
/// from Laravel or a proxy). Style/script blocks go first:
/// stripping tags alone leaves their CSS/JS text behind, which is
/// how a 404 once surfaced as "Not Found normalize.css …" in chat.
String _panelBodySnippet(String body) {
  final text = body
      .replaceAll(
        RegExp(
          r'<(style|script)\b[^>]*>.*?</\1>',
          caseSensitive: false,
          dotAll: true,
        ),
        ' ',
      )
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return text.length <= 100 ? text : '${text.substring(0, 100)}…';
}

/// Panel bodies arrive as a decoded map, a JSON string (non-JSON
/// content type, or a proxy relabel), bytes, or JSON with junk around
/// it (BOM, a PHP notice line); all normalize to the same value so a
/// success envelope is accepted in every shape it can arrive in.
Object? _decodePanelBody(Object? body) {
  if (body is Map) return xboardAsMap(body);
  if (body is List<int>) {
    return _decodePanelBody(utf8.decode(body, allowMalformed: true));
  }
  if (body is String) {
    final text = body.replaceFirst('\uFEFF', '').trim();
    if (text.isEmpty) return null;
    for (final candidate in [text, _jsonSlice(text)]) {
      if (candidate == null) continue;
      try {
        final decoded = jsonDecode(candidate);
        return decoded is Map ? xboardAsMap(decoded) : decoded;
      } catch (_) {}
    }
    return body;
  }
  return body;
}

String? _jsonSlice(String text) {
  final start = text.indexOf('{');
  final end = text.lastIndexOf('}');
  if (start < 0 || end <= start) return null;
  final slice = text.substring(start, end + 1);
  return slice == text ? null : slice;
}

/// Dio's transformer throws on a body that is not clean JSON even on
/// HTTP 200, losing the response; returning the raw text lets the
/// envelope parser recover the JSON inside it instead.
Object? _lenientJsonDecode(String text) {
  try {
    return jsonDecode(text);
  } catch (_) {
    return text;
  }
}

bool _isSuccessEnvelope(Map<String, Object?> body, int? statusCode) {
  final status = body['status'];
  if (status == 'success' || status == 'ok' || status == true) return true;
  if (status == 1 || status == '1') return true;
  return status == null &&
      statusCode != null &&
      statusCode >= 200 &&
      statusCode < 300 &&
      body.containsKey('data');
}

class XboardServersResult {
  const XboardServersResult({
    required this.nodes,
    this.etag,
    this.notModified = false,
  });

  final List<XboardNode> nodes;
  final String? etag;
  final bool notModified;
}

class XboardSubscriptionFetch {
  const XboardSubscriptionFetch({required this.body, required this.info});

  final String body;
  final SubscriptionInfo info;
}

String normalizePanelBaseUrl(String raw) {
  var url = raw.trim();
  if (url.isEmpty) return '';
  if (!url.contains('://')) url = 'https://$url';
  while (url.endsWith('/')) {
    url = url.substring(0, url.length - 1);
  }
  return url;
}

bool isValidPanelBaseUrl(String raw) {
  final uri = Uri.tryParse(normalizePanelBaseUrl(raw));
  return uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.isNotEmpty;
}

class XboardApiClient {
  XboardApiClient({
    required String baseUrl,
    Dio? dio,
    this.authData,
    this.userAgent = xboardSubscriptionUserAgent,
  }) : _baseUrl = normalizePanelBaseUrl(baseUrl).isEmpty
           ? defaultPanelBaseUrl
           : normalizePanelBaseUrl(baseUrl),
       _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 15),
               receiveTimeout: const Duration(seconds: 30),
             ),
           ) {
    _dio.transformer = SyncTransformer(jsonDecodeCallback: _lenientJsonDecode);
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final rewritten = failover.rewrite(options.uri);
          if (rewritten != options.uri) {
            options.baseUrl = '';
            options.path = rewritten.toString();
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final options = error.requestOptions;
          // v0.2.18: 连接失败与 502/503/504 同等触发双向切换,
          // 每请求双域名各至多一次; 计费类 POST 不重试防重复扣费。
          final path = options.uri.path;
          final billable =
              path.contains('/ai/') ||
              path.contains('recharge') ||
              path.contains('checkout') ||
              path.contains('/order/');
          final switchable =
              !billable &&
              (error.type == DioExceptionType.connectionError ||
                  error.type == DioExceptionType.connectionTimeout ||
                  error.type == DioExceptionType.sendTimeout ||
                  (error.type == DioExceptionType.badResponse &&
                      isRetryableHttpStatus(error.response?.statusCode)));
          if (switchable &&
              options.extra['oh_failover_tried'] != true &&
              failover.markActiveFailed(options.uri)) {
            options.extra['oh_failover_tried'] = true;
            options.baseUrl = '';
            options.path = options.uri
                .replace(host: failover.retryHostFor(options.uri))
                .toString();
            try {
              handler.resolve(await _dio.fetch(options));
              return;
            } catch (_) {}
          }
          handler.next(error);
        },
      ),
    );
  }

  /// 双入口切换状态跨 client 实例共享（登录前后同一口径）。
  static final failover = ApiHostFailover();

  final String _baseUrl;
  final Dio _dio;

  /// The Sanctum token as the panel returns it, `Bearer ...` included.
  String? authData;

  /// Sent on subscription fetches so the panel returns Mihomo YAML.
  final String userAgent;

  String get baseUrl => _baseUrl;

  Uri _uri(String path, [Map<String, Object?>? query]) {
    final uri = Uri.parse('$_baseUrl$path');
    return query == null
        ? uri
        : uri.replace(
            queryParameters: {
              ...uri.queryParameters,
              ...query.map((key, value) => MapEntry(key, value.toString())),
            },
          );
  }

  bool get hasAuth => authData?.trim().isNotEmpty ?? false;

  Map<String, String> get _authHeaders {
    final raw = authData?.trim() ?? '';
    if (raw.isEmpty) return const {};
    final value = raw.toLowerCase().startsWith('bearer ') ? raw : 'Bearer $raw';
    return {'Authorization': value};
  }

  Map<String, Object?> _envelopeData(Response response) {
    final decoded = _decodePanelBody(response.data);
    final body = xboardAsMap(decoded);
    if (body != null) {
      if (_isSuccessEnvelope(body, response.statusCode)) {
        final data = body['data'];
        final dataMap = xboardAsMap(data);
        if (dataMap != null) return dataMap;
        if (data is List) return {'items': data};
        return {'value': data};
      }
      throw xboardExceptionFromBody(body, statusCode: response.statusCode);
    }
    if (decoded is List && _is2xx(response.statusCode)) {
      return {'items': decoded};
    }
    throw xboardExceptionFromBody(
      response.data,
      statusCode: response.statusCode,
    );
  }

  List<Map<String, Object?>> _envelopeList(Response response) {
    final decoded = _decodePanelBody(response.data);
    final body = xboardAsMap(decoded);
    if (body != null) {
      if (_isSuccessEnvelope(body, response.statusCode)) {
        final data = body['data'];
        if (data is List) return _envelopeItems(data);
        throw const XboardException('Unexpected panel response');
      }
      throw xboardExceptionFromBody(body, statusCode: response.statusCode);
    }
    if (decoded is List && _is2xx(response.statusCode)) {
      return _envelopeItems(decoded);
    }
    throw xboardExceptionFromBody(
      response.data,
      statusCode: response.statusCode,
    );
  }

  List<Map<String, Object?>> _envelopeItems(List<Object?> items) {
    return [for (final item in items) ?xboardAsMap(item)];
  }

  bool _is2xx(int? statusCode) =>
      statusCode != null && statusCode >= 200 && statusCode < 300;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on DioException catch (error) {
      final response = error.response;
      if (response != null) {
        throw xboardExceptionFromBody(
          response.data,
          statusCode: response.statusCode,
        );
      }
      rethrow;
    }
  }

  /// Dio throws when its transformer cannot decode a body (junk around
  /// the JSON) even on HTTP 200; parsing that response here recovers a
  /// success envelope instead of reporting the 200 as a failure.
  Future<T> _guardResponse<T>(
    Future<Response> Function() run,
    T Function(Response response) parse,
  ) async {
    try {
      return parse(await run());
    } on DioException catch (error) {
      final response = error.response;
      if (response != null) return parse(response);
      rethrow;
    }
  }

  Future<Map<String, Object?>> _get(
    String path, [
    Map<String, Object?>? query,
  ]) {
    return _guardResponse(
      () => _dio.getUri(
        _uri(path, query),
        options: Options(headers: _authHeaders),
      ),
      _envelopeData,
    );
  }

  Future<List<Map<String, Object?>>> _getList(
    String path, [
    Map<String, Object?>? query,
  ]) {
    return _guardResponse(
      () => _dio.getUri(
        _uri(path, query),
        options: Options(headers: _authHeaders),
      ),
      _envelopeList,
    );
  }

  Future<Map<String, Object?>> _post(
    String path,
    Map<String, Object?> body, {
    Duration? receiveTimeout,
  }) {
    return _guardResponse(
      () => _dio.postUri(
        _uri(path),
        data: body,
        options: Options(
          headers: {..._authHeaders, 'Content-Type': 'application/json'},
          receiveTimeout: receiveTimeout,
        ),
      ),
      _envelopeData,
    );
  }

  Future<Map<String, Object?>> _postBool(
    String path,
    Map<String, Object?> body,
  ) {
    return _guardResponse(
      () => _dio.postUri(
        _uri(path),
        data: body,
        options: Options(
          headers: {..._authHeaders, 'Content-Type': 'application/json'},
        ),
      ),
      (response) {
        final data = xboardAsMap(_decodePanelBody(response.data));
        if (data != null && _isSuccessEnvelope(data, response.statusCode)) {
          return {'value': data['data']};
        }
        throw xboardExceptionFromBody(
          response.data,
          statusCode: response.statusCode,
        );
      },
    );
  }

  ({String token, String authData, bool isAdmin}) _authFrom(
    Map<String, Object?> data,
  ) {
    final token = xboardAsString(data['token']);
    final authData = xboardAsString(data['auth_data']);
    if (token.isEmpty || authData.isEmpty) {
      throw const XboardException('Panel login returned no token');
    }
    return (
      token: token,
      authData: authData,
      isAdmin: xboardAsBool(data['is_admin']),
    );
  }

  Future<({String token, String authData, bool isAdmin})> login(
    String email,
    String password,
  ) async {
    final identity = parseAccount(email);
    final data = await _post('/api/v1/passport/auth/login', {
      'account': identity.normalized,
      if (identity.kind == AccountKind.email) 'email': identity.normalized,
      if (identity.kind == AccountKind.phone) 'phone': identity.normalized,
      'password': password,
    });
    return _authFrom(data);
  }

  Future<({String token, String authData, bool isAdmin})> register(
    String email,
    String password, {
    String? inviteCode,
  }) async {
    final identity = parseAccount(email);
    final data = await _post('/api/v1/passport/auth/register', {
      'account': identity.normalized,
      if (identity.kind == AccountKind.email) 'email': identity.normalized,
      if (identity.kind == AccountKind.phone) 'phone': identity.normalized,
      'password': password,
      if (inviteCode != null && inviteCode.isNotEmpty)
        'invite_code': inviteCode,
    });
    return _authFrom(data);
  }

  Future<void> forget(String email, String emailCode, String password) async {
    final identity = parseAccount(email);
    await _post('/api/v1/passport/auth/forget', {
      'account': identity.normalized,
      if (identity.kind == AccountKind.email) 'email': identity.normalized,
      if (identity.kind == AccountKind.phone) 'phone': identity.normalized,
      'email_code': emailCode,
      'sms_code': emailCode,
      'password': password,
    });
  }

  Future<Map<String, Object?>?> recoveryInfo() async {
    try {
      return await _post('/api/v1/passport/auth/recovery-info', const {});
    } catch (_) {
      return null;
    }
  }

  Future<void> sendSmsVerify(String account) async {
    await _post('/api/v1/passport/auth/sendSmsVerify', {
      'account': parseAccount(account).normalized,
    });
  }

  Future<Map<String, Object?>> bindPhone(String phone) {
    return _post('/api/v1/user/account/bind-phone', {
      'phone': parseAccount(phone).normalized,
    });
  }

  Future<void> reportClientResult({
    required String tradeNo,
    required String resultStatus,
    String memo = '',
    String channel = 'aliapp',
  }) async {
    await _post('/api/v1/user/balance/recharge/client-result', {
      'trade_no': tradeNo,
      'result_status': resultStatus,
      'memo': memo,
      'channel': channel,
    });
  }

  Future<void> sendEmailVerify(String email) async {
    await _post('/api/v1/passport/comm/sendEmailVerify', {'email': email});
  }

  Future<Map<String, Object?>> guestConfig() {
    return _guardResponse(
      () => _dio.getUri(_uri('/api/v1/guest/comm/config')),
      _envelopeData,
    );
  }

  Future<XboardBootstrap> bootstrap() async {
    return XboardBootstrap.fromJson(
      await _get('/api/v1/user/client/bootstrap'),
    );
  }

  Future<List<XboardAnnouncement>> announcements() async {
    return [
      for (final item in await _getList('/api/v1/user/notice/fetch'))
        XboardAnnouncement.fromJson(item),
    ];
  }

  /// Recommended questions for a new chat (plan5 item 14); the panel
  /// rotates its configurable pool by [seed]. Empty on any shape drift:
  /// the caller falls back to the built-in pool.
  Future<List<String>> aiSuggestedQuestions({
    required int seed,
    int count = 4,
  }) async {
    final data = await _get('/api/v1/user/ai/suggested-questions', {
      'seed': seed,
      'count': count,
    });
    final questions = data['questions'];
    if (questions is! List) return const [];
    return [
      for (final item in questions)
        if (item is Map && item['text'] is String)
          item['text'] as String
        else if (item is String)
          item,
    ];
  }

  Future<List<XboardDevice>> devices() async {
    final data = await _get('/api/v1/user/client/devices');
    final items = data['items'] ?? data['devices'] ?? data['value'];
    if (items is List) {
      return [
        for (final item in items)
          if (xboardAsMap(item) case final map?) XboardDevice.fromJson(map),
      ];
    }
    return const [];
  }

  Future<void> registerDevice({
    required String deviceId,
    required String platform,
  }) async {
    await _postBool('/api/v1/user/client/devices/register', {
      'device_id': deviceId,
      'platform': platform,
    });
  }

  Future<void> removeDevice(String id) async {
    await _postBool('/api/v1/user/client/devices/remove', {'device_id': id});
  }

  Future<XboardUserInfo> userInfo() async {
    return XboardUserInfo.fromJson(await _get('/api/v1/user/info'));
  }

  Future<XboardSubscribe> getSubscribe() async {
    return XboardSubscribe.fromJson(await _get('/api/v1/user/getSubscribe'));
  }

  Future<List<int>> getStat() async {
    final data = await _get('/api/v1/user/getStat');
    final value = data['value'] ?? data['items'];
    if (value is List) return [for (final item in value) xboardAsInt(item)];
    return const [];
  }

  Future<XboardServersResult> serverFetch({String? etag}) {
    return _guardResponse(
      () => _dio.getUri(
        _uri('/api/v1/user/server/fetch'),
        options: Options(
          headers: {
            ..._authHeaders,
            if (etag != null && etag.isNotEmpty) 'If-None-Match': etag,
          },
          validateStatus: (status) =>
              status != null &&
              (status == 304 || (status >= 200 && status < 300)),
        ),
      ),
      (response) {
        if (response.statusCode == 304) {
          return const XboardServersResult(nodes: [], notModified: true);
        }
        final nodes = _envelopeList(response);
        return XboardServersResult(
          nodes: [for (final item in nodes) XboardNode.fromJson(item)],
          etag: response.headers.value('etag'),
        );
      },
    );
  }

  /// The node-group picker answers `{data: {groups, selected_group_ids,
  /// group_id}}`, with or without the usual status envelope; accept
  /// both, and a bare payload.
  Map<String, Object?> _serverGroupsData(Response response) {
    final body = xboardAsMap(response.data);
    if (body == null) {
      throw const XboardException('Unexpected panel response');
    }
    final statusCode = response.statusCode ?? 0;
    if (body['status'] == 'fail' || statusCode >= 400) {
      throw XboardException(
        xboardAsString(body['message'], 'Panel request failed'),
      );
    }
    final data = xboardAsMap(body['data']);
    if (data != null) return data;
    if (body.containsKey('groups') || body.containsKey('selected_group_ids')) {
      return body;
    }
    if (body['status'] == 'success') return const {};
    throw XboardException(
      xboardAsString(body['message'], 'Panel request failed'),
    );
  }

  Future<XboardServerGroups> serverGroups() async {
    final response = await _dio.getUri(
      _uri('/api/v1/user/client/groups'),
      options: Options(
        headers: _authHeaders,
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    return XboardServerGroups.fromJson(_serverGroupsData(response));
  }

  /// Saves the pick; a null [nodeIds] means every node of the
  /// picked groups.
  Future<XboardServerGroups> saveServerGroups(
    List<int> groupIds, {
    List<int>? nodeIds,
  }) async {
    final response = await _dio.postUri(
      _uri('/api/v1/user/client/groups'),
      data: {'group_ids': groupIds, 'node_ids': nodeIds},
      options: Options(
        headers: {..._authHeaders, 'Content-Type': 'application/json'},
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    return XboardServerGroups.fromJson(_serverGroupsData(response));
  }

  /// Own VPN usage. Same endpoint and numbers as the personal center's
  /// traffic page, so the client and the web page cannot disagree.
  Future<XboardVpnUsage> vpnUsage() async {
    return XboardVpnUsage.fromJson(await _get('/api/v1/user/stat/vpnUsage'));
  }

  /// Checkout and recharge answer with a bare `{type, data}` body where
  /// other endpoints use the status envelope; accept both shapes.
  Future<XboardCheckoutResult> _postCheckout(
    String path,
    Map<String, Object?> body,
  ) {
    return _guardResponse(
      () => _dio.postUri(
        _uri(path),
        data: body,
        options: Options(
          headers: {..._authHeaders, 'Content-Type': 'application/json'},
        ),
      ),
      (response) {
        final data = xboardAsMap(_decodePanelBody(response.data));
        if (data == null) {
          throw xboardExceptionFromBody(
            response.data,
            statusCode: response.statusCode,
          );
        }
        if (data['status'] == null && data.containsKey('type')) {
          return XboardCheckoutResult.fromJson(data);
        }
        if (_isSuccessEnvelope(data, response.statusCode)) {
          final inner = xboardAsMap(data['data']);
          if (inner != null) return XboardCheckoutResult.fromJson(inner);
          throw const XboardException('Unexpected panel response');
        }
        throw xboardExceptionFromBody(data, statusCode: response.statusCode);
      },
    );
  }

  Future<XboardBalanceInfo> balanceInfo() async {
    return XboardBalanceInfo.fromJson(await _get('/api/v1/user/balance/info'));
  }

  /// Starts a balance recharge of [amount] fen through payment method
  /// [method]; the result carries the same type/data shapes as checkout.
  Future<XboardCheckoutResult> recharge(
    int amount,
    int method, {
    String platform = '',
  }) {
    return _postCheckout('/api/v1/user/balance/recharge', {
      'amount': amount,
      'method': method,
      if (platform.isNotEmpty) 'platform': platform,
    });
  }

  /// Recharge order status: 0 pending, 1 paid, 2 cancelled.
  Future<int> rechargeCheck(String tradeNo) async {
    final data = await _get('/api/v1/user/balance/check', {
      'trade_no': tradeNo,
    });
    final value = data['value'];
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return xboardAsInt(data['status']);
  }

  Future<XboardPaymentMethodsResult> getPaymentMethodsResult({
    String platform = '',
  }) async {
    final data = await _get('/api/v1/user/balance/payment-methods', {
      if (platform.isNotEmpty) 'platform': platform,
    });
    return XboardPaymentMethodsResult.fromData(data);
  }

  Future<List<XboardPaymentMethod>> getPaymentMethods() async {
    return (await getPaymentMethodsResult()).methods;
  }

  Future<Map<String, Object?>> rewardOverview() =>
      _get('/api/v1/user/reward/overview');

  Future<Map<String, Object?>> rewardActivateDays(int? days) =>
      _post('/api/v1/user/reward/activate-days', {'days': ?days});

  Future<Map<String, Object?>> rewardFirstConnect() =>
      _post('/api/v1/user/reward/first-connect', const {});

  Future<Map<String, Object?>> subscriptionOverview() =>
      _get('/api/v1/user/subscription/overview');

  Future<Map<String, Object?>> subscriptionOpen(
    String planCode, {
    required bool confirmed,
  }) => _post('/api/v1/user/subscription/open', {
    'plan_code': planCode,
    'confirmed': confirmed,
  });

  Future<Map<String, Object?>> subscriptionCancel() =>
      _post('/api/v1/user/subscription/cancel', const {});

  Future<Map<String, Object?>> subscriptionResume() =>
      _post('/api/v1/user/subscription/resume', const {});

  Future<Map<String, Object?>> subscriptionChangePlan(
    String planCode, {
    bool confirmed = false,
  }) => _post('/api/v1/user/subscription/change-plan', {
    'plan_code': planCode,
    'confirmed': confirmed,
  });

  Future<Map<String, Object?>> subscriptionCancelChangePlan() =>
      _post('/api/v1/user/subscription/cancel-change-plan', const {});

  Future<Map<String, Object?>> subscriptionRenew({required bool confirmed}) =>
      _post('/api/v1/user/subscription/renew', {'confirmed': confirmed});

  Future<Map<String, Object?>> subscriptionAutoRenew(bool enabled) =>
      _post('/api/v1/user/subscription/auto-renew', {'enabled': enabled});

  Future<Map<String, Object?>> subscriptionOverage({
    int? capCents,
    bool stop = false,
  }) => _post('/api/v1/user/subscription/overage', {
    'cap_cents': capCents,
    'stop': stop,
  });

  Future<List<XboardTicket>> ticketFetch({int? id}) async {
    final items = await _getList('/api/v1/user/ticket/fetch', {'id': ?id});
    return [for (final item in items) XboardTicket.fromJson(item)];
  }

  Future<XboardTicket> ticketDetail(int id) async {
    final items = await ticketFetch(id: id);
    if (items.isEmpty) throw const XboardException('Ticket does not exist');
    return items.first;
  }

  Future<void> ticketSave(String subject, int level, String message) async {
    await _post('/api/v1/user/ticket/save', {
      'subject': subject,
      'level': level,
      'message': message,
    });
  }

  Future<void> ticketReply(int id, String message) async {
    await _post('/api/v1/user/ticket/reply', {'id': id, 'message': message});
  }

  Future<void> ticketClose(int id) async {
    await _post('/api/v1/user/ticket/close', {'id': id});
  }

  Future<XboardInviteInfo> inviteFetch() async {
    return XboardInviteInfo.fromJson(await _get('/api/v1/user/invite/fetch'));
  }

  Future<void> inviteSave() async {
    await _get('/api/v1/user/invite/save');
  }

  Future<String> resetSecurity() async {
    final data = await _get('/api/v1/user/resetSecurity');
    return xboardAsString(data['subscribe_url'] ?? data['value']);
  }

  Future<XboardAppConfig> appConfigV2() {
    return _guardResponse(
      () => _dio.getUri(
        _uri('/api/v2/client/app/getConfig'),
        options: Options(headers: _authHeaders),
      ),
      (response) {
        final body = xboardAsMap(_decodePanelBody(response.data));
        if (body != null && _isSuccessEnvelope(body, response.statusCode)) {
          final data = xboardAsMap(body['data']);
          return data == null
              ? const XboardAppConfig()
              : XboardAppConfig.fromJson(data);
        }
        throw xboardExceptionFromBody(
          response.data,
          statusCode: response.statusCode,
        );
      },
    );
  }

  Future<XboardAiOverview> aiOverview() async {
    return XboardAiOverview.fromJson(await aiOverviewRaw());
  }

  /// Raw overview payload, so the caller can cache the exact board and
  /// prices the panel sent for the next cold start.
  Future<Map<String, Object?>> aiOverviewRaw() {
    return _get('/api/v1/user/ai/overview');
  }

  Future<XboardAiCreatedKey> aiCreateKey({
    required String name,
    int? monthlySubquotaCents,
    List<String> allowedModels = const [],
    int? expiresAt,
  }) async {
    final data = await _post('/api/v1/user/ai/keys', {
      'name': name,
      if (monthlySubquotaCents != null && monthlySubquotaCents > 0)
        'monthly_subquota_cny_cents': monthlySubquotaCents,
      if (allowedModels.isNotEmpty) 'allowed_models': allowedModels,
      if (expiresAt != null && expiresAt > 0) 'expires_at': expiresAt,
    });
    return XboardAiCreatedKey.fromJson(data);
  }

  /// Key list for 密钥管理; secrets are only shown once at creation.
  Future<List<XboardAiKey>> aiKeys() async {
    final data = await _get('/api/v1/user/ai/keys');
    final keys = data['keys'] ?? data['items'] ?? data['value'];
    if (keys is List) {
      return [
        for (final item in keys)
          if (xboardAsMap(item) case final map?) XboardAiKey.fromJson(map),
      ];
    }
    return const [];
  }

  /// Edit a key's app name / allowed models (plan3 item 9). Panel
  /// contract: POST /api/v1/user/ai/keys/{id}/update with
  /// {name, allowed_models}; an empty allowed_models means all models.
  Future<void> aiUpdateKey(
    int id, {
    required String name,
    List<String> allowedModels = const [],
  }) async {
    await _postBool('/api/v1/user/ai/keys/$id/update', {
      'name': name,
      'allowed_models': allowedModels,
    });
  }

  Future<void> aiDisableKey(int id) async {
    await _postBool('/api/v1/user/ai/keys/$id/disable', const {});
  }

  Future<void> aiEnableKey(int id) async {
    await _postBool('/api/v1/user/ai/keys/$id/enable', const {});
  }

  Future<void> aiDeleteKey(int id) async {
    await _postBool('/api/v1/user/ai/keys/$id/delete', const {});
  }

  Future<XboardAiUsageSummary> aiUsage() async {
    return XboardAiUsageSummary.fromJson(await _get('/api/v1/user/ai/usage'));
  }

  /// Recommended AI apps with per-platform official download URLs.
  Future<List<XboardAiAppRecommendation>> aiAppRecommendations() async {
    final data = await _get('/api/v1/user/ai/app-recommendations');
    final apps = data['apps'];
    if (apps is! List) return const [];
    return [
      for (final item in apps)
        if (xboardAsMap(item) case final map?)
          XboardAiAppRecommendation.fromJson(map),
    ];
  }

  /// Chart aggregates for the usage page: daily spend, by model, by
  /// source, quota, forecast and month comparison over [days] days.
  Future<XboardAiUsageDetail> aiUsageSummary({int days = 30}) async {
    return XboardAiUsageDetail.fromJson(
      await _get('/api/v1/user/ai/usage-summary', {'days': days}),
    );
  }

  /// 图片生成（工具）：prompt -> 图片 data URI，计费走 AI 额度账本。
  Future<AiGeneratedImages> aiGenerateImage({
    required String prompt,
    String? model,
  }) async {
    final data = await _post('/api/v1/user/ai/images', {
      'prompt': prompt,
      if (model != null && model.isNotEmpty) 'model': model,
    }, receiveTimeout: aiGenerationReceiveTimeout);
    final result = aiGeneratedImagesFromJson(data);
    if (result.images.isEmpty) {
      throw const XboardException('图片生成未返回图片，请换个描述重试。');
    }
    return result;
  }

  Future<AiVideoJob> aiGenerateVideo({
    required String prompt,
    String? model,
    int? durationSeconds,
  }) async {
    final data = await _post('/api/v1/user/ai/videos', {
      'prompt': prompt,
      if (model != null && model.isNotEmpty) 'model': model,
      if (durationSeconds != null && durationSeconds > 0)
        'duration': durationSeconds,
    }, receiveTimeout: aiGenerationReceiveTimeout);
    return aiVideoJobFromJson(data);
  }

  Future<AiVideoJob> aiVideoStatus(String jobId) async {
    final data = await _get('/api/v1/user/ai/videos/$jobId');
    return aiVideoJobFromJson(data);
  }

  Future<XboardAiAssistant> aiCreateAssistant({
    required String name,
    String? description,
    required String systemPrompt,
    String? modelId,
    double? temperature,
    double? topP,
    int? maxTokens,
  }) async {
    final data = await _post('/api/v1/user/ai/assistants', {
      'name': name,
      if (description != null && description.isNotEmpty)
        'description': description,
      'system_prompt': systemPrompt,
      if (modelId != null && modelId.isNotEmpty) 'model_id': modelId,
      'temperature': ?temperature,
      'top_p': ?topP,
      'max_tokens': maxTokens == null || maxTokens < 8192 ? 8192 : maxTokens,
    'reasoning': {'effort': 'low', 'exclude': true},
    });
    return XboardAiAssistant.fromJson(data);
  }

  Future<XboardAiAssistant> aiUpdateAssistant(
    int id, {
    required String name,
    String? description,
    required String systemPrompt,
    String? modelId,
    double? temperature,
    double? topP,
    int? maxTokens,
  }) async {
    final data = await _post('/api/v1/user/ai/assistants/$id/update', {
      'name': name,
      'description': description,
      'system_prompt': systemPrompt,
      'model_id': modelId,
      'temperature': temperature,
      'top_p': topP,
      'max_tokens': maxTokens,
    });
    return XboardAiAssistant.fromJson(data);
  }

  Future<void> aiDeleteAssistant(int id) async {
    await _postBool('/api/v1/user/ai/assistants/$id/delete', const {});
  }

  Future<XboardAiMemory> aiCreateMemory(String content) async {
    final data = await _post('/api/v1/user/ai/memories', {'content': content});
    return XboardAiMemory.fromJson(data);
  }

  Future<void> aiDeleteMemory(int id) async {
    await _postBool('/api/v1/user/ai/memories/$id/delete', const {});
  }

  Future<void> aiClearMemories() async {
    await _postBool('/api/v1/user/ai/memories/clear', const {});
  }

  Future<XboardAiChatSetting> aiUpdateChatSettings({
    bool? memoryEnabled,
    String? customInstruction,
    bool? webSearchEnabled,
    bool? autoConnectEnabled,
  }) async {
    final data = await _post('/api/v1/user/ai/chat-settings', {
      'memory_enabled': ?memoryEnabled,
      'custom_instruction': ?customInstruction,
      'web_search_enabled': ?webSearchEnabled,
      // 服务端字段 auto_vpn_enabled（方案12第6项）；旧名并行兼容旧面板
      'auto_vpn_enabled': ?autoConnectEnabled,
      'auto_connect_enabled': ?autoConnectEnabled,
    });
    return XboardAiChatSetting.fromJson(data);
  }

  Future<XboardVpnUsageByNode> vpnUsageByNode({String range = '30d'}) async {
    return XboardVpnUsageByNode.fromJson(
      await _get('/api/v1/user/stat/vpnUsageByNode', {'range': range}),
    );
  }

  /// Panel caps: results max 500, traffic reports max 200 per request.
  /// Chunking here keeps every caller inside the cap; a failed chunk
  /// throws after earlier chunks landed, so a retry only re-sends the
  /// tail the caller still holds.
  Future<Map<String, Object?>> reportLatency(
    List<LatencyReportEntry> entries,
  ) async {
    var last = <String, Object?>{};
    for (var start = 0; start < entries.length; start += 500) {
      final chunk = entries.sublist(
        start,
        start + 500 > entries.length ? entries.length : start + 500,
      );
      last = await _post('/api/v1/user/servers/report-latency', {
        'results': [for (final entry in chunk) entry.toJson()],
      });
    }
    return last;
  }

  /// Reports this device's cumulative per-node, per-day traffic.
  Future<Map<String, Object?>> reportTraffic({
    required String deviceKey,
    required List<TrafficReportEntry> entries,
  }) async {
    var last = <String, Object?>{};
    for (var start = 0; start < entries.length; start += 200) {
      final chunk = entries.sublist(
        start,
        start + 200 > entries.length ? entries.length : start + 200,
      );
      last = await _post('/api/v1/user/servers/report-traffic', {
        'device_key': deviceKey,
        'reports': [for (final entry in chunk) entry.toJson()],
      });
    }
    return last;
  }

  /// Built-in chat over the panel SSE stream: yields each delta as it
  /// arrives so the UI can render the reply while it is still generating.
  /// A non-stream error body (quota exhausted, no entitlement) throws the
  /// panel message, like [aiChat].
  Stream<AiChatStreamEvent> aiChatStream({
    String? model,
    required List<XboardAiChatMessage> messages,
    double? temperature,
    double? topP,
    int? maxTokens,
    AiWebSearchMode webMode = AiWebSearchMode.auto,
    bool temporary = false,
    String? assistantId,
  }) async* {
    // 方案九第7项： a connection that fails before the first token
    // retries once, immediately; once content has streamed, or the
    // panel itself answered with an error, there is no retry (it
    // would double-bill or repeat a verdict).
    var yielded = false;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        await for (final event in _aiChatStream(
          model: model,
          messages: messages,
          temperature: temperature,
          topP: topP,
          maxTokens: maxTokens,
          webMode: webMode,
          temporary: temporary,
          assistantId: assistantId,
        )) {
          if (event.isDelta) yielded = true;
          yield event;
        }
        return;
      } on XboardException {
        rethrow;
      } on DioException catch (error) {
        final connectFailure =
            error.type == DioExceptionType.connectionError ||
            error.type == DioExceptionType.connectionTimeout ||
            error.type == DioExceptionType.sendTimeout;
        if (!yielded && connectFailure && attempt == 0) continue;
        throw _aiChatDioError(error);
      } catch (_) {
        if (!yielded && attempt == 0) continue;
        throw XboardException(localizeZh('AI 连接失败，请检查网络后重试'));
      }
    }
  }

  /// 方案九第7项 prewarm: entering the AI page opens the panel
  /// connection (DNS, TLS, HTTP keep-alive in the shared client) so
  /// the first send reuses it instead of paying the handshake. Any
  /// answer counts; failures are silent because the real request
  /// will surface them in plain language. Panel hosts already route
  /// direct-first with proxy fallback (ShtongHttpOverrides).
  Future<void> prewarm() async {
    // 主备双入口都预热, failover 切换时不付握手代价。
    unawaited(_prewarmHost(panelBackupHost));
    try {
      await _dio.getUri(
        Uri.parse('$_baseUrl/'),
        options: Options(
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
          responseType: ResponseType.plain,
          validateStatus: (_) => true,
        ),
      );
    } catch (_) {}
  }

  Future<void> _prewarmHost(String host) async {
    try {
      await _dio.getUri(
        Uri.https(host, '/'),
        options: Options(
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
          responseType: ResponseType.plain,
          validateStatus: (_) => true,
        ),
      );
    } catch (_) {}
  }

  /// Internal AI apps list; throws on an older panel so the caller
  /// falls back to the built-in seven.
  Future<XboardAiAppsResult> aiInternalApps() async {
    final data = await _get('/api/v1/user/ai/apps');
    return XboardAiAppsResult.fromJson(data);
  }

  /// 角色形象包列表（含 owned/active 与余额）。
  Future<({List<XboardAiPersonaPack> packs, int? balanceCents})>
  aiPersonaPacks() async {
    final data = await _get('/api/v1/user/ai/persona-packs');
    final items = data['packs'] ?? data['items'] ?? data['list'];
    return (
      packs: items is List
          ? [
              for (final item in items)
                if (xboardAsMap(item) case final map?)
                  XboardAiPersonaPack.fromJson(map),
            ]
          : const <XboardAiPersonaPack>[],
      balanceCents: data['balance_cents'] == null
          ? null
          : xboardAsInt(data['balance_cents']),
    );
  }

  Future<Map<String, Object?>> aiBuyPersonaPack(String key) {
    return _post('/api/v1/user/ai/persona-packs/$key/buy', const {});
  }

  Future<Map<String, Object?>> aiActivatePersonaPack(String key) {
    return _post('/api/v1/user/ai/persona-packs/$key/activate', const {});
  }

  Future<XboardAiAppRunResult> aiRunInternalApp(
    String key, {
    required String model,
    required String input,
    Map<String, Object?> options = const {},
    String? sessionId,
  }) async {
    final data = await _post('/api/v1/user/ai/apps/$key/run', {
      'model': model,
      'input': input,
      'options': options,
      // 方案12计数：run 与 usage 上报共用同一次进入的 session_id，
      // 服务端同 session 只计 1 次，不重复计数。
      'session_id': ?sessionId,
    }, receiveTimeout: aiGenerationReceiveTimeout);
    return XboardAiAppRunResult.fromJson(data);
  }

  Future<List<XboardAiAppHistoryItem>> aiInternalAppHistory(String key) async {
    final data = await _get('/api/v1/user/ai/apps/$key/history');
    final items = data['items'] ?? data['history'] ?? data['list'];
    if (items is! List) return const [];
    return [
      for (final item in items)
        if (xboardAsMap(item) case final map?)
          XboardAiAppHistoryItem.fromJson(map),
    ];
  }

  Future<void> aiDeleteInternalAppHistory(int id) async {
    await _postBool('/api/v1/user/ai/apps/history/$id/delete', const {});
  }

  /// 方案十二第3项： one effective use of [key] in this entry,
  /// counted on the account so ordering syncs across devices.
  /// 服务端契约 POST ai/apps/{key}/usage {session_id}：同一次进入
  /// （含 run 已计数）只计 1 次。返回是否成功上报。
  Future<bool> aiRecordAppUsage(String key, {String? sessionId}) async {
    try {
      await _postBool('/api/v1/user/ai/apps/$key/usage', {
        'session_id': ?sessionId,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// 未登录/本机计数登录后合并到账号：POST ai/apps/usage/merge
  /// {items:[{key,count,last_used_at}]}，服务端累加——调用方只传
  /// 尚未合并的增量，避免重复合并双计。
  Future<bool> aiMergeAppUsage(
    List<({String key, int count, int lastUsedAtMs})> items,
  ) async {
    if (items.isEmpty) return true;
    try {
      await _postBool('/api/v1/user/ai/apps/usage/merge', {
        'items': [
          for (final item in items)
            {
              'key': item.key,
              'count': item.count,
              if (item.lastUsedAtMs > 0)
                'last_used_at': DateTime.fromMillisecondsSinceEpoch(
                  item.lastUsedAtMs,
                ).toUtc().toIso8601String(),
            },
        ],
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// AI 历史会话（含服务端已迁移的原联网搜索记录，
  /// source_label=原联网搜索）：GET ai/chat-history。
  Future<List<Map<String, Object?>>> aiChatHistory() async {
    final data = await _get('/api/v1/user/ai/chat-history');
    final items = data['items'];
    if (items is! List) return const [];
    return [
      for (final item in items)
        if (xboardAsMap(item) case final map?) map,
    ];
  }

  Future<void> aiDeleteChatHistory(int id) async {
    await _postBool('/api/v1/user/ai/chat-history/$id/delete', const {});
  }

  Future<List<XboardAiRecommendation>> aiRecommendations() async {
    final data = await _get('/api/v1/user/ai/recommendations');
    return xboardAiRecommendationsFromJson(data['recommendations']) ?? const [];
  }

  Stream<AiChatStreamEvent> _aiChatStream({
    String? model,
    required List<XboardAiChatMessage> messages,
    double? temperature,
    double? topP,
    int? maxTokens,
    AiWebSearchMode webMode = AiWebSearchMode.auto,
    bool temporary = false,
    String? assistantId,
  }) async* {
    final response = await _dio.postUri(
      _uri('/api/v1/user/ai/chat'),
      data: aiChatPayload(
        model: model,
        messages: messages,
        stream: true,
        temperature: temperature,
        topP: topP,
        maxTokens: maxTokens,
        webMode: webMode,
        temporary: temporary,
        assistantId: assistantId,
      ),
      options: Options(
        headers: {..._authHeaders, 'Content-Type': 'application/json'},
        // Short connect timeout so a dead route fails fast into the
        // one retry; generation itself keeps the long receive window.
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: aiGenerationReceiveTimeout,
        responseType: ResponseType.stream,
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    final contentType = response.headers.value('content-type') ?? '';
    // A proxy in front of the panel can relabel the stream; a 200 that
    // is not a JSON/HTML error body is parsed as SSE either way.
    final isStream =
        contentType.contains('text/event-stream') ||
        (response.statusCode == 200 &&
            !contentType.contains('json') &&
            !contentType.contains('html'));
    if (!isStream) {
      final bodyText = await response.data.stream
          .cast<List<int>>()
          .transform(utf8.decoder)
          .join();
      final body = xboardAsMap(_decodePanelBody(bodyText));
      if (body != null && response.statusCode == 200) {
        final data = _isSuccessEnvelope(body, response.statusCode)
            ? (xboardAsMap(body['data']) ?? body)
            : body;
        final content = xboardAiChatContent(data);
        if (content.isNotEmpty) {
          final meta = aiChatWebMetaFromJson(data);
          yield AiChatStreamEvent(
            delta: content,
            sources: meta.sources,
            webSearchUsed: meta.used,
            modelCostCents: meta.modelCost,
            webCostCents: meta.webCost,
          );
          return;
        }
      }
      throw _aiChatStreamError(bodyText, statusCode: response.statusCode);
    }
    var buffer = '';
    var yielded = false;
    var generated = false;
    // 流式末尾 meta 帧：下一行 data 即来源/分列账单对象
    var pendingMetaFrame = false;
    await for (final chunk in response.data.stream.cast<List<int>>().transform(
      utf8.decoder,
    )) {
      buffer += chunk;
      var index = buffer.indexOf('\n');
      while (index >= 0) {
        final line = buffer.substring(0, index);
        buffer = buffer.substring(index + 1);
        if (line.trim() == 'event: openhubs' ||
            line.trim() == 'event: besthubs') {
          pendingMetaFrame = true;
        }
        final error = aiChatStreamError(line);
        if (error != null) throw XboardException(error);
        generated = generated || aiChatStreamGenerated(line);
        final webEvent = aiChatStreamWebEvent(
          line,
          metaFrame: pendingMetaFrame,
        );
        if (webEvent != null) {
          pendingMetaFrame = false;
          yield webEvent;
        }
        final delta = aiChatStreamDelta(line);
        if (delta != null) {
          yielded = true;
          yield AiChatStreamEvent(delta: delta);
        }
        index = buffer.indexOf('\n');
      }
    }
    final error = aiChatStreamError(buffer);
    if (error != null) throw XboardException(error);
    generated = generated || aiChatStreamGenerated(buffer);
    final webEvent = aiChatStreamWebEvent(buffer, metaFrame: pendingMetaFrame);
    if (webEvent != null) yield webEvent;
    final delta = aiChatStreamDelta(buffer);
    if (delta != null) {
      yielded = true;
      yield AiChatStreamEvent(delta: delta);
    }
    // Content-free but already generated/billed (usage or finish chunk):
    // error instead of an empty stream, so the caller never retries
    // non-streaming and double-bills.
    if (!yielded && generated) {
      throw const XboardException('模型没有返回正文（思考内容可能占满了输出额度），请重试或换一个模型。');
    }
  }

  /// Tests a freshly created virtual key end to end: the panel model list
  /// answers only to a valid key, so one call proves the key and the base
  /// URL both work. Runs outside the panel session on purpose.
  Future<bool> testAiKey({
    required String baseUrl,
    required String secret,
  }) async {
    final uri = aiModelsUri(baseUrl);
    try {
      final response = await _dio.getUri(
        uri,
        options: Options(
          headers: {'Authorization': 'Bearer $secret'},
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      return response.statusCode == 200;
    } on DioException {
      return false;
    }
  }

  /// Built-in chat. The reply may arrive in the panel envelope or as a
  /// bare OpenAI-shaped body, so this reads the raw response.
  Future<AiChatReply> aiChat({
    String? model,
    required List<XboardAiChatMessage> messages,
    double? temperature,
    double? topP,
    int? maxTokens,
    AiWebSearchMode webMode = AiWebSearchMode.auto,
    bool temporary = false,
    String? assistantId,
  }) async {
    try {
      return await _guardResponse(
        () => _dio.postUri(
          _uri('/api/v1/user/ai/chat'),
          data: aiChatPayload(
            model: model,
            messages: messages,
            temperature: temperature,
            topP: topP,
            maxTokens: maxTokens,
            webMode: webMode,
            temporary: temporary,
            assistantId: assistantId,
          ),
          options: Options(
            headers: {..._authHeaders, 'Content-Type': 'application/json'},
            receiveTimeout: aiGenerationReceiveTimeout,
          ),
        ),
        (response) {
          final body = xboardAsMap(_decodePanelBody(response.data));
          if (body == null) {
            throw xboardExceptionFromBody(
              response.data,
              statusCode: response.statusCode,
            );
          }
          if (body['status'] == 'fail') {
            throw xboardExceptionFromBody(
              body,
              statusCode: response.statusCode,
            );
          }
          final data = _isSuccessEnvelope(body, response.statusCode)
              ? (xboardAsMap(body['data']) ?? body)
              : body;
          final content = xboardAiChatContent(data);
          if (content.isEmpty) {
            throw const XboardException('模型没有返回正文（思考内容可能占满了输出额度），请重试或换一个模型。');
          }
          final meta = aiChatWebMetaFromJson(data);
          final oh = xboardAsMap(data['openhubs']);
          return AiChatReply(
            content: content,
            sources: meta.sources,
            webSearchUsed: meta.used,
            modelCostCents: meta.modelCost,
            webCostCents: meta.webCost,
            actualModel: xboardAsString(oh?['model']).isEmpty
                ? null
                : xboardAsString(oh?['model']),
            fallbackFrom: xboardAsString(oh?['fallback_from']).isEmpty
                ? null
                : xboardAsString(oh?['fallback_from']),
          );
        },
      );
    } on XboardException {
      rethrow;
    } on DioException catch (error) {
      throw _aiChatDioError(error);
    } catch (_) {
      throw XboardException(localizeZh('AI 连接失败，请重试'));
    }
  }

  XboardException _aiChatDioError(DioException error) {
    final response = error.response;
    if (response != null) {
      final statusCode = response.statusCode;
      if (statusCode == 401) {
        return xboardExceptionFromBody(null, statusCode: statusCode);
      }
      return XboardException(
        localizeZh('AI 请求失败 (HTTP $statusCode)，请重试'),
        statusCode: statusCode,
      );
    }
    return XboardException(localizeZh('AI 连接失败，请检查网络后重试'));
  }

  /// Fetches the Mihomo YAML subscription at [subscribeUrl] with the
  /// `flclash` User-Agent, and parses the traffic header for display.
  Future<XboardSubscriptionFetch> fetchSubscription(String subscribeUrl) =>
      _guard(() => _fetchSubscription(subscribeUrl));

  Future<XboardSubscriptionFetch> _fetchSubscription(
    String subscribeUrl,
  ) async {
    final response = await _dio.getUri(
      Uri.parse(subscribeUrl),
      options: Options(
        headers: {'User-Agent': userAgent},
        responseType: ResponseType.plain,
        validateStatus: (status) =>
            status != null && status >= 200 && status < 300,
      ),
    );
    final body = response.data?.toString() ?? '';
    if (body.isEmpty) throw const XboardException('Empty subscription');
    final userinfo = response.headers.value('subscription-userinfo');
    return XboardSubscriptionFetch(
      body: body,
      info: SubscriptionInfo.formHString(userinfo),
    );
  }
}

/// Delta text carried by one SSE `data:` line of a chat stream, or null
/// when the line carries no new content (`[DONE]`, usage-only chunks,
/// malformed payloads).
/// Models endpoint under an AI base URL. Plain resolve('models') drops
/// the last path segment when the base has no trailing slash
/// (.../v1 -> /models, a 404), so append instead.
Uri aiModelsUri(String baseUrl) {
  final base = Uri.parse(baseUrl.trim());
  final path = base.path.endsWith('/')
      ? '${base.path}models'
      : '${base.path}/models';
  return base.replace(path: path);
}

/// Error message carried by one SSE line (`event: error` payloads and
/// data lines with an error object), or null when the line is clean.
String? aiChatStreamError(String line) {
  final trimmed = line.trim();
  if (!trimmed.startsWith('data:')) return null;
  final payload = trimmed.substring('data:'.length).trim();
  if (payload.isEmpty || payload == '[DONE]') return null;
  Object? parsed;
  try {
    parsed = jsonDecode(payload);
  } catch (_) {
    return null;
  }
  if (parsed is! Map<String, Object?>) return null;
  final error = parsed['error'];
  if (error is Map<String, Object?>) {
    final message = xboardAsString(error['message'], '');
    return message.isEmpty ? 'AI stream error' : message;
  }
  if (error is String && error.isNotEmpty) return error;
  if (parsed['status'] == 'fail') {
    final message = xboardAsString(parsed['message'], '');
    return message.isEmpty ? 'AI stream error' : message;
  }
  return null;
}

/// Whether one SSE line proves the panel already generated (and billed)
/// something: content, a finish reason, or a usage block. An empty
/// stream with none of these is safe to retry non-streaming; with any
/// of them a retry could double-bill.
bool aiChatStreamGenerated(String line) {
  if (aiChatStreamDelta(line) != null) return true;
  final trimmed = line.trim();
  if (!trimmed.startsWith('data:')) return false;
  final payload = trimmed.substring('data:'.length).trim();
  if (payload.isEmpty || payload == '[DONE]') return false;
  Object? parsed;
  try {
    parsed = jsonDecode(payload);
  } catch (_) {
    return false;
  }
  if (parsed is! Map<String, Object?>) return false;
  if (parsed['usage'] != null) return true;
  final choices = parsed['choices'];
  if (choices is List) {
    for (final choice in choices) {
      if (choice is Map<String, Object?> && choice['finish_reason'] != null) {
        return true;
      }
    }
  }
  return false;
}

String? aiChatStreamDelta(String line) {
  final trimmed = line.trim();
  if (!trimmed.startsWith('data:')) return null;
  final payload = trimmed.substring('data:'.length).trim();
  if (payload.isEmpty || payload == '[DONE]') return null;
  Object? parsed;
  try {
    parsed = jsonDecode(payload);
  } catch (_) {
    return null;
  }
  if (parsed is! Map<String, Object?>) return null;
  final choices = parsed['choices'];
  if (choices is! List || choices.isEmpty) return null;
  final first = choices.first;
  if (first is! Map<String, Object?>) return null;
  final delta = first['delta'];
  if (delta is Map<String, Object?>) {
    final content = delta['content'];
    if (content is String && content.isNotEmpty) return content;
  }
  return null;
}

XboardException _aiChatStreamError(String bodyText, {int? statusCode}) {
  if (bodyText.trim().isEmpty) {
    return const XboardException('AI returned no content');
  }
  return xboardExceptionFromBody(bodyText, statusCode: statusCode);
}

/// Chat request body. A null/empty [model] is omitted so the panel's
/// configured default model applies; sampling parameters ride only when
/// set, so an untouched chat sends exactly what it always sent.
Map<String, Object?> aiChatPayload({
  String? model,
  required List<XboardAiChatMessage> messages,
  bool stream = false,
  double? temperature,
  double? topP,
  int? maxTokens,
  bool webSearch = false,
  AiWebSearchMode? webMode,
  bool temporary = false,
  String? assistantId,
}) {
  final mode =
      webMode ?? (webSearch ? AiWebSearchMode.force : AiWebSearchMode.off);
  return {
    if (model != null && model.isNotEmpty) 'model': model,
    'messages': [for (final message in messages) message.toJson()],
    if (stream) 'stream': true,
    'temperature': ?temperature,
    'top_p': ?topP,
    'max_tokens': maxTokens == null || maxTokens < 8192 ? 8192 : maxTokens,
    'reasoning': {'effort': 'low', 'exclude': true},
    // 方案十二第4项服务端契约：只认布尔 web_search——force 传 true
    // 必须检索，off 传 false 本次不检索（开关关/明示不要联网），
    // auto 不传，由服务端按开关+问题是否需外部信息自动判定。
    // web_search_mode 并行下发兼容旧面板。
    'web_search_mode': mode.wire,
    if (mode == AiWebSearchMode.force) 'web_search': true,
    if (mode == AiWebSearchMode.off) 'web_search': false,
    if (temporary) 'temporary': true,
    if (assistantId != null && assistantId.isNotEmpty)
      'assistant_id': assistantId,
  };
}

/// Web-search process/meta event carried by one SSE line, or null.
/// Shapes: `data: {"type":"web_search","status":"searching"}`,
/// a settled `{"type":"web_search","status":"done","sources":[…]}`,
/// or a usage chunk carrying sources/costs beside the delta.
AiChatStreamEvent? aiChatStreamWebEvent(String line, {bool metaFrame = false}) {
  final trimmed = line.trim();
  if (!trimmed.startsWith('data:')) return null;
  final payload = trimmed.substring('data:'.length).trim();
  if (payload.isEmpty || payload == '[DONE]') return null;
  Object? parsed;
  try {
    parsed = jsonDecode(payload);
  } catch (_) {
    return null;
  }
  if (parsed is! Map<String, Object?>) return null;
  final web = xboardAsMap(parsed['web_search']);
  final isWebEvent =
      parsed['type'] == 'web_search' || parsed['event'] == 'web_search';
  // 服务端 meta 帧 data={web_searched,sources,billing}，
  // 无来源时 sources 为空也要结算分列账单，不能丢帧。
  final isMetaFrame =
      metaFrame ||
      parsed['openhubs'] != null ||
      parsed['besthubs'] != null ||
      parsed['web_searched'] != null ||
      parsed['billing'] != null;
  if (!isWebEvent && !isMetaFrame && web == null && parsed['sources'] == null) {
    return null;
  }
  final meta = aiChatWebMetaFromJson(parsed);
  final status = xboardAsString(parsed['status'] ?? web?['status']);
  return AiChatStreamEvent(
    webStatus: status.isEmpty ? null : status,
    sources: meta.sources,
    webSearchUsed: meta.used,
    modelCostCents: meta.modelCost,
    webCostCents: meta.webCost,
    actualModel: xboardAsString(parsed['model']).isEmpty
        ? null
        : xboardAsString(parsed['model']),
    fallbackFrom: xboardAsString(parsed['fallback_from']).isEmpty
        ? null
        : xboardAsString(parsed['fallback_from']),
  );
}

/// 图片生成结果：图片 data URI 列表与本次结算（人民币分）。
typedef AiGeneratedImages = ({List<String> images, String text, int costCents});

/// 解析图片生成响应（面板信封 data 或裸体均可）；无图返回空列表。
AiGeneratedImages aiGeneratedImagesFromJson(Map<String, Object?> json) {
  final data = xboardAsMap(json['data']) ?? json;
  final images = data['images'];
  return (
    images: images is List
        ? [
            for (final item in images)
              if (item is String) item,
          ]
        : const <String>[],
    text: xboardAsString(data['text']),
    costCents: xboardAsInt(data['cost_cents']),
  );
}


typedef AiVideoJob = ({
  String jobId,
  String status,
  String videoUrl,
  String model,
  int costCents,
  String error,
});

AiVideoJob aiVideoJobFromJson(Map<String, Object?> json) {
  final data = xboardAsMap(json['data']) ?? json;
  final urls = data['urls'] ?? data['video_urls'];
  return (
    jobId: xboardAsString(data['job_id'] ?? data['id']),
    status: xboardAsString(data['status'], 'pending'),
    videoUrl: xboardAsString(
      data['video_url'] ??
          (urls is List && urls.isNotEmpty ? urls.first : ''),
    ),
    model: xboardAsString(data['model']),
    costCents: xboardAsInt(data['cost_cents']),
    error: xboardAsString(data['error']),
  );
}

int? aiVideoDurationFromPrompt(String prompt) {
  final match = RegExp(r'(\d{1,3})\s*(?:秒|s\b)').firstMatch(prompt);
  if (match == null) return null;
  final value = int.tryParse(match.group(1)!);
  if (value == null || value <= 0 || value > 60) return null;
  return value;
}
