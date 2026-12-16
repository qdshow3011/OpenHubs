import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:shtong/common/common.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'ai_internal_app_framework.dart';
import 'ai_internal_apps.dart';
import 'models.dart';

const _pptTemplates = <String, String>{
  '商务': '0B4EA2',
  '简约': '334155',
  '科技': '0E7490',
  '教育': '15803D',
  '创意': 'C026D3',
};

/// PPT助手：主题/大纲/文档 → 逐页大纲确认 → 逐页预览编辑 →
/// 导出 PPTX（可编辑+备注页）/ PDF。
class AiPptAppPage extends AiInternalPage {
  const AiPptAppPage({
    super.key,
    required super.app,
    required super.overview,
    required super.onClose,
    super.trialLocked,
    super.balanceCents,
    super.onBackToAi,
    super.onTabSelected,
  });

  @override
  AiInternalPageState<AiPptAppPage> createState() => _AiPptState();
}

class _AiPptState extends AiInternalPageState<AiPptAppPage> {
  final _input = TextEditingController();
  var _pages = '10';
  var _template = '商务';
  var _ratio = '16:9';
  var _withImages = false;
  String? _documentName;
  String? _documentText;
  var _outline = const <XboardAiAppSlide>[];
  var _slides = const <XboardAiAppSlide>[];
  var _current = 0;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _uploadDocument() async {
    final picked = await picker.pickerFile();
    if (picked == null || !mounted) return;
    final name = picked.name;
    final lower = name.toLowerCase();
    try {
      final bytes = await picked.readBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        dialogs.showBanner('文档超过 5MB，请精简后重试', level: BannerLevel.warning);
        return;
      }
      String? text;
      if (lower.endsWith('.txt') || lower.endsWith('.md')) {
        text = utf8.decode(bytes, allowMalformed: true);
      } else if (lower.endsWith('.docx')) {
        text = aiParseDocxText(bytes);
        if (text == null) {
          dialogs.showBanner(
            '该 Word 文档无法解析，请另存为 txt/md 后重试',
            level: BannerLevel.warning,
          );
          return;
        }
      } else if (lower.endsWith('.pdf')) {
        dialogs.showBanner(
          'PDF 正文暂不支持直接解析，请复制文字粘贴到输入框',
          level: BannerLevel.warning,
        );
        return;
      } else {
        dialogs.showBanner(
          '不支持该格式，请上传 txt/md/docx 文档',
          level: BannerLevel.warning,
        );
        return;
      }
      setState(() {
        _documentName = name;
        _documentText = text;
      });
      dialogs.showBanner('已读取文档：$name（仅用于本次生成）');
    } catch (_) {
      dialogs.showBanner('文档读取失败，请重试', level: BannerLevel.warning);
    }
  }

  Future<void> _makeOutline() async {
    final topic = _input.text.trim();
    if (topic.isEmpty && _documentText == null) {
      dialogs.showBanner('先输入主题/大纲，或上传文档', level: BannerLevel.warning);
      return;
    }
    final result = await runInternalApp(
      topic.isEmpty ? '根据上传文档生成 PPT 大纲' : topic,
      options: {
        'mode': 'outline',
        'pages': int.parse(_pages),
        'template': _template,
        'ratio': _ratio,
        if (_documentText != null) 'document_text': _documentText,
        if (_documentName != null) 'document_name': _documentName,
      },
      runningStatus: '正在生成逐页大纲…',
    );
    if (result == null || !mounted) return;
    final outline = result.outline.isNotEmpty ? result.outline : result.slides;
    if (outline.isEmpty) {
      setAppError(
        result.text.isEmpty ? '大纲生成失败，请重试；失败不扣费。' : result.text,
        retry: () => unawaited(_makeOutline()),
      );
      return;
    }
    setState(() {
      _outline = outline;
      _slides = const [];
      _current = 0;
    });
  }

  Future<void> _generateSlides() async {
    if (_outline.isEmpty) return;
    final result = await runInternalApp(
      _input.text.trim().isEmpty ? '按确认的大纲生成 PPT' : _input.text.trim(),
      options: {
        'mode': 'generate',
        'pages': _outline.length,
        'template': _template,
        'ratio': _ratio,
        'with_images': _withImages,
        'outline': [for (final slide in _outline) slide.toJson()],
        if (_documentText != null) 'document_text': _documentText,
      },
      runningStatus: '正在逐页生成内容与演讲备注…',
    );
    if (result == null || !mounted) return;
    final slides = result.slides.isNotEmpty ? result.slides : result.outline;
    if (slides.isEmpty) {
      setAppError(
        result.text.isEmpty ? '生成失败，可只重试生成；失败不扣费。' : result.text,
        retry: () => unawaited(_generateSlides()),
      );
      return;
    }
    setState(() {
      _slides = slides;
      _current = 0;
    });
  }

  void _editSlide(int index, XboardAiAppSlide slide, {bool outline = false}) {
    setState(() {
      if (outline) {
        _outline = [
          for (final (i, item) in _outline.indexed)
            if (i == index) slide else item,
        ];
      } else {
        _slides = [
          for (final (i, item) in _slides.indexed)
            if (i == index) slide else item,
        ];
      }
    });
  }

  Future<void> _editSlideDialog(int index, {bool outline = false}) async {
    final slide = outline ? _outline[index] : _slides[index];
    final title = TextEditingController(text: slide.title);
    final points = TextEditingController(text: slide.points.join('\n'));
    final notes = TextEditingController(text: slide.notes);
    final saved = await dialogs.showCommonDialog<bool>(
      child: Builder(
        builder: (dialogContext) => AlertDialog(
          title: '编辑第 ${index + 1} 页',
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('保存'),
            ),
          ],
          child: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('标题'),
                  TextField(controller: title),
                  const SizedBox(height: 12),
                  const Text('要点（每行一条）'),
                  TextField(controller: points, minLines: 3, maxLines: 8),
                  const SizedBox(height: 12),
                  const Text('演讲备注'),
                  TextField(controller: notes, minLines: 2, maxLines: 6),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (saved == true && mounted) {
      _editSlide(
        index,
        XboardAiAppSlide(
          title: title.text.trim(),
          points: [
            for (final line in points.text.split('\n'))
              if (line.trim().isNotEmpty) line.trim(),
          ],
          notes: notes.text.trim(),
        ),
        outline: outline,
      );
    }
    title.dispose();
    points.dispose();
    notes.dispose();
  }

  String get _fileBase {
    final topic = _input.text.trim().split('\n').first.trim();
    final safe = topic.replaceAll(RegExp(r'[\\/:*?"<>|]'), '');
    return safe.isEmpty ? 'besthubs-ppt' : safe;
  }

  Future<void> _export({required bool pptx, required bool share}) async {
    final slides = _slides.isNotEmpty ? _slides : _outline;
    if (slides.isEmpty) return;
    final bytes = pptx
        ? aiBuildPptx(
            slides,
            wide: _ratio == '16:9',
            accentHex: _pptTemplates[_template] ?? '0B4EA2',
            title: _fileBase,
          )
        : aiBuildPdf([
            for (final slide in slides)
              (
                title: slide.title,
                lines: [
                  for (final point in slide.points) '• $point',
                  if (slide.notes.isNotEmpty) '',
                  if (slide.notes.isNotEmpty) '备注：${slide.notes}',
                ],
              ),
          ]);
    final name = '$_fileBase.${pptx ? 'pptx' : 'pdf'}';
    if (share) {
      await aiShareBytes(
        bytes,
        name,
        pptx
            ? 'application/vnd.openxmlformats-officedocument.presentationml.presentation'
            : 'application/pdf',
      );
    } else {
      await aiSaveBytes(bytes, name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Color(
      0xff000000 | int.parse(_pptTemplates[_template]!, radix: 16),
    );
    return appScaffold(
      onHistory: () => unawaited(
        showHistory(
          onReuse: (item) => setState(() {
            _input.text = item.title;
            _slides = item.result?.slides ?? const [];
            _outline = item.result?.outline ?? const [];
            _current = 0;
          }),
        ),
      ),
      body: pageList([
        smallNote(
          '主题/大纲与上传文档正文会发送至所选模型供应商完成生成；'
          '文档仅用于本次生成，不用于广告、不出售。',
        ),
        sectionTitle('页数（含封面与结尾）'),
        choiceChips(
          options: const ['5', '10', '15', '20'],
          selected: _pages,
          onChanged: (value) => setState(() => _pages = value),
        ),
        sectionTitle('风格模板'),
        choiceChips(
          options: _pptTemplates.keys.toList(),
          selected: _template,
          onChanged: (value) => setState(() => _template = value),
        ),
        sectionTitle('比例'),
        choiceChips(
          options: const ['16:9', '4:3'],
          selected: _ratio,
          onChanged: (value) => setState(() => _ratio = value),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Expanded(child: Text('AI 配图（按张另计费，生成前明示）')),
            Switch(
              value: _withImages,
              onChanged: (value) => setState(() => _withImages = value),
            ),
          ],
        ),
        if (_documentName != null) smallNote('已上传文档：$_documentName'),
        actionButtons([
          ('上传文档 txt/md/docx', () => unawaited(_uploadDocument())),
          ('先生成大纲', () => unawaited(_makeOutline())),
        ]),
        if (_outline.isNotEmpty) ...[
          sectionTitle('逐页大纲（确认后生成，可编辑增删调序）'),
          for (final (index, slide) in _outline.indexed)
            _outlineRow(index, slide),
          const SizedBox(height: 8),
          actionButtons([
            (
              '增加一页',
              () => setState(
                () => _outline = [
                  ..._outline,
                  const XboardAiAppSlide(title: '新页面', points: ['要点']),
                ],
              ),
            ),
            ('确认大纲，生成 PPT', () => unawaited(_generateSlides())),
          ]),
        ],
        if (_slides.isNotEmpty) ...[
          sectionTitle('预览（第 ${_current + 1} / ${_slides.length} 页）'),
          _slidePreview(_slides[_current], accent),
          const SizedBox(height: 10),
          actionButtons([
            ('上一页', _current == 0 ? null : () => setState(() => _current -= 1)),
            (
              '下一页',
              _current >= _slides.length - 1
                  ? null
                  : () => setState(() => _current += 1),
            ),
            ('编辑本页', () => unawaited(_editSlideDialog(_current))),
            (
              '删除本页',
              _slides.length <= 1
                  ? null
                  : () => setState(() {
                      _slides = [
                        for (final (i, item) in _slides.indexed)
                          if (i != _current) item,
                      ];
                      _current = _current.clamp(0, _slides.length - 1);
                    }),
            ),
          ]),
          const SizedBox(height: 10),
          actionButtons([
            ('导出 PPTX', () => unawaited(_export(pptx: true, share: false))),
            ('分享 PPTX', () => unawaited(_export(pptx: true, share: true))),
            ('导出 PDF', () => unawaited(_export(pptx: false, share: false))),
            ('分享 PDF', () => unawaited(_export(pptx: false, share: true))),
          ]),
          if (lastCostCents != null && lastCostCents! > 0)
            smallNote('本次扣费 ${formatCents(lastCostCents!)}'),
        ],
      ]),
      bottom: inputBar(
        controller: _input,
        sendLabel: '生成大纲',
        leading: [
          barIconButton(
            AppGlyphs.importFile,
            '上传文档',
            () => unawaited(_uploadDocument()),
          ),
        ],
        onSend: () => unawaited(_makeOutline()),
      ),
    );
  }

  Widget _outlineRow(int index, XboardAiAppSlide slide) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: ShapeDecoration(
          color: context.colorScheme.surfaceContainerLowest,
          shape: AppShape.all(14).copyWith(
            side: BorderSide(color: context.colorScheme.outlineVariant),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${index + 1}. ${slide.title}',
              style: AppTextStyle.subheadline.of(context, emphasized: true),
            ),
            for (final point in slide.points)
              Text('• $point', style: AppTextStyle.footnote.of(context)),
            Wrap(
              spacing: 4,
              children: [
                TextButton(
                  onPressed: () =>
                      unawaited(_editSlideDialog(index, outline: true)),
                  child: const Text('编辑'),
                ),
                TextButton(
                  onPressed: index == 0
                      ? null
                      : () => setState(() {
                          final next = [..._outline];
                          final item = next.removeAt(index);
                          next.insert(index - 1, item);
                          _outline = next;
                        }),
                  child: const Text('上移'),
                ),
                TextButton(
                  onPressed: index >= _outline.length - 1
                      ? null
                      : () => setState(() {
                          final next = [..._outline];
                          final item = next.removeAt(index);
                          next.insert(index + 1, item);
                          _outline = next;
                        }),
                  child: const Text('下移'),
                ),
                TextButton(
                  onPressed: _outline.length <= 1
                      ? null
                      : () => setState(
                          () => _outline = [
                            for (final (i, item) in _outline.indexed)
                              if (i != index) item,
                          ],
                        ),
                  child: const Text('删除'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _slidePreview(XboardAiAppSlide slide, Color accent) {
    return AspectRatio(
      aspectRatio: _ratio == '16:9' ? 16 / 9 : 4 / 3,
      child: Container(
        decoration: ShapeDecoration(
          color: const Color(0xffffffff),
          shape: AppShape.all(14).copyWith(
            side: BorderSide(color: context.colorScheme.outlineVariant),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
              decoration: ShapeDecoration(
                color: accent,
                shape: const RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
                ),
              ),
              child: Text(
                slide.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.custom(
                  context,
                  size: 19,
                  leading: 24,
                  weight: FontWeight.w600,
                ).copyWith(color: const Color(0xffffffff)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final point in slide.points)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            '• $point',
                            style: AppTextStyle.body
                                .of(context)
                                .copyWith(color: const Color(0xff1c1c1e)),
                          ),
                        ),
                      if (slide.notes.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          '演讲备注：${slide.notes}',
                          style: AppTextStyle.caption1
                              .of(context)
                              .copyWith(color: const Color(0xff6b7280)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 数据分析助手：本地解析与真实计算，服务端只做结论建议；
/// 图表自绘，报告/图表/清洗 CSV 可导出。
class AiDataAppPage extends AiInternalPage {
  const AiDataAppPage({
    super.key,
    required super.app,
    required super.overview,
    required super.onClose,
    super.trialLocked,
    super.balanceCents,
    super.onBackToAi,
    super.onTabSelected,
  });

  @override
  AiInternalPageState<AiDataAppPage> createState() => _AiDataState();
}

class _AiDataState extends AiInternalPageState<AiDataAppPage> {
  final _input = TextEditingController();
  final _chartKey = GlobalKey();
  AiDataTable? _table;
  var _typeOverrides = const <int, String>{};
  AiDataAnalysis? _analysis;
  String? _serverConclusion;
  var _chartKind = '柱状图';
  var _sensitiveConfirmed = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _setTable(AiDataTable table) {
    setState(() {
      _table = table;
      _typeOverrides = const {};
      _analysis = null;
      _serverConclusion = null;
      _sensitiveConfirmed = false;
    });
  }

  Future<void> _upload() async {
    final picked = await picker.pickerFile();
    if (picked == null || !mounted) return;
    final lower = picked.name.toLowerCase();
    try {
      final bytes = await picked.readBytes();
      if (bytes.length > 10 * 1024 * 1024) {
        dialogs.showBanner('文件超过 10MB，请拆分或只保留需要的列', level: BannerLevel.warning);
        return;
      }
      if (lower.endsWith('.xlsx')) {
        final sheets = aiParseXlsx(bytes, name: picked.name);
        if (sheets.isEmpty) {
          dialogs.showBanner(
            'Excel 解析失败，文件可能损坏或加密',
            level: BannerLevel.warning,
          );
          return;
        }
        if (sheets.length == 1) {
          _setTable(sheets.values.first);
          return;
        }
        final pickedSheet = await dialogs.showCommonDialog<String>(
          child: Builder(
            builder: (dialogContext) => AlertDialog(
              title: '选择工作表',
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('取消'),
                ),
              ],
              child: SizedBox(
                width: 420,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final name in sheets.keys)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.of(dialogContext).pop(name),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          child: Text(name),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        if (pickedSheet != null && mounted) _setTable(sheets[pickedSheet]!);
        return;
      }
      if (lower.endsWith('.csv') ||
          lower.endsWith('.tsv') ||
          lower.endsWith('.txt')) {
        _setTable(
          aiParseDelimited(
            utf8.decode(bytes, allowMalformed: true),
            name: picked.name,
          ),
        );
        return;
      }
      dialogs.showBanner(
        '不支持该格式，请上传 CSV 或 Excel（.xlsx）',
        level: BannerLevel.warning,
      );
    } catch (_) {
      dialogs.showBanner('文件读取失败，请重试', level: BannerLevel.warning);
    }
  }

  Future<void> _pasteTable() async {
    final controller = TextEditingController();
    final confirmed = await dialogs.showCommonDialog<bool>(
      child: Builder(
        builder: (dialogContext) => AlertDialog(
          title: '粘贴表格',
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('解析'),
            ),
          ],
          child: SizedBox(
            width: 520,
            child: TextField(
              controller: controller,
              minLines: 6,
              maxLines: 12,
              decoration: const InputDecoration.collapsed(
                hintText: '从 Excel 复制表格后粘贴到这里（首行是表头）',
              ),
            ),
          ),
        ),
      ),
    );
    if (confirmed == true && mounted && controller.text.trim().isNotEmpty) {
      _setTable(aiParseDelimited(controller.text, name: '粘贴数据'));
    }
    controller.dispose();
  }

  Future<void> _renameColumn(int column) async {
    final table = _table;
    if (table == null) return;
    final controller = TextEditingController(text: table.headers[column]);
    final saved = await dialogs.showCommonDialog<bool>(
      child: Builder(
        builder: (dialogContext) => AlertDialog(
          title: '改字段名',
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('保存'),
            ),
          ],
          child: SizedBox(width: 420, child: TextField(controller: controller)),
        ),
      ),
    );
    if (saved == true && mounted && controller.text.trim().isNotEmpty) {
      final headers = [...table.headers];
      headers[column] = controller.text.trim();
      setState(() => _table = table.copyWith(headers: headers));
    }
    controller.dispose();
  }

  Future<void> _analyze() async {
    final table = _table;
    final question = _input.text.trim();
    if (table == null) {
      dialogs.showBanner('先上传或粘贴数据', level: BannerLevel.warning);
      return;
    }
    if (question.isEmpty) return;
    final sensitive = aiSensitiveColumns(table);
    if (sensitive.isNotEmpty && !_sensitiveConfirmed) {
      final confirmed = await dialogs.showMessage(
        title: '敏感字段提醒',
        message: TextSpan(
          text:
              '检测到疑似敏感列：${sensitive.join('、')}。'
              '建议删除或脱敏后再分析；确认继续将按本地计算并把汇总发送至模型。',
        ),
      );
      if (confirmed != true || !mounted) return;
      _sensitiveConfirmed = true;
    }
    final analysis = aiAnalyzeTable(
      table,
      question,
      typeOverrides: _typeOverrides,
    );
    setState(() {
      _analysis = analysis;
      _serverConclusion = null;
    });
    final result = await runInternalApp(
      '基于以下本地真实计算结果给出结论与可执行建议，不要改动或编造数字；'
      '推断须标注为推断。问题：$question\n'
      '计算口径：${analysis.caliber}\n结论数字：${analysis.conclusion}\n'
      '分组数据：${jsonEncode(analysis.summaryJson())}',
      options: {
        'mode': 'conclusion',
        'local_summary': analysis.summaryJson(),
        'table_name': table.name,
        'rows': table.rowCount,
        'columns': table.headers,
      },
      runningStatus: '本地计算完成，正在生成结论建议…',
    );
    if (result != null && mounted && result.text.isNotEmpty) {
      setState(() => _serverConclusion = result.text);
    }
  }

  Future<void> _exportChartPng() async {
    final boundary =
        _chartKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return;
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return;
    await aiSaveBytes(data.buffer.asUint8List(), 'besthubs-chart.png');
  }

  @override
  Widget build(BuildContext context) {
    final table = _table;
    final analysis = _analysis;
    return appScaffold(
      onHistory: () => unawaited(
        showHistory(
          onReuse: (item) => setState(() => _input.text = item.title),
        ),
      ),
      body: pageList([
        smallNote(
          '上传数据会发送至所选模型供应商完成分析（本页先本地计算，'
          '发送汇总与口径）；请勿上传身份证号、银行卡号、密码等敏感数据。',
        ),
        actionButtons([
          ('上传 CSV/Excel', () => unawaited(_upload())),
          ('粘贴表格', () => unawaited(_pasteTable())),
        ]),
        if (table != null) ...[
          sectionTitle(
            '数据预览：${table.name} · ${table.rowCount} 行 × ${table.columnCount} 列',
          ),
          _previewTable(table),
          sectionTitle('字段类型（点按修正类型，长按改名）'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var c = 0; c < table.columnCount; c++)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onLongPress: () => unawaited(_renameColumn(c)),
                  onTap: () {
                    const cycle = ['数值', '日期', '文本'];
                    final current = _typeOverrides[c] ?? aiColumnType(table, c);
                    final next =
                        cycle[(cycle.indexOf(current) + 1) % cycle.length];
                    setState(
                      () => _typeOverrides = {..._typeOverrides, c: next},
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: ShapeDecoration(
                      color: context.colorScheme.surfaceContainer,
                      shape: AppShape.all(16),
                    ),
                    child: Text(
                      '${table.headers[c]}：${_typeOverrides[c] ?? aiColumnType(table, c)}',
                      style: AppTextStyle.caption1.of(context),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          for (final note in aiDataQuality(table).notes) smallNote(note),
          if (aiSensitiveColumns(table).isNotEmpty)
            smallNote('疑似敏感列：${aiSensitiveColumns(table).join('、')}，分析前会再次提醒。'),
        ],
        if (analysis != null) ...[
          sectionTitle(analysis.title),
          replyBlock(analysis.conclusion),
          smallNote('计算口径：${analysis.caliber}'),
          if (analysis.labels.isNotEmpty) ...[
            choiceChips(
              options: const ['柱状图', '折线图', '饼图'],
              selected: _chartKind,
              onChanged: (value) => setState(() => _chartKind = value),
            ),
            const SizedBox(height: 12),
            RepaintBoundary(
              key: _chartKey,
              child: Container(
                height: 260,
                padding: const EdgeInsets.all(12),
                decoration: ShapeDecoration(
                  color: const Color(0xffffffff),
                  shape: AppShape.all(16).copyWith(
                    side: BorderSide(color: context.colorScheme.outlineVariant),
                  ),
                ),
                child: CustomPaint(
                  painter: _AiChartPainter(
                    labels: analysis.labels,
                    values: analysis.values,
                    kind: _chartKind,
                    labelStyle: AppTextStyle.caption2
                        .of(context)
                        .copyWith(color: const Color(0xff374151)),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _detailTable(analysis),
          ],
          if (_serverConclusion != null) ...[
            sectionTitle('结论与建议（模型基于本地计算的推断）'),
            replyBlock(_serverConclusion!),
          ],
          actionButtons([
            (
              '导出报告 PDF',
              () => unawaited(
                aiSaveBytes(
                  aiBuildPdf([
                    (
                      title: analysis.title,
                      lines: [
                        '数据来源：${table?.name ?? ''}',
                        '结论：${analysis.conclusion}',
                        '计算口径：${analysis.caliber}',
                        for (final (i, label) in analysis.labels.indexed)
                          '$label：${aiFormatNumber(analysis.values[i])}',
                        ?_serverConclusion,
                      ],
                    ),
                  ]),
                  'besthubs-report.pdf',
                ),
              ),
            ),
            (
              '导出报告文本',
              () => unawaited(
                aiShareText(
                  '${analysis.title}\n${analysis.conclusion}\n'
                  '计算口径：${analysis.caliber}',
                ),
              ),
            ),
            ('导出图表 PNG', () => unawaited(_exportChartPng())),
            (
              '导出清洗后 CSV',
              table == null
                  ? null
                  : () => unawaited(
                      aiSaveBytes(
                        utf8.encode(aiTableToCsv(table)),
                        'besthubs-cleaned.csv',
                      ),
                    ),
            ),
          ]),
        ],
      ]),
      bottom: inputBar(
        controller: _input,
        sendLabel: '分析',
        leading: [
          barIconButton(
            AppGlyphs.importFile,
            '上传数据文件',
            () => unawaited(_upload()),
          ),
        ],
        onSend: () => unawaited(_analyze()),
      ),
    );
  }

  Widget _previewTable(AiDataTable table) {
    final rows = math.min(8, table.rowCount);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        border: TableBorder.all(color: context.colorScheme.outlineVariant),
        children: [
          TableRow(
            children: [
              for (final header in table.headers)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    header,
                    style: AppTextStyle.caption1.of(context, emphasized: true),
                  ),
                ),
            ],
          ),
          for (var r = 0; r < rows; r++)
            TableRow(
              children: [
                for (var c = 0; c < table.columnCount; c++)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      table.cell(r, c),
                      style: AppTextStyle.caption1.of(context),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _detailTable(AiDataAnalysis analysis) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, label) in analysis.labels.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Expanded(child: Text(label)),
                Text(aiFormatNumber(analysis.values[index])),
              ],
            ),
          ),
      ],
    );
  }
}

class _AiChartPainter extends CustomPainter {
  const _AiChartPainter({
    required this.labels,
    required this.values,
    required this.kind,
    required this.labelStyle,
  });

  final List<String> labels;
  final List<double> values;
  final String kind;
  final TextStyle labelStyle;

  static const _colors = [
    Color(0xff0a84ff),
    Color(0xff30b0c7),
    Color(0xff34c759),
    Color(0xffff9500),
    Color(0xffff2d55),
    Color(0xffaf52de),
    Color(0xff7c5cff),
    Color(0xffff6482),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final maxValue = values.fold(0.0, math.max);
    final minValue = values.fold(0.0, math.min);
    final range = (maxValue - minValue).abs() < 1e-9
        ? 1.0
        : maxValue - minValue;
    double yOf(double value, double top, double bottom) =>
        bottom - (value - minValue) / range * (bottom - top);
    void drawText(String text, Offset offset, double width) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: labelStyle),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: width);
      painter.paint(canvas, offset);
    }

    if (kind == '饼图') {
      final total = values.fold(0.0, (a, b) => a + b.abs());
      if (total <= 0) return;
      final center = Offset(size.width * 0.36, size.height / 2);
      final radius = math.min(size.width * 0.3, size.height * 0.42);
      var start = -math.pi / 2;
      for (final (index, value) in values.indexed) {
        final sweep = value.abs() / total * math.pi * 2;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          start,
          sweep,
          true,
          Paint()..color = _colors[index % _colors.length],
        );
        start += sweep;
        final percent = (value.abs() / total * 100).toStringAsFixed(1);
        drawText(
          '${labels[index]} $percent%',
          Offset(size.width * 0.72, 18 + index * 20),
          size.width * 0.26,
        );
      }
      return;
    }
    const left = 44.0;
    const top = 24.0;
    final bottom = size.height - 34;
    final right = size.width - 12;
    final axis = Paint()
      ..color = const Color(0xffd1d5db)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(left, top), Offset(left, bottom), axis);
    canvas.drawLine(Offset(left, bottom), Offset(right, bottom), axis);
    drawText(aiFormatNumber(maxValue), const Offset(0, top - 6), left - 4);
    drawText(aiFormatNumber(minValue), Offset(0, bottom - 6), left - 4);
    final slot = (right - left) / values.length;
    if (kind == '折线图') {
      final path = Path();
      for (final (index, value) in values.indexed) {
        final point = Offset(
          left + slot * (index + 0.5),
          yOf(value, top, bottom),
        );
        if (index == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
        canvas.drawCircle(
          point,
          3.5,
          Paint()..color = _colors[index % _colors.length],
        );
        drawText(labels[index], Offset(point.dx - slot / 2, bottom + 6), slot);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xff0a84ff)
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke,
      );
      return;
    }
    for (final (index, value) in values.indexed) {
      final x = left + slot * index + slot * 0.18;
      final barWidth = slot * 0.64;
      final y = yOf(value, top, bottom);
      canvas.drawRect(
        Rect.fromLTRB(x, y, x + barWidth, bottom),
        Paint()..color = _colors[index % _colors.length],
      );
      drawText(aiFormatNumber(value), Offset(x - slot * 0.18, y - 16), slot);
      drawText(labels[index], Offset(left + slot * index, bottom + 6), slot);
    }
  }

  @override
  bool shouldRepaint(_AiChartPainter oldDelegate) =>
      oldDelegate.labels != labels ||
      oldDelegate.values != values ||
      oldDelegate.kind != kind;
}
