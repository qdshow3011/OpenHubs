import 'dart:async';
import 'dart:convert';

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

/// 联网搜索：过程状态、编号引用、来源列表、检索时间、追问。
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
      const <({String question, XboardAiAppRunResult result, String at})>[];
  var _cancelled = false;
  Timer? _stageTimer;

  @override
  void dispose() {
    _stageTimer?.cancel();
    _input.dispose();
    super.dispose();
  }

  Future<void> _search([String? reuse]) async {
    final question = (reuse ?? _input.text).trim();
    if (question.isEmpty) return;
    _cancelled = false;
    final stages = ['正在联网检索…', '正在阅读来源…', '正在生成答案…'];
    var stage = 0;
    _stageTimer?.cancel();
    _stageTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !busy) return;
      stage = (stage + 1).clamp(0, stages.length - 1);
      setState(() => status = stages[stage]);
    });
    final result = await runInternalApp(
      question,
      options: {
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
      _turns = [..._turns, (question: question, result: result, at: at)];
      _input.clear();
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
          '查询词不用于广告、不出售。',
        ),
        if (_turns.isNotEmpty)
          actionButtons([
            (
              '新建搜索',
              () => setState(() {
                _turns = const [];
                _input.clear();
              }),
            ),
          ]),
        const SizedBox(height: 8),
        for (final turn in _turns) ...[
          userBubble(turn.question),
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
      bottom: inputBar(
        controller: _input,
        sendLabel: '搜索',
        onSend: () => unawaited(_search()),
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

/// 学习助手：年级/学科/难度、步骤讲解、拍照识题、练习批改、
/// 错题本（本地）、学习计划与复习提醒（本地）。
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
  var _grade = '初中';
  var _subject = '数学';
  var _difficulty = '基础';
  var _turns = const <({String question, String answer})>[];
  String? _recognized;
  var _reminderOn = false;

  List<Map<String, Object?>> get _wrongBook {
    final raw = prefs['aiLearnWrongBook'];
    if (raw is! List) return const [];
    return [for (final item in raw) ?xboardAsMap(item)];
  }

  @override
  void onPrefsLoaded(Map<String, Object?> prefs) {
    if (!mounted) return;
    setState(() {
      if (prefs['aiLearnGrade'] is String) {
        _grade = prefs['aiLearnGrade']! as String;
      }
      if (prefs['aiLearnSubject'] is String) {
        _subject = prefs['aiLearnSubject']! as String;
      }
      if (prefs['aiLearnDifficulty'] is String) {
        _difficulty = prefs['aiLearnDifficulty']! as String;
      }
      _reminderOn = prefs['aiLearnReminder'] == true;
    });
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Map<String, Object?> get _options => {
    'grade': _grade,
    'subject': _subject,
    'difficulty': _difficulty,
  };

  Future<void> _ask(String mode, [String? reuse]) async {
    final question = (reuse ?? _input.text).trim();
    if (question.isEmpty) return;
    final prompt = switch (mode) {
      'practice' =>
        '按$_grade$_subject「$question」知识点生成练习题，先出题、解析折叠在后，难度$_difficulty。',
      'grade_answers' => '批改我的作答，指出对错、错因与正确步骤：$question',
      _ =>
        '请按步骤讲解（先点明知识点，再分步推导，最后结论与易错点），'
            '年级$_grade、学科$_subject、难度$_difficulty；超纲请明示。题目：$question',
    };
    final result = await runInternalApp(
      prompt,
      options: {..._options, 'mode': mode},
      runningStatus: '正在讲解…',
    );
    if (result == null || !mounted) return;
    setState(() {
      _turns = [..._turns, (question: question, answer: result.text)];
      _input.clear();
      _recognized = null;
    });
  }

  Future<void> _photoRecognize() async {
    final picked = await aiPickImageData(
      ImageSource.camera,
    ).catchError((_) => null);
    final image = picked ?? await aiPickImageData(ImageSource.gallery);
    if (image == null || !mounted) return;
    final result = await runInternalApp(
      '只识别图片中的题干文字与公式，原样输出题干；识别不清处用〔不清〕标明，不要讲解。',
      options: {..._options, 'mode': 'recognize', 'image': image.dataUri},
      runningStatus: '正在识别题干…',
    );
    if (result == null || !mounted) return;
    setState(() {
      _recognized = result.text;
      _input.text = result.text;
    });
  }

  Future<void> _addWrong(String question, String answer) async {
    final book = [
      {
        'question': question,
        'answer': answer,
        'subject': _subject,
        'mastered': false,
        'at': DateTime.now().toIso8601String(),
      },
      ..._wrongBook,
    ];
    await savePref('aiLearnWrongBook', book);
    if (mounted) setState(() {});
    dialogs.showBanner('已加入错题本');
  }

  Future<void> _showWrongBook() async {
    await dialogs.showCommonDialog<void>(
      child: Builder(
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) {
            final book = _wrongBook;
            return AlertDialog(
              title: '错题本',
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('关闭'),
                ),
              ],
              child: SizedBox(
                width: 520,
                child: book.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text('暂无错题', textAlign: TextAlign.center),
                      )
                    : SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final (index, item) in book.indexed)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${item['subject'] ?? ''} · '
                                      '${item['question'] ?? ''}',
                                      style: AppTextStyle.subheadline.of(
                                        context,
                                      ),
                                    ),
                                    Wrap(
                                      spacing: 8,
                                      children: [
                                        TextButton(
                                          onPressed: () {
                                            Navigator.of(dialogContext).pop();
                                            setState(
                                              () => _input.text =
                                                  '${item['question'] ?? ''}',
                                            );
                                          },
                                          child: const Text('重做'),
                                        ),
                                        TextButton(
                                          onPressed: () async {
                                            final next = [...book];
                                            next[index] = {
                                              ...item,
                                              'mastered':
                                                  item['mastered'] != true,
                                            };
                                            await savePref(
                                              'aiLearnWrongBook',
                                              next,
                                            );
                                            setDialogState(() {});
                                          },
                                          child: Text(
                                            item['mastered'] == true
                                                ? '已掌握'
                                                : '标记已掌握',
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () async {
                                            final next = [...book]
                                              ..removeAt(index);
                                            await savePref(
                                              'aiLearnWrongBook',
                                              next,
                                            );
                                            setDialogState(() {});
                                          },
                                          child: const Text('删除'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
            );
          },
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _showPlan() async {
    final goal = TextEditingController(text: '$_subject复习');
    var days = 7;
    final plan = prefs['aiLearnPlan'];
    final done = prefs['aiLearnPlanDone'];
    final doneSet = done is List
        ? {for (final item in done) item.toString()}
        : <String>{};
    await dialogs.showCommonDialog<void>(
      child: Builder(
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) {
            final items = plan is List
                ? [for (final item in plan) item.toString()]
                : const <String>[];
            return AlertDialog(
              title: '学习计划',
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('关闭'),
                ),
              ],
              child: SizedBox(
                width: 520,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: goal,
                        decoration: const InputDecoration.collapsed(
                          hintText: '学习目标',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final option in const [3, 7, 14, 30])
                            _ChoiceChipButton(
                              label: '$option 天',
                              selected: days == option,
                              onTap: () => setDialogState(() => days = option),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TonalButton(
                        size: TonalButtonSize.bar,
                        label: '生成分日计划',
                        onPressed: () async {
                          final generated = [
                            for (var day = 1; day <= days; day++)
                              '第$day天：${goal.text.trim()} · ${day == days ? '综合复习与错题重做' : '知识点学习+练习（$_difficulty）'}',
                          ];
                          await savePref('aiLearnPlan', generated);
                          await savePref('aiLearnPlanDone', const []);
                          if (dialogContext.mounted) {
                            Navigator.of(dialogContext).pop();
                          }
                          dialogs.showBanner('计划已生成，再打开学习计划打卡');
                        },
                      ),
                      const SizedBox(height: 12),
                      for (final item in items)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () async {
                            if (doneSet.contains(item)) {
                              doneSet.remove(item);
                            } else {
                              doneSet.add(item);
                            }
                            await savePref('aiLearnPlanDone', doneSet.toList());
                            setDialogState(() {});
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Row(
                              children: [
                                GlyphIcon(
                                  doneSet.contains(item)
                                      ? AppGlyphs.checkCircle
                                      : AppGlyphs.clock,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(child: Text(item)),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Expanded(child: Text('复习提醒（应用内）')),
                          Switch(
                            value: _reminderOn,
                            onChanged: (value) async {
                              setState(() => _reminderOn = value);
                              setDialogState(() {});
                              await savePref('aiLearnReminder', value);
                            },
                          ),
                        ],
                      ),
                      const Text(
                        '系统通知需在系统设置中授权；未授权时仅在应用内提示。',
                        style: TextStyle(color: Color(0xff6b7280)),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    goal.dispose();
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
          '建议在家长/教师指导下使用；讲解用于理解，不代做作业与考试。'
          '问题与题目图片会发送至所选模型供应商完成讲解。',
        ),
        sectionTitle('年级'),
        choiceChips(
          options: const ['小学', '初中', '高中', '大学', '成人自学'],
          selected: _grade,
          onChanged: (value) {
            setState(() => _grade = value);
            unawaited(savePref('aiLearnGrade', value));
          },
        ),
        sectionTitle('学科'),
        choiceChips(
          options: const ['语文', '数学', '英语', '物理', '化学', '生物', '历史', '地理'],
          selected: _subject,
          onChanged: (value) {
            setState(() => _subject = value);
            unawaited(savePref('aiLearnSubject', value));
          },
        ),
        sectionTitle('难度'),
        choiceChips(
          options: const ['基础', '进阶', '拔高'],
          selected: _difficulty,
          onChanged: (value) {
            setState(() => _difficulty = value);
            unawaited(savePref('aiLearnDifficulty', value));
          },
        ),
        const SizedBox(height: 12),
        actionButtons([
          ('拍照识题', () => unawaited(_photoRecognize())),
          ('错题本', () => unawaited(_showWrongBook())),
          ('学习计划', () => unawaited(_showPlan())),
          ('生成练习', () => unawaited(_ask('practice'))),
          ('提交批改', () => unawaited(_ask('grade_answers'))),
        ]),
        const SizedBox(height: 12),
        if (_recognized != null) smallNote('已识别题干并填入输入框，请核对修改后再发送讲解。'),
        for (final turn in _turns) ...[
          userBubble(turn.question),
          replyBlock(turn.answer),
          actionButtons([
            ('加入错题本', () => unawaited(_addWrong(turn.question, turn.answer))),
            ('收藏讲解', () => unawaited(dialogs.copy(turn.answer))),
            ('换难度重讲', () => unawaited(_ask('explain', turn.question))),
          ]),
          const SizedBox(height: 12),
        ],
      ]),
      bottom: inputBar(
        controller: _input,
        sendLabel: '讲解',
        leading: [
          barIconButton(
            AppGlyphs.camera,
            '拍照识题',
            () => unawaited(_photoRecognize()),
          ),
        ],
        onSend: () => unawaited(_ask('explain')),
      ),
    );
  }
}

/// Small selectable chip used inside dialogs.
class _ChoiceChipButton extends StatelessWidget {
  const _ChoiceChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: ShapeDecoration(
          color: selected
              ? const Color(0xff0a84ff)
              : context.colorScheme.surfaceContainer,
          shape: AppShape.all(18),
        ),
        child: Text(
          label,
          style: AppTextStyle.subheadline
              .of(context)
              .copyWith(
                color: selected
                    ? const Color(0xffffffff)
                    : context.colorScheme.onSurface,
              ),
        ),
      ),
    );
  }
}
