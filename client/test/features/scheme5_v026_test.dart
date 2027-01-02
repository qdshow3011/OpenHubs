import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/xboard/ai_shared_ui.dart';
import 'package:shtong/features/xboard/api_client.dart';
import 'package:shtong/features/xboard/models.dart';

void main() {
  group('完善方案5 v0.2.26', () {
    test('模态提示按类别切换', () {
      expect(aiModalityHint('image', '有问题，随便问'), '描述你想要的画面…');
      expect(aiModalityHint('video', '有问题，随便问'), '描述镜头内容与时长…');
      expect(aiModalityHint('free', '有问题，随便问'), '有问题，随便问');
      expect(aiIsMediaCategory('image'), isTrue);
      expect(aiIsMediaCategory('top'), isFalse);
    });

    test('reasoning 防吃光：max_tokens 下限 8192 且限额', () {
      final payload = aiChatPayload(
        model: 'free/reasoning',
        messages: const [XboardAiChatMessage(role: 'user', content: 'hi')],
        maxTokens: 2048,
      );
      expect(payload['max_tokens'], 8192);
      expect(payload['reasoning'], {'effort': 'low', 'exclude': true});
    });

    test('失败人话明示', () {
      expect(aiHumanFailure('AI returned no content'), contains('没有返回正文'));
      expect(aiHumanFailure('HTTP 402 insufficient'), contains('余额不足'));
      expect(aiHumanFailure('socket connection'), contains('网络连接失败'));
    });

    test('视频时长从描述解析', () {
      expect(aiVideoDurationFromPrompt('海浪拍岸，镜头缓慢推进，10秒'), 10);
      expect(aiVideoDurationFromPrompt('海浪拍岸'), isNull);
    });

    test('全表面零残留与标题字面', () {
      final lib = Directory('lib');
      final offenders = <String>[];
      for (final entity in lib.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        if (entity.path.contains('lib/l10n')) continue;
        final text = entity.readAsStringSync();
        if (text.contains('接入AI') ||
            text.contains('接入 AI') ||
            text.contains('内存验证期')) {
          offenders.add(entity.path);
        }
      }
      expect(offenders, isEmpty);
      final connect = File(
        'lib/features/token_gateway/connect_ai_view.dart',
      ).readAsStringSync();
      expect(connect, contains('OpenHubs-调用 AI'));
      final mine = File(
        'lib/views/main_tabs/mine_view.dart',
      ).readAsStringSync();
      expect(mine, contains('OpenHubs-我的'));
      final store = File(
        'lib/features/xboard/ai_app_store_view.dart',
      ).readAsStringSync();
      expect(store, isNot(contains('（邀请好友注册')));
      expect(store, contains('_chatBubbleGlyph'));
    });
  });
}
