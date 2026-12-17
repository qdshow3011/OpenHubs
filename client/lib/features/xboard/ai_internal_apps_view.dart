import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'ai_internal_app_framework.dart';
import 'ai_ppt_data_view.dart';
import 'ai_skydive_view.dart';
import 'ai_words_view.dart';
import 'models.dart';

/// Opens one app page by key: built-ins get their dedicated page;
/// admin-added chat programs （方案2第6项） get the generic runner
/// page driven by the program stored in the panel.
Widget aiInternalAppPage({
  required XboardAiInternalApp app,
  required XboardAiOverview overview,
  required VoidCallback onClose,
  VoidCallback? onBackToAi,
  void Function(PageLabel page)? onTabSelected,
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
        onTabSelected: onTabSelected,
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
        onTabSelected: onTabSelected,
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
        onTabSelected: onTabSelected,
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
        onTabSelected: onTabSelected,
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
        onTabSelected: onTabSelected,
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
        onTabSelected: onTabSelected,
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
        onTabSelected: onTabSelected,
      ),
    ),
    _ =>
      app.isGenericChat
          ? page(
              () => _AiGenericChatAppPage(
                app: app,
                overview: overview,
                onClose: onClose,
                trialLocked: trialLocked,
                balanceCents: balanceCents,
                onBackToAi: onBackToAi,
                onTabSelected: onTabSelected,
              ),
            )
          : const SizedBox.shrink(),
  };
}

/// 通用对话程序页（方案2第6项）：后台手工添加的应用，程序本体
/// （system_prompt）存放在管理后台并在服务端运行；本页只负责
/// 输入、展示欢迎语与回复，模型选择/计费/历史与内置应用一致。
class _AiGenericChatAppPage extends AiInternalPage {
  const _AiGenericChatAppPage({
    required super.app,
    required super.overview,
    required super.onClose,
    super.trialLocked,
    super.balanceCents,
    super.onBackToAi,
    super.onTabSelected,
  });

  @override
  AiInternalPageState<_AiGenericChatAppPage> createState() =>
      _AiGenericChatState();
}

class _AiGenericChatState extends AiInternalPageState<_AiGenericChatAppPage> {
  final _input = TextEditingController();
  final _turns = <({String input, String reply})>[];

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || busy) return;
    final result = await runInternalApp(text, runningStatus: '正在生成…');
    if (result == null || !mounted) return;
    setState(() {
      _turns.add((input: text, reply: result.text));
      _input.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final welcome = app.programWelcome.trim();
    return appScaffold(
      onHistory: () => unawaited(
        showHistory(
          onReuse: (item) {
            setState(() => _input.text = item.title);
          },
        ),
      ),
      body: pageList([
        sectionTitle(app.name),
        if (app.description.isNotEmpty) smallNote(app.description),
        if (welcome.isNotEmpty && _turns.isEmpty) replyBlock(welcome),
        if (welcome.isEmpty && _turns.isEmpty && app.placeholder.isNotEmpty)
          smallNote(app.placeholder),
        for (final turn in _turns) ...[
          userBubble(turn.input),
          replyBlock(turn.reply),
        ],
        if (lastCostCents != null && lastCostCents! > 0)
          smallNote('本次扣费 ${formatCents(lastCostCents!)}'),
      ]),
      bottom: inputBar(
        controller: _input,
        sendLabel: '发送',
        onSend: () => unawaited(_send()),
      ),
    );
  }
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

const _aiUploadImageExtensions = ['jpg', 'jpeg', 'png', 'webp', 'heic', 'heif'];

/// Validates format/size in plain language; null means acceptable.
String? aiUploadImageProblem(String name, int byteLength, int maxMb) {
  final lower = name.toLowerCase();
  final ext = lower.contains('.') ? lower.split('.').last : '';
  if (ext.isNotEmpty && !_aiUploadImageExtensions.contains(ext)) {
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
    super.onTabSelected,
  });

  @override
  AiInternalPageState<_AiImageAppPage> createState() => _AiImageState();
}

class _AiImageState extends AiInternalPageState<_AiImageAppPage> {
  final _input = TextEditingController();
  var _ratio = '1:1';
  String? _reference;
  String? _prompt;
  var _images = const <String>[];
  var _turns = const <({String prompt, List<String> images})>[];

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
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
        'count': 1,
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
        sectionTitle('比例'),
        choiceChips(
          options: const ['1:1', '3:4', '4:3', '9:16', '16:9'],
          selected: _ratio,
          onChanged: (value) => setState(() => _ratio = value),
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
              '保存到相册',
              bytes == null
                  ? null
                  : () =>
                        unawaited(aiSaveImageToAlbum(bytes, 'openhubs-image')),
            ),
            (
              '保存到文件',
              bytes == null
                  ? null
                  : () => unawaited(aiSaveBytes(bytes, 'openhubs-image.png')),
            ),
            (
              '系统分享',
              bytes == null
                  ? () => unawaited(aiShareText(image))
                  : () => unawaited(
                      aiShareBytes(bytes, 'openhubs-image.png', 'image/png'),
                    ),
            ),
          ]),
        ],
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

