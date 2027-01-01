import 'package:shtong/common/common.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/providers/action.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('sameHost', () {
    test('matches identical hosts', () {
      expect(
        sameHost(
          'https://aaa.getopenhubs.com/api/v1/client/subscribe?token=a',
          'https://aaa.getopenhubs.com/api/v1/client/subscribe?token=b',
        ),
        isTrue,
      );
    });

    test('rejects different hosts and unparsable urls', () {
      expect(
        sameHost(
          'https://aaa.getopenhubs.com/subscribe',
          'https://example.com/subscribe',
        ),
        isFalse,
      );
      expect(sameHost('not a url', 'https://aaa.getopenhubs.com/sub'), isFalse);
    });
  });

  group('shouldAdoptSubscriptionProfile', () {
    test('adopts when there is no current profile', () {
      expect(
        shouldAdoptSubscriptionProfile(
          current: null,
          subscribeUrl: 'https://aaa.getopenhubs.com/subscribe?token=x',
        ),
        isTrue,
      );
    });

    test('adopts a same-host panel url profile', () {
      final current = Profile.normal(
        url: 'https://aaa.getopenhubs.com/subscribe?token=old',
      );
      expect(
        shouldAdoptSubscriptionProfile(
          current: current,
          subscribeUrl: 'https://aaa.getopenhubs.com/subscribe?token=new',
        ),
        isTrue,
      );
    });

    test('never adopts over a custom profile', () {
      expect(
        shouldAdoptSubscriptionProfile(
          current: Profile.custom(),
          subscribeUrl: 'https://aaa.getopenhubs.com/subscribe?token=x',
        ),
        isFalse,
      );
    });

    test('never adopts over a third-party subscription', () {
      final current = Profile.normal(
        url: 'https://example.com/subscribe?token=x',
      );
      expect(
        shouldAdoptSubscriptionProfile(
          current: current,
          subscribeUrl: 'https://aaa.getopenhubs.com/subscribe?token=x',
        ),
        isFalse,
      );
    });
  });

  group('proxyGroupNamesOf', () {
    test('collects group names from a subscription document', () {
      final yaml = loadPlainYaml('''
proxy-groups:
  - name: BestHubs
    type: select
  - name: AI应用
    type: select
  - name: 42
    type: select
''');
      expect(proxyGroupNamesOf(yaml), {'BestHubs', 'AI应用'});
    });

    test('returns empty for a document without groups', () {
      expect(proxyGroupNamesOf(loadPlainYaml('proxies: []')), isEmpty);
      expect(proxyGroupNamesOf(null), isEmpty);
    });
  });

  group('pruneStaleSelections', () {
    test(
      'drops selections for removed groups and clears the current group',
      () {
        final pruned = pruneStaleSelections(
          selectedMap: {'BestHubs': '大阪-01', 'yongb': '旧节点'},
          currentGroupName: 'yongb',
          groupNames: {'BestHubs', 'AI应用'},
        );
        expect(pruned.selectedMap, {'BestHubs': '大阪-01'});
        expect(pruned.currentGroupName, isNull);
      },
    );

    test('empty group set keeps every selection', () {
      final pruned = pruneStaleSelections(
        selectedMap: {'BestHubs': '大阪-01'},
        currentGroupName: 'BestHubs',
        groupNames: const {},
      );
      expect(pruned.selectedMap, {'BestHubs': '大阪-01'});
      expect(pruned.currentGroupName, 'BestHubs');
    });

    test('drops a selection whose node left the group', () {
      final pruned = pruneStaleSelections(
        selectedMap: {'BestHubs': '已删除节点', 'AI应用': '大阪-01'},
        currentGroupName: 'BestHubs',
        groupNames: {'BestHubs', 'AI应用'},
        groupMembers: {
          'BestHubs': {'东京-01'},
          'AI应用': {'大阪-01'},
        },
      );
      expect(pruned.selectedMap, {'AI应用': '大阪-01'});
      expect(pruned.currentGroupName, 'BestHubs');
    });

    test('keeps selections and the current group when still present', () {
      final pruned = pruneStaleSelections(
        selectedMap: {'BestHubs': '大阪-01'},
        currentGroupName: 'BestHubs',
        groupNames: {'BestHubs'},
      );
      expect(pruned.selectedMap, {'BestHubs': '大阪-01'});
      expect(pruned.currentGroupName, 'BestHubs');
    });
  });
}
