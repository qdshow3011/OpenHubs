import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:shtong/common/common.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ai_internal_app_framework.dart';
import 'ai_internal_apps.dart';
import 'ai_ppt_data_view.dart';
import 'ai_skydive_view.dart';
import 'ai_words_view.dart';
import 'models.dart';

/// Opens one internal app page by key; unknown keys never render.
Widget aiInternalAppPage({
  required XboardAiInternalApp app,
  required XboardAiOverview overview,
  required VoidCallback onClose,
  VoidCallback? onBackToAi,
  bool trialLocked = false,
  int? balanceCents,
}) {
  AiInternalPage page(AiInternalPage Function() build) => build();
  return switch (app.key) {
    'image' => page(
      () => _AiImageAppPage(
        app: app,
        overview: overview,
        onClose: onClose,
        trialLocked: trialLocked,
        balanceCents: balanceCents,
        onBackToAi: onBackToAi,
      ),
    ),
    'search' => page(
      () => _AiSearchAppPage(
        app: app,
        overview: overview,
        onClose: onClose,
        trialLocked: trialLocked,
        balanceCents: balanceCents,
        onBackToAi: onBackToAi,
      ),
    ),
    'translate' => page(
      () => _AiTranslateAppPage(
        app: app,
        overview: overview,
        onClose: onClose,
        trialLocked: trialLocked,
        balanceCents: balanceCents,
        onBackToAi: onBackToAi,
      ),
    ),
    'learn' => page(
      () => _AiLearnAppPage(
        app: app,
        overview: overview,
        onClose: onClose,
        trialLocked: trialLocked,
        balanceCents: balanceCents,
        onBackToAi: onBackToAi,
      ),
    ),
    'ppt' => page(
      () => AiPptAppPage(
        app: app,
        overview: overview,
        onClose: onClose,
        trialLocked: trialLocked,
        balanceCents: balanceCents,
        onBackToAi: onBackToAi,
      ),
    ),
    'data' => page(
      () => AiDataAppPage(
        app: app,
        overview: overview,
        onClose: onClose,
        trialLocked: trialLocked,
        balanceCents: balanceCents,
        onBackToAi: onBackToAi,
      ),
    ),
    'skydive' => page(
      () => AiSkydiveAppPage(
        app: app,
        overview: overview,
        onClose: onClose,
        trialLocked: trialLocked,
        balanceCents: balanceCents,
        onBackToAi: onBackToAi,
      ),
    ),
    'words' => page(
      () => AiWordsAppPage(
        app: app,
        overview: overview,
        onClose: onClose,
        trialLocked: trialLocked,
        balanceCents: balanceCents,
        onBackToAi: onBackToAi,
      ),
    ),
    _ => const SizedBox.shrink(),
  };
}

Future<({String dataUri, List<int> bytes, String name})?> aiPickImageData(
  ImageSource source,
) async {
  final picked = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1568,
    imageQuality: 85,
  );
  if (picked == null) return null;
  final bytes = await picked.readAsBytes();
  final name = picked.name.toLowerCase();
  final mime = name.endsWith('.png')
      ? 'image/png'
      : name.endsWith('.webp')
      ? 'image/webp'
      : 'image/jpeg';
  return (
    dataUri: 'data:$mime;base64,${base64Encode(bytes)}',
    bytes: bytes,
    name: picked.name,
  );
}

Widget aiResultImage(String source) {
  if (source.startsWith('data:')) {
    try {
      return Image.memory(
        base64Decode(source.split(',').last),
        fit: BoxFit.contain,
      );
    } catch (_) {
      return const Text('图片数据无法显示');
    }
  }
  return Image.network(
    source,
    fit: BoxFit.contain,
    errorBuilder: (_, _, _) => const Text('图片加载失败'),
  );
}

List<int>? aiImageBytes(String source) {
  if (!source.startsWith('data:')) return null;
  try {
    return base64Decode(source.split(',').last);
  } catch (_) {
    return null;
  }
}

/// One uploaded picture for search / 拍照识题 (方案十一 1.8/1.9).
typedef AiUploadImage = ({String dataUri, List<int> bytes, String name});

const aiUploadImageExtensions = ['jpg', 'jpeg', 'png', 'webp', 'heic', 'heif'];

/// Validates format/size in plain language; null means acceptable.
String? aiUploadImageProblem(String name, int byteLength, int maxMb) {
  final lower = name.toLowerCase();
  final ext = lower.contains('.') ? lower.split('.').last : '';
  if (ext.isNotEmpty && !aiUploadImageExtensions.contains(ext)) {
    return '不支持该图片格式，请选择 JPG、PNG、WebP 或 HEIC 图片。';
  }
  if (byteLength > maxMb * 1024 * 1024) {
    return '图片超过 ${maxMb}MB 上限，请换一张较小的图片。';
  }
  return null;
}

