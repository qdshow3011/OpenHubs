import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/xboard/ai_internal_apps.dart';
import 'package:shtong/features/xboard/ai_words.dart';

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
            'phonetic_uk': '/əˈbændən/',
            'phonetic_us': '/əˈbændən/',
          },
        ],
      });
      expect(payload.lockedCount, 6500);
      expect(payload.words.single.topic, '教育');
      expect(payload.words.single.illustrationUrl, contains('a.png'));
      expect(payload.words.single.displayPhoneticUk, '/əˈbændən/');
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
    test('layout groups into topic clusters deterministically', () {
      const words = [
        AiWord(word: 'apple', topic: '食物'),
        AiWord(word: 'banana', topic: '食物'),
        AiWord(word: 'school', topic: '教育'),
        AiWord(word: 'however'),
      ];
      final layout = aiStarLayout(words);
      expect(layout.stars.length, 4);
      expect(layout.arms, containsAll(['食物农业', '教育学习', '综合学术']));
      for (final star in layout.stars) {
        expect(star.x.abs(), lessThanOrEqualTo(1));
        expect(star.y.abs(), lessThanOrEqualTo(1));
      }
      final again = aiStarLayout(words);
      expect(again.stars.first.x, layout.stars.first.x);
      expect(again.stars.first.y, layout.stars.first.y);
    });

    test('daily plan derives new-word target from exam date', () {
      final now = DateTime(2026, 12, 20);
      final plan = aiDailyPlan(
        total: 3500,
        learned: 500,
        dueReview: 40,
        dailyGoal: 20,
        todayNew: 10,
        todayReview: 5,
        examDate: now.add(const Duration(days: 60)),
        now: now,
      );
      expect(plan.remaining, 3000);
      expect(plan.daysLeft, 60);
      expect(plan.newTargetToday, 50);
      expect(plan.reviewTargetToday, 45);
      expect(plan.onTrack, isFalse);
      final noExam = aiDailyPlan(
        total: 3500,
        learned: 500,
        dueReview: 0,
        dailyGoal: 20,
        todayNew: 20,
        todayReview: 0,
        now: now,
      );
      expect(noExam.newTargetToday, 20);
      expect(noExam.onTrack, isTrue);
    });

    test('review queue wrong-first, new queue respects today left', () {
      final now = DateTime(2026, 12, 20, 12);
      const words = [
        AiWord(word: 'alpha', frequency: 1),
        AiWord(word: 'beta', frequency: 9),
        AiWord(word: 'gamma'),
        AiWord(word: 'delta'),
      ];
      final progress = {
        'gamma': AiWordProgress(
          reps: 2,
          dueAt: now.millisecondsSinceEpoch - 1000,
        ),
        'delta': AiWordProgress(
          reps: 2,
          wrong: true,
          dueAt: now.millisecondsSinceEpoch + 86400000,
        ),
      };
      expect(aiReviewQueue(words, progress, now).map((word) => word.word), [
        'delta',
        'gamma',
      ]);
      expect(
        aiNewWordsQueue(
          words,
          progress,
          targetToday: 20,
          todayNew: 19,
        ).map((word) => word.word),
        ['beta'],
      );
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
      expect(aiQuestionTypeAt(0, withExample), AiQuestionType.chooseMeaning);
      expect(aiQuestionTypeAt(1, withExample), AiQuestionType.fillSentence);
      expect(aiQuestionTypeAt(2, withExample), AiQuestionType.listening);
      expect(aiQuestionTypeAt(3, withExample), AiQuestionType.spelling);
      const bare = AiWord(word: 'abandon', meaning: '放弃');
      expect(aiQuestionTypeAt(1, bare), AiQuestionType.chooseMeaning);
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
}
