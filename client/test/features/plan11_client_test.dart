import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/xboard/ai_common.dart';
import 'package:shtong/features/xboard/ai_internal_apps.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/views/main_tabs/home_view.dart';

void main() {
  group('plan11 internal apps', () {
    test('six apps （方案十二取消联网搜索）, 拍照识题 third, skydive last', () {
      final apps = aiMergeInternalApps(const []);
      expect(apps.map((app) => app.key), aiInternalAppKeys);
      expect(apps[2].name, '拍照识题');
      expect(apps.length, 6);
      expect(apps.last.name, 'Skydive');
      expect(apps.every((app) => app.slogan.isNotEmpty), isTrue);
      expect(apps.any((app) => app.key == 'words'), isFalse);
    });

    test('old server name for learn does not resurrect', () {
      final apps = aiMergeInternalApps(const [
        XboardAiInternalApp(key: 'learn', name: '旧名称', sort: 4),
      ]);
      expect(apps.firstWhere((app) => app.key == 'learn').name, '拍照识题');
      // Retired words key never resurrects from a server row.
      final retired = aiMergeInternalApps(const [
        XboardAiInternalApp(key: 'words', name: '雅思星图背单词', sort: 8),
      ]);
      expect(retired.any((app) => app.key == 'words'), isFalse);
    });
  });

  group('plan11 default model', () {
    const pool = [
      XboardAiAppModel(
        id: 'top-1',
        category: 'top',
        allowed: true,
        priceHint: '¥1.00',
      ),
      XboardAiAppModel(id: 'free-1', category: 'free', allowed: true),
      XboardAiAppModel(id: 'free-2', category: 'free', allowed: true),
    ];
    const app = XboardAiInternalApp(key: 'translate', name: '翻译助手');

    test('free first, manual remembered,顺延 when free rotates', () {
      expect(aiAppDefaultModel(app, pool)?.id, 'free-1');
      expect(aiAppDefaultModel(app, pool, storedId: 'top-1')?.id, 'top-1');
      final rotated = [pool[0], pool[2]];
      expect(aiAppDefaultModel(app, rotated)?.id, 'free-2');
    });

    test('no free model falls to cheapest and flags noFree', () {
      const paid = [
        XboardAiAppModel(
          id: 'top-1',
          category: 'top',
          allowed: true,
          priceHint: '¥2.00',
        ),
        XboardAiAppModel(
          id: 'open-1',
          category: 'open',
          allowed: true,
          priceHint: '¥0.50',
        ),
      ];
      final resolution = aiAppDefaultResolution(app, paid);
      expect(resolution.model?.id, 'open-1');
      expect(resolution.noFree, isTrue);
    });

    test('image-required default skips non-vision free models', () {
      const mixed = [
        XboardAiAppModel(id: 'free-text', category: 'free', allowed: true),
        XboardAiAppModel(
          id: 'free-vision',
          category: 'free',
          allowed: true,
          supportsImage: true,
        ),
      ];
      expect(
        aiAppDefaultModel(app, mixed, requireImage: true)?.id,
        'free-vision',
      );
    });

    test('chat default is first free model, manual wins', () {
      const overview = XboardAiOverview(
        models: [
          XboardAiModel(
            id: 'top1',
            name: 'top1',
            modelGroup: 'top',
            groupRank: 1,
          ),
          XboardAiModel(
            id: 'free1',
            name: 'free1',
            modelGroup: 'free',
            groupRank: 1,
          ),
          XboardAiModel(
            id: 'free2',
            name: 'free2',
            modelGroup: 'free',
            groupRank: 2,
          ),
        ],
      );
      expect(aiManualOrCheapestModel(overview)?.id, 'free1');
      expect(
        aiManualOrCheapestModel(
          overview,
          storedDefaultId: 'top1',
          storedManual: true,
        )?.id,
        'top1',
      );
    });
  });

  group('plan11 server recommendations and default fields', () {
    test('recommendations payload order and slogan win', () {
      final result = XboardAiAppsResult.fromJson(const {
        'apps': [
          {
            'key': 'words',
            'name': '英语背单词',
            'slogan': '旧宣传语',
            'recommended': true,
            'recommend_sort': 10,
            'default_mode': 'auto_free',
            'default_model': 'free-1',
            'default_model_source': 'free',
            'free_model_available': true,
            'models': [],
          },
          {'key': 'image', 'name': '图像生成', 'slogan': '画图', 'models': []},
        ],
        'recommendations': [
          {
            'key': 'words',
            'name': '英语背单词',
            'slogan': '每天十分钟，单词记得牢。',
            'icon': 'book',
            'desktop_only': false,
            'recommend_sort': 10,
            'action_type': 'internal',
            'action_value': 'words',
          },
        ],
        'default_model': 'free-1',
        'default_model_source': 'free',
      });
      expect(result.recommendations!.single.key, 'words');
      expect(result.defaultModel, 'free-1');
      final apps = aiMergeInternalApps(result.apps);
      expect(apps.any((app) => app.key == 'words'), isFalse);
    });

    test('chat settings rule/source parse, server default wins', () {
      final overview = XboardAiOverview.fromJson(const {
        'models': [
          {'id': 'free-1', 'name': 'free-1', 'model_group': 'free'},
          {'id': 'free-2', 'name': 'free-2', 'model_group': 'free'},
        ],
        'model_categories': {
          'free': [
            {'id': 'free-1', 'name': 'free-1', 'model_group': 'free'},
            {'id': 'free-2', 'name': 'free-2', 'model_group': 'free'},
          ],
        },
        'chat_settings': {
          'image_input_enabled': true,
          'default_model': 'free-2',
          'default_model_source': 'free',
          'default_model_notice': null,
          'default_model_rule': {'mode': 'auto_free', 'model': null},
        },
        'recommendations': [],
      });
      expect(overview.chatSettings.defaultMode, 'auto_free');
      expect(overview.chatSettings.defaultModelSource, 'free');
      expect(overview.recommendations, isEmpty);
      expect(aiManualOrCheapestModel(overview)?.id, 'free-2');
    });
  });

  group('plan11 connectivity paragraph', () {
    test('single paragraph,规范标点， no doubled marks', () {
      expect(
        homeConnectivityParagraph(['节点连通，延迟 120ms', '境外域名可达，延迟 180ms']),
        '节点连通，延迟 120ms；境外域名可达，延迟 180ms。',
      );
      expect(homeConnectivityParagraph(['已取消测试。']), '已取消测试。');
      expect(
        homeConnectivityParagraph(['Node reachable, 120 ms'], chinese: false),
        'Node reachable, 120 ms.',
      );
      expect(homeConnectivityParagraph(const []), '');
    });
  });

}
