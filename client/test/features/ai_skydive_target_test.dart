import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/xboard/ai_skydive_view.dart';

void main() {
  group('skydive target config', () {
    test('decodes persisted remote targets, drops broken rows', () {
      final targets = aiSkydiveDecodeTargets(
        '[{"id":"remote-1","name":"办公室","address":"192.168.1.20",'
        '"port":8765},{"id":"local","name":"x","address":"1.2.3.4",'
        '"port":1},{"id":"remote-2","name":"","address":"h","port":9}]',
      );
      expect(targets, hasLength(1));
      expect(targets.single.name, '办公室');
      expect(targets.single.isLocal, isFalse);
    });

    test('validation speaks plain language', () {
      expect(
        aiSkydiveValidateTarget(name: '', address: 'h', portText: '8765'),
        contains('名字'),
      );
      expect(
        aiSkydiveValidateTarget(
          name: 'a',
          address: 'http://h:1',
          portText: '8765',
        ),
        contains('只填 IP'),
      );
      expect(
        aiSkydiveValidateTarget(name: 'a', address: 'h', portText: '0'),
        contains('端口'),
      );
      expect(
        aiSkydiveValidateTarget(
          name: 'a',
          address: '192.168.1.20',
          portText: '8765',
        ),
        isNull,
      );
    });
  });

  group('skydive plan execution mapping', () {
    test('normalized 0-1000 coordinates scale to the real screen', () {
      expect(aiSkydivePixel(500, 1920), 960);
      expect(aiSkydivePixel(1000, 1080), 1079);
      expect(aiSkydivePixel(0, 1080), 0);
      expect(aiSkydivePixel(250, 0), 250);
    });

    test('confirm_needed recovers the dropped action type', () {
      expect(
        aiSkydiveEffectiveType({'type': 'confirm_needed', 'x': 1, 'y': 2}),
        'click',
      );
      expect(
        aiSkydiveEffectiveType({'type': 'confirm_needed', 'text': 'hi'}),
        'type',
      );
      expect(
        aiSkydiveEffectiveType({'type': 'confirm_needed', 'app': 'Safari'}),
        'open_app',
      );
      expect(aiSkydiveEffectiveType({'type': 'wait'}), 'wait');
    });
  });

  group('skydive home history summary （方案一第9项）', () {
    test('one task becomes one summary without header duplication', () {
      final text = aiSkydiveHistoryText(
        targetName: '本机（Mac）',
        instruction: '打开浏览器',
        steps: const ['目标电脑：本机（Mac）', '指令：打开浏览器', '已执行：打开浏览器', '任务完成或无进一步动作。'],
        stopped: false,
      );
      expect(text, contains('目标电脑：本机（Mac）'));
      expect(text, contains('已执行：打开浏览器'));
      expect(text, isNot(contains('指令：打开浏览器')));
    });

    test('no real steps means no history entry', () {
      expect(
        aiSkydiveHistoryText(
          targetName: '本机',
          instruction: 'x',
          steps: const ['目标电脑：本机', '指令：x'],
          stopped: true,
        ),
        isEmpty,
      );
    });
  });
}
