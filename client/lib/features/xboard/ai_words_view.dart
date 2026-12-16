import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:shtong/common/common.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'ai_internal_app_framework.dart';
import 'ai_internal_apps.dart';
import 'ai_words.dart';
import 'models.dart';
import 'state.dart';

/// 英语背单词（方案十一 1.12）：试用词包 100 词内置打开即背；
/// 正式词书在管理后台统一管理，客户端选择之后才下载；本体
/// （学习/复习/测试/生词本/查词/本地发音）免费不扣费，试用锁定
/// 与余额为零均可背；仅 AI 例句/讲解按 Token 扣费并预估明示。
class AiWordsAppPage extends AiInternalPage {
  const AiWordsAppPage({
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
  AiInternalPageState<AiWordsAppPage> createState() => _AiWordsState();
}

enum _WordsMode { learn, review, test, notebook }

class _AiWordsState extends AiInternalPageState<AiWordsAppPage> {
  final _input = TextEditingController();
  final _spelling = TextEditingController();
  final _tts = FlutterTts();

  var _mode = _WordsMode.learn;
  var _bookId = 'trial';
  var _trialWords = aiTrialWords();
  var _catalog = <AiWordBook>[
    for (final book in aiWordBookFallback)
      AiWordBook(id: book.id, name: book.name),
  ];
  var _catalogFromServer = false;
  var _downloaded = <String, List<AiWord>>{};
  var _bookVersions = <String, String>{};
  var _customWords = <AiWord>[];
  var _progress = <String, AiWordProgress>{};
  var _dailyGoal = 20;
  var _accentUk = false;
  var _speechRate = 0.45;
  var _autoSpeak = true;
  var _reminderOn = false;
  var _history = <String, Map<String, int>>{};
  var _syncNote = '进度保存在本机，联网后自动同步';
  var _downloading = false;
  var _downloadCancelled = false;

  var _queue = <AiWord>[];
  var _pos = 0;
  var _revealed = false;
  var _answered = false;
  var _lastCorrect = false;
  var _options = <AiWord>[];
  var _testCorrect = 0;
  var _testWrong = <AiWord>[];
  var _testDone = false;
  var _notebookQuery = '';
  String? _aiExample;
  Timer? _syncTimer;

  @override
  bool get bodyTrialExempt => true;

  List<AiWord> get _words =>
      _bookId == 'trial' ? _trialWords : (_downloaded[_bookId] ?? const []);

  String get _bookName => _bookId == 'trial'
      ? '试用词包 · 100 个简单单词'
      : _catalog
                .where((book) => book.id == _bookId)
                .map((book) => book.name)
                .firstOrNull ??
            _bookId;

  AiWordProgress _of(AiWord word) =>
      _progress[word.word.toLowerCase()] ?? const AiWordProgress();

  int get _dueCount =>
      _words.where((word) => _of(word).due(DateTime.now())).length;
  int get _learnedCount => _words.where((word) => !_of(word).isNew).length;
  int get _masteredCount => _words.where((word) => _of(word).mastered).length;

  String get _todayKey {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  int get _streak {
    var streak = 0;
    var day = DateTime.now();
    while (true) {
      final key =
          '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      final record = _history[key];
      if (record == null ||
          ((record['new'] ?? 0) + (record['review'] ?? 0)) == 0) {
        if (streak == 0 && key == _todayKey) {
          day = day.subtract(const Duration(days: 1));
          continue;
        }
        break;
      }
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _input.dispose();
    _spelling.dispose();
    unawaited(_tts.stop());
    super.dispose();
  }

  @override
  void onPrefsLoaded(Map<String, Object?> prefs) {
    Map<String, Object?> decodeMap(Object? raw) {
      if (raw is String && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map) return decoded.cast<String, Object?>();
        } catch (_) {}
      }
      return const {};
    }

    List<AiWord> decodeWords(Object? raw) {
      if (raw is String && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return [
              for (final item in decoded)
                if (xboardAsMap(item) case final map?) AiWord.fromJson(map),
            ];
          }
        } catch (_) {}
      }
      return const [];
    }

    setState(() {
      _progress = {
        for (final entry in decodeMap(prefs['aiWordsProgress']).entries)
          if (xboardAsMap(entry.value) case final map?)
            entry.key: AiWordProgress.fromJson(map),
      };
      _downloaded = {
        for (final entry in decodeMap(prefs['aiWordsBooks']).entries)
          entry.key: decodeWords(entry.value),
      };
      _bookVersions = {
        for (final entry in decodeMap(prefs['aiWordsBookVersions']).entries)
          entry.key: '${entry.value}',
      };
      _customWords = decodeWords(prefs['aiWordsCustom']);
      _bookId = prefs['aiWordsCurrentBook'] is String
          ? prefs['aiWordsCurrentBook']! as String
          : 'trial';
      if (_bookId != 'trial' && !_downloaded.containsKey(_bookId)) {
        _bookId = 'trial';
      }
      _dailyGoal = (prefs['aiWordsGoal'] as num?)?.toInt().clamp(5, 100) ?? 20;
      _accentUk = prefs['aiWordsAccentUk'] == true;
      _reminderOn = prefs['aiWordsReminder'] == true;
      _history = {
        for (final entry in decodeMap(prefs['aiWordsHistory']).entries)
          entry.key: {
            for (final item in (xboardAsMap(entry.value) ?? const {}).entries)
              item.key: (item.value as num?)?.toInt() ?? 0,
          },
      };
    });
    _startQueue();
    unawaited(_syncFromServer());
  }

