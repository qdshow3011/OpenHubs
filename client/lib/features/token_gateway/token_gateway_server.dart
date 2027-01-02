import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'token_gateway_models.dart';

typedef CloudKeyResolver = Future<String> Function();
typedef GatewayRequestLogger = void Function(
  String softwareId,
  String model,
  int statusCode,
);

class TokenGatewayServer {
  TokenGatewayServer({
    required this.resolveCloudKey,
    required this.selectedModel,
    required this.forceSelected,
    required this.localKeys,
    required this.knownModelIds,
    required this.catalogModels,
    this.onRequest,
    this.cloudBaseUrl = tokenGatewayCloudBaseUrl,
    this.maxConcurrent = 8,
  });

  final CloudKeyResolver resolveCloudKey;
  final String? Function() selectedModel;
  final bool Function() forceSelected;
  final Map<String, String> Function() localKeys;
  final Set<String> Function() knownModelIds;
  final List<GatewayModel> Function() catalogModels;
  final GatewayRequestLogger? onRequest;
  final String cloudBaseUrl;
  final int maxConcurrent;

  HttpServer? _server;
  var _inFlight = 0;

  bool get running => _server != null;
  int get port => _server?.port ?? tokenGatewayPort;

  Future<void> start({int port = tokenGatewayPort, bool lan = false}) async {
    if (_server != null) return;
    final address = lan
        ? InternetAddress.anyIPv4
        : InternetAddress.loopbackIPv4;
    _server = await HttpServer.bind(address, port);
    _server!.listen(
      (request) => unawaited(_handle(request)),
      onError: (Object _) {},
    );
  }

  Future<void> stop() async {
    final server = _server;
    _server = null;
    await server?.close(force: true);
  }

  String? _softwareIdFor(HttpRequest request) {
    final header =
        request.headers.value('authorization') ??
        request.headers.value('x-api-key') ??
        '';
    final token = header.toLowerCase().startsWith('bearer ')
        ? header.substring(7).trim()
        : header.trim();
    if (token.isEmpty) return null;
    for (final entry in localKeys().entries) {
      if (entry.value == token) return entry.key;
    }
    return null;
  }

  Future<void> _sendJson(
    HttpRequest request,
    int status,
    Map<String, Object?> body,
  ) async {
    request.response.statusCode = status;
    request.response.headers.contentType = ContentType.json;
    request.response.write(jsonEncode(body));
    await request.response.close();
  }

  Map<String, Object?> _error(String message, String code) => {
    'error': {'message': message, 'type': code, 'code': code},
  };

  Future<void> _handle(HttpRequest request) async {
    final path = request.uri.path;
    try {
      if (path == '/health' || path == '/') {
        await _sendJson(request, 200, {
          'status': 'ok',
          'service': 'openhubs-token-gateway',
          'selected_model': selectedModel(),
        });
        return;
      }
      final softwareId = _softwareIdFor(request);
      if (softwareId == null) {
        await _sendJson(
          request,
          401,
          _error('本地虚拟密钥无效，请在 OpenHubs 接入AI页重新配置', 'invalid_api_key'),
        );
        return;
      }
      if (request.method == 'GET' && path == '/v1/models') {
        final selected = selectedModel() ?? '';
        await _sendJson(request, 200, {
          'object': 'list',
          'data': [
            {
              'id': tokenGatewayVirtualModel,
              'object': 'model',
              'owned_by': 'openhubs',
              'selected_model': selected,
            },
            for (final model in catalogModels())
              {'id': model.id, 'object': 'model', 'owned_by': model.vendor},
          ],
        });
        onRequest?.call(softwareId, tokenGatewayVirtualModel, 200);
        return;
      }
      const passthrough = {
        '/v1/chat/completions',
        '/v1/responses',
        '/v1/embeddings',
        '/v1/images/generations',
        '/v1/messages',
      };
      final isGemini = path.startsWith('/v1beta/models/');
      if (request.method != 'POST' ||
          (!passthrough.contains(path) && !isGemini)) {
        await _sendJson(request, 404, _error('不支持的路径：$path', 'not_found'));
        return;
      }
      if (_inFlight >= maxConcurrent) {
        await _sendJson(
          request,
          429,
          _error('本地网关并发已满，请稍后重试', 'rate_limit_exceeded'),
        );
        return;
      }
      _inFlight++;
      try {
        await _proxy(request, softwareId, path, isGemini: isGemini);
      } finally {
        _inFlight--;
      }
    } catch (error) {
      try {
        await _sendJson(
          request,
          502,
          _error('本地网关转发失败：$error', 'gateway_error'),
        );
      } catch (_) {}
    }
  }

