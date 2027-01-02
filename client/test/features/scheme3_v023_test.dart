import 'package:shtong/features/quick_connect/scenario.dart';
import 'package:shtong/features/token_gateway/token_gateway_models.dart';
import 'package:shtong/features/xboard/ai_common.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('完善方案3 v0.2.23', () {
    test('scene order work, ai, general; default work', () {
      expect(sceneChoices, [
        OverseasScenario.work,
        OverseasScenario.ai,
        OverseasScenario.general,
      ]);
      expect(OverseasScenarioInfo.fromStorageKey(null), OverseasScenario.work);
      expect(
        OverseasScenarioInfo.fromStorageKey('unknown'),
        OverseasScenario.work,
      );
    });

    test('font scale steps minus1 minus2', () {
      expect(textScaleMinus1, 15 / 17);
      expect(textScaleMinus2, 13 / 17);
    });

    test('continue yaml merge keeps other models, replaces own', () {
      const existing =
          'name: Mine\nmodels:\n'
          '  - name: Other\n'
          '    provider: openai\n'
          '    model: other-1\n';
      final merged = mergeContinueYaml(
        existing,
        baseUrl: tokenGatewayLocalBaseUrl,
        apiKey: 'sk-oh-test',
      );
      expect(merged, contains('name: Other'));
      expect(merged, contains('model: openhubs-auto'));
      expect(merged, contains('apiKey: sk-oh-test'));
      final again = mergeContinueYaml(
        merged,
        baseUrl: tokenGatewayLocalBaseUrl,
        apiKey: 'sk-oh-new',
      );
      expect('name: OpenHubs'.allMatches(again).length, 1);
      expect(again, contains('sk-oh-new'));
      expect(again, isNot(contains('sk-oh-test')));
    });

    test('opencode merge keeps other providers', () {
      final merged = mergeOpencodeConfig(
        {
          'provider': {
            'other': {'name': 'Other'},
          },
        },
        baseUrl: tokenGatewayLocalBaseUrl,
        apiKey: 'sk-oh-test',
      );
      final provider = merged['provider']! as Map;
      expect(provider.keys, containsAll(['other', 'openhubs']));
      expect(merged['model'], 'openhubs/openhubs-auto');
    });

    test('aider yaml merge replaces keys, keeps comments', () {
      final merged = mergeAiderYaml(
        '# mine\nmodel: gpt-x\ndark-mode: true\n',
        baseUrl: tokenGatewayLocalBaseUrl,
        apiKey: 'sk-oh-test',
      );
      expect(merged, contains('# mine'));
      expect(merged, contains('dark-mode: true'));
      expect(merged, contains('model: openai/openhubs-auto'));
      expect(merged, isNot(contains('gpt-x')));
      expect(merged, contains('openai-api-key: sk-oh-test'));
    });

    test('software levels: upgraded auto, unverified stay guided', () {
      SoftwareLevel levelOf(String id) =>
          tokenGatewaySoftware.firstWhere((s) => s.id == id).level;
      for (final id in ['continue', 'opencode', 'aider']) {
        expect(levelOf(id), SoftwareLevel.auto, reason: id);
      }
      for (final id in [
        'workbuddy',
        'jan',
        'lm-studio',
        'chatbox',
        'cursor',
        'cline',
        'roo-code',
        'zed',
      ]) {
        expect(levelOf(id), SoftwareLevel.guided, reason: id);
      }
    });
  });
}
