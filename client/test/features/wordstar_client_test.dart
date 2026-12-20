import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/xboard/ai_internal_apps.dart';
import 'package:shtong/features/xboard/ai_internal_apps_view.dart';
import 'package:shtong/features/xboard/ai_words.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/state.dart';

import '../helpers/preferences.dart';
import '../helpers/test_app.dart';

class _FakeWordsXboard extends Xboard {
  @override
  XboardState build() => const XboardState(authed: true, initialized: true);

  @override
  Future<void> init() async {}

  @override
  Future<void> refreshAiOverview() async {}

  @override
  Future<List<AiWordBook>?> aiWordBooks() async => const [
    AiWordBook(
      id: 'ielts',
      name: '雅思',
      wordCount: 3500,
      sizeBytes: 2048,
      version: '1',
    ),
    AiWordBook(id: 'toefl', name: '托福', wordCount: 4000),
  ];

  @override
  Future<AiVocabEntitlement?> aiVocabEntitlement() async =>
      const AiVocabEntitlement(coachUsedToday: 2);

  @override
  Future<({String version, List<AiWord> words})?> aiTrialWordPack() async =>
      null;

  @override
  Future<
    ({
      Map<String, AiWordProgress> progress,
      int? dailyGoal,
      Map<String, Map<String, int>> history,
    })?
  >
  aiWordProgress(String bookKey) async => (
    progress: const <String, AiWordProgress>{},
    dailyGoal: 20,
    history: const <String, Map<String, int>>{},
  );

  @override
  Future<bool> aiSaveWordProgress(
    Map<String, AiWordProgress> progress, {
    required String bookKey,
    int? dailyGoal,
    Map<String, Map<String, int>> history = const {},
  }) async => true;

  @override
  Future<
    ({
      String version,
      List<AiWord> words,
      List<String> deleted,
      bool hasUpdate,
      int lockedCount,
    })?
  >
  aiWordBookWords(String bookId, {String sinceVersion = ''}) async => (
    version: '1',
    words: const [
      AiWord(word: 'abandon', meaning: '放弃', topic: '教育'),
      AiWord(word: 'ability', meaning: '能力', topic: '教育'),
      AiWord(word: 'absorb', meaning: '吸收', topic: '环境'),
    ],
    deleted: const <String>[],
    hasUpdate: true,
    lockedCount: 10,
  );
}

