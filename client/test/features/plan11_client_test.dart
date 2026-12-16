import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/xboard/ai_common.dart';
import 'package:shtong/features/xboard/ai_internal_apps.dart';
import 'package:shtong/features/xboard/ai_recommended.dart';
import 'package:shtong/features/xboard/ai_words.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/views/main_tabs/home_view.dart';

void main() {
  group('plan11 internal apps', () {
    test('eight apps, 拍照识题 fourth, words eighth, slogans present', () {
      final apps = aiMergeInternalApps(const []);
      expect(apps.map((app) => app.key), aiInternalAppKeys);
      expect(apps[3].name, '拍照识题');
      expect(apps.last.name, '英语背单词');
      expect(apps.every((app) => app.slogan.isNotEmpty), isTrue);
      expect(apps.last.slogan, '每天十分钟，单词记得牢。');
    });

    test('old server name for learn does not resurrect', () {
      final apps = aiMergeInternalApps(const [
        XboardAiInternalApp(key: 'learn', name: '旧名称', sort: 4),
      ]);
      expect(apps.firstWhere((app) => app.key == 'learn').name, '拍照识题');
    });

    test('recommended slogans latest first, whole-card targets', () {
      final recommended = aiRecommendedApps(aiMergeInternalApps(const []));
      expect(recommended.first.key, 'words');
      expect(recommended.length, 8);
      final hidden = aiRecommendedApps(const [
        XboardAiInternalApp(key: 'words', name: '英语背单词', recommended: false),
        XboardAiInternalApp(key: 'image', name: '图像生成', slogan: ''),
      ]);
      expect(hidden.map((app) => app.key), ['image']);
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
    const app = XboardAiInternalApp(key: 'search', name: '联网搜索');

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
      final recommended = aiRecommendedApps(
        apps,
        server: result.recommendations,
      );
      expect(recommended.map((app) => app.key), ['words']);
      expect(recommended.single.slogan, '每天十分钟，单词记得牢。');
      final words = apps.firstWhere((app) => app.key == 'words');
      expect(words.defaultMode, 'auto_free');
      expect(words.defaultModelSource, 'free');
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

  group('plan11 words', () {
    test('trial pack is exactly 100 unique simple words', () {
      final words = aiTrialWords();
      expect(words.length, 100);
      expect(words.map((word) => word.word).toSet().length, 100);
      expect(
        words.every(
          (word) =>
              word.phonetic.isNotEmpty &&
              word.meaning.isNotEmpty &&
              word.example.isNotEmpty,
        ),
        isTrue,
      );
    });

    test('FSRS intervals grow with rating and review', () {
      final now = DateTime(2026, 12, 16);
      const fresh = AiWordProgress();
      expect(
        AiFsrs.previewDays(fresh, AiFsrsRating.easy, now),
        greaterThan(AiFsrs.previewDays(fresh, AiFsrsRating.hard, now)),
      );
      final learned = AiFsrs.review(fresh, AiFsrsRating.good, now);
      expect(learned.reps, 1);
      expect(learned.dueAt, greaterThan(now.millisecondsSinceEpoch));
      final again = AiFsrs.review(learned, AiFsrsRating.again, now);
      expect(again.lapses, 1);
      expect(again.wrong, isTrue);
      expect(
        AiFsrs.retrievability(learned, now.add(const Duration(days: 30))),
        lessThan(1),
      );
    });

    test('progress merge and trial migration keep records', () {
      final local = {
        'time': const AiWordProgress(reps: 2, updatedAt: 10, favorite: true),
      };
      final remote = {
        'time': const AiWordProgress(reps: 3, updatedAt: 20),
        'day': const AiWordProgress(reps: 1, updatedAt: 5),
      };
      final merged = aiMergeWordProgress(local, remote);
      expect(merged['time']!.reps, 3);
      expect(merged['time']!.favorite, isTrue);
      expect(merged.containsKey('day'), isTrue);

      final migration = aiMigrateTrialProgress(
        {
          'time': const AiWordProgress(reps: 2, mastered: true, updatedAt: 10),
          'zzz': const AiWordProgress(reps: 1, updatedAt: 10),
        },
        const {},
        {'time'},
      );
      expect(migration.migrated, 2);
      expect(migration.mastered, 1);
      expect(migration.merged.containsKey('time'), isTrue);
    });

    test('server vocab book/word/progress fields parse as served', () {
      final book = AiWordBook.fromJson(const {
        'id': 4,
        'key': 'cet4',
        'name': '四级',
        'description': '子集',
        'source': 'ECDICT',
        'is_trial': false,
        'version': 1,
        'word_count': 3500,
        'download_size': 1063269,
      });
      expect(book.id, 'cet4');
      expect(book.sizeBytes, 1063269);
      expect(book.version, '1');
      expect(book.isTrial, isFalse);
      final trial = AiWordBook.fromJson(const {
        'id': 1,
        'key': 'trial',
        'name': '试用词包',
        'is_trial': true,
      });
      expect(trial.isTrial, isTrue);

      final download = aiWordBookPayloadFromJson(const {
        'version': 1,
        'word_count': 1,
        'words': [
          {
            'word': 'state',
            'phonetic': 'steit',
            'meaning': 'n. 州',
            'phrases': 'in a state',
            'roots': 'sta-',
            'tags': ['cet4'],
            'frequency': 137,
            'status': 'active',
          },
        ],
      });
      expect(download.version, '1');
      expect(download.hasUpdate, isTrue);
      expect(download.words.single.phrase, 'in a state');
      expect(download.words.single.root, 'sta-');

      final sync = aiWordBookPayloadFromJson(const {
        'version': 2,
        'has_update': true,
        'changed': [
          {'word': 'new', 'meaning': '新', 'status': 'active'},
          {'word': 'gone', 'meaning': '旧', 'status': 'deleted'},
          {'word': 'off', 'meaning': '停', 'status': 'disabled'},
        ],
      });
      expect(sync.words.map((word) => word.word), ['new']);
      expect(sync.deleted, ['gone', 'off']);
      final current = aiWordBookPayloadFromJson(const {
        'version': 2,
        'has_update': false,
        'changed': [],
      });
      expect(current.hasUpdate, isFalse);

      const progress = AiWordProgress(
        reps: 1,
        lapses: 1,
        favorite: true,
        wrong: true,
        updatedAt: 123,
      );
      final item = aiWordProgressToServerItem('state', progress);
      expect(item['word'], 'state');
      expect(item['wrong_count'], 1);
      expect(item['client_updated_at'], 123);
      expect((item['state'] as Map)['reps'], 1);
      final restored = aiWordProgressFromServerItem(item);
      expect(restored.reps, 1);
      expect(restored.favorite, isTrue);
      expect(restored.wrong, isTrue);
      expect(restored.updatedAt, 123);
    });

    test('distractors exclude target and duplicate meanings', () {
      final words = aiTrialWords();
      final options = aiWordDistractors(words.first, words);
      expect(options.length, 3);
      expect(options.any((word) => word.word == words.first.word), isFalse);
    });
  });
}