Future<AiUploadImage?> _uploadOf(dynamic picked, int maxMb) async {
  final bytes = await picked.readAsBytes() as List<int>;
  final name = picked.name as String;
  final problem = aiUploadImageProblem(name, bytes.length, maxMb);
  if (problem != null) {
    dialogs.showBanner(problem, level: BannerLevel.warning);
    return null;
  }
  final lower = name.toLowerCase();
  final mime = lower.endsWith('.png')
      ? 'image/png'
      : lower.endsWith('.webp')
      ? 'image/webp'
      : 'image/jpeg';
  return (
    dataUri: 'data:$mime;base64,${base64Encode(bytes)}',
    bytes: bytes,
    name: name,
  );
}

/// Camera one shot, or gallery multi-pick up to [room] more.
Future<List<AiUploadImage>> aiPickUploadImages(
  ImageSource source, {
  required int room,
  required int maxMb,
}) async {
  if (room <= 0) {
    dialogs.showBanner('已达图片张数上限', level: BannerLevel.warning);
    return const [];
  }
  final picker = ImagePicker();
  final picked = source == ImageSource.camera
      ? [
          ?await picker.pickImage(
            source: source,
            maxWidth: 1568,
            imageQuality: 85,
          ),
        ]
      : await picker.pickMultiImage(maxWidth: 1568, imageQuality: 85);
  final result = <AiUploadImage>[];
  for (final item in picked.take(room)) {
    final upload = await _uploadOf(item, maxMb);
    if (upload != null) result.add(upload);
  }
  if (picked.length > room) {
    dialogs.showBanner('最多上传 $room 张，已取前 $room 张', level: BannerLevel.warning);
  }
  return result;
}