  Future<void> _persist() async {
    await savePref(
      'aiWordsProgress',
      jsonEncode({
        for (final entry in _progress.entries) entry.key: entry.value.toJson(),
      }),
    );
    await savePref(
      'aiWordsBooks',
      jsonEncode({
        for (final entry in _downloaded.entries)
          entry.key: jsonEncode([
            for (final word in entry.value) word.toJson(),
          ]),
      }),
    );
    await savePref('aiWordsBookVersions', jsonEncode(_bookVersions));
    await savePref(
      'aiWordsCustom',
      jsonEncode([for (final word in _customWords) word.toJson()]),
    );
    await savePref('aiWordsCurrentBook', _bookId);
    await savePref('aiWordsGoal', _dailyGoal);
    await savePref('aiWordsHistory', jsonEncode(_history));
  }

  void _scheduleSync() {
    _syncTimer?.cancel();
    _syncTimer = Timer(const Duration(seconds: 3), () {
      unawaited(_pushProgress());
    });
  }

  Future<void> _pushProgress() async {
    final ok = await ref
        .read(xboardProvider.notifier)
        .aiSaveWordProgress(
          _progress,
          bookKey: _bookId,
          dailyGoal: _dailyGoal,
          history: _history,
        );
    if (!mounted) return;
    setState(() => _syncNote = ok ? '进度已同步到账号' : '进度保存在本机，联网后自动同步');
  }

  Future<void> _syncFromServer() async {
    final Xboard notifier;
    try {
      notifier = ref.read(xboardProvider.notifier);
    } catch (_) {
      return;
    }
    final catalog = await notifier.aiWordBooks();
    final trial = await notifier.aiTrialWordPack();
    final bookKeys = <String>{_bookId, 'trial', ..._downloaded.keys};
    var remoteProgress = <String, AiWordProgress>{};
    int? remoteGoal;
    var remoteHistory = <String, Map<String, int>>{};
    var pulled = false;
    for (final bookKey in bookKeys) {
      final remote = await notifier.aiWordProgress(bookKey);
      if (remote == null) continue;
      pulled = true;
      remoteProgress = aiMergeWordProgress(remoteProgress, remote.progress);
      if (bookKey == _bookId) {
        remoteGoal = remote.dailyGoal;
        remoteHistory = remote.history;
      }
    }
    if (!mounted) return;
    setState(() {
      final formal = catalog?.where((book) => !book.isTrial).toList();
      if (formal != null && formal.isNotEmpty) {
        _catalog = formal;
        _catalogFromServer = true;
      }
      if (trial != null && trial.words.isNotEmpty) {
        _trialWords = trial.words;
      }
      if (pulled) {
        _progress = aiMergeWordProgress(_progress, remoteProgress);
        if (remoteGoal != null) {
          _dailyGoal = remoteGoal.clamp(5, 100);
        }
        for (final entry in remoteHistory.entries) {
          final mine = {...?_history[entry.key]};
          for (final item in entry.value.entries) {
            if (item.value > (mine[item.key] ?? 0)) mine[item.key] = item.value;
          }
          _history = {..._history, entry.key: mine};
        }
        _syncNote = '进度已与账号同步';
      }
    });
    _startQueue();
    await _persist();
  }

