import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/xboard/ai_shared_ui.dart';
import 'package:shtong/features/xboard/api_client.dart';
import 'package:shtong/features/token_gateway/token_gateway_models.dart';
import 'package:shtong/features/xboard/models.dart';

import '../helpers/test_app.dart';

void main() {
  group('完善方案5 v0.2.26', () {
    test('模态提示按类别切换', () {
      expect(aiModalityHint('image', '有问题，随便问'), '描述你想要的画面…');
      expect(aiModalityHint('video', '有问题，随便问'), '描述镜头内容与时长…');
      expect(aiModalityHint('free', '有问题，随便问'), '有问题，随便问');
      expect(aiIsMediaCategory('image'), isTrue);
      expect(aiIsMediaCategory('top'), isFalse);
      expect(aiIsMediaCategory('video'), isTrue);
      expect(aiIsMediaCategory('value'), isFalse);
      expect(aiModalityHint('top', '问点什么'), '问点什么');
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
      expect(aiHumanFailure('模型无正文返回'), contains('没有返回正文'));
      expect(aiHumanFailure('empty response'), contains('没有返回正文'));
      expect(aiHumanFailure('余额不足'), contains('充值'));
      expect(aiHumanFailure('联网费不足'), contains('联网费'));
      expect(aiHumanFailure('web_search_insufficient'), contains('联网费'));
      expect(aiHumanFailure('HTTP 429'), contains('限流'));
      expect(aiHumanFailure('模型繁忙'), contains('限流'));
      expect(aiHumanFailure('rate limited'), contains('限流'));
      expect(aiHumanFailure('model_not_allowed'), contains('不可用'));
      expect(aiHumanFailure('不在可用目录'), contains('不可用'));
      expect(aiHumanFailure('类型不匹配'), contains('不可用'));
      expect(aiHumanFailure('该模型不支持生图'), contains('不可用'));
      expect(aiHumanFailure('network down'), contains('网络连接失败'));
      expect(aiHumanFailure('连接失败'), contains('网络连接失败'));
      expect(aiHumanFailure('upstream error'), contains('上游'));
      expect(aiHumanFailure('上游未响应'), contains('上游'));
      expect(aiHumanFailure('HTTP 502'), contains('上游'));
      expect(aiHumanFailure('HTTP 503'), contains('上游'));
      expect(aiHumanFailure(Exception('其它错误')), '其它错误');
    });

    test('视频时长从描述解析', () {
      expect(aiVideoDurationFromPrompt('海浪拍岸，镜头缓慢推进，10秒'), 10);
      expect(aiVideoDurationFromPrompt('海浪拍岸'), isNull);
      expect(aiVideoDurationFromPrompt('5 s 的镜头'), 5);
      expect(aiVideoDurationFromPrompt('90秒长片'), isNull);
      expect(aiVideoDurationFromPrompt('0秒'), isNull);
    });

    test('视频任务响应解析', () {
      final done = aiVideoJobFromJson({
        'data': {
          'job_id': 'j1',
          'status': 'completed',
          'urls': ['https://cdn.example/v.mp4'],
          'model': 'video/x',
          'cost_cents': 300,
        },
      });
      expect(done.jobId, 'j1');
      expect(done.status, 'completed');
      expect(done.videoUrl, 'https://cdn.example/v.mp4');
      expect(done.model, 'video/x');
      expect(done.costCents, 300);
      final failed = aiVideoJobFromJson({
        'id': 'j2',
        'status': 'failed',
        'error': '时长不支持',
      });
      expect(failed.jobId, 'j2');
      expect(failed.error, '时长不支持');
      expect(failed.videoUrl, '');
      final pending = aiVideoJobFromJson({'job_id': 'j3'});
      expect(pending.status, 'pending');
      final alt = aiVideoJobFromJson({
        'job_id': 'j4',
        'video_urls': ['https://cdn.example/a.mp4'],
      });
      expect(alt.videoUrl, 'https://cdn.example/a.mp4');
      final direct = aiVideoJobFromJson({
        'job_id': 'j5',
        'video_url': 'https://cdn.example/d.mp4',
      });
      expect(direct.videoUrl, 'https://cdn.example/d.mp4');
    });

    testWidgets('五类选模面板同形：3/更多/点选/同步/关闭', (tester) async {
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      GatewayModel m(String id, {bool available = true}) =>
          GatewayModel(id: id, name: id, available: available);
      String? picked;
      String? pickedCategory;
      var closed = 0;
      var synced = 0;
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('zh'),
          child: Stack(
            children: [
              AiFiveCategoryModelPanel(
                categories: ModelCategories(
                  top: [
                    m('t1'),
                    m('t2'),
                    m('t3'),
                    m('t4'),
                    m('t5', available: false),
                  ],
                  image: [m('i1')],
                  video: [m('v1')],
                ),
                selectedId: 't1',
                onPick: (model, category) {
                  picked = model.id;
                  pickedCategory = category;
                },
                onClose: () => closed++,
                onSync: () async => synced++,
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      expect(find.text('选择模型'), findsOneWidget);
      expect(find.text('顶级大模型'), findsOneWidget);
      expect(find.text('图像大模型'), findsOneWidget);
      expect(find.text('视频大模型'), findsOneWidget);
      expect(find.text('后台名单为空'), findsWidgets);
      expect(find.text('t4'), findsNothing);
      await tester.tap(find.text('更多（共 5 个）'));
      await tester.pump();
      expect(find.text('t4'), findsOneWidget);
      await tester.tap(find.text('t2'));
      await tester.pump();
      expect(picked, 't2');
      expect(pickedCategory, 'top');
      await tester.tap(find.text('同步'));
      await tester.pump();
      expect(synced, 1);
      await tester.tap(find.bySemanticsLabel('关闭'));
      await tester.pump();
      expect(closed, 1);
    });

    testWidgets('五类选模面板名单未到与失败明示', (tester) async {
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('zh'),
          child: Stack(
            children: [
              AiFiveCategoryModelPanel(
                categories: null,
                selectedId: null,
                onPick: (_, _) {},
                onClose: () {},
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      expect(find.text('正在同步模型名单…'), findsOneWidget);
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('zh'),
          child: Stack(
            children: [
              AiFiveCategoryModelPanel(
                categories: null,
                selectedId: null,
                onPick: (_, _) {},
                onClose: () {},
                categoriesError: 'x',
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('模型名单拉取失败'), findsOneWidget);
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
