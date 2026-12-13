import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:riverpod/riverpod.dart';
import 'package:shtong/common/exception.dart';
import 'package:shtong/models/profile.dart';

import 'latency_report.dart';
import 'models.dart';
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
const defaultPanelBaseUrl = 'https://aaa.getbesthubs.com';

/// How long an AI generation may take before its first byte (plan4
/// item 4): Dio's receive timeout runs to the response headers, and a
/// reasoning model or an image routinely needs over the 30s the panel
/// calls get, which read as "cannot connect to the server".
const aiGenerationReceiveTimeout = Duration(minutes: 5);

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
  Map<String, Object?>? map;
  if (body is Map<String, Object?>) {
    map = body;
  } else if (body is String && body.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, Object?>) map = decoded;
    } catch (_) {}
  }
  if (map != null) {
    final data = xboardAsMap(map['data']);
    final message = xboardAsString(
      map['message'] ?? data?['message'],
      '',
    ).trim();
    final reason = xboardAsString(map['reason'] ?? data?['reason'], '').trim();
    if (message.isNotEmpty || reason.isNotEmpty) {
      return XboardException(
        message.isEmpty ? reason : message,
        reason: reason.isEmpty ? null : reason,
        statusCode: statusCode,
      );
    }
  }
  return XboardException(
    statusCode == null
        ? 'Panel request failed'
        : 'Panel request failed (HTTP $statusCode)',
    statusCode: statusCode,
  );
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
  }) : _baseUrl = normalizePanelBaseUrl(baseUrl),
       _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 15),
               receiveTimeout: const Duration(seconds: 30),
             ),
           );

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

  Map<String, String> get _authHeaders {
    final authData = this.authData;
    return {
      if (authData != null && authData.isNotEmpty) 'Authorization': authData,
    };
  }

  Map<String, Object?> _envelopeData(Response response) {
    final body = response.data;
    if (body is Map<String, Object?>) {
      if (body['status'] == 'success') {
        final data = body['data'];
        if (data is Map<String, Object?>) return data;
        if (data is List) return {'items': data};
        return {'value': data};
      }
      throw xboardExceptionFromBody(body, statusCode: response.statusCode);
    }
    throw const XboardException('Unexpected panel response');
  }

  List<Map<String, Object?>> _envelopeList(Response response) {
    final body = response.data;
    if (body is Map<String, Object?>) {
      if (body['status'] == 'success') {
        final data = body['data'];
        if (data is List) {
          return [
            for (final item in data)
              if (item is Map<String, Object?>) item,
          ];
        }
        throw const XboardException('Unexpected panel response');
      }
      throw xboardExceptionFromBody(body, statusCode: response.statusCode);
    }
    throw const XboardException('Unexpected panel response');
  }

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

  Future<Map<String, Object?>> _get(
    String path, [
    Map<String, Object?>? query,
  ]) {
    return _guard(() async {
      final response = await _dio.getUri(
        _uri(path, query),
        options: Options(headers: _authHeaders),
      );
      return _envelopeData(response);
    });
  }

  Future<List<Map<String, Object?>>> _getList(
    String path, [
    Map<String, Object?>? query,
  ]) {
    return _guard(() async {
      final response = await _dio.getUri(
        _uri(path, query),
        options: Options(headers: _authHeaders),
      );
      return _envelopeList(response);
    });
  }

  Future<Map<String, Object?>> _post(
    String path,
    Map<String, Object?> body, {
    Duration? receiveTimeout,
  }) {
    return _guard(() async {
      final response = await _dio.postUri(
        _uri(path),
        data: body,
        options: Options(
          headers: {..._authHeaders, 'Content-Type': 'application/json'},
          receiveTimeout: receiveTimeout,
        ),
      );
      return _envelopeData(response);
    });
  }

  Future<Map<String, Object?>> _postBool(
    String path,
    Map<String, Object?> body,
  ) {
    return _guard(() => _postBoolRaw(path, body));
  }

  Future<Map<String, Object?>> _postBoolRaw(
    String path,
    Map<String, Object?> body,
  ) async {
    final response = await _dio.postUri(
      _uri(path),
      data: body,
      options: Options(
        headers: {..._authHeaders, 'Content-Type': 'application/json'},
      ),
    );
    final data = response.data;
    if (data is Map<String, Object?>) {
      if (data['status'] == 'success') return {'value': data['data']};
      throw xboardExceptionFromBody(data, statusCode: response.statusCode);
    }
    throw const XboardException('Unexpected panel response');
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
    final data = await _post('/api/v1/passport/auth/login', {
      'email': email,
      'password': password,
    });
    return _authFrom(data);
  }

  Future<({String token, String authData, bool isAdmin})> register(
    String email,
    String password, {
    String? inviteCode,
  }) async {
    final data = await _post('/api/v1/passport/auth/register', {
      'email': email,
      'password': password,
      if (inviteCode != null && inviteCode.isNotEmpty)
        'invite_code': inviteCode,
    });
    return _authFrom(data);
  }

  Future<void> forget(String email, String emailCode, String password) async {
    await _post('/api/v1/passport/auth/forget', {
      'email': email,
      'email_code': emailCode,
      'password': password,
    });
  }

  Future<void> sendEmailVerify(String email) async {
    await _post('/api/v1/passport/comm/sendEmailVerify', {'email': email});
  }

  Future<Map<String, Object?>> guestConfig() => _guard(_guestConfig);

  Future<Map<String, Object?>> _guestConfig() async {
    final response = await _dio.getUri(_uri('/api/v1/guest/comm/config'));
    return _envelopeData(response);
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

  Future<XboardServersResult> serverFetch({String? etag}) =>
      _guard(() => _serverFetch(etag: etag));

  Future<XboardServersResult> _serverFetch({String? etag}) async {
    final response = await _dio.getUri(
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
    );
    if (response.statusCode == 304) {
      return const XboardServersResult(nodes: [], notModified: true);
    }
    final nodes = _envelopeList(response);
    final responseEtag = response.headers.value('etag');
    return XboardServersResult(
      nodes: [for (final item in nodes) XboardNode.fromJson(item)],
      etag: responseEtag,
    );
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
    return _guard(() => _postCheckoutRaw(path, body));
  }

  Future<XboardCheckoutResult> _postCheckoutRaw(
    String path,
    Map<String, Object?> body,
  ) async {
    final response = await _dio.postUri(
      _uri(path),
      data: body,
      options: Options(
        headers: {..._authHeaders, 'Content-Type': 'application/json'},
      ),
    );
    final data = xboardAsMap(response.data);
    if (data == null) {
      throw const XboardException('Unexpected panel response');
    }
    if (data['status'] == 'success') {
      final inner = xboardAsMap(data['data']);
      if (inner != null) return XboardCheckoutResult.fromJson(inner);
      throw const XboardException('Unexpected panel response');
    }
    if (data.containsKey('type')) return XboardCheckoutResult.fromJson(data);
    throw xboardExceptionFromBody(data, statusCode: response.statusCode);
  }

  Future<XboardBalanceInfo> balanceInfo() async {
    return XboardBalanceInfo.fromJson(await _get('/api/v1/user/balance/info'));
  }

  /// Starts a balance recharge of [amount] fen through payment method
  /// [method]; the result carries the same type/data shapes as checkout.
  Future<XboardCheckoutResult> recharge(int amount, int method) {
    return _postCheckout('/api/v1/user/balance/recharge', {
      'amount': amount,
      'method': method,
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

  Future<List<XboardPaymentMethod>> getPaymentMethods() async {
    return [
      for (final item in await _getList('/api/v1/user/balance/payment-methods'))
        XboardPaymentMethod.fromJson(item),
    ];
  }

  Future<List<XboardTicket>> ticketFetch({int? id}) async {
    final items = await _getList('/api/v1/user/ticket/fetch', {
      if (id != null) 'id': id,
    });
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

  Future<XboardAppConfig> appConfigV2() => _guard(_appConfigV2);

  Future<XboardAppConfig> _appConfigV2() async {
    final response = await _dio.getUri(
      _uri('/api/v2/client/app/getConfig'),
      options: Options(headers: _authHeaders),
    );
    final body = response.data;
    if (body is Map<String, Object?>) {
      if (body['status'] == 'success' && body['data'] is Map<String, Object?>) {
        return XboardAppConfig.fromJson(body['data'] as Map<String, Object?>);
      }
      if (body['status'] == 'success') return const XboardAppConfig();
      throw xboardExceptionFromBody(body, statusCode: response.statusCode);
    }
    throw const XboardException('Unexpected panel response');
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
  Future<AiGeneratedImages> aiGenerateImage({required String prompt}) async {
    final data = await _post(
      '/api/v1/user/ai/images',
      {'prompt': prompt},
      receiveTimeout: aiGenerationReceiveTimeout,
    );
    final result = aiGeneratedImagesFromJson(data);
    if (result.images.isEmpty) {
      throw const XboardException('AI returned no image');
    }
    return result;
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
      if (maxTokens != null && maxTokens > 0) 'max_tokens': maxTokens,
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
  }) async {
    final data = await _post('/api/v1/user/ai/chat-settings', {
      'memory_enabled': ?memoryEnabled,
      'custom_instruction': ?customInstruction,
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
  Stream<String> aiChatStream({
    String? model,
    required List<XboardAiChatMessage> messages,
    double? temperature,
    double? topP,
    int? maxTokens,
    bool webSearch = false,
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
        webSearch: webSearch,
        temporary: temporary,
        assistantId: assistantId,
      ),
      options: Options(
        headers: {..._authHeaders, 'Content-Type': 'application/json'},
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
          .transform(utf8.decoder)
          .join();
      throw _aiChatStreamError(bodyText);
    }
    var buffer = '';
    var yielded = false;
    var generated = false;
    await for (final chunk in response.data.stream.transform(utf8.decoder)) {
      buffer += chunk;
      var index = buffer.indexOf('\n');
      while (index >= 0) {
        final line = buffer.substring(0, index);
        buffer = buffer.substring(index + 1);
        final error = aiChatStreamError(line);
        if (error != null) throw XboardException(error);
        generated = generated || aiChatStreamGenerated(line);
        final delta = aiChatStreamDelta(line);
        if (delta != null) {
          yielded = true;
          yield delta;
        }
        index = buffer.indexOf('\n');
      }
    }
    final error = aiChatStreamError(buffer);
    if (error != null) throw XboardException(error);
    generated = generated || aiChatStreamGenerated(buffer);
    final delta = aiChatStreamDelta(buffer);
    if (delta != null) {
      yielded = true;
      yield delta;
    }
    // Content-free but already generated/billed (usage or finish chunk):
    // error instead of an empty stream, so the caller never retries
    // non-streaming and double-bills.
    if (!yielded && generated) {
      throw const XboardException('AI returned no content');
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
  Future<String> aiChat({
    String? model,
    required List<XboardAiChatMessage> messages,
    double? temperature,
    double? topP,
    int? maxTokens,
    bool webSearch = false,
    bool temporary = false,
    String? assistantId,
  }) {
    return _guard(
      () => _aiChat(
        model: model,
        messages: messages,
        temperature: temperature,
        topP: topP,
        maxTokens: maxTokens,
        webSearch: webSearch,
        temporary: temporary,
        assistantId: assistantId,
      ),
    );
  }

  Future<String> _aiChat({
    String? model,
    required List<XboardAiChatMessage> messages,
    double? temperature,
    double? topP,
    int? maxTokens,
    bool webSearch = false,
    bool temporary = false,
    String? assistantId,
  }) async {
    final response = await _dio.postUri(
      _uri('/api/v1/user/ai/chat'),
      data: aiChatPayload(
        model: model,
        messages: messages,
        temperature: temperature,
        topP: topP,
        maxTokens: maxTokens,
        webSearch: webSearch,
        temporary: temporary,
        assistantId: assistantId,
      ),
      options: Options(
        headers: {..._authHeaders, 'Content-Type': 'application/json'},
        receiveTimeout: aiGenerationReceiveTimeout,
      ),
    );
    final body = xboardAsMap(response.data);
    if (body == null) {
      throw const XboardException('Unexpected panel response');
    }
    if (body['status'] == 'fail') {
      throw xboardExceptionFromBody(body, statusCode: response.statusCode);
    }
    final data = body['status'] == 'success'
        ? (xboardAsMap(body['data']) ?? body)
        : body;
    final content = xboardAiChatContent(data);
    if (content.isEmpty) {
      throw const XboardException('AI returned no content');
    }
    return content;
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

XboardException _aiChatStreamError(String bodyText) {
  try {
    final body = jsonDecode(bodyText);
    if (body is Map<String, Object?>) {
      final message = xboardAsString(body['message'], '');
      if (message.isNotEmpty) return XboardException(message);
      final data = xboardAsMap(body['data']);
      final inner = data == null ? '' : xboardAsString(data['message'], '');
      if (inner.isNotEmpty) return XboardException(inner);
      final error = xboardAsMap(body['error']);
      final errorMessage = error == null
          ? ''
          : xboardAsString(error['message'], '');
      if (errorMessage.isNotEmpty) return XboardException(errorMessage);
    }
  } catch (_) {}
  return const XboardException('AI returned no content');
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
  bool temporary = false,
  String? assistantId,
}) {
  return {
    if (model != null && model.isNotEmpty) 'model': model,
    'messages': [for (final message in messages) message.toJson()],
    if (stream) 'stream': true,
    'temperature': ?temperature,
    'top_p': ?topP,
    if (maxTokens != null && maxTokens > 0) 'max_tokens': maxTokens,
    if (webSearch) 'web_search': true,
    if (temporary) 'temporary': true,
    if (assistantId != null && assistantId.isNotEmpty)
      'assistant_id': assistantId,
  };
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
