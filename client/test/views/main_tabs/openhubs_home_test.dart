import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/quick_connect/scenario.dart';
import 'package:shtong/views/main_tabs/home_view.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('openHubsSelectedCards （方案一第6项）', () {
    test('scene and route select independently', () {
      final ai = openHubsSelectedCards(
        mode: Mode.rule,
        scenario: OverseasScenario.ai,
      );
      expect(ai.scene, OpenHubsSceneCard.ai);
      expect(ai.route, OpenHubsSceneCard.smart);
      final workGlobal = openHubsSelectedCards(
        mode: Mode.global,
        scenario: OverseasScenario.work,
      );
      expect(workGlobal.scene, OpenHubsSceneCard.work);
      expect(workGlobal.route, OpenHubsSceneCard.global);
      final direct = openHubsSelectedCards(
        mode: Mode.direct,
        scenario: OverseasScenario.ai,
      );
      expect(direct.scene, OpenHubsSceneCard.ai);
      expect(direct.route, OpenHubsSceneCard.direct);
    });

    test('general scene has no scene card, route still shows', () {
      final general = openHubsSelectedCards(
        mode: Mode.rule,
        scenario: OverseasScenario.general,
      );
      expect(general.scene, isNull);
      expect(general.route, OpenHubsSceneCard.smart);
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
