import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/token_gateway/ios_gateway_probe.dart';
import 'package:shtong/features/token_gateway/token_gateway_models.dart';

void main() {
  group('ios gateway config contract', () {
    test('writes the snake_case config the extension reads', () {
      final config = IosGatewayProbe.configJson(
        enabled: true,
        cloudKey: 'cloud-key',
        selectedModelId: 'model-a',
        forceSelected: true,
        localKeys: const {'chatbox': 'oh-local-x'},
        catalog: const [
          GatewayModel(id: 'model-a', name: 'A', vendor: 'Vendor'),
        ],
      );
      expect(config['enabled'], isTrue);
      expect(config['cloud_key'], 'cloud-key');
      expect(config['selected_model'], 'model-a');
      expect(config['force_selected'], isTrue);
      expect(config['local_keys'], {'chatbox': 'oh-local-x'});
      expect(config['known_models'], ['model-a']);
      expect(config['catalog'], [
        {'id': 'model-a', 'vendor': 'Vendor'},
      ]);
      expect(config['cloud_base_url'], tokenGatewayCloudBaseUrl);
    });
  });

  group('ios gateway verdict gate', () {
    test('passes only inside every threshold', () {
      final verdict = iosGatewayVerdict(
        peakFootprintMb: 38,
        minAvailableMb: 9,
        uptimeSec: 3 * 60 * 60,
        streamOk: 20,
        streamFail: 1,
        extensionRestarts: 0,
        vpnStayedConnected: true,
      );
      expect(verdict.pass, isTrue);
      expect(verdict.reasons, isEmpty);
    });

    test('fails on memory peak, short uptime and a restart', () {
      final verdict = iosGatewayVerdict(
        peakFootprintMb: 49,
        minAvailableMb: 2,
        uptimeSec: 30 * 60,
        streamOk: 3,
        streamFail: 2,
        extensionRestarts: 1,
        vpnStayedConnected: false,
      );
      expect(verdict.pass, isFalse);
      expect(verdict.reasons.length, 6);
    });
  });
}