/// 服务端契约键名 source_lang/target_lang（自动检测='auto'）；
/// 旧键名一并发送，兼容只认旧键的服务端版本。
Map<String, Object?> aiTranslateOptions({
  required String source,
  required String target,
}) {
  return {
    'source_lang': source == '自动检测' ? 'auto' : source,
    'target_lang': target,
    'source_language': source,
    'target_language': target,
  };
}

enum AiTranslateAutoAction { schedule, skip, retryLater }

/// 方案一第11项自动翻译判定：空文本或与上次自动翻译相同
/// 不触发；正忙时不丢弃、稍后重试；其余停顿后触发。
AiTranslateAutoAction aiTranslateAutoAction({
  required String text,
  required String lastAutoText,
  required bool busy,
}) {
  final trimmed = text.trim();
  if (trimmed.isEmpty || trimmed == lastAutoText.trim()) {
    return AiTranslateAutoAction.skip;
  }
  return busy
      ? AiTranslateAutoAction.retryLater
      : AiTranslateAutoAction.schedule;
}

/// 翻译助手：语言互换、自动检测、语气、术语、朗读、图片/语音。
class _AiTranslateAppPage extends AiInternalPage {
  const _AiTranslateAppPage({
    required super.app,
    required super.overview,
    required super.onClose,
    super.trialLocked,
    super.balanceCents,
    super.onBackToAi,
    super.onTabSelected,
  });

  @override
  AiInternalPageState<_AiTranslateAppPage> createState() => _AiTranslateState();
}

class _AiTranslateState extends AiInternalPageState<_AiTranslateAppPage> {
  final _input = TextEditingController();
  Timer? _autoTimer;
  String _lastAutoText = '';
  final _tts = FlutterTts();
  final _speech = SpeechToText();
  var _source = '自动检测';
  var _target = '英语';
  var _listening = false;
  String? _original;
  String? _translation;
  String? _detected;

  @override
  void initState() {
    super.initState();
    _input.addListener(_scheduleAutoTranslate);
  }

  /// 方案一第11项：输入文字后按顶部默认参数（源/目标语言）
  /// 自动翻译，停顿片刻触发；发送按钮仍可立即翻译。
  void _scheduleAutoTranslate() {
    _autoTimer?.cancel();
    final text = _input.text.trim();
    if (aiTranslateAutoAction(
          text: text,
          lastAutoText: _lastAutoText,
          busy: false,
        ) ==
        AiTranslateAutoAction.skip) {
      return;
    }
    _autoTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      if (_input.text.trim() != text) return;
      // 上一轮还在翻译：排队重试，不丢弃这次输入。
      if (aiTranslateAutoAction(
            text: text,
            lastAutoText: _lastAutoText,
            busy: busy,
          ) ==
          AiTranslateAutoAction.retryLater) {
        _scheduleAutoTranslate();
        return;
      }
      _lastAutoText = text;
      unawaited(_translate());
    });
  }

  /// 顶部参数（源/目标语言）变了：已有文本按新参数重译。
  void _retranslateForParams() {
    if (_input.text.trim().isEmpty) return;
    _lastAutoText = '';
    _scheduleAutoTranslate();
  }

  @override
  void onPrefsLoaded(Map<String, Object?> prefs) {
    if (!mounted) return;
    final before = (_source, _target);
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
    if (before != (_source, _target)) _retranslateForParams();
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _input.removeListener(_scheduleAutoTranslate);
    _input.dispose();
    unawaited(_tts.stop());
    unawaited(_speech.stop());
    super.dispose();
  }

  Future<void> _translate({String? imageDataUri}) async {
    final text = _input.text.trim();
    if (imageDataUri == null) _lastAutoText = text;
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
          ...aiTranslateOptions(source: _source, target: _target),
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
          if (picked == (isSource ? _source : _target)) return;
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
          _retranslateForParams();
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
            _lastAutoText = item.title.trim();
            _input.text = item.title;
            _translation = item.result?.text;
            _original = item.title;
          }),
        ),
      ),
      body: pageList([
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
                if (_original != null) {
                  _lastAutoText = _original!.trim();
                  _input.text = _original!;
                }
              });
              unawaited(savePref('aiTranslateSource', _source));
              unawaited(savePref('aiTranslateTarget', _target));
            }),
            _languagePicker('目标语言', _target, false),
          ],
        ),
        const SizedBox(height: 12),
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
    super.onTabSelected,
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
            decoration: const InputDecoration.collapsed(hintText: null),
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
