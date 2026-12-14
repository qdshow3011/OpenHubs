import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/common/app_localizations.dart';
import 'package:shtong/features/xboard/ai_recommended.dart';

void main() {
  group('aiRecommendedQuestions', () {
    test('内置轮换给出4条且相邻批次不重复', () {
      final first = aiRecommendedQuestions(1);
      final second = aiRecommendedQuestions(2);
      expect(first, hasLength(4));
      expect(second, hasLength(4));
      expect(first.toSet().intersection(second.toSet()), isEmpty);
    });

    test('远程问题优先并去空去重', () {
      final result = aiRecommendedQuestions(
        1,
        remote: [' 问题一 ', '', '问题一', '问题二'],
      );
      expect(result, ['问题一', '问题二']);
    });

    test('拉取失败回落内置不空白', () async {
      final result = await aiLoadRecommendedQuestions(
        seed: 3,
        fetcher: () async => throw StateError('offline'),
      );
      expect(result, hasLength(4));
    });

    test('拉取为空回落内置，拉取成功用远程', () async {
      final empty = await aiLoadRecommendedQuestions(
        seed: 3,
        fetcher: () async => const [],
      );
      expect(empty, hasLength(4));
      final remote = await aiLoadRecommendedQuestions(
        seed: 3,
        fetcher: () async => ['时事问题'],
      );
      expect(remote, ['时事问题']);
    });

    test('zh-Hant 下内置与远程问题转繁体', () {
      loadAppLocalizations(
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      );
      addTearDown(() => loadAppLocalizations(const Locale('zh')));
      expect(aiRecommendedQuestions(0, count: 1), ['幫我梳理今天值得關注的時事要點']);
      expect(aiRecommendedQuestions(0, remote: ['时事问题']), ['時事問題']);
    });
  });
}