void main() {
  group('wordstar entitlement', () {
    test('parses server contract and derives free limits', () {
      final entitlement = AiVocabEntitlement.fromJson(const {
        'is_pro': false,
        'in_trial': false,
        'trial_ends_at': null,
        'pro_purchased_at': null,
        'refundable_until': null,
        'promo_price_cents': 29800,
        'regular_price_cents': 49800,
        'promo_active': true,
        'free_word_limit': 500,
        'coach_free_daily': 10,
        'coach_used_today': 3,
      });
      expect(entitlement.fullAccess, isFalse);
      expect(entitlement.priceCents, 29800);
      expect(entitlement.coachRemaining, 7);
    });

    test('trial and pro are unlimited, refund window honored', () {
      final now = DateTime(2026, 12, 19, 12);
      final trial = AiVocabEntitlement.fromJson({
        'in_trial': true,
        'trial_ends_at': now
            .add(const Duration(days: 2, hours: 3))
            .toIso8601String(),
        'coach_used_today': 99,
      });
      expect(trial.fullAccess, isTrue);
      expect(trial.coachRemaining, -1);
      expect(trial.trialDaysLeft(now), 3);
      final pro = AiVocabEntitlement.fromJson({
        'is_pro': true,
        'refundable_until': now.add(const Duration(days: 7)).toIso8601String(),
        'promo_active': false,
      });
      expect(pro.priceCents, 49800);
      expect(pro.refundableAt(now), isTrue);
      expect(pro.refundableAt(now.add(const Duration(days: 8))), isFalse);
    });

    test('coach daily limit error maps to paywall wording', () {
      expect(
        aiAppHumanError(Exception('coach_daily_limit')),
        contains('免费 AI 陪练'),
      );
    });
  });

  group('wordstar words payload', () {
    test('topic and illustration round trip, locked_count parsed', () {
      final payload = aiWordBookPayloadFromJson(const {
        'version': '3',
        'locked_count': 6500,
        'words': [
          {
            'word': 'abandon',
            'meaning': '放弃',
            'topic': '教育',
            'illustration_url': 'https://example.com/a.png',
          },
        ],
      });
      expect(payload.lockedCount, 6500);
      expect(payload.words.single.topic, '教育');
      expect(payload.words.single.illustrationUrl, contains('a.png'));
      final restored = AiWord.fromJson(payload.words.single.toJson());
      expect(restored.topic, '教育');
      expect(restored.illustrationUrl, contains('a.png'));
    });

    test('first release only shows ielts book', () {
      expect(aiWordBookFallback.map((book) => book.id), ['ielts']);
      expect(aiWordBookVisible('ielts'), isTrue);
      expect(aiWordBookVisible('toefl'), isFalse);
      expect(aiWordBookVisible('cet4'), isFalse);
    });
  });

  group('wordstar star map logic', () {
    test('layout groups by topic with first-letter fallback', () {
      final layout = aiStarLayout(const [
        AiWord(word: 'apple', topic: '食物'),
        AiWord(word: 'banana', topic: '食物'),
        AiWord(word: 'cat'),
        AiWord(word: 'dog'),
      ]);
      expect(layout.stars.length, 4);
      expect(layout.arms, containsAll(['食物', 'C', 'D']));
      for (final star in layout.stars) {
        expect(star.x.abs(), lessThanOrEqualTo(1));
        expect(star.y.abs(), lessThanOrEqualTo(1));
      }
      final again = aiStarLayout(const [
        AiWord(word: 'apple', topic: '食物'),
        AiWord(word: 'banana', topic: '食物'),
        AiWord(word: 'cat'),
        AiWord(word: 'dog'),
      ]);
      expect(again.stars.first.x, layout.stars.first.x);
    });

    test('star states: locked, unlearned, learning, mastered, lit today', () {
      final now = DateTime(2026, 12, 19, 12);
      const fresh = AiWordProgress();
      expect(aiStarStateOf(fresh, locked: true, now: now), AiStarState.locked);
      expect(
        aiStarStateOf(fresh, locked: false, now: now),
        AiStarState.unlearned,
      );
      final yesterday = now
          .subtract(const Duration(days: 1))
          .millisecondsSinceEpoch;
      expect(
        aiStarStateOf(
          AiWordProgress(reps: 2, lastReviewAt: yesterday),
          locked: false,
          now: now,
        ),
        AiStarState.learning,
      );
      expect(
        aiStarStateOf(
          AiWordProgress(reps: 9, mastered: true, lastReviewAt: yesterday),
          locked: false,
          now: now,
        ),
        AiStarState.mastered,
      );
      expect(
        aiStarStateOf(
          AiWordProgress(reps: 1, lastReviewAt: now.millisecondsSinceEpoch),
          locked: false,
          now: now,
        ),
        AiStarState.litToday,
      );
    });
  });

  group('wordstar question types', () {
    test('rotates four types, fill sentence needs an example', () {
      const withExample = AiWord(
        word: 'abandon',
        meaning: '放弃',
        example: 'They abandoned the plan.',
      );
      expect(aiQuestionTypeAt(0, withExample), AiQuestionType.meaningToWord);
      expect(aiQuestionTypeAt(1, withExample), AiQuestionType.fillSentence);
      expect(aiQuestionTypeAt(2, withExample), AiQuestionType.listening);
      expect(aiQuestionTypeAt(3, withExample), AiQuestionType.spelling);
      const bare = AiWord(word: 'abandon', meaning: '放弃');
      expect(aiQuestionTypeAt(1, bare), AiQuestionType.meaningToWord);
    });

    test('blank example removes inflected target word', () {
      expect(
        aiBlankExample(
          const AiWord(word: 'abandon', example: 'They abandoned the plan.'),
        ),
        'They ______ the plan.',
      );
      expect(
        aiBlankExample(
          const AiWord(word: 'study', example: 'She studies hard.'),
        ),
        'She studies hard.',
      );
    });
  });

  group('wordstar entitlement edges', () {
    test('nested prices and epoch timestamps parse', () {
      final entitlement = AiVocabEntitlement.fromJson(const {
        'in_trial': true,
        'trial_ends_at': 1767225600,
        'pro_purchased_at': 1767225600000,
        'prices': {
          'promo_cents': 111,
          'regular_cents': 222,
          'promo_active': false,
        },
        'coach_used_today': 99,
      });
      expect(entitlement.priceCents, 222);
      expect(entitlement.trialEndsAt!.millisecondsSinceEpoch, 1767225600000);
      expect(entitlement.proPurchasedAt!.millisecondsSinceEpoch, 1767225600000);
      expect(entitlement.coachRemaining, -1);
      const free = AiVocabEntitlement(coachUsedToday: 99);
      expect(free.coachRemaining, 0);
      expect(free.copyWith(coachUsedToday: 9).coachRemaining, 1);
      expect(free.coachUsedToday, 99);
    });

    test('trial days and refund edges', () {
      final now = DateTime(2026, 12, 19, 12);
      expect(const AiVocabEntitlement().trialDaysLeft(now), 0);
      expect(const AiVocabEntitlement().refundableAt(now), isFalse);
      final expired = AiVocabEntitlement(
        inTrial: true,
        trialEndsAt: now.subtract(const Duration(hours: 1)),
      );
      expect(expired.trialDaysLeft(now), 0);
      final soon = AiVocabEntitlement(
        inTrial: true,
        trialEndsAt: now.add(const Duration(hours: 1)),
      );
      expect(soon.trialDaysLeft(now), 1);
      const proNoDate = AiVocabEntitlement(isPro: true);
      expect(proNoDate.refundableAt(now), isFalse);
      expect(proNoDate.fullAccess, isTrue);
    });
  });

  group('wordstar payload edges', () {
    test('word aliases and tag shapes parse', () {
      final word = AiWord.fromJson(const {
        'name': ' abandon ',
        'ipa': '/ə/',
        'part_of_speech': 'v.',
        'translation': '放弃',
        'sentence': 'They abandoned it.',
        'phrases': 'abandon hope',
        'synonym': 'desert',
        'etymology': 'a- + bandon',
        'tag': 'ielts, core/verb',
        'frequency': 12.9,
      });
      expect(word.word, 'abandon');
      expect(word.phonetic, '/ə/');
      expect(word.pos, 'v.');
      expect(word.meaning, '放弃');
      expect(word.example, 'They abandoned it.');
      expect(word.phrase, 'abandon hope');
      expect(word.synonyms, 'desert');
      expect(word.root, 'a- + bandon');
      expect(word.tags, ['ielts', 'core', 'verb']);
      expect(word.frequency, 12);
      expect(
        AiWord.fromJson(const {
          'word': 'a',
          'tags': [1, 'b'],
        }).tags,
        ['1', 'b'],
      );
      expect(AiWord.fromJson(const {'word': 'a', 'tags': 42}).tags, isEmpty);
      expect(AiWord.fromJson(const {}).word, isEmpty);
    });

    test('book shapes parse', () {
      final book = AiWordBook.fromJson(const {
        'key': 'ielts',
        'title': '雅思',
        'word_count': 3500,
        'download_size': 2048,
        'version': '3',
        'source': 'panel',
        'description': '雅思词书',
      });
      expect(book.id, 'ielts');
      expect(book.name, '雅思');
      expect(book.wordCount, 3500);
      expect(book.sizeBytes, 2048);
      expect(book.version, '3');
      expect(book.isTrial, isFalse);
      final trial = AiWordBook.fromJson(const {
        'key': 'trial',
        'name': '试用',
        'size_bytes': 10,
      });
      expect(trial.isTrial, isTrue);
      expect(trial.sizeBytes, 10);
      final flagged = AiWordBook.fromJson(const {
        'id': 'cet4',
        'name': '四级',
        'is_trial': true,
      });
      expect(flagged.isTrial, isTrue);
      expect(AiWordBook.fromJson(const {}).id, isEmpty);
    });

    test('sync tombstones and deleted list merge', () {
      final payload = aiWordBookPayloadFromJson(const {
        'version': '9',
        'has_update': false,
        'locked_count': 5,
        'deleted': ['extra'],
        'changed': [
          {'word': 'keep', 'status': 'active'},
          {'word': 'gone', 'status': 'deleted'},
          {'word': 'off', 'status': 'disabled'},
          {'word': '', 'status': 'active'},
          'junk',
          {'word': 'plain'},
        ],
      });
      expect(payload.version, '9');
      expect(payload.hasUpdate, isFalse);
      expect(payload.lockedCount, 5);
      expect(payload.words.map((word) => word.word), ['keep', 'plain']);
      expect(payload.deleted, ['gone', 'off', 'extra']);
      final download = aiWordBookPayloadFromJson(const {
        'words': [
          {'word': 'stay', 'status': 'deleted'},
        ],
      });
      expect(download.words.single.word, 'stay');
      expect(download.hasUpdate, isTrue);
      final empty = aiWordBookPayloadFromJson(const {});
      expect(empty.words, isEmpty);
      expect(empty.deleted, isEmpty);
      expect(empty.lockedCount, 0);
    });

    test('progress server item round trip and flag union', () {
      const progress = AiWordProgress(
        reps: 3,
        lapses: 2,
        mastered: true,
        favorite: true,
        updatedAt: 123,
      );
      final item = aiWordProgressToServerItem('time', progress);
      expect(item['word'], 'time');
      expect(item['mastered'], isTrue);
      expect(item['favorite'], isTrue);
      expect(item['wrong_count'], 2);
      expect(item['client_updated_at'], 123);
      final back = aiWordProgressFromServerItem(item);
      expect(back.reps, 3);
      expect(back.mastered, isTrue);
      expect(back.favorite, isTrue);
      expect(back.wrong, isTrue);
      expect(back.updatedAt, 123);
      final bare = aiWordProgressFromServerItem(const {
        'mastered': true,
        'wrong_count': 0,
        'client_updated_at': 50,
      });
      expect(bare.mastered, isTrue);
      expect(bare.wrong, isFalse);
      expect(bare.updatedAt, 50);
      expect(bare.isNew, isTrue);
      final stateNewer = aiWordProgressFromServerItem(const {
        'state': {'reps': 1, 'updated_at': 999},
        'client_updated_at': 1,
      });
      expect(stateNewer.updatedAt, 999);
      expect(stateNewer.reps, 1);
    });
  });

  group('wordstar fsrs edges', () {
    test('rating labels, grades and ebbinghaus ladder', () {
      expect(AiFsrsRating.values.map((rating) => rating.grade), [1, 2, 3, 4]);
      expect(AiFsrsRating.values.map((rating) => rating.label), [
        '重来',
        '困难',
        '良好',
        '简单',
      ]);
      expect(aiEbbinghausSteps.length, 8);
      expect(aiEbbinghausSteps.first, const Duration(minutes: 5));
      expect(aiEbbinghausSteps.last, const Duration(days: 15));
      expect(aiWordsLicenseNote, contains('FSRS'));
    });

    test('retrievability and interval edges', () {
      final now = DateTime(2026, 12, 19, 12);
      expect(AiFsrs.retrievability(const AiWordProgress(), now), 0);
      final fresh = AiWordProgress(
        stability: 10,
        reps: 1,
        lastReviewAt: now.millisecondsSinceEpoch,
      );
      expect(AiFsrs.retrievability(fresh, now), 1);
      final aged = AiWordProgress(
        stability: 10,
        reps: 1,
        lastReviewAt: now
            .subtract(const Duration(days: 10))
            .millisecondsSinceEpoch,
      );
      expect(AiFsrs.retrievability(aged, now), closeTo(0.9, 0.001));
      expect(AiFsrs.intervalDays(0), 0);
      expect(AiFsrs.intervalDays(-3), 0);
      expect(AiFsrs.intervalDays(0.1), 1);
      expect(AiFsrs.intervalDays(10), 10);
      expect(AiFsrs.intervalDays(100000), 36500);
      const blank = AiWordProgress();
      expect(AiFsrs.previewDays(blank, AiFsrsRating.again, now), 0);
      expect(AiFsrs.previewDays(blank, AiFsrsRating.hard, now), 1);
      expect(AiFsrs.previewDays(blank, AiFsrsRating.good, now), 4);
      expect(AiFsrs.previewDays(blank, AiFsrsRating.easy, now), 14);
    });

    test('review again lapses, easy masters, due gates', () {
      final now = DateTime(2026, 12, 19, 12);
      final again = AiFsrs.review(
        const AiWordProgress(),
        AiFsrsRating.again,
        now,
      );
      expect(again.reps, 1);
      expect(again.lapses, 1);
      expect(again.wrong, isTrue);
      expect(again.dueAt, now.millisecondsSinceEpoch + 10 * 60 * 1000);
      final strong = AiWordProgress(
        stability: 200,
        difficulty: 5,
        reps: 5,
        lastReviewAt: now.millisecondsSinceEpoch,
      );
      final mastered = AiFsrs.review(strong, AiFsrsRating.good, now);
      expect(mastered.mastered, isTrue);
      expect(mastered.reps, 6);
      expect(mastered.due(now), isFalse);
      final forgotten = AiFsrs.review(strong, AiFsrsRating.again, now);
      expect(forgotten.lapses, 1);
      expect(forgotten.stability, lessThan(200));
      expect(const AiWordProgress().due(now), isFalse);
      final due = AiWordProgress(
        reps: 1,
        dueAt: now.millisecondsSinceEpoch - 1,
      );
      expect(due.due(now), isTrue);
      final future = AiWordProgress(
        reps: 1,
        dueAt: now.millisecondsSinceEpoch + 1000,
      );
      expect(future.due(now), isFalse);
      final defaults = AiWordProgress.fromJson(const {});
      expect(defaults.difficulty, 5);
      // A wrong word queued from a test carries reps but no stability;
      // preview/review must seed it instead of dividing by zero.
      const seeded = AiWordProgress(reps: 1, wrong: true);
      for (final rating in AiFsrsRating.values) {
        expect(AiFsrs.review(seeded, rating, now).stability.isFinite, isTrue);
        expect(
          AiFsrs.previewDays(seeded, rating, now),
          inInclusiveRange(0, 36500),
        );
      }
      expect(AiFsrs.intervalDays(double.infinity), 36500);
      expect(AiFsrs.intervalDays(double.nan), 0);
      expect(defaults.copyWith(reps: 2).reps, 2);
      expect(defaults.copyWith().difficulty, 5);
    });

    test('merge and migrate edges keep the newer record', () {
      final merged = aiMergeWordProgress(
        const {
          'a': AiWordProgress(reps: 1, favorite: true, updatedAt: 10),
          'b': AiWordProgress(reps: 2, updatedAt: 5),
        },
        const {
          'a': AiWordProgress(reps: 7, wrong: true, updatedAt: 20),
          'c': AiWordProgress(reps: 1, updatedAt: 1),
        },
      );
      expect(merged['a']!.reps, 7);
      expect(merged['a']!.favorite, isTrue);
      expect(merged['a']!.wrong, isTrue);
      expect(merged['b']!.reps, 2);
      expect(merged['c']!.reps, 1);
      final older = aiMergeWordProgress(
        const {'a': AiWordProgress(reps: 9, mastered: true, updatedAt: 30)},
        const {'a': AiWordProgress(reps: 1, favorite: true, updatedAt: 20)},
      );
      expect(older['a']!.reps, 9);
      expect(older['a']!.mastered, isTrue);
      expect(older['a']!.favorite, isTrue);
      final migrated = aiMigrateTrialProgress(
        const {
          'a': AiWordProgress(),
          'b': AiWordProgress(reps: 2, mastered: true, updatedAt: 10),
          'c': AiWordProgress(reps: 1, updatedAt: 10),
          'd': AiWordProgress(reps: 3, updatedAt: 5),
        },
        const {
          'b': AiWordProgress(reps: 9, updatedAt: 20),
          'd': AiWordProgress(reps: 1, updatedAt: 1),
        },
        const {'b', 'd'},
      );
      expect(migrated.migrated, 3);
      expect(migrated.mastered, 1);
      expect(migrated.merged['b']!.reps, 9);
      expect(migrated.merged['d']!.reps, 3);
      expect(migrated.merged.containsKey('c'), isFalse);
      expect(migrated.merged.containsKey('a'), isFalse);
    });

    test('distractors prefer same letter and similar length', () {
      const target = AiWord(word: 'apple', meaning: '苹果');
      const pool = [
        AiWord(word: 'apply', meaning: '申请'),
        AiWord(word: 'banana', meaning: '香蕉'),
        AiWord(word: 'avocado', meaning: '牛油果'),
        AiWord(word: 'cherry'),
        AiWord(word: 'date', meaning: '苹果'),
        AiWord(word: 'Apple', meaning: '苹果大写'),
      ];
      final picked = aiWordDistractors(target, pool, count: 2, seed: 7);
      expect(picked.length, 2);
      expect(
        picked.map((word) => word.word),
        containsAll(['apply', 'avocado']),
      );
      final again = aiWordDistractors(target, pool, count: 2, seed: 7);
      expect(again.map((word) => word.word), picked.map((word) => word.word));
      expect(aiWordDistractors(target, const []), isEmpty);
    });
  });

  group('wordstar star and question edges', () {
    test('arm fallback and empty layout', () {
      expect(aiStarArmOf(const AiWord(word: 'apple', topic: ' 教育 ')), '教育');
      expect(aiStarArmOf(const AiWord(word: 'zoo')), 'Z');
      expect(aiStarArmOf(const AiWord(word: '3d')), '#');
      expect(aiStarArmOf(const AiWord(word: '')), '#');
      final empty = aiStarLayout(const []);
      expect(empty.stars, isEmpty);
      expect(empty.arms, isEmpty);
      final single = aiStarLayout(const [AiWord(word: 'apple')]);
      expect(single.arms, ['A']);
      expect(single.stars.single.arm, 'A');
      expect(single.stars.single.word.word, 'apple');
    });

    test('question labels, negative positions, blank edges', () {
      expect(AiQuestionType.values.map((type) => type.label), [
        '看义选词',
        '看图补句',
        '听音辨词',
        '拼写',
      ]);
      const bare = AiWord(word: 'abandon', meaning: '放弃');
      expect(aiQuestionTypeAt(-1, bare), AiQuestionType.meaningToWord);
      expect(aiQuestionTypeAt(-4, bare), AiQuestionType.meaningToWord);
      expect(aiQuestionTypeAt(6, bare), AiQuestionType.listening);
      expect(aiBlankExample(bare), isEmpty);
      expect(
        aiBlankExample(const AiWord(word: 'abandon', example: 'Nothing here.')),
        'Nothing here.',
      );
      expect(
        aiBlankExample(
          const AiWord(word: 'abandon', example: 'Abandoning hope.'),
        ),
        '______ hope.',
      );
      expect(
        aiBlankExample(
          const AiWord(word: 'study', example: 'He is studying now.'),
        ),
        'He is ______ now.',
      );
    });

    test('human errors and price hints', () {
      expect(
        aiAppHumanError(Exception('insufficient balance')),
        contains('余额'),
      );
      expect(aiAppHumanError(Exception('trial locked')), contains('试用'));
      expect(aiAppHumanError(Exception('request timeout')), contains('超时'));
      expect(aiAppHumanError(Exception('socket closed')), contains('网络'));
      expect(aiAppHumanError('内容违规被拒绝'), contains('无法处理'));
      expect(aiAppHumanError('自定义错误提示'), '自定义错误提示');
      expect(
        aiAppHumanError(Exception('<html>boom</html>')),
        contains('暂时不可用'),
      );
      expect(aiPriceHintCents('¥0.35/次'), 35);
      expect(aiPriceHintCents('35分/次'), 35);
      expect(aiPriceHintCents('免费'), isNull);
      expect(aiAppCategoryLabel('free'), '免费模型');
      expect(aiAppCategoryLabel('open'), '开源模型');
      expect(aiAppCategoryLabel('top'), '顶级模型');
    });
  });

  group('wordstar page drive', () {
    testWidgets('modes, answering, notebook, coach and books', (tester) async {
      // The page stops TTS/speech on dispose; without handlers that
      // MissingPluginException lands in whichever test runs next in
      // the shared bundle isolate.
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      for (final channel in const [
        'flutter_tts',
        'plugin.csdcorp.com/speech_to_text',
      ]) {
        messenger.setMockMethodCallHandler(
          MethodChannel(channel),
          (call) async => 1,
        );
        addTearDown(
          () =>
              messenger.setMockMethodCallHandler(MethodChannel(channel), null),
        );
      }
      await mockPreferences();
      tester.view.physicalSize = const Size(1200, 4800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final app = aiMergeInternalApps(
        const [],
      ).firstWhere((item) => item.key == 'words');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [xboardProvider.overrideWith(() => _FakeWordsXboard())],
          child: TestApp(
            locale: const Locale('zh'),
            child: aiInternalAppPage(
              app: app,
              overview: const XboardAiOverview(),
              onClose: () {},
              onBackToAi: () {},
              balanceCents: 8666,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      Future<void> tapText(String text, {bool containing = false}) async {
        final finder = containing ? find.textContaining(text) : find.text(text);
        if (finder.evaluate().isEmpty) return;
        await tester.ensureVisible(finder.first);
        await tester.pump();
        await tester.tap(finder.first, warnIfMissed: false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
      }

      Future<void> tapOption() async {
        for (final word in aiTrialWords()) {
          final finder = find.text(word.word);
          if (finder.evaluate().isNotEmpty) {
            await tester.ensureVisible(finder.first);
            await tester.pump();
            await tester.tap(finder.first, warnIfMissed: false);
            await tester.pump();
            return;
          }
        }
      }

      expect(find.text('星图'), findsWidgets);
      await tapText('刷新权益');
      await tapText('开通 Pro', containing: true);
      expect(find.text('先用免费版'), findsWidgets);
      await tapText('先用免费版');
      await tapText('每日 10 词');
      await tapText('自动发音开');
      await tapText('复习提醒关');
      await tapText('语速中');
      await tapText('列表模式');
      await tapText('星图模式');

      final fields = find.byType(EditableText);
      await tester.ensureVisible(fields.last);
      await tester.pump();
      await tester.tap(fields.last, warnIfMissed: false);
      await tester.pump();
      await tester.enterText(fields.last, 'time');
      await tester.pump(const Duration(milliseconds: 100));
      await tapText('查词');
      await tester.pump(const Duration(milliseconds: 300));
      if (find.text('加入生词本').evaluate().isNotEmpty) {
        await tapText('关闭');
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.enterText(fields.last, 'zzqqx');
      await tester.pump(const Duration(milliseconds: 100));
      await tapText('查词');
      await tester.pump(const Duration(milliseconds: 300));
      await tapText('加入生词本');
      await tester.pump(const Duration(milliseconds: 300));

      await tapText('学习');
      await tapText('开始答题', containing: true);
      await tapOption();
      await tapText('良好', containing: true);
      await tapText('已掌握跳过');
      await tapText('复习');
      await tapText('重新开始');
      await tapText('想不起来，看答案');
      await tapText('重来', containing: true);

      await tapText('测试');
      for (var i = 0; i < 12; i++) {
        if (find.textContaining('测试成绩单').evaluate().isNotEmpty) break;
        if (find.text('检查拼写').evaluate().isNotEmpty) {
          await tester.enterText(find.byType(EditableText).first, 'wrongword');
          await tester.pump();
          await tapText('检查拼写');
        } else {
          await tapOption();
        }
        await tapText('下一题');
      }
      expect(find.textContaining('测试成绩单'), findsWidgets);
      await tapText('错词加入复习队列');

      await tapText('生词本');
      await tester.enterText(find.byType(EditableText).first, 'z');
      await tester.pump();
      await tester.enterText(find.byType(EditableText).first, '');
      await tester.pump();
      if (find.text('移除').evaluate().isNotEmpty) {
        await tapText('成队复习生词');
        await tapText('想不起来，看答案');
        await tapText('简单', containing: true);
      }
      await tapText('生词本');
      await tapText('移除');

      await tapText('AI陪练');
      await tester.enterText(find.byType(EditableText).first, 'abandon');
      await tester.pump();
      await tapText('提交批改');
      await tester.enterText(
        find.byType(EditableText).at(1),
        'I abandon the plan.',
      );
      await tester.pump();
      await tapText('播放示范');

      await tapText('星图');
      await tapText('开始学习');
      await tapText('星图');
      await tapText('下载雅思词书');
      expect(find.text('选择词书（首发雅思）'), findsWidgets);
      await tapText('下载');
      await tester.pump(const Duration(milliseconds: 100));
      await tapText('列表模式');
      await tapText('学习');
      await tapText('开始答题', containing: true);
      await tapOption();
      await tapText('困难', containing: true);
      await tapText('词书清单');
      await tapText('删本地');
      await tapText('关闭');

      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}
