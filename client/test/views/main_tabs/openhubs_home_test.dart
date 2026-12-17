import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/quick_connect/scenario.dart';
import 'package:shtong/views/main_tabs/home_view.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('openHubsSelectedCard', () {
    test('AI 应用 is the rule-mode default card', () {
      expect(
        openHubsSelectedCard(mode: Mode.rule, scenario: OverseasScenario.ai),
        OpenHubsSceneCard.ai,
      );
      expect(
        openHubsSelectedCard(mode: Mode.rule, scenario: OverseasScenario.work),
        OpenHubsSceneCard.work,
      );
      expect(
        openHubsSelectedCard(
          mode: Mode.rule,
          scenario: OverseasScenario.general,
        ),
        OpenHubsSceneCard.smart,
      );
    });

    test('routing modes win over the scene', () {
      expect(
        openHubsSelectedCard(mode: Mode.global, scenario: OverseasScenario.ai),
        OpenHubsSceneCard.global,
      );
      expect(
        openHubsSelectedCard(mode: Mode.direct, scenario: OverseasScenario.ai),
        OpenHubsSceneCard.direct,
      );
    });
  });

  group('openHubsStatusLine', () {
    test('disconnected never reads as connected', () {
      expect(
        openHubsStatusLine(
          connection: HomeConnectionState.disconnected,
          mode: Mode.rule,
          nodeName: '大阪-01',
          manual: false,
          autoEnabled: true,
        ),
        '未连接',
      );
      expect(
        openHubsStatusLine(
          connection: HomeConnectionState.disconnected,
          mode: Mode.rule,
          nodeName: '大阪-01',
          manual: false,
          autoEnabled: false,
        ),
        '未连接 · 自动联网已关',
      );
    });

    test('connected names the node, delay and manual mark', () {
      expect(
        openHubsStatusLine(
          connection: HomeConnectionState.connected,
          mode: Mode.rule,
          nodeName: '大阪-01',
          manual: false,
          autoEnabled: true,
          delayMs: 86,
        ),
        '已自动联网 · 大阪-01 · 86ms',
      );
      expect(
        openHubsStatusLine(
          connection: HomeConnectionState.connected,
          mode: Mode.global,
          nodeName: '大阪-01',
          manual: true,
          autoEnabled: true,
        ),
        '手工节点 · 大阪-01',
      );
      expect(
        openHubsStatusLine(
          connection: HomeConnectionState.connected,
          mode: Mode.direct,
          nodeName: '大阪-01',
          manual: false,
          autoEnabled: true,
        ),
        '直连中',
      );
    });
  });
}
