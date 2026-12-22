import 'package:shtong/features/xboard/ai_internal_apps.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AI应用商店第一批', () {
    test('8 个 A 类应用入架且为通用聊天程序', () {
      final apps = aiBuiltInInternalApps();
      const expected = {
        'writing': '写作助手',
        'docqa': '长文总结/文档问答',
        'resume': '简历面试',
        'contract': '合同审查',
        'code': '代码助手',
        'travel': '旅行规划',
        'recipe': '菜谱',
        'adcopy': '广告文案',
      };
      for (final entry in expected.entries) {
        final app = apps.firstWhere((app) => app.key == entry.key);
        expect(app.name, entry.value);
        expect(app.isGenericChat, isTrue);
        expect(app.slogan, isNotEmpty);
        expect(app.category, isNotEmpty);
        expect(app.categoryLabel, isNotEmpty);
      }
      expect(apps.length, 14);
    });

    test('分类中文定名齐全', () {
      expect(aiStoreCategories.values, containsAll(<String>[
        '家居生活',
        '工作学习',
        '文化',
        '健康',
        '旅行',
        '购物',
        '娱乐',
      ]));
    });

    test('服务端分类/精选下发优先于出厂归类', () {
      final merged = aiMergeInternalApps(const [
        XboardAiInternalApp(
          key: 'writing',
          name: '写作助手',
          programType: 'chat',
          category: 'culture',
          categoryLabel: '文化',
          featured: true,
        ),
      ]);
      final writing = merged.firstWhere((app) => app.key == 'writing');
      expect(writing.category, 'culture');
      expect(writing.categoryLabel, '文化');
      expect(writing.featured, isTrue);
      expect(writing.isGenericChat, isTrue);
    });

    test('形象包模型解析', () {
      final pack = XboardAiPersonaPack.fromJson(const {
        'key': 'pro',
        'name': '专业顾问',
        'price_cents': 1990,
        'owned': true,
        'active': false,
      });
      expect(pack.priceCents, 1990);
      expect(pack.owned, isTrue);
      expect(pack.active, isFalse);
    });
  });
}
