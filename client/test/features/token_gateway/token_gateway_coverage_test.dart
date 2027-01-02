import 'dart:convert';
import 'dart:io';

import 'package:shtong/features/token_gateway/connect_ai_view.dart';
import 'package:shtong/features/token_gateway/software_config_writer.dart';
import 'package:shtong/features/token_gateway/token_gateway_controller.dart';
import 'package:shtong/features/token_gateway/token_gateway_models.dart';
import 'package:shtong/features/token_gateway/token_gateway_server.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/preferences.dart';
import '../../helpers/test_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('controller', () {
    test('select, keys, configured, settings persist', () async {
      await mockPreferences();
      final controller = TokenGatewayController.instance;
      await controller.load();
      const model = GatewayModel(id: 'm1', name: 'Model 1');
      await controller.selectModel(model, 'top');
      expect(controller.selectedModelId, 'm1');
      final key = controller.ensureLocalKey('cursor');
      expect(key, startsWith('oh-local-'));
      expect(controller.ensureLocalKey('cursor'), key);
      await controller.markConfigured(
        const ConfiguredSoftware(softwareId: 'cursor', modelId: 'm1'),
      );
      expect(controller.configured['cursor']?.modelId, 'm1');
      await controller.unmarkConfigured('cursor');
      expect(controller.configured.containsKey('cursor'), isFalse);
      await controller.revokeLocalKey('cursor');
      expect(controller.localKeys.containsKey('cursor'), isFalse);
      await controller.setCloudKey('cloud-1');
      expect(controller.cloudKey, 'cloud-1');
      await controller.setForceSelectedModel(true);
      expect(controller.forceSelectedModel, isTrue);
      await controller.setForceSelectedModel(false);
      await controller.setLanSharing(false);
      expect(controller.lanSharing, isFalse);
    });

    test('fetch failure keeps cache state and reports error', () async {
      await mockPreferences();
      HttpOverrides.global = null;
      final controller = TokenGatewayController.instance;
      await controller.fetchCategories(panelBaseUrl: 'http://127.0.0.1:1');
      expect(controller.categoriesError, isNotNull);
    });

    test('gateway start stop and verify against fake cloud', () async {
      await mockPreferences();
      HttpOverrides.global = null;
      final upstream = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      upstream.listen((request) async {
        await utf8.decoder.bind(request).join();
        request.response.headers.contentType = ContentType.json;
        request.response.write('{"choices":[]}');
        await request.response.close();
      });
      addTearDown(() => upstream.close(force: true));
      final controller = TokenGatewayController.instance;
      await controller.load();
      await controller.selectModel(
        const GatewayModel(id: 'm1', name: 'Model 1'),
        'value',
      );
      await controller.setCloudKey('cloud-1');
      final started = await controller.startGateway();
      if (!controller.isIos) {
        expect(started, isTrue);
        expect(controller.running, isTrue);
        await controller.stopGateway();
        expect(controller.running, isFalse);
      }
    });
  });

  group('writer', () {
    test('claude and codex plans apply and undo', () async {
      final claude = tokenGatewaySoftware.singleWhere(
        (software) => software.id == 'claude-code',
      );
      final plan = await buildConfigPlan(
        claude,
        apiKey: 'oh-local-test',
        model: 'm1',
      );
      expect(plan, isNotNull);
      expect(plan!.diff, contains('ANTHROPIC_BASE_URL'));
      final backup = await plan.apply();
      final written = await File(plan.target).readAsString();
      expect(written, contains('127.0.0.1:3011'));
      await plan.undo(backup);

      final codex = tokenGatewaySoftware.singleWhere(
        (software) => software.id == 'codex',
      );
      final codexPlan = await buildConfigPlan(
        codex,
        apiKey: 'oh-local-test',
        model: 'm1',
      );
      expect(codexPlan!.diff, contains('model_providers.openhubs'));
      final codexBackup = await codexPlan.apply();
      expect(
        await File(codexPlan.target).readAsString(),
        contains('openhubs-auto'),
      );
      await undoConfig(
        codex,
        backupPath: codexBackup,
        apiKey: 'oh-local-test',
        model: 'm1',
      );
    });

    test('env plan and detection', () async {
      final env = tokenGatewaySoftware.singleWhere(
        (software) => software.id == 'env-vars',
      );
      final plan = await buildConfigPlan(
        env,
        apiKey: 'oh-local-test',
        model: 'm1',
      );
      expect(plan, isNotNull);
      expect(plan!.diff, contains('OPENAI_BASE_URL'));
      final backup = await plan.apply();
      await plan.undo(backup);
      expect(await detectSoftware(env), isTrue);
      final guided = tokenGatewaySoftware.singleWhere(
        (software) => software.id == 'cursor',
      );
      expect(await buildConfigPlan(guided, apiKey: 'k', model: 'm1'), isNull);
    });
  });

  group('server extras', () {
    test('health, unknown path, bad json, messages passthrough', () async {
      HttpOverrides.global = null;
      final upstream = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      upstream.listen((request) async {
        await utf8.decoder.bind(request).join();
        request.response.headers.contentType = ContentType.json;
        request.response.write('{"ok":true}');
        await request.response.close();
      });
      addTearDown(() => upstream.close(force: true));
      final gateway = TokenGatewayServer(
        resolveCloudKey: () async => 'cloud',
        selectedModel: () => 'm1',
        forceSelected: () => true,
        localKeys: () => const {'general': 'k1'},
        knownModelIds: () => const {'m1'},
        catalogModels: () => const [],
        cloudBaseUrl: 'http://127.0.0.1:${upstream.port}/v1',
      );
      await gateway.start(port: 0);
      addTearDown(gateway.stop);
      final client = HttpClient();
      addTearDown(() => client.close(force: true));
      Future<int> call(String method, String path, [String? body]) async {
        final request = await client.openUrl(
          method,
          Uri.parse('http://127.0.0.1:${gateway.port}$path'),
        );
        request.headers.set('authorization', 'Bearer k1');
        if (body != null) request.write(body);
        final response = await request.close();
        await response.drain<void>();
        return response.statusCode;
      }

      expect(await call('GET', '/health'), 200);
      expect(await call('POST', '/v1/unknown', '{}'), 404);
      expect(await call('POST', '/v1/chat/completions', 'not-json'), 400);
      expect(
        await call('POST', '/v1/messages', '{"model":"x","messages":[]}'),
        200,
      );
      expect(
        await call(
          'POST',
          '/v1beta/models/x:generateContent',
          '{"contents":[]}',
        ),
        200,
      );
    });
  });

  group('views', () {
    testWidgets('connect AI page shows gateway and categories state', (
      tester,
    ) async {
      await mockPreferences();
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1200, 4800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        const TestApp(
          locale: Locale('zh'),
          wrapInProviderScope: true,
          child: ConnectAiView(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('Token 网关'), findsWidgets);
      await tester.pump(const Duration(seconds: 60));
    });

    testWidgets('software config page lists groups and levels', (tester) async {
      await mockPreferences();
      tester.view.physicalSize = const Size(1200, 8000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        const TestApp(
          locale: Locale('zh'),
          wrapInProviderScope: true,
          child: SoftwareConfigPage(
            model: GatewayModel(id: 'm1', name: 'Model 1'),
            category: 'top',
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Model 1'), findsWidgets);
      expect(find.textContaining('AI 编程工具'), findsWidgets);
      expect(find.textContaining('真自动'), findsWidgets);
      expect(find.textContaining('引导粘贴'), findsWidgets);
    });

    testWidgets('connect AI renders cached models and expands', (tester) async {
      Map<String, Object?> model(int i, String category) => {
        'id': 'model-$category-$i',
        'name': 'Model $category $i',
        'company': 'Vendor',
        'category': category,
        'tags': ['chat'],
        'capabilities': ['tools'],
        'context_length': 128000,
        'available': true,
      };
      final cache = jsonEncode({
        'version': 1,
        'updated_at': '2027-01-02',
        'top': [for (var i = 0; i < 8; i++) model(i, 'top')],
        'value': [for (var i = 0; i < 6; i++) model(i, 'value')],
        'free': [for (var i = 0; i < 3; i++) model(i, 'free')],
      });
      await mockPreferences({'tokenGateway.categoriesCache': cache});
      TokenGatewayController.instance.categories = ModelCategories.fromJson(
        Map<String, Object?>.from(jsonDecode(cache) as Map),
      );
      TokenGatewayController.instance.categoriesFromCache = true;
      tester.view.physicalSize = const Size(1200, 9000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        const TestApp(
          locale: Locale('zh'),
          wrapInProviderScope: true,
          child: ConnectAiView(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Model top 0'), findsWidgets);
      expect(find.text('Model free 0'), findsWidgets);
      final more = find.textContaining('更多');
      if (more.evaluate().isNotEmpty) {
        await tester.tap(more.first);
        await tester.pump();
        expect(find.text('Model top 7'), findsWidgets);
      }
      await tester.pump(const Duration(seconds: 60));
    });
  });
  group('models extras', () {
    test('guided text for every software and diff preview', () {
      for (final software in tokenGatewaySoftware) {
        final text = guidedConfigText(
          software,
          baseUrl: tokenGatewayLocalBaseUrl,
          apiKey: 'oh-local-x',
          model: 'm1',
        );
        expect(text, contains('oh-local-x'));
      }
      expect(diffPreview('a', 'a'), contains('无变更'));
      expect(diffPreview('a', 'b'), contains('- a'));
      expect(
        gatewayEnvVars(
          baseUrl: tokenGatewayLocalBaseUrl,
          rootUrl: tokenGatewayLocalRootUrl,
          apiKey: 'k',
        )['OPENAI_BASE_URL'],
        tokenGatewayLocalBaseUrl,
      );
    });

    test('merge variants keep existing content', () {
      final claude = mergeClaudeSettings(
        {
          'model': 'keep',
          'env': {'X': '1'},
        },
        rootUrl: tokenGatewayLocalRootUrl,
        apiKey: 'k',
      );
      expect((claude['env'] as Map)['X'], '1');
      final codex = mergeCodexToml(
        '[profile]\nname="x"\n',
        baseUrl: tokenGatewayLocalBaseUrl,
        apiKey: 'k',
      );
      expect(codex, contains('[profile]'));
      expect(codex, contains('experimental_bearer_token'));
    });

    test('resolve and parse variants', () {
      expect(
        resolveGatewayModel(
          requested: '',
          selected: 'm1',
          forceSelected: false,
          knownModelIds: const {},
        ),
        'm1',
      );
      expect(
        resolveGatewayModel(
          requested: 'unknown',
          selected: 'm1',
          forceSelected: false,
          knownModelIds: const {'m2'},
        ),
        'm1',
      );
      final parsed = ModelCategories.fromJson({
        'version': 3,
        'categories': {
          'top': [
            {'id': 'a', 'name': 'A', 'vendor': 'V', 'context': 1000},
          ],
          'value': [],
          'free': [],
        },
      });
      expect(parsed.top.single.vendor, 'V');
      expect(parsed.categoryOf('a'), 'top');
      expect(parsed.byId('a')?.name, 'A');
      expect(parsed.all.length, 1);
    });
    test('cherry deep link carries base url and key', () {
      final link = cherryStudioDeepLink(
        baseUrl: tokenGatewayLocalBaseUrl,
        apiKey: 'oh-local-x',
        model: 'm1',
      );
      expect(link, startsWith('cherrystudio://'));
      final payload = link.split('data=').last;
      final decoded = utf8.decode(
        base64Url.decode(base64Url.normalize(payload)),
      );
      expect(decoded, contains('127.0.0.1:3011'));
      expect(decoded, contains('oh-local-x'));
    });
  });
}