  Future<void> _proxy(
    HttpRequest request,
    String softwareId,
    String path, {
    required bool isGemini,
  }) async {
    final rawBody = await utf8.decoder.bind(request).join();
    Map<String, Object?> body;
    try {
      final decoded = rawBody.isEmpty ? const {} : jsonDecode(rawBody);
      body = decoded is Map
          ? Map<String, Object?>.from(decoded)
          : <String, Object?>{};
    } catch (_) {
      await _sendJson(request, 400, _error('请求体不是有效 JSON', 'invalid_request'));
      return;
    }
    final requested = body['model']?.toString();
    final resolved = resolveGatewayModel(
      requested: requested,
      selected: selectedModel(),
      forceSelected: forceSelected(),
      knownModelIds: knownModelIds(),
    );
    if (resolved.isEmpty) {
      await _sendJson(
        request,
        400,
        _error('尚未在 OpenHubs 接入AI页选定模型', 'no_model_selected'),
      );
      return;
    }
    body['model'] = resolved;
    final cloudKey = (await resolveCloudKey()).trim();
    if (cloudKey.isEmpty) {
      await _sendJson(
        request,
        503,
        _error('尚未登录或无可用 AI 虚拟密钥，请打开 OpenHubs 接入AI页完成配置', 'no_cloud_key'),
      );
      return;
    }
    var upstreamPath = path;
    if (isGemini) {
      upstreamPath = path.replaceFirst(
        RegExp(r'^/v1beta/models/[^:]+'),
        '/v1beta/models/$resolved',
      );
    }
    final cloudRoot = cloudBaseUrl.endsWith('/v1')
        ? cloudBaseUrl.substring(0, cloudBaseUrl.length - 3)
        : cloudBaseUrl;
    final upstreamUri = Uri.parse('$cloudRoot$upstreamPath').replace(
      queryParameters: request.uri.queryParameters.isEmpty
          ? null
          : request.uri.queryParameters,
    );
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 30);
    try {
      final upstream = await client.postUrl(upstreamUri);
      upstream.headers.contentType = ContentType.json;
      upstream.headers.set('authorization', 'Bearer $cloudKey');
      upstream.headers.set('x-api-key', cloudKey);
      upstream.headers.set('x-openhubs-source', 'token-gateway');
      upstream.headers.set('x-openhubs-software', softwareId);
      final anthropicVersion = request.headers.value('anthropic-version');
      if (anthropicVersion != null) {
        upstream.headers.set('anthropic-version', anthropicVersion);
      }
      upstream.write(jsonEncode(body));
      final response = await upstream.close();
      request.response.statusCode = response.statusCode;
      final contentType = response.headers.contentType;
      if (contentType != null) {
        request.response.headers.contentType = contentType;
      }
      request.response.headers.set('x-openhubs-model', resolved);
      await response.pipe(request.response);
      onRequest?.call(softwareId, resolved, response.statusCode);
    } on SocketException catch (error) {
      await _sendJson(
        request,
        502,
        _error('无法连接云网关 ad3011：${error.message}', 'upstream_unreachable'),
      );
    } finally {
      client.close(force: true);
    }
  }
}