/// Thumbnail strip with delete + tap-to-enlarge, above the composer.
Widget aiUploadPreviewStrip(
  BuildContext context,
  List<AiUploadImage> images,
  void Function(int index) onDelete,
) {
  if (images.isEmpty) return const SizedBox.shrink();
  return Padding(
    padding: EdgeInsets.fromLTRB(
      context.listInsets.margin,
      4,
      context.listInsets.margin,
      0,
    ),
    child: Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final (index, image) in images.indexed)
          Stack(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => unawaited(
                  dialogs.showCommonDialog<void>(
                    child: Builder(
                      builder: (dialogContext) => AlertDialog(
                        title: image.name,
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            child: const Text('关闭'),
                          ),
                        ],
                        child: SizedBox(
                          width: 520,
                          child: aiResultImage(image.dataUri),
                        ),
                      ),
                    ),
                  ),
                ),
                child: ClipRSuperellipse(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    Uint8List.fromList(image.bytes),
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              Positioned(
                top: 2,
                right: 2,
                child: Semantics(
                  button: true,
                  label: '删除图片',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onDelete(index),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const ShapeDecoration(
                        color: Color(0xcc000000),
                        shape: RoundedSuperellipseBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                      ),
                      child: const Center(
                        child: GlyphIcon(
                          AppGlyphs.close,
                          size: 14,
                          color: Color(0xffffffff),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    ),
  );
}

/// 图像生成：文生图 + 图生图，比例/张数，预估费用，保存/分享/历史。
class _AiImageAppPage extends AiInternalPage {
  const _AiImageAppPage({
    required super.app,
    required super.overview,
    required super.onClose,
    super.trialLocked,
    super.balanceCents,
    super.onBackToAi,
  });

  @override
  AiInternalPageState<_AiImageAppPage> createState() => _AiImageState();
}

class _AiImageState extends AiInternalPageState<_AiImageAppPage> {
  final _input = TextEditingController();
  var _ratio = '1:1';
  var _count = '1';
  String? _reference;
  String? _prompt;
  var _images = const <String>[];
  var _turns = const <({String prompt, List<String> images})>[];

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  int? get _estimateCents {
    final config = app.config;
    final perImage =
        xboardAsNullableInt(config['price_cents_per_image']) ??
        xboardAsNullableInt(config['image_price_cents']) ??
        (model == null ? null : aiPriceHintCents(model!.priceHint));
    if (perImage == null) return null;
    return perImage * int.parse(_count);
  }

  Future<void> _pickReference(ImageSource source) async {
    try {
      final picked = await aiPickImageData(source);
      if (picked != null && mounted) {
        setState(() => _reference = picked.dataUri);
      }
    } catch (_) {
      dialogs.showBanner('无法读取图片，请检查相册/相机权限后重试', level: BannerLevel.warning);
    }
  }

  Future<void> _generate([String? reuse]) async {
    final prompt = (reuse ?? _input.text).trim();
    if (prompt.isEmpty) {
      dialogs.showBanner('先写入图像描述', level: BannerLevel.warning);
      return;
    }
    setState(() => _prompt = prompt);
    final result = await runInternalApp(
      prompt,
      options: {
        'ratio': _ratio,
        'size': _ratio,
        'count': int.parse(_count),
        if (_reference != null) 'reference_image': _reference,
        if (_reference != null) 'image': _reference,
      },
      runningStatus: '正在生成图片…',
    );
    if (result == null || !mounted) return;
    if (result.images.isEmpty) {
      setAppError(
        result.text.isEmpty ? '没有生成图片，请调整描述后重试；失败不扣费。' : result.text,
        retry: () => unawaited(_generate(prompt)),
      );
      return;
    }
    setState(() {
      _images = result.images;
      _turns = [..._turns, (prompt: prompt, images: result.images)];
      _input.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final estimate = _estimateCents;
    return appScaffold(
      onHistory: () => unawaited(
        showHistory(
          onReuse: (item) {
            setState(() {
              _input.text = item.title;
              _images = item.result?.images ?? const [];
              _prompt = item.title;
            });
          },
        ),
      ),
      body: pageList([
        smallNote('参考图仅用于本次生成；生成失败不扣费，删除历史只删记录不退费。'),
        sectionTitle('比例'),
        choiceChips(
          options: const ['1:1', '3:4', '4:3', '9:16', '16:9'],
          selected: _ratio,
          onChanged: (value) => setState(() => _ratio = value),
        ),
        sectionTitle('张数'),
        choiceChips(
          options: const ['1', '2', '4'],
          selected: _count,
          onChanged: (value) => setState(() => _count = value),
        ),
        const SizedBox(height: 10),
        smallNote(
          estimate == null
              ? '预估费用：按所选模型与张数计费，生成前以余额流水口径为准'
              : '预估费用：${formatCents(estimate)}（$_count 张）',
        ),
        if (_reference != null) ...[
          sectionTitle('参考图（图生图）'),
          SizedBox(height: 160, child: aiResultImage(_reference!)),
          actionButtons([('移除参考图', () => setState(() => _reference = null))]),
          const SizedBox(height: 12),
        ],
        for (final turn in _turns) ...[
          userBubble(turn.prompt),
          for (final image in turn.images) _imageCard(image),
        ],
        if (_turns.isEmpty && _prompt != null) userBubble(_prompt!),
        if (_turns.isEmpty)
          for (final image in _images) _imageCard(image),
        if (lastCostCents != null && lastCostCents! > 0)
          smallNote('本次扣费 ${formatCents(lastCostCents!)}'),
      ]),
      bottom: inputBar(
        controller: _input,
        sendLabel: '生成',
        leading: [
          barIconButton(
            AppGlyphs.photos,
            '从相册选参考图',
            () => unawaited(_pickReference(ImageSource.gallery)),
          ),
          barIconButton(
            AppGlyphs.camera,
            '拍照作参考图',
            () => unawaited(_pickReference(ImageSource.camera)),
          ),
        ],
        onSend: () => unawaited(_generate()),
      ),
    );
  }

  Widget _imageCard(String image) {
    final bytes = aiImageBytes(image);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRSuperellipse(
            borderRadius: BorderRadius.circular(18),
            child: aiResultImage(image),
          ),
          const SizedBox(height: 8),
          actionButtons([
            (
              '保存到相册/本地',
              bytes == null
                  ? null
                  : () => unawaited(aiSaveBytes(bytes, 'besthubs-image.png')),
            ),
            (
              '系统分享',
              bytes == null
                  ? () => unawaited(aiShareText(image))
                  : () => unawaited(
                      aiShareBytes(bytes, 'besthubs-image.png', 'image/png'),
                    ),
            ),
            (
              '同描述再生成',
              _prompt == null ? null : () => unawaited(_generate(_prompt)),
            ),
          ]),
        ],
      ),
    );
  }
}

/// 联网搜索（方案十一 1.8）：文字、图片+文字、只发图片均可搜；
/// 图片先识别再联网检索，答案带编号引用与来源，引用不编造。
class _AiSearchAppPage extends AiInternalPage {
  const _AiSearchAppPage({
    required super.app,
    required super.overview,
    required super.onClose,
    super.trialLocked,
    super.balanceCents,
    super.onBackToAi,
  });

  @override
  AiInternalPageState<_AiSearchAppPage> createState() => _AiSearchState();
}

class _AiSearchState extends AiInternalPageState<_AiSearchAppPage> {
  final _input = TextEditingController();
  var _turns =
      const <
        ({
          String question,
          List<AiUploadImage> images,
          XboardAiAppRunResult result,
          String at,
        })
      >[];
  var _images = const <AiUploadImage>[];
  var _cancelled = false;
  Timer? _stageTimer;

  int get _maxImages => xboardAsNullableInt(app.config['max_images']) ?? 4;
  int get _maxImageMb => xboardAsNullableInt(app.config['max_image_mb']) ?? 10;

  @override
  bool modelUsable(XboardAiAppModel row) =>
      row.allowed && (_images.isEmpty || row.supportsImage);

  @override
  String get modelDisabledHint => _images.isEmpty
      ? '置灰模型不支持本应用；切换后会记住选择。'
      : '已上传图片：不支持图片输入的模型已置灰，请选择支持图片的模型。';

  @override
  void dispose() {
    _stageTimer?.cancel();
    _input.dispose();
    super.dispose();
  }

  Future<void> _addImages(ImageSource source) async {
    if (prefs['aiImagePrivacySeen'] != true) {
      await dialogs.showCommonDialog<void>(
        child: Builder(
          builder: (dialogContext) => AlertDialog(
            title: '图片搜索说明',
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('知道了'),
              ),
            ],
            child: const Text(
              '图片将发送至所选模型供应商识别内容，识别出的关键词将发送至'
              '搜索服务检索；图片不用于其他用途。证件、票据等敏感图片请谨慎上传。',
            ),
          ),
        ),
      );
      await savePref('aiImagePrivacySeen', true);
    }
    try {
      final picked = await aiPickUploadImages(
        source,
        room: _maxImages - _images.length,
        maxMb: _maxImageMb,
      );
      if (picked.isEmpty || !mounted) return;
      setState(() => _images = [..._images, ...picked]);
      final current = model;
      if (current != null && !current.supportsImage) {
        final recommended = pool
            .where((row) => row.allowed && row.supportsImage)
            .firstOrNull;
        dialogs.showBanner(
          recommended == null
              ? '当前模型不支持图片输入，且暂无支持图片的可用模型'
              : '当前模型不支持图片输入，已推荐支持图片的 ${recommended.name}，请点顶部模型切换',
          level: BannerLevel.warning,
        );
      }
    } catch (_) {
      dialogs.showBanner('无法读取图片，请检查相册/相机权限后重试', level: BannerLevel.warning);
    }
  }

  Future<void> _search([String? reuse]) async {
    final question = (reuse ?? _input.text).trim();
    if (question.isEmpty && _images.isEmpty) return;
    if (_images.isNotEmpty && !(model?.supportsImage ?? false)) {
      setAppError('当前模型不支持图片输入，请点顶部模型切换到支持图片的模型后再搜；本次未扣费。');
      return;
    }
    _cancelled = false;
    final stages = _images.isEmpty
        ? ['正在联网检索…', '正在阅读来源…', '正在生成答案…']
        : ['正在上传图片…', '正在识别图片内容…', '正在联网检索…', '正在生成答案…'];
    var stage = 0;
    _stageTimer?.cancel();
    _stageTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !busy) return;
      stage = (stage + 1).clamp(0, stages.length - 1);
      setState(() => status = stages[stage]);
    });
    final sentImages = _images;
    final result = await runInternalApp(
      question.isEmpty ? '请识别图片内容并联网搜索相关信息' : question,
      options: {
        if (sentImages.isNotEmpty) 'mode': 'image_search',
        if (sentImages.isNotEmpty)
          'images': [for (final image in sentImages) image.dataUri],
        if (sentImages.isNotEmpty) 'image': sentImages.first.dataUri,
        'history': [
          for (final turn in _turns)
            {'question': turn.question, 'answer': turn.result.text},
        ],
      },
      runningStatus: stages.first,
    );
    _stageTimer?.cancel();
    if (result == null || !mounted || _cancelled) return;
    final now = DateTime.now();
    final at =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    setState(() {
      _turns = [
        ..._turns,
        (question: question, images: sentImages, result: result, at: at),
      ];
      _input.clear();
      _images = const [];
    });
  }

  @override
  Widget build(BuildContext context) {
    return appScaffold(
      onHistory: () => unawaited(
        showHistory(
          onReuse: (item) => setState(() => _input.text = item.title),
        ),
      ),
      body: pageList([
        smallNote(
          '问题会发送至搜索服务检索，并随检索结果发送至所选模型生成答案；'
          '上传图片时图片先由支持图片的模型识别，再以识别结果联网检索。'
          '查询词不用于广告、不出售。',
        ),
        smallNote(
          _images.isEmpty
              ? '预估费用：按模型 Token 与搜索调用分列计费，失败不扣费。'
              : '预估费用：图片搜索按模型 Token（含图片输入）与搜索调用分列计费，'
                    '只发图片与图片加文字同一口径，失败不扣费。',
        ),
        if (_turns.isNotEmpty)
          actionButtons([
            (
              '新建搜索',
              () => setState(() {
                _turns = const [];
                _input.clear();
                _images = const [];
              }),
            ),
          ]),
        const SizedBox(height: 8),
        for (final turn in _turns) ...[
          if (turn.images.isNotEmpty)
            aiUploadPreviewStrip(context, turn.images, (_) {}),
          userBubble(turn.question.isEmpty ? '（图片搜索）' : turn.question),
          if (turn.result.text.isEmpty && turn.result.sources.isEmpty)
            replyBlock('未检索到相关公开信息。可以改写关键词或缩小范围再试。')
          else
            replyBlock(turn.result.text),
          smallNote('检索时间 ${turn.at}，为该时刻公开网页快照，可能随时间变化。'),
          if (turn.result.sources.isNotEmpty) sectionTitle('来源'),
          for (final (index, source) in turn.result.sources.indexed)
            _sourceCard(index + 1, source),
          if (turn.result.costCents > 0)
            smallNote('本次扣费 ${formatCents(turn.result.costCents)}'),
        ],
        if (busy)
          actionButtons([
            (
              '取消本次搜索',
              () => setState(() {
                _cancelled = true;
                status = null;
              }),
            ),
          ]),
      ]),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          aiUploadPreviewStrip(
            context,
            _images,
            (index) => setState(
              () => _images = [
                for (final (i, image) in _images.indexed)
                  if (i != index) image,
              ],
            ),
          ),
          inputBar(
            controller: _input,
            sendLabel: '搜索',
            leading: [
              barIconButton(
                AppGlyphs.photos,
                '上传图片搜索',
                () => unawaited(_addImages(ImageSource.gallery)),
              ),
              barIconButton(
                AppGlyphs.camera,
                '拍照搜索',
                () => unawaited(_addImages(ImageSource.camera)),
              ),
            ],
            onSend: () => unawaited(_search()),
          ),
        ],
      ),
    );
  }

  Widget _sourceCard(int number, XboardAiAppSource source) {
    final lowTrust = RegExp(
      'blog|forum|博客|论坛|营销',
      caseSensitive: false,
    ).hasMatch('${source.site} ${source.url}');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final uri = Uri.tryParse(source.url);
          if (uri != null) {
            unawaited(launchUrl(uri, mode: LaunchMode.externalApplication));
          }
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: ShapeDecoration(
            color: context.colorScheme.surfaceContainerLowest,
            shape: AppShape.all(16).copyWith(
              side: BorderSide(color: context.colorScheme.outlineVariant),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '[$number] ${source.title.isEmpty ? source.url : source.title}',
                style: AppTextStyle.subheadline.of(context, emphasized: true),
              ),
              const SizedBox(height: 4),
              Text(
                [
                  if (source.site.isNotEmpty) source.site,
                  if (source.publishedAt.isNotEmpty) source.publishedAt,
                  if (lowTrust) '来源可信度较低，请自行核实',
                ].join(' · '),
                style: AppTextStyle.caption1
                    .of(context)
                    .copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
              if (source.excerpt.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  source.excerpt,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.footnote.of(context),
                ),
              ],
              if (source.url.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  source.url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.caption1
                      .of(context)
                      .copyWith(color: AiBubbleColors.link),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

const _aiTranslateLanguages = [
  '自动检测',
  '中文（简体）',
  '中文（繁体）',
  '英语',
  '日语',
  '韩语',
  '法语',
  '德语',
  '西班牙语',
  '俄语',
];

/// 翻译助手：语言互换、自动检测、语气、术语、朗读、图片/语音。
class _AiTranslateAppPage extends AiInternalPage {
  const _AiTranslateAppPage({
    required super.app,
    required super.overview,
    required super.onClose,
    super.trialLocked,
    super.balanceCents,
    super.onBackToAi,
  });

  @override
  AiInternalPageState<_AiTranslateAppPage> createState() => _AiTranslateState();
}

class _AiTranslateState extends AiInternalPageState<_AiTranslateAppPage> {
  final _input = TextEditingController();
  final _terms = TextEditingController();
  final _tts = FlutterTts();
  final _speech = SpeechToText();
  var _source = '自动检测';
  var _target = '英语';
  var _tone = '默认';
  var _listening = false;
  String? _original;
  String? _translation;
  String? _detected;

  @override
  void onPrefsLoaded(Map<String, Object?> prefs) {
    if (!mounted) return;
    setState(() {
      final source = prefs['aiTranslateSource'];
      final target = prefs['aiTranslateTarget'];
      if (source is String && _aiTranslateLanguages.contains(source)) {
        _source = source;
      }
      if (target is String && _aiTranslateLanguages.contains(target)) {
        _target = target;
      }
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _terms.dispose();
    unawaited(_tts.stop());
    unawaited(_speech.stop());
    super.dispose();
  }

  Future<void> _translate({String? imageDataUri}) async {
    final text = _input.text.trim();
    if (imageDataUri == null && text.isEmpty) return;
    if (_source != '自动检测' && _source == _target) {
      dialogs.showBanner('源语言与目标语言相同，无需翻译', level: BannerLevel.warning);
      return;
    }
    final input = imageDataUri == null
        ? text
        : '识别图片中的文字并翻译，先给出识别原文，再给出译文；识别不清处明示。';
    // Long text translates in paragraph chunks with progress, so a
    // failed chunk keeps the finished ones on screen.
    final chunks = imageDataUri == null && text.length > 1500
        ? [
            for (var i = 0; i < text.length; i += 1500)
              text.substring(i, (i + 1500).clamp(0, text.length)),
          ]
        : [input];
    final translated = <String>[];
    String? detected;
    for (final (index, chunk) in chunks.indexed) {
      final result = await runInternalApp(
        chunk,
        options: {
          'source_language': _source,
          'target_language': _target,
          'tone': _tone,
          if (_terms.text.trim().isNotEmpty) 'terms': _terms.text.trim(),
          'image': ?imageDataUri,
          if (imageDataUri != null) 'mode': 'image_translate',
          if (chunks.length > 1) 'chunk': '${index + 1}/${chunks.length}',
        },
        runningStatus: chunks.length > 1
            ? '正在翻译第 ${index + 1}/${chunks.length} 段…'
            : imageDataUri == null
            ? '正在翻译…'
            : '正在识别并翻译图片…',
      );
      if (result == null || !mounted) {
        if (translated.isNotEmpty && mounted) {
          setState(() {
            _original = text;
            _translation = translated.join('\n');
          });
        }
        return;
      }
      translated.add(result.text);
      final found = result.extra['detected_language'];
      if (found is String && found.isNotEmpty) detected = found;
    }
    if (!mounted) return;
    setState(() {
      _original = imageDataUri == null ? text : '（图片原文见译文对照）';
      _translation = translated.join('\n');
      _detected = detected;
    });
  }

  Future<void> _voiceInput() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final available = await _speech.initialize(
      onStatus: (status) {
        if ((status == 'done' || status == 'notListening') && mounted) {
          setState(() => _listening = false);
        }
      },
    );
    if (!available) {
      dialogs.showBanner('语音识别不可用，请检查麦克风权限后重试', level: BannerLevel.warning);
      return;
    }
    setState(() => _listening = true);
    await _speech.listen(
      onResult: (result) {
        if (mounted) {
          setState(() => _input.text = result.recognizedWords);
        }
      },
    );
  }

  Future<void> _speak(String text, String language) async {
    try {
      await _tts.setLanguage(switch (language) {
        '英语' => 'en-US',
        '日语' => 'ja-JP',
        '韩语' => 'ko-KR',
        '法语' => 'fr-FR',
        '德语' => 'de-DE',
        '西班牙语' => 'es-ES',
        '俄语' => 'ru-RU',
        _ => 'zh-CN',
      });
      await _tts.speak(text);
    } catch (_) {
      dialogs.showBanner('当前设备朗读不可用', level: BannerLevel.warning);
    }
  }

  Widget _languagePicker(String label, String value, bool isSource) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          final picked = await dialogs.showCommonDialog<String>(
            child: Builder(
              builder: (dialogContext) => AlertDialog(
                title: label,
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('关闭'),
                  ),
                ],
                child: SizedBox(
                  width: 420,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final language in _aiTranslateLanguages)
                          if (isSource || language != '自动检测')
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () =>
                                  Navigator.of(dialogContext).pop(language),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 11,
                                ),
                                child: Text(
                                  language,
                                  style: AppTextStyle.body.of(dialogContext),
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          if (picked == null || !mounted) return;
          setState(() {
            if (isSource) {
              _source = picked;
            } else {
              _target = picked;
            }
          });
          await savePref(
            isSource ? 'aiTranslateSource' : 'aiTranslateTarget',
            picked,
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: ShapeDecoration(
            color: context.colorScheme.surfaceContainer,
            shape: AppShape.all(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyle.caption1
                    .of(context)
                    .copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
              Text(value, style: AppTextStyle.subheadline.of(context)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return appScaffold(
      onHistory: () => unawaited(
        showHistory(
          onReuse: (item) => setState(() {
            _input.text = item.title;
            _translation = item.result?.text;
            _original = item.title;
          }),
        ),
      ),
      body: pageList([
        smallNote('原文（及图片、语音）会发送至所选模型供应商完成翻译，不用于广告、不出售。'),
        Row(
          children: [
            _languagePicker('源语言', _source, true),
            barIconButton(AppGlyphs.swap, '互换语言', () {
              setState(() {
                if (_source == '自动检测') {
                  _source = _target;
                  _target = '中文（简体）';
                } else {
                  final swap = _source;
                  _source = _target;
                  _target = swap;
                }
                final original = _original;
                _original = _translation;
                _translation = original;
                if (_original != null) _input.text = _original!;
              });
              unawaited(savePref('aiTranslateSource', _source));
              unawaited(savePref('aiTranslateTarget', _target));
            }),
            _languagePicker('目标语言', _target, false),
          ],
        ),
        sectionTitle('语气'),
        choiceChips(
          options: const ['默认', '正式', '口语'],
          selected: _tone,
          onChanged: (value) => setState(() => _tone = value),
        ),
        sectionTitle('术语对照（可选，如：BestHubs=BestHubs）'),
        TextField(
          controller: _terms,
          style: AppTextStyle.subheadline.of(context),
          decoration: InputDecoration.collapsed(
            hintText: '每行一条，翻译时强制采用',
            hintStyle: AppTextStyle.caption1
                .of(context)
                .copyWith(color: context.colorScheme.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: 16),
        if (_detected != null) smallNote('检测到原文语言：$_detected'),
        if (_original != null) userBubble(_original!),
        if (_translation != null) ...[
          replyBlock(_translation!),
          actionButtons([
            ('复制译文', () => unawaited(dialogs.copy(_translation!))),
            ('朗读译文', () => unawaited(_speak(_translation!, _target))),
            (
              '朗读原文',
              _original == null
                  ? null
                  : () => unawaited(_speak(_original!, _source)),
            ),
            ('分享译文', () => unawaited(aiShareText(_translation!))),
            (
              '原文+译文分享',
              () => unawaited(
                aiShareText('${_original ?? ''}\n\n${_translation!}'),
              ),
            ),
            ('重新翻译', () => unawaited(_translate())),
          ]),
        ],
      ]),
      bottom: inputBar(
        controller: _input,
        sendLabel: '翻译',
        leading: [
          barIconButton(AppGlyphs.photos, '图片翻译', () async {
            final picked = await aiPickImageData(ImageSource.gallery);
            if (picked != null) await _translate(imageDataUri: picked.dataUri);
          }),
          barIconButton(
            AppGlyphs.mic,
            _listening ? '停止语音输入' : '语音输入',
            () => unawaited(_voiceInput()),
          ),
        ],
        onSend: () => unawaited(_translate()),
      ),
    );
  }
}

/// 拍照识题（方案十一 1.9）：只拍照/选图识题，
/// 识别题干先核对修改，确认后分步讲解，可围绕该题追问。
/// 无提问讲解、练习、错题本、学习计划等其他入口。
class _AiLearnAppPage extends AiInternalPage {
  const _AiLearnAppPage({
    required super.app,
    required super.overview,
    required super.onClose,
    super.trialLocked,
    super.balanceCents,
    super.onBackToAi,
  });

  @override
  AiInternalPageState<_AiLearnAppPage> createState() => _AiLearnState();
}

class _AiLearnState extends AiInternalPageState<_AiLearnAppPage> {
  final _input = TextEditingController();
  final _recognizedController = TextEditingController();
  var _images = const <AiUploadImage>[];
  var _turns = const <({String question, String answer})>[];
  var _hasRecognized = false;

  int get _maxImages => xboardAsNullableInt(app.config['max_images']) ?? 4;
  int get _maxImageMb => xboardAsNullableInt(app.config['max_image_mb']) ?? 10;

  @override
  void dispose() {
    _input.dispose();
    _recognizedController.dispose();
    super.dispose();
  }

  Future<void> _addImages(ImageSource source) async {
    if (prefs['aiImagePrivacySeen'] != true) {
      await dialogs.showCommonDialog<void>(
        child: Builder(
          builder: (dialogContext) => AlertDialog(
            title: '拍照识题说明',
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('知道了'),
              ),
            ],
            child: const Text(
              '题目图片将发送至所选模型供应商识别题干，不用于其他用途；'
              '历史中的图片可查看与删除。',
            ),
          ),
        ),
      );
      await savePref('aiImagePrivacySeen', true);
    }
    try {
      final picked = await aiPickUploadImages(
        source,
        room: _maxImages - _images.length,
        maxMb: _maxImageMb,
      );
      if (picked.isEmpty || !mounted) return;
      setState(() => _images = [..._images, ...picked]);
    } catch (_) {
      dialogs.showBanner('无法读取图片，请检查相册/相机权限后重试', level: BannerLevel.warning);
    }
  }

  Future<void> _recognize() async {
    if (_images.isEmpty) {
      dialogs.showBanner('先拍照或从相册选择题目图片', level: BannerLevel.warning);
      return;
    }
    final result = await runInternalApp(
      '只识别图片中的题干文字与公式，原样输出题干；一图多题逐题编号拆分；'
      '识别不清处用〔不清〕标明，不要讲解，不要给答案。',
      options: {
        'mode': 'recognize',
        'images': [for (final image in _images) image.dataUri],
        'image': _images.first.dataUri,
      },
      runningStatus: '正在上传图片并识别题干…',
    );
    if (result == null || !mounted) return;
    setState(() {
      _hasRecognized = true;
      _recognizedController.text = result.text;
    });
  }

  Future<void> _explain() async {
    final stem = _recognizedController.text.trim();
    if (!_hasRecognized || stem.isEmpty) {
      dialogs.showBanner('先拍照识题并核对题干，再开始讲解', level: BannerLevel.warning);
      return;
    }
    final supplement = _input.text.trim();
    final result = await runInternalApp(
      '请讲解这道题：先点明知识点，再分步推导，最后给出结论与易错点，'
      '不要只给结果。题目：$stem'
      '${supplement.isEmpty ? '' : '\n补充说明：$supplement'}',
      options: {
        'mode': 'explain',
        'images': [for (final image in _images) image.dataUri],
        if (_images.isNotEmpty) 'image': _images.first.dataUri,
      },
      runningStatus: '正在生成讲解…',
    );
    if (result == null || !mounted) return;
    setState(() {
      _turns = [..._turns, (question: stem, answer: result.text)];
      _input.clear();
    });
  }

  Future<void> _followUp() async {
    final question = _input.text.trim();
    if (question.isEmpty) return;
    if (_turns.isEmpty) {
      await _explain();
      return;
    }
    final result = await runInternalApp(
      '围绕这道题继续讲解，只回答追问：${_turns.last.question}\n追问：$question',
      options: {'mode': 'follow_up'},
      runningStatus: '正在讲解…',
    );
    if (result == null || !mounted) return;
    setState(() {
      _turns = [..._turns, (question: question, answer: result.text)];
      _input.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return appScaffold(
      onHistory: () => unawaited(
        showHistory(
          onReuse: (item) => setState(() {
            _hasRecognized = true;
            _recognizedController.text = item.title;
          }),
        ),
      ),
      body: pageList([
        smallNote(
          '建议在家长/教师指导下使用；讲解用于理解，不代做作业与考试。'
          '题目图片会发送至所选模型供应商识别。',
        ),
        smallNote('预估费用：按模型 Token（含图片输入）计费，余额不足不识别不扣费，失败不扣费。'),
        actionButtons([
          ('拍照识题', () => unawaited(_addImages(ImageSource.camera))),
          ('从相册选图', () => unawaited(_addImages(ImageSource.gallery))),
          if (_images.isNotEmpty)
            ('识别题干', busy ? null : () => unawaited(_recognize())),
        ]),
        const SizedBox(height: 12),
        if (_images.isNotEmpty)
          aiUploadPreviewStrip(
            context,
            _images,
            (index) => setState(
              () => _images = [
                for (final (i, image) in _images.indexed)
                  if (i != index) image,
              ],
            ),
          ),
        if (_hasRecognized) ...[
          sectionTitle('识别题干（请核对修改）'),
          TextField(
            controller: _recognizedController,
            minLines: 2,
            maxLines: 8,
            decoration: const InputDecoration.collapsed(
              hintText: '识别结果显示在这里，可修改',
            ),
          ),
          const SizedBox(height: 10),
          actionButtons([
            ('确认题干，开始讲解', busy ? null : () => unawaited(_explain())),
            ('重新识别', busy ? null : () => unawaited(_recognize())),
          ]),
          const SizedBox(height: 12),
        ],
        for (final turn in _turns) ...[
          userBubble(turn.question),
          replyBlock(turn.answer),
          actionButtons([('复制讲解', () => unawaited(dialogs.copy(turn.answer)))]),
          const SizedBox(height: 12),
        ],
        if (lastCostCents != null && lastCostCents! > 0)
          smallNote('本次扣费 ${formatCents(lastCostCents!)}'),
      ]),
      bottom: inputBar(
        controller: _input,
        sendLabel: '发送',
        placeholder: '补充说明或追问（先拍照识题）',
        leading: [
          barIconButton(
            AppGlyphs.camera,
            '拍照识题',
            () => unawaited(_addImages(ImageSource.camera)),
          ),
        ],
        onSend: () => unawaited(_followUp()),
      ),
    );
  }
}
