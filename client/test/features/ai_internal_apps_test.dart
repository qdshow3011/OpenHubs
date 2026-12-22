import 'dart:convert';
import 'dart:ui' show Color;

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/xboard/ai_internal_apps.dart';
import 'package:shtong/features/xboard/models.dart';

void main() {
  group('internal app list merge', () {
    test('built-in fourteen in shelf order, skydive desktop only', () {
      final apps = aiMergeInternalApps(const []);
      expect(apps.map((app) => app.key), aiInternalAppKeys);
      expect(apps.length, 14);
      expect(apps.map((app) => app.key), isNot(contains('search')));
      expect(apps.first.name, '图像生成');
      expect(apps[5].desktopOnly, isTrue);
      expect(apps[5].key, 'skydive');
      expect(apps.last.key, 'adcopy');
      expect(apps.map((app) => app.key), isNot(contains('words')));
      expect(apps[2].name, '拍照识题');
      expect(apps.first.placeholder, '输入图像描述');
    });

    test(
      'server renames win, unknown/external keys dropped, disabled hidden',
      () {
        final apps = aiMergeInternalApps(const [
          XboardAiInternalApp(key: 'skydive', name: '桌面助手', sort: 7),
          XboardAiInternalApp(key: 'external', name: '外部应用', sort: 1),
          XboardAiInternalApp(key: 'ppt', name: 'PPT助手', enabled: false),
        ]);
        expect(apps.map((app) => app.key), isNot(contains('external')));
        expect(apps.map((app) => app.key), isNot(contains('ppt')));
        expect(apps.firstWhere((app) => app.key == 'skydive').name, '桌面助手');
      },
    );
  });

  group('model pool', () {
    XboardAiInternalApp appWith(List<XboardAiAppModel> models) {
      return XboardAiInternalApp(
        key: 'translate',
        name: '翻译助手',
        defaultModel: 'top-default',
        models: models,
      );
    }

    test('ten models capped top 4 / open 3 / free 3, allowed first', () {
      final models = <XboardAiAppModel>[
        for (var i = 0; i < 8; i++)
          XboardAiAppModel(
            id: 'top-$i',
            name: 'Top $i',
            category: 'top',
            allowed: i >= 6,
          ),
        for (var i = 0; i < 4; i++)
          XboardAiAppModel(id: 'open-$i', category: 'open', allowed: i > 0),
        for (var i = 0; i < 6; i++)
          XboardAiAppModel(id: 'free-$i', category: 'free', allowed: i > 0),
      ];
      final pool = aiAppModelPool(appWith(models), const XboardAiOverview());
      expect(pool.length, 10);
      expect(pool.where((m) => m.category == 'top').length, 4);
      expect(pool.where((m) => m.category == 'open').length, 3);
      expect(pool.where((m) => m.category == 'free').length, 3);
      expect(pool.first.allowed, isTrue);
      expect(pool.where((m) => m.category == 'free').first.id, 'free-1');
      // Greyed-out (not allowed) models stay in the pool.
      expect(pool.any((m) => !m.allowed), isTrue);
    });

    test('three groups labelled, short category not backfilled', () {
      final models = <XboardAiAppModel>[
        for (var i = 0; i < 4; i++)
          XboardAiAppModel(id: 'top-$i', category: 'top', allowed: true),
        for (var i = 0; i < 4; i++)
          XboardAiAppModel(id: 'open-$i', category: 'open', allowed: i == 3),
        for (var i = 0; i < 3; i++)
          XboardAiAppModel(id: 'free-$i', category: 'free', allowed: true),
      ];
      final pool = aiAppModelPool(appWith(models), const XboardAiOverview());
      expect(pool.map((m) => m.category).toSet(), {'top', 'open', 'free'});
      expect(pool.where((m) => m.category == 'top').length, 4);
      expect(pool.where((m) => m.category == 'open').length, 3);
      expect(aiAppModelCategory('开源模型组'), 'open');
      expect(aiAppCategoryLabel('free'), '免费模型');
      expect(aiAppCategoryLabel('open'), '开源模型');
      expect(aiAppCategoryLabel('top'), '顶级模型');
    });

    test('rotated-out stored and default models fall back', () {
      const pool = [
        XboardAiAppModel(id: 'free-1', category: 'free', allowed: true),
        XboardAiAppModel(id: 'top-1', category: 'top', allowed: true),
      ];
      // appWith default 'top-default' is no longer in the pool.
      expect(
        aiAppDefaultModel(appWith(const []), pool, storedId: 'gone')?.id,
        'free-1',
      );
    });

    test('default: stored allowed wins, disabled stored falls back', () {
      const pool = [
        XboardAiAppModel(id: 'top-default', category: 'top', allowed: true),
        XboardAiAppModel(id: 'free-1', category: 'free', allowed: true),
        XboardAiAppModel(id: 'off', category: 'top', allowed: false),
      ];
      final app = appWith(const []);
      expect(aiAppDefaultModel(app, pool, storedId: 'free-1')?.id, 'free-1');
      // 方案十一 1.10: no manual pick -> first available free model.
      expect(aiAppDefaultModel(app, pool, storedId: 'off')?.id, 'free-1');
    });

    test('fallback pool from overview categories derives allowed', () {
      final overview = XboardAiOverview.fromJson({
        'models': [
          {
            'id': 'vision-tools',
            'name': 'Vision Tools',
            'capabilities': ['image', 'tools'],
            'model_group': 'top',
          },
          {'id': 'plain', 'name': 'Plain', 'model_group': 'free'},
        ],
        'model_categories': {
          'top': [
            {'id': 'vision-tools', 'name': 'Vision Tools'},
          ],
          'free': [
            {'id': 'plain', 'name': 'Plain'},
          ],
        },
      });
      const skydive = XboardAiInternalApp(key: 'skydive', name: 'Skydive');
      final pool = aiAppModelPool(skydive, overview);
      expect(pool.firstWhere((m) => m.id == 'vision-tools').allowed, isTrue);
      expect(pool.firstWhere((m) => m.id == 'plain').allowed, isFalse);
    });

    test('price hint cents and human errors', () {
      expect(aiPriceHintCents('¥0.35/次'), 35);
      expect(aiPriceHintCents('35分/张'), 35);
      expect(aiPriceHintCents('按量计费'), isNull);
      expect(
        aiAppHumanError(Exception('insufficient balance')),
        contains('余额不足'),
      );
      expect(
        aiAppHumanError('<html><body>Server Error stack</body></html>'),
        isNot(contains('<')),
      );
    });
  });

  group('bubble colors （方案 1.2)', () {
    test('light blue ground, dark text, readable accents', () {
      expect(AiBubbleColors.userBackground, const Color(0xffdbeafe));
      expect(
        AiBubbleColors.userText.computeLuminance(),
        lessThan(AiBubbleColors.userBackground.computeLuminance() / 3),
      );
      expect(AiBubbleColors.link, isNot(AiBubbleColors.userBackground));
      expect(AiBubbleColors.codeBackground, isNot(AiBubbleColors.userText));
    });
  });

  group('data table', () {
    const csv =
        '月份,产品,销售额,手机号\n'
        '2026-01,甲,100,13800000000\n'
        '2026-01,乙,400,13800000001\n'
        '2026-02,甲,200,\n'
        '"2026-02","丙,丁",50,13800000002\n';

    test('csv parse with quotes, types, quality, sensitive columns', () {
      final table = aiParseDelimited(csv, name: 'sales.csv');
      expect(table.headers, ['月份', '产品', '销售额', '手机号']);
      expect(table.rowCount, 4);
      expect(table.cell(3, 1), '丙,丁');
      expect(aiColumnType(table, 2), '数值');
      expect(aiDataQuality(table).emptyCells, 1);
      expect(aiSensitiveColumns(table), ['手机号']);
    });

    test('grouped analysis numbers come from the table', () {
      final table = aiParseDelimited(csv);
      final byProduct = aiAnalyzeTable(table, '按产品统计销售额，哪个最高');
      expect(byProduct.labels.first, '乙');
      expect(byProduct.values.first, 400);
      expect(byProduct.caliber, contains('产品'));
      final byMonth = aiAnalyzeTable(table, '按月份统计销售额趋势');
      expect(byMonth.labels, ['2026-01', '2026-02']);
      expect(byMonth.values, [500, 250]);
      final summary = aiAnalyzeTable(table, '销售额汇总');
      expect(summary.conclusion, contains('合计 750'));
    });

    test('xlsx parse shared strings and sheets', () {
      final archive = Archive()
        ..addFile(
          ArchiveFile.string(
            'xl/workbook.xml',
            '<workbook><sheets><sheet name="销售" sheetId="1"/></sheets></workbook>',
          ),
        )
        ..addFile(
          ArchiveFile.string(
            'xl/sharedStrings.xml',
            '<sst><si><t>产品</t></si><si><t>销售额</t></si>'
                '<si><t>甲</t></si></sst>',
          ),
        )
        ..addFile(
          ArchiveFile.string(
            'xl/worksheets/sheet1.xml',
            '<worksheet><sheetData>'
                '<row r="1"><c r="A1" t="s"><v>0</v></c>'
                '<c r="B1" t="s"><v>1</v></c></row>'
                '<row r="2"><c r="A2" t="s"><v>2</v></c>'
                '<c r="B2"><v>42</v></c></row>'
                '</sheetData></worksheet>',
          ),
        );
      final sheets = aiParseXlsx(ZipEncoder().encodeBytes(archive));
      expect(sheets.keys, ['销售']);
      expect(sheets['销售']!.headers, ['产品', '销售额']);
      expect(sheets['销售']!.cell(0, 1), '42');
    });

    test('cleaned csv round-trips', () {
      final table = aiParseDelimited(csv);
      final again = aiParseDelimited(aiTableToCsv(table));
      expect(again.headers, table.headers);
      expect(again.rowCount, table.rowCount);
    });
  });

  group('pptx/pdf export', () {
    const slides = [
      XboardAiAppSlide(title: '封面', points: ['要点一'], notes: '开场白'),
      XboardAiAppSlide(title: '第二页', points: ['甲', '乙'], notes: '备注二'),
    ];

    test('pptx is a zip with editable slide text and notes', () {
      final bytes = aiBuildPptx(slides, title: '演示');
      final archive = ZipDecoder().decodeBytes(bytes);
      final names = archive.files.map((file) => file.name).toSet();
      expect(names, contains('ppt/presentation.xml'));
      expect(names, contains('ppt/slides/slide1.xml'));
      expect(names, contains('ppt/notesSlides/notesSlide2.xml'));
      String textOf(String name) => utf8.decode(
        archive.files.firstWhere((file) => file.name == name).content,
      );
      expect(textOf('ppt/slides/slide1.xml'), contains('封面'));
      expect(textOf('ppt/slides/slide2.xml'), contains('乙'));
      expect(textOf('ppt/notesSlides/notesSlide1.xml'), contains('开场白'));
      expect(textOf('[Content_Types].xml'), contains('notesSlide'));
    });

    test('pdf has header, pages and xref', () {
      final bytes = aiBuildPdf([
        (title: '标题', lines: ['第一行', '第二行']),
        (title: '二', lines: const []),
      ]);
      final text = latin1.decode(bytes);
      expect(text, startsWith('%PDF-1.4'));
      expect(text, contains('/Count 2'));
      expect(text, contains('%%EOF'));
    });

    test('docx text extraction', () {
      final archive = Archive()
        ..addFile(
          ArchiveFile.string(
            'word/document.xml',
            '<w:document><w:body>'
                '<w:p><w:r><w:t>第一段</w:t></w:r></w:p>'
                '<w:p><w:r><w:t>第二段</w:t></w:r></w:p>'
                '</w:body></w:document>',
          ),
        );
      expect(aiParseDocxText(ZipEncoder().encodeBytes(archive)), '第一段\n第二段');
    });
  });

  group('skydive safety gate', () {
    test('forbidden refused, high risk needs confirmation', () {
      expect(aiSkydiveIsForbidden('帮我绕过验证码登录'), isTrue);
      expect(aiSkydiveIsForbidden('打开浏览器'), isFalse);
      expect(aiSkydiveIsHighRisk('点击付款按钮'), isTrue);
      expect(aiSkydiveIsHighRisk('滚动页面', risk: 'high'), isTrue);
      expect(aiSkydiveIsHighRisk('滚动页面'), isFalse);
    });
  });

  group('run result parsing', () {
    test('contract shape parses sources/outline/slides', () {
      final result = XboardAiAppRunResult.fromJson({
        'app_key': 'search',
        'model': 'm1',
        'cost_cents': 12,
        'history_id': 9,
        'result': {
          'text': '答案 [1]',
          'images': ['data:image/png;base64,AA=='],
          'sources': [
            {
              'title': '标题',
              'site': 'example.com',
              'url': 'https://example.com/a',
              'published_at': '2026-12-16',
              'excerpt': '摘录',
            },
          ],
          'outline': [
            {
              'title': '一',
              'points': ['a'],
            },
          ],
          'slides': [
            {
              'title': '页',
              'points': ['b'],
              'notes': '备注',
            },
          ],
          'extra': {'done': true},
        },
      });
      expect(result.costCents, 12);
      expect(result.sources.single.site, 'example.com');
      expect(result.outline.single.title, '一');
      expect(result.slides.single.notes, '备注');
      expect(result.extra['done'], isTrue);
    });
  });
}