  void _startQueue() {
    final now = DateTime.now();
    final queue = switch (_mode) {
      _WordsMode.learn =>
        _words.where((word) => _of(word).isNew).take(_dailyGoal).toList(),
      _WordsMode.review =>
        _words.where((word) => _of(word).due(now) || _of(word).wrong).toList(),
      _WordsMode.test => () {
        final learned = _words.where((word) => !_of(word).isNew).toList();
        final pool = learned.length >= 4 ? learned : _words;
        final shuffled = [...pool]
          ..shuffle(math.Random(now.millisecondsSinceEpoch ~/ 60000));
        return shuffled.take(10).toList();
      }(),
      _WordsMode.notebook => const <AiWord>[],
    };
    setState(() {
      _queue = queue;
      _pos = 0;
      _revealed = _mode == _WordsMode.learn;
      _answered = false;
      _testCorrect = 0;
      _testWrong = [];
      _testDone = false;
      _aiExample = null;
      _spelling.clear();
      _buildOptions();
    });
    if (_autoSpeak && _mode == _WordsMode.learn && queue.isNotEmpty) {
      unawaited(_speak(queue.first.word));
    }
  }

  AiWord? get _current => _pos < _queue.length ? _queue[_pos] : null;

  void _buildOptions() {
    final current = _current;
    if (current == null) {
      _options = [];
      return;
    }
    final distractors = aiWordDistractors(current, _words, seed: _pos);
    _options = [current, ...distractors]
      ..shuffle(math.Random(current.word.hashCode ^ _pos));
  }

  void _next() {
    setState(() {
      _pos++;
      _revealed = _mode == _WordsMode.learn;
      _answered = false;
      _aiExample = null;
      _spelling.clear();
      _buildOptions();
      if (_mode == _WordsMode.test && _pos >= _queue.length) {
        _testDone = true;
      }
    });
    final current = _current;
    if (_autoSpeak && _mode == _WordsMode.learn && current != null) {
      unawaited(_speak(current.word));
    }
  }

  void _record({bool isNew = false, bool correct = true}) {
    final record = {...?_history[_todayKey]};
    if (isNew) {
      record['new'] = (record['new'] ?? 0) + 1;
    } else {
      record['review'] = (record['review'] ?? 0) + 1;
    }
    record['total'] = (record['total'] ?? 0) + 1;
    if (correct) record['correct'] = (record['correct'] ?? 0) + 1;
    _history = {..._history, _todayKey: record};
  }

  Future<void> _rate(AiFsrsRating rating) async {
    final current = _current;
    if (current == null) return;
    final before = _of(current);
    var next = AiFsrs.review(before, rating, DateTime.now());
    if (_mode == _WordsMode.learn && _spelling.text.trim().isNotEmpty) {
      final spelled =
          _spelling.text.trim().toLowerCase() == current.word.toLowerCase();
      if (!spelled) next = next.copyWith(wrong: true);
    }
    setState(() {
      _progress = {..._progress, current.word.toLowerCase(): next};
    });
    _record(isNew: before.isNew, correct: rating != AiFsrsRating.again);
    markEffectiveUse();
    await _persist();
    _scheduleSync();
    _next();
  }

  Future<void> _speak(String text) async {
    try {
      await _tts.setLanguage(_accentUk ? 'en-GB' : 'en-US');
      await _tts.setSpeechRate(_speechRate);
      await _tts.speak(text);
    } catch (_) {
      dialogs.showBanner('本地发音暂不可用', level: BannerLevel.warning);
    }
  }

