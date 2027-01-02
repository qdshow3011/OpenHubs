import 'dart:convert';
import 'dart:io';

import 'package:shtong/features/token_gateway/token_gateway_models.dart';
import 'package:shtong/features/token_gateway/token_gateway_server.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('model categories contract', () {
    test('parses version and three categories capped at 20', () {
      final categories = ModelCategories.fromJson({
        'version': 7,
        'updated_at': '2027-01-02T10:00:00+08:00',
        'labels': {'top': '顶级大模型', 'value': '性价比大模型', 'free': '免费大模型'},
        'categories': [
          {'key': 'top', 'label': '顶级大模型', 'count': 20, 'models': []},
        ],
        'counts': {'top': 20, 'value': 20, 'free': 11},
        'top': [
          for (var i = 0; i < 25; i++)
            {
              'id': 'top-$i',
              'name': 'Top $i',
              'provider': 'openrouter',
              'company': 'Vendor',
              'category': 'top',
              'category_label': '顶级大模型',
              'rank': i + 1,
              'tags': ['推理'],
              'capabilities': ['代码'],
              'context_length': 200000,
              'available': true,
            },
        ],
        'value': [
          {'id': 'value-1', 'name': 'Value 1', 'available': false},
        ],
        'free': [
          for (var i = 0; i < 11; i++) {'id': 'free-$i', 'name': 'Free $i'},
        ],
      });
      expect(categories.version, 7);
      expect(categories.top, hasLength(20));
      expect(categories.free, hasLength(11));
      expect(categories.value.single.available, isFalse);
      expect(categories.categoryOf('free-0'), 'free');
      expect(categories.top.first.vendor, 'Vendor');
      expect(categories.top.first.tags, containsAll(['推理', '代码']));
      expect(categories.top.first.contextLabel, '200K 上下文');
    });

    test('empty payload stays empty, no fake list', () {
      final categories = ModelCategories.fromJson(const {});
      expect(categories.isEmpty, isTrue);
    });
  });

  group('model mapping', () {
    test('virtual name maps to selected', () {
      expect(
        resolveGatewayModel(
          requested: 'openhubs-auto',
          selected: 'model-a',
          forceSelected: false,
          knownModelIds: const {'model-a', 'model-b'},
        ),
        'model-a',
      );
    });

    test('known requested model respected unless forced', () {
      expect(
        resolveGatewayModel(
          requested: 'model-b',
          selected: 'model-a',
          forceSelected: false,
          knownModelIds: const {'model-a', 'model-b'},
        ),
        'model-b',
      );
      expect(
        resolveGatewayModel(
          requested: 'model-b',
          selected: 'model-a',
          forceSelected: true,
          knownModelIds: const {'model-a', 'model-b'},
        ),
        'model-a',
      );
    });

    test('unknown requested model falls back to selected', () {
      expect(
        resolveGatewayModel(
          requested: 'nope',
          selected: 'model-a',
          forceSelected: false,
          knownModelIds: const {'model-a'},
        ),
        'model-a',
      );
    });
  });

  group('software catalog and config merge', () {
    test('true-auto is the four plus scheme3 upgrades', () {
      final auto = tokenGatewaySoftware
          .where((software) => software.level == SoftwareLevel.auto)
          .map((software) => software.id)
          .toSet();
      expect(auto, {
        'claude-code',
        'codex',
        'cherry-studio',
        'env-vars',
        'continue',
        'opencode',
        'aider',
      });
    });

    test('workbuddy guided with auxiliary model step', () {
      final workBuddy = tokenGatewaySoftware.singleWhere(
        (software) => software.id == 'workbuddy',
      );
      expect(workBuddy.level, SoftwareLevel.guided);
      expect(workBuddy.guide, contains('辅助任务模型'));
      expect(workBuddy.guide, contains('官方积分'));
      final text = guidedConfigText(
        workBuddy,
        baseUrl: tokenGatewayLocalBaseUrl,
        apiKey: 'oh-local-test',
        model: 'real-model',
      );
      expect(text, contains('Model: real-model'));
    });

    test('claude merge keeps other keys', () {
      final merged = mergeClaudeSettings(
        {
          'theme': 'dark',
          'env': {'OTHER': '1'},
        },
        rootUrl: tokenGatewayLocalRootUrl,
        apiKey: 'oh-local-test',
      );
      expect(merged['theme'], 'dark');
      final env = merged['env'] as Map;
      expect(env['OTHER'], '1');
      expect(env['ANTHROPIC_BASE_URL'], 'http://127.0.0.1:3011');
      expect(env['ANTHROPIC_AUTH_TOKEN'], 'oh-local-test');
    });

    test('codex merge keeps other tables, replaces provider', () {
      final merged = mergeCodexToml(
        'model = "old"\n\n[profiles.x]\nmodel = "keep"\n\n'
        '[model_providers.openhubs]\nbase_url = "old"\n',
        baseUrl: tokenGatewayLocalBaseUrl,
        apiKey: 'oh-local-test',
      );
      expect(merged, contains('model_provider = "openhubs"'));
      expect(merged, contains('base_url = "http://127.0.0.1:3011/v1"'));
      expect(merged, contains('[profiles.x]'));
      expect(merged, contains('model = "keep"'));
      expect(merged, isNot(contains('base_url = "old"')));
    });

    test('cherry deep link carries provider payload', () {
      final link = cherryStudioDeepLink(
        baseUrl: tokenGatewayLocalBaseUrl,
        apiKey: 'oh-local-test',
        model: 'model-a',
      );
      expect(link, startsWith('cherrystudio://providers/api-keys?v=1&data='));
      final data = Uri.parse(link).queryParameters['data']!;
      final payload = jsonDecode(utf8.decode(base64Url.decode(data))) as Map;
      expect(payload['apiHost'], tokenGatewayLocalBaseUrl);
      expect(payload['apiKey'], 'oh-local-test');
    });
  });

  group('local gateway server', () {
    late HttpServer upstream;
    late TokenGatewayServer gateway;
    late int gatewayPort;
    String? upstreamModel;
    String? upstreamAuth;

    setUp(() async {
      HttpOverrides.global = null;
      upstreamModel = null;
      upstreamAuth = null;
      upstream = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      upstream.listen((request) async {
        upstreamAuth = request.headers.value('authorization');
        final body = await utf8.decoder.bind(request).join();
        upstreamModel = (jsonDecode(body) as Map)['model'] as String?;
        request.response.headers.contentType = ContentType(
          'text',
          'event-stream',
        );
        request.response.write('data: {"choices":[]}\n\n');
        await request.response.close();
      });
      gateway = TokenGatewayServer(
        resolveCloudKey: () async => 'cloud-key',
        selectedModel: () => 'model-a',
        forceSelected: () => false,
        localKeys: () => const {'cursor': 'oh-local-test'},
        knownModelIds: () => const {'model-a', 'model-b'},
        catalogModels: () => const [
          GatewayModel(id: 'model-a', name: 'Model A'),
        ],
        cloudBaseUrl: 'http://127.0.0.1:${upstream.port}/v1',
      );
      await gateway.start(port: 0);
      gatewayPort = gateway.port;
    });

    tearDown(() async {
      await gateway.stop();
      await upstream.close(force: true);
    });

    Future<HttpClientResponse> call(
      String method,
      String path, {
      String? key,
      Map<String, Object?>? body,
    }) async {
      final client = HttpClient();
      final request = await client.openUrl(
        method,
        Uri.parse('http://127.0.0.1:$gatewayPort$path'),
      );
      if (key != null) request.headers.set('authorization', 'Bearer $key');
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }
      final response = await request.close();
      client.close(force: true);
      return response;
    }

    test('rejects missing local key', () async {
      final response = await call('GET', '/v1/models');
      expect(response.statusCode, 401);
      await response.drain<void>();
    });

    test('lists virtual model plus catalog', () async {
      final response = await call('GET', '/v1/models', key: 'oh-local-test');
      final text = await utf8.decoder.bind(response).join();
      expect(response.statusCode, 200);
      expect(text, contains('openhubs-auto'));
      expect(text, contains('model-a'));
    });

    test('chat maps virtual model and streams upstream', () async {
      final response = await call(
        'POST',
        '/v1/chat/completions',
        key: 'oh-local-test',
        body: {
          'model': 'openhubs-auto',
          'stream': true,
          'messages': [
            {'role': 'user', 'content': 'ping'},
          ],
        },
      );
      final text = await utf8.decoder.bind(response).join();
      expect(response.statusCode, 200);
      expect(text, contains('data:'));
      expect(upstreamModel, 'model-a');
      expect(upstreamAuth, 'Bearer cloud-key');
    });
  });
}