  Future<void> _toggleFavorite(AiWord word) async {
    final progress = _of(word);
    setState(() {
      _progress = {
        ..._progress,
        word.word.toLowerCase(): progress.copyWith(
          favorite: !progress.favorite,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
      };
    });
    await _persist();
    _scheduleSync();
  }

  Future<void> _markMastered(AiWord word) async {
    setState(() {
      _progress = {
        ..._progress,
        word.word.toLowerCase(): _of(word).copyWith(
          mastered: true,
          wrong: false,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
      };
    });
    await _persist();
    _scheduleSync();
    _next();
  }

  Future<void> _aiAssist(String kind, AiWord word) async {
    final estimate = model == null ? null : aiPriceHintCents(model!.priceHint);
    final confirmed = await dialogs.showCommonDialog<bool>(
      child: Builder(
        builder: (dialogContext) => AlertDialog(
          title: kind == 'example' ? 'AI 例句' : 'AI 讲解',
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('生成'),
            ),
          ],
          child: Text(
            'AI 功能按模型 Token 按量扣费'
            '${estimate == null ? '，预估以所选模型价格为准' : '，预估约 ${formatCents(estimate)}'}'
            '；余额不足不生成不扣费，失败不扣费。AI 内容可能有误，释义以词库为准。',
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final prompt = kind == 'example'
        ? '为英语单词 ${word.word}（${word.meaning}）生成一个适合初学者的英文例句，'
              '并给出中文翻译，只输出例句与翻译。'
        : '讲解英语单词 ${word.word}：词根词源、记忆法、易混词辨析，简洁分点。';
    final result = await runInternalApp(
      prompt,
      options: {'mode': kind == 'example' ? 'ai_example' : 'ai_explain'},
      runningStatus: '正在生成…',
    );
    if (result == null || !mounted) return;
    setState(() => _aiExample = result.text);
  }

  Future<void> _downloadBook(AiWordBook book, {bool update = false}) async {
    if (_downloading) return;
    setState(() {
      _downloading = true;
      _downloadCancelled = false;
      status =
          '正在下载词书「${book.name}」'
          '${book.sizeBytes > 0 ? '（约 ${(book.sizeBytes / 1024).toStringAsFixed(0)}KB）' : ''}…';
    });
    final result = await ref
        .read(xboardProvider.notifier)
        .aiWordBookWords(
          book.id,
          sinceVersion: update ? (_bookVersions[book.id] ?? '') : '',
        );
    if (!mounted) return;
    setState(() {
      _downloading = false;
      status = null;
    });
    if (_downloadCancelled) return;
    if (update && result != null && !result.hasUpdate) {
      if (result.version.isNotEmpty) {
        _bookVersions = {..._bookVersions, book.id: result.version};
        await _persist();
      }
      dialogs.showBanner('词书已是最新版本，进度未受影响');
      return;
    }
    if (result == null || (result.words.isEmpty && result.deleted.isEmpty)) {
      setAppError(
        _catalogFromServer
            ? '词书下载失败，未留下残缺词库，请检查网络后重试；试用词包可继续使用。'
            : '服务端词库尚未就绪，正式词书暂不能下载；试用词包 100 词可直接背。',
      );
      return;
    }
    final existing = _downloaded[book.id] ?? const <AiWord>[];
    final byWord = {for (final word in existing) word.word.toLowerCase(): word};
    for (final word in result.words) {
      byWord[word.word.toLowerCase()] = word;
    }
    for (final deleted in result.deleted) {
      byWord.remove(deleted.toLowerCase());
    }
    final words = byWord.values.toList();
    final migration = aiMigrateTrialProgress(_progress, _progress, {
      for (final word in words) word.word.toLowerCase(),
    });
    setState(() {
      _downloaded = {..._downloaded, book.id: words};
      if (result.version.isNotEmpty) {
        _bookVersions = {..._bookVersions, book.id: result.version};
      }
      _progress = migration.merged;
      _bookId = book.id;
      _mode = _WordsMode.learn;
    });
    await _persist();
    _scheduleSync();
    _startQueue();
    dialogs.showBanner(
      update
          ? '词书已更新到 ${result.version}，进度未受影响'
          : '已下载「${book.name}」${words.length} 词；试用进度迁移 '
                '${migration.migrated} 词（已掌握 ${migration.mastered} 词）',
    );
  }

  Future<void> _deleteLocalBook(AiWordBook book) async {
    setState(() {
      _downloaded = {..._downloaded}..remove(book.id);
      _bookVersions = {..._bookVersions}..remove(book.id);
      if (_bookId == book.id) _bookId = 'trial';
    });
    await _persist();
    _startQueue();
    dialogs.showBanner('已删除本地词库，学习进度与生词本保留');
  }

  AiWord? _lookup(String query) {
    final needle = query.trim().toLowerCase();
    for (final word in [..._words, ..._trialWords, ..._customWords]) {
      if (word.word.toLowerCase() == needle) return word;
    }
    for (final words in _downloaded.values) {
      for (final word in words) {
        if (word.word.toLowerCase() == needle) return word;
      }
    }
    return null;
  }

  Future<void> _lookupInput() async {
    final query = _input.text.trim();
    if (query.isEmpty) return;
    final found = _lookup(query);
    if (found == null) {
      final word = AiWord(word: query);
      await dialogs.showCommonDialog<void>(
        child: Builder(
          builder: (dialogContext) => AlertDialog(
            title: query,
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('关闭'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  unawaited(_addCustom(word));
                },
                child: const Text('加入生词本'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  unawaited(_aiAssist('explain', word));
                },
                child: const Text('AI 讲解'),
              ),
            ],
            child: const Text('本地词库未查到该词，可加入生词本，或用 AI 讲解补释义（按量扣费）。'),
          ),
        ),
      );
      return;
    }
    await _showWordCard(found);
    _input.clear();
  }

  Future<void> _addCustom(AiWord word) async {
    if (_lookup(word.word) == null) {
      setState(() => _customWords = [..._customWords, word]);
    }
    final progress = _of(word);
    setState(() {
      _progress = {
        ..._progress,
        word.word.toLowerCase(): progress.copyWith(
          favorite: true,
          dueAt: DateTime.now().millisecondsSinceEpoch,
          reps: progress.reps == 0 ? 1 : progress.reps,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
      };
    });
    await _persist();
    _scheduleSync();
    dialogs.showBanner('已加入生词本并排入复习');
  }

  Future<void> _showWordCard(AiWord word) async {
    await dialogs.showCommonDialog<void>(
      child: Builder(
        builder: (dialogContext) => AlertDialog(
          title: word.word,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('关闭'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                unawaited(_addCustom(word));
              },
              child: const Text('加入生词本'),
            ),
          ],
          child: SizedBox(
            width: 480,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${word.phonetic}  ${word.pos}'),
                const SizedBox(height: 6),
                Text(word.meaning.isEmpty ? '暂无释义' : word.meaning),
                if (word.example.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(word.example),
                ],
                const SizedBox(height: 8),
                actionButtons([
                  ('发音', () => unawaited(_speak(word.word))),
                  if (word.example.isNotEmpty)
                    ('读例句', () => unawaited(_speak(word.example))),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showHistory() async {
    final days = _history.keys.toList()..sort((a, b) => b.compareTo(a));
    await dialogs.showCommonDialog<void>(
      child: Builder(
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: '学习历史',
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
                    if (days.isEmpty) const Text('暂无学习记录'),
                    for (final day in days)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '$day：新词 ${_history[day]?['new'] ?? 0}，'
                                '复习 ${_history[day]?['review'] ?? 0}，'
                                '正确率 ${(_history[day]?['total'] ?? 0) == 0 ? '—' : '${((_history[day]?['correct'] ?? 0) * 100 / (_history[day]?['total'] ?? 1)).round()}%'}',
                              ),
                            ),
                            TextButton(
                              onPressed: () async {
                                setState(
                                  () => _history = {..._history}..remove(day),
                                );
                                await _persist();
                                setDialogState(() {});
                              },
                              child: const Text('删除'),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                    const Text('删除单日记录不回滚已掌握状态。'),
                    const SizedBox(height: 8),
                    const Text(aiWordsLicenseNote),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showBooks() async {
    await dialogs.showCommonDialog<void>(
      child: Builder(
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: '选择正式词书',
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('关闭'),
              ),
            ],
            child: SizedBox(
              width: 540,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _catalogFromServer
                          ? '词库由管理后台统一管理，选择后才下载该本，未选不下载。'
                          : '服务端词库尚未就绪，以下为词书清单，下载将在服务端上线后可用；试用词包可直接背。',
                    ),
                    const SizedBox(height: 8),
                    for (final book in _catalog)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    book.name,
                                    style: AppTextStyle.subheadline.of(
                                      context,
                                      emphasized: true,
                                    ),
                                  ),
                                  Text(
                                    [
                                      if (book.wordCount > 0)
                                        '${book.wordCount} 词',
                                      if (book.sizeBytes > 0)
                                        '${(book.sizeBytes / 1024).toStringAsFixed(0)}KB',
                                      if (book.version.isNotEmpty)
                                        '版本 ${book.version}',
                                      _downloaded.containsKey(book.id)
                                          ? '已下载'
                                          : '未下载',
                                      if (book.source.isNotEmpty) book.source,
                                    ].join(' · '),
                                    style: AppTextStyle.caption1.of(context),
                                  ),
                                ],
                              ),
                            ),
                            if (_downloaded.containsKey(book.id)) ...[
                              TextButton(
                                onPressed: () {
                                  Navigator.of(dialogContext).pop();
                                  setState(() => _bookId = book.id);
                                  unawaited(_persist());
                                  _startQueue();
                                  unawaited(_syncFromServer());
                                },
                                child: const Text('使用'),
                              ),
                              if (book.version.isNotEmpty &&
                                  book.version != _bookVersions[book.id])
                                TextButton(
                                  onPressed: () {
                                    Navigator.of(dialogContext).pop();
                                    unawaited(
                                      _downloadBook(book, update: true),
                                    );
                                  },
                                  child: const Text('更新'),
                                ),
                              TextButton(
                                onPressed: () async {
                                  await _deleteLocalBook(book);
                                  setDialogState(() {});
                                },
                                child: const Text('删本地'),
                              ),
                            ] else
                              TextButton(
                                onPressed: _downloading
                                    ? null
                                    : () {
                                        Navigator.of(dialogContext).pop();
                                        unawaited(_downloadBook(book));
                                      },
                                child: const Text('下载'),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                    const Text('考试标签为整理口径，非官方大纲原文。词库下载与同步不扣费、不计流量费。'),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = _history[_todayKey] ?? const <String, int>{};
    return appScaffold(
      onHistory: () => unawaited(_showHistory()),
      body: pageList([
        smallNote(
          '$_bookName · 今日新词 ${today['new'] ?? 0}/$_dailyGoal · '
          '待复习 $_dueCount · 已学 $_learnedCount · 已掌握 $_masteredCount · '
          '连续打卡 $_streak 天',
        ),
        smallNote('背单词本体免费不扣费，余额为零、试用期也可背；仅 AI 例句/讲解按量扣费。$_syncNote。'),
        if (_bookId == 'trial')
          actionButtons([('选择正式词书', () => unawaited(_showBooks()))]),
        const SizedBox(height: 6),
        choiceChips(
          options: const ['学习', '复习', '测试', '生词本'],
          selected: switch (_mode) {
            _WordsMode.learn => '学习',
            _WordsMode.review => '复习',
            _WordsMode.test => '测试',
            _WordsMode.notebook => '生词本',
          },
          onChanged: (value) {
            setState(() {
              _mode = switch (value) {
                '复习' => _WordsMode.review,
                '测试' => _WordsMode.test,
                '生词本' => _WordsMode.notebook,
                _ => _WordsMode.learn,
              };
            });
            _startQueue();
          },
        ),
        const SizedBox(height: 10),
        if (_mode == _WordsMode.notebook)
          ..._notebookWidgets()
        else if (_testDone)
          ..._testResultWidgets()
        else if (_current == null)
          ..._emptyQueueWidgets()
        else
          ..._cardWidgets(_current!),
        const SizedBox(height: 16),
        sectionTitle('设置'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final goal in const [5, 10, 20, 30, 50, 100])
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() => _dailyGoal = goal);
                  unawaited(_persist());
                  if (_mode == _WordsMode.learn) _startQueue();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: ShapeDecoration(
                    color: goal == _dailyGoal
                        ? const Color(0xff0a84ff)
                        : context.colorScheme.surfaceContainer,
                    shape: AppShape.all(16),
                  ),
                  child: Text(
                    '每日 $goal 词',
                    style: TextStyle(
                      color: goal == _dailyGoal
                          ? const Color(0xffffffff)
                          : context.colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        actionButtons([
          (
            _accentUk ? '英音' : '美音',
            () {
              setState(() => _accentUk = !_accentUk);
              unawaited(savePref('aiWordsAccentUk', _accentUk));
            },
          ),
          (
            '语速${_speechRate <= 0.4 ? '慢' : '中'}',
            () {
              setState(() => _speechRate = _speechRate <= 0.4 ? 0.55 : 0.35);
            },
          ),
          (
            _autoSpeak ? '自动发音开' : '自动发音关',
            () {
              setState(() => _autoSpeak = !_autoSpeak);
            },
          ),
          (
            _reminderOn ? '复习提醒开' : '复习提醒关',
            () {
              setState(() => _reminderOn = !_reminderOn);
              unawaited(savePref('aiWordsReminder', _reminderOn));
              dialogs.showBanner(
                _reminderOn ? '已开启：到期复习将在应用内提示（避开夜间静默）' : '已关闭复习提醒',
              );
            },
          ),
          ('词书清单', () => unawaited(_showBooks())),
          if (_downloading)
            ('取消下载', () => setState(() => _downloadCancelled = true)),
        ]),
        smallNote('发音为本地 TTS，离线可用；$aiWordsLicenseNote'),
      ]),
      bottom: inputBar(
        controller: _input,
        sendLabel: '查词',
        placeholder: '输入单词查词，或添加生词',
        onSend: () => unawaited(_lookupInput()),
      ),
    );
  }

  List<Widget> _emptyQueueWidgets() {
    return [
      Text(switch (_mode) {
        _WordsMode.learn => '本词书新词已学完，或今日目标已完成。可切换词书或调高每日目标。',
        _WordsMode.review => '暂无到期复习词。学新词后按 FSRS 自动排入复习。',
        _WordsMode.test => '暂无可测试的单词，先学几个新词。',
        _WordsMode.notebook => '',
      }),
      const SizedBox(height: 10),
      actionButtons([
        ('选择正式词书', () => unawaited(_showBooks())),
        ('重新开始', _startQueue),
      ]),
    ];
  }

  List<Widget> _testResultWidgets() {
    final total = _queue.length;
    return [
      sectionTitle('测试成绩单'),
      Text(
        '正确 $_testCorrect/$total，正确率 ${total == 0 ? 0 : (_testCorrect * 100 / total).round()}%。'
        '测试结果不改变 FSRS 调度。',
      ),
      const SizedBox(height: 8),
      if (_testWrong.isNotEmpty) ...[
        Text('错词：${_testWrong.map((word) => word.word).join('、')}'),
        const SizedBox(height: 8),
        actionButtons([
          (
            '错词加入复习队列',
            () async {
              setState(() {
                for (final word in _testWrong) {
                  _progress = {
                    ..._progress,
                    word.word.toLowerCase(): _of(word).copyWith(
                      wrong: true,
                      dueAt: DateTime.now().millisecondsSinceEpoch,
                      reps: _of(word).reps == 0 ? 1 : _of(word).reps,
                    ),
                  };
                }
              });
              await _persist();
              _scheduleSync();
              dialogs.showBanner('错词已加入复习队列');
            },
          ),
        ]),
      ],
      actionButtons([('再测一次', _startQueue)]),
    ];
  }

  List<Widget> _cardWidgets(AiWord word) {
    final progress = _of(word);
    final now = DateTime.now();
    return [
      smallNote('第 ${_pos + 1}/${_queue.length} 个'),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: ShapeDecoration(
          color: context.colorScheme.surfaceContainerLowest,
          shape: AppShape.all(22).copyWith(
            side: BorderSide(color: context.colorScheme.outlineVariant),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    word.word,
                    style: AppTextStyle.custom(
                      context,
                      size: 34,
                      leading: 40,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
                barIconButton(
                  AppGlyphs.star,
                  progress.favorite ? '取消收藏' : '收藏',
                  () => unawaited(_toggleFavorite(word)),
                ),
              ],
            ),
            Text(
              '${word.phonetic}  ${word.pos}',
              style: AppTextStyle.subheadline
                  .of(context)
                  .copyWith(color: context.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            if (_revealed || _answered)
              Text(
                word.meaning.isEmpty ? '暂无释义' : word.meaning,
                style: AppTextStyle.custom(context, size: 19, leading: 26),
              )
            else
              actionButtons([('显示释义', () => setState(() => _revealed = true))]),
            if ((_revealed || _answered) && word.example.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(word.example),
            ],
            if ((_revealed || _answered) &&
                (word.phrase.isNotEmpty ||
                    word.synonyms.isNotEmpty ||
                    word.root.isNotEmpty)) ...[
              const SizedBox(height: 8),
              Text(
                [
                  if (word.phrase.isNotEmpty) '短语：${word.phrase}',
                  if (word.synonyms.isNotEmpty) '近义词：${word.synonyms}',
                  if (word.root.isNotEmpty) '词根词源：${word.root}',
                ].join('\n'),
              ),
            ],
            if (_aiExample != null) ...[
              const SizedBox(height: 10),
              Text('AI 生成（可能有误）：$_aiExample'),
            ],
            const SizedBox(height: 12),
            actionButtons([
              ('发音', () => unawaited(_speak(word.word))),
              if (word.example.isNotEmpty)
                ('读例句', () => unawaited(_speak(word.example))),
              ('AI 例句', () => unawaited(_aiAssist('example', word))),
              ('AI 讲解', () => unawaited(_aiAssist('explain', word))),
              ('已掌握跳过', () => unawaited(_markMastered(word))),
            ]),
          ],
        ),
      ),
      const SizedBox(height: 14),
      if (_mode == _WordsMode.learn) ...[
        TextField(
          controller: _spelling,
          decoration: const InputDecoration.collapsed(
            hintText: '跟打拼写一遍（可选），拼错自动进错词本',
          ),
          autocorrect: false,
        ),
        const SizedBox(height: 10),
        actionButtons([
          ('不认识', () => unawaited(_rate(AiFsrsRating.again))),
          ('模糊', () => unawaited(_rate(AiFsrsRating.hard))),
          ('认识', () => unawaited(_rate(AiFsrsRating.good))),
        ]),
        smallNote(
          '下次复习：认识约 ${AiFsrs.previewDays(progress, AiFsrsRating.good, now)} 天后，'
          '模糊约 ${AiFsrs.previewDays(progress, AiFsrsRating.hard, now)} 天后。',
        ),
      ] else if (_mode == _WordsMode.review) ...[
        if (!_revealed)
          actionButtons([('显示释义', () => setState(() => _revealed = true))])
        else
          actionButtons([
            for (final rating in AiFsrsRating.values)
              (
                '${rating.label}${rating == AiFsrsRating.again ? ' 10分钟' : ' ${AiFsrs.previewDays(progress, rating, now)}天'}',
                () => unawaited(_rate(rating)),
              ),
          ]),
      ] else if (_mode == _WordsMode.test) ...[
        sectionTitle('选择正确释义'),
        for (final option in _options)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _answered
                  ? null
                  : () {
                      final correct =
                          option.word.toLowerCase() == word.word.toLowerCase();
                      setState(() {
                        _answered = true;
                        _revealed = true;
                        _lastCorrect = correct;
                        if (correct) {
                          _testCorrect++;
                        } else {
                          _testWrong = [..._testWrong, word];
                        }
                      });
                    },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: ShapeDecoration(
                  color:
                      _answered &&
                          option.word.toLowerCase() == word.word.toLowerCase()
                      ? const Color(0xffdbeafe)
                      : context.colorScheme.surfaceContainer,
                  shape: AppShape.all(14),
                ),
                child: Text(option.meaning),
              ),
            ),
          ),
        if (_answered) ...[
          Text(_lastCorrect ? '回答正确。' : '回答错误，正确释义已标出。'),
          const SizedBox(height: 8),
          actionButtons([('下一题', _next)]),
        ],
      ],
    ];
  }

  List<Widget> _notebookWidgets() {
    final all = <String, AiWord>{
      for (final word in [..._words, ..._trialWords, ..._customWords])
        word.word.toLowerCase(): word,
    };
    final entries = [
      for (final entry in _progress.entries)
        if ((entry.value.wrong || entry.value.favorite) &&
            all.containsKey(entry.key) &&
            (_notebookQuery.isEmpty ||
                entry.key.contains(_notebookQuery.toLowerCase())))
          all[entry.key]!,
    ]..sort((a, b) => a.word.compareTo(b.word));
    return [
      TextField(
        decoration: const InputDecoration.collapsed(hintText: '搜索生词本'),
        onChanged: (value) => setState(() => _notebookQuery = value.trim()),
      ),
      const SizedBox(height: 10),
      if (entries.isEmpty) const Text('生词本暂无错词、收藏或手动添加词。'),
      for (final word in entries)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => unawaited(_showWordCard(word)),
                  child: Text(
                    '${word.word}  ${word.meaning}'
                    '${_of(word).wrong ? ' · 错词' : ''}'
                    '${_of(word).favorite ? ' · 收藏' : ''}'
                    '${_of(word).mastered ? ' · 已掌握' : ''}',
                  ),
                ),
              ),
              TextButton(
                onPressed: () => unawaited(_speak(word.word)),
                child: const Text('发音'),
              ),
              TextButton(
                onPressed: () async {
                  setState(() {
                    _progress = {
                      ..._progress,
                      word.word.toLowerCase(): _of(
                        word,
                      ).copyWith(wrong: false, favorite: false),
                    };
                  });
                  await _persist();
                },
                child: const Text('移除'),
              ),
            ],
          ),
        ),
      const SizedBox(height: 10),
      actionButtons([
        (
          '成队复习生词',
          entries.isEmpty
              ? null
              : () => setState(() {
                  _mode = _WordsMode.review;
                  _queue = entries;
                  _pos = 0;
                  _revealed = false;
                  _buildOptions();
                }),
        ),
        (
          '导出 CSV（复制）',
          entries.isEmpty
              ? null
              : () => unawaited(
                  dialogs.copy(
                    [
                      'word,phonetic,pos,meaning,example',
                      for (final word in entries)
                        '${word.word},${word.phonetic},${word.pos},${word.meaning},${word.example}',
                    ].join('\n'),
                  ),
                ),
        ),
      ]),
    ];
  }
}
