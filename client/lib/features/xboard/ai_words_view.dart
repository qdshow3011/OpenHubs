import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'ai_internal_app_framework.dart';
import 'ai_internal_apps.dart';
import 'ai_shared_ui.dart';
import 'ai_words.dart';
import 'models.dart';
import 'state.dart';

/// 雅思星图背单词：打开直达星图首屏，19 个话题星团、学会一词
/// 点亮一颗星、点星进词卡（一词一画、英美发音）；学新词与
/// FSRS 复习走四题型（选义/看图补句/听音辨词/拼写），每日
/// 计划可按考试日期反推。旧试用词包与旧入口文案已删除，词库
/// 只用服务端雅思词书。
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

enum _WordsMode { starmap, learn, review, test, coach, notebook }

class _AiWordsState extends AiInternalPageState<AiWordsAppPage> {
  final _input = TextEditingController();
  final _spelling = TextEditingController();
  final _coachWord = TextEditingController();
  final _coachSentence = TextEditingController();
  final _tts = FlutterTts();
  final _speech = SpeechToText();
  final _starKey = GlobalKey();

  var _mode = _WordsMode.starmap;
  var _bookId = 'ielts';
  var _autoDownloadTried = false;
  DateTime? _examDate;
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
  var _downloading = false;
  var _downloadCancelled = false;
  AiVocabEntitlement? _entitlement;
  var _lockedCounts = <String, int>{};
  var _listMode = false;
  var _studyPhase = true;
  bool? _firstCorrect;
  var _listening = false;
  var _transcript = '';
  String? _coachResult;
  var _coachBusy = false;

  var _queue = <AiWord>[];
  var _pos = 0;
  var _answered = false;
  var _options = <AiWord>[];
  var _testCorrect = 0;
  var _testWrong = <AiWord>[];
  var _testDone = false;
  var _notebookQuery = '';
  String? _aiExample;
  Timer? _syncTimer;

  @override
  bool get bodyTrialExempt => true;

  List<AiWord> get _words => _downloaded[_bookId] ?? const [];

  String get _bookName =>
      _catalog
          .where((book) => book.id == _bookId)
          .map((book) => book.name)
          .firstOrNull ??
      '雅思';

  AiWordProgress _of(AiWord word) =>
      _progress[word.word.toLowerCase()] ?? const AiWordProgress();

  int get _dueCount =>
      _words.where((word) => _of(word).due(DateTime.now())).length;
  int get _learnedCount => _words.where((word) => !_of(word).isNew).length;
  int get _masteredCount => _words.where((word) => _of(word).mastered).length;

  /// 免费版限量外的词锁定：已下载全量时按位置判定；服务端只下发
  /// 限量内词时，locked_count 的差额在星图上补锁定星占位。
  Set<String> get _lockedKeys {
    final entitlement = _entitlement;
    if (entitlement == null || entitlement.fullAccess) {
      return const {};
    }
    return {
      for (var i = entitlement.freeWordLimit; i < _words.length; i++)
        _words[i].word.toLowerCase(),
    };
  }

  bool _isLocked(AiWord word, [Set<String>? keys]) =>
      (keys ?? _lockedKeys).contains(word.word.toLowerCase());

  int get _lockedPlaceholderCount {
    final entitlement = _entitlement;
    if (entitlement == null || entitlement.fullAccess) {
      return 0;
    }
    final beyond = math.max(0, _words.length - entitlement.freeWordLimit);
    return math.max(0, (_lockedCounts[_bookId] ?? 0) - beyond);
  }

  int get _lockedTotal => _lockedKeys.length + _lockedPlaceholderCount;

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
    _coachWord.dispose();
    _coachSentence.dispose();
    unawaited(_tts.stop());
    unawaited(_speech.stop());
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
      _lockedCounts = {
        for (final entry in decodeMap(prefs['aiWordsLockedCounts']).entries)
          entry.key: (entry.value as num?)?.toInt() ?? 0,
      };
      _bookId = 'ielts';
      _examDate = DateTime.tryParse('${prefs['aiWordsExamDate'] ?? ''}');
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
    await savePref('aiWordsLockedCounts', jsonEncode(_lockedCounts));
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
    await ref
        .read(xboardProvider.notifier)
        .aiSaveWordProgress(
          _progress,
          bookKey: _bookId,
          dailyGoal: _dailyGoal,
          history: _history,
        );
    if (!mounted) return;
  }

  Future<void> _syncFromServer() async {
    final Xboard notifier;
    try {
      notifier = ref.read(xboardProvider.notifier);
    } catch (_) {
      return;
    }
    final catalog = await notifier.aiWordBooks();
    final entitlement = await notifier.aiVocabEntitlement();
    final bookKeys = <String>{_bookId, ..._downloaded.keys};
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
      if (entitlement != null) _entitlement = entitlement;
      final formal = catalog
          ?.where((book) => !book.isTrial && aiWordBookVisible(book.id))
          .toList();
      if (formal != null && formal.isNotEmpty) {
        _catalog = formal;
        _catalogFromServer = true;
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
      }
    });
    _startQueue();
    await _persist();
    if (_words.isEmpty && !_autoDownloadTried && !_downloading) {
      _autoDownloadTried = true;
      final book = _catalog.where((item) => item.id == 'ielts').firstOrNull;
      if (book != null) await _downloadBook(book);
    }
  }

  List<AiWord> get _unlockedWords {
    final keys = _lockedKeys;
    return [
      for (final word in _words)
        if (!_isLocked(word, keys)) word,
    ];
  }

  void _startQueue() {
    final now = DateTime.now();
    final pool = _unlockedWords;
    final today = _history[_todayKey] ?? const <String, int>{};
    final plan = aiDailyPlan(
      total: _words.length + _lockedPlaceholderCount,
      learned: _learnedCount,
      dueReview: _dueCount,
      dailyGoal: _dailyGoal,
      todayNew: today['new'] ?? 0,
      todayReview: today['review'] ?? 0,
      examDate: _examDate,
      now: now,
    );
    final queue = switch (_mode) {
      _WordsMode.learn => aiNewWordsQueue(
        pool,
        _progress,
        targetToday: plan.newTargetToday,
        todayNew: today['new'] ?? 0,
      ),
      _WordsMode.review => aiReviewQueue(pool, _progress, now),
      _WordsMode.test => () {
        final learned = pool.where((word) => !_of(word).isNew).toList();
        final source = learned.length >= 4 ? learned : pool;
        final shuffled = [...source]
          ..shuffle(math.Random(now.millisecondsSinceEpoch ~/ 60000));
        return shuffled.take(10).toList();
      }(),
      _ => const <AiWord>[],
    };
    setState(() {
      _queue = queue;
      _pos = 0;
      _studyPhase = _mode == _WordsMode.learn;
      _answered = false;
      _firstCorrect = null;
      _testCorrect = 0;
      _testWrong = [];
      _testDone = false;
      _aiExample = null;
      _spelling.clear();
      _buildOptions();
    });
    _autoSpeakCurrent();
  }

  AiQuestionType? get _questionType {
    final current = _current;
    if (current == null) return null;
    return aiQuestionTypeAt(_pos, current);
  }

  void _autoSpeakCurrent() {
    final current = _current;
    if (current == null || !_autoSpeak) return;
    if (_mode == _WordsMode.learn && _studyPhase) {
      unawaited(_speak(current.word));
    } else if (!_studyPhase &&
        _questionType == AiQuestionType.listening &&
        !_answered) {
      unawaited(_speak(current.word));
    }
  }

  AiWord? get _current => _pos < _queue.length ? _queue[_pos] : null;

  void _buildOptions() {
    final current = _current;
    if (current == null) {
      _options = [];
      return;
    }
    final distractors = aiWordDistractors(current, _unlockedWords, seed: _pos);
    _options = [current, ...distractors]
      ..shuffle(math.Random(current.word.hashCode ^ _pos));
  }

  void _next() {
    setState(() {
      _pos++;
      _studyPhase = _mode == _WordsMode.learn;
      _answered = false;
      _firstCorrect = null;
      _aiExample = null;
      _spelling.clear();
      _buildOptions();
      if (_mode == _WordsMode.test && _pos >= _queue.length) {
        _testDone = true;
      }
    });
    _autoSpeakCurrent();
  }

  /// 首次作答即定正确率，之后改选不回滚。
  void _answer(bool correct) {
    if (_answered) return;
    setState(() {
      _answered = true;
      _firstCorrect = correct;
      if (_mode == _WordsMode.test) {
        final current = _current;
        if (correct) {
          _testCorrect++;
        } else if (current != null) {
          _testWrong = [..._testWrong, current];
        }
      }
    });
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
    _record(
      isNew: before.isNew,
      correct: _firstCorrect ?? rating != AiFsrsRating.again,
    );
    markEffectiveUse();
    await _persist();
    _scheduleSync();
    _next();
  }

  Future<void> _speak(String text, {bool? uk}) async {
    try {
      await _tts.setLanguage((uk ?? _accentUk) ? 'en-GB' : 'en-US');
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
    if (_entitlement?.coachRemaining == 0) {
      await _showPaywall(reason: '今日免费 AI 陪练次数已用完');
      return;
    }
    final prompt = kind == 'example'
        ? '为英语单词 ${word.word}（${word.meaning}）生成一个适合雅思学习的英文例句，'
              '并给出中文翻译，只输出例句与翻译。'
        : '讲解英语单词 ${word.word}：词根词源、记忆法、易混词辨析，简洁分点。';
    final result = await runInternalApp(
      prompt,
      options: {
        'action': kind == 'example' ? 'ai_example' : 'ai_explain',
        'word': word.word,
      },
      runningStatus: '正在生成…',
      entitlementCovered: true,
    );
    if (!mounted) return;
    if (result == null) {
      await _afterCoachFailure();
      return;
    }
    setState(() => _aiExample = result.text);
    unawaited(_refreshEntitlement());
  }

  Future<void> _refreshEntitlement() async {
    final entitlement = await ref
        .read(xboardProvider.notifier)
        .aiVocabEntitlement();
    if (!mounted || entitlement == null) return;
    setState(() => _entitlement = entitlement);
  }

  Future<void> _afterCoachFailure() async {
    await _refreshEntitlement();
    if (!mounted) return;
    if ((error ?? '').contains('免费 AI 陪练') ||
        _entitlement?.coachRemaining == 0) {
      await _showPaywall(reason: '今日免费 AI 陪练次数已用完');
    }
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
            ? '雅思词书下载失败，未留下残缺词库，请检查网络后重试。'
            : '服务端雅思词库尚未就绪，暂不能下载，请稍后重试。',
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
      _lockedCounts = {..._lockedCounts, book.id: result.lockedCount};
      _downloaded = {..._downloaded, book.id: words};
      if (result.version.isNotEmpty) {
        _bookVersions = {..._bookVersions, book.id: result.version};
      }
      _progress = migration.merged;
      _bookId = book.id;
      _mode = _WordsMode.starmap;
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
      if (_bookId == book.id) _bookId = 'ielts';
    });
    await _persist();
    _startQueue();
    dialogs.showBanner('已删除本地词库，学习进度与生词本保留');
  }

  AiWord? _lookup(String query) {
    final needle = query.trim().toLowerCase();
    for (final word in [..._words, ..._customWords]) {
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

  Widget _illustration(AiWord word, {double height = 170}) {
    final url = word.illustrationUrl.trim();
    final placeholder = Container(
      height: height,
      decoration: const ShapeDecoration(
        gradient: LinearGradient(
          colors: [Color(0xff1e3a8a), Color(0xff6d28d9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              word.word.isEmpty ? '?' : word.word[0].toUpperCase(),
              style: AppTextStyle.custom(
                context,
                size: 64,
                leading: 72,
                weight: FontWeight.w700,
              ).copyWith(color: const Color(0xffffffff)),
            ),
            Text(
              '${aiIeltsTopicOf(word)} · 一词一画待生成',
              style: const TextStyle(color: Color(0xffdbeafe)),
            ),
          ],
        ),
      ),
    );
    if (url.isEmpty) return placeholder;
    return ClipRSuperellipse(
      borderRadius: BorderRadius.circular(18),
      child: Image.network(
        url,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => placeholder,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : placeholder,
      ),
    );
  }

  /// 词卡：插画、音标、英美发音、释义、例句与朗读、搭配词族。
  Widget _wordCard(AiWord word, {bool showIllustration = true}) {
    final progress = _of(word);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showIllustration) ...[
          _illustration(word),
          const SizedBox(height: 12),
        ],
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
          [
            if (word.displayPhoneticUk.isNotEmpty)
              '英 ${word.displayPhoneticUk}',
            if (word.displayPhoneticUs.isNotEmpty &&
                word.displayPhoneticUs != word.displayPhoneticUk)
              '美 ${word.displayPhoneticUs}',
            if (word.pos.isNotEmpty) word.pos,
            '话题：${aiIeltsTopicOf(word)}',
          ].join('  '),
          style: AppTextStyle.subheadline
              .of(context)
              .copyWith(color: context.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        actionButtons([
          ('英音', () => unawaited(_speak(word.word, uk: true))),
          ('美音', () => unawaited(_speak(word.word, uk: false))),
          if (word.example.isNotEmpty)
            ('读例句', () => unawaited(_speak(word.example))),
        ]),
        const SizedBox(height: 10),
        Text(
          word.meaning.isEmpty ? '暂无释义' : word.meaning,
          style: AppTextStyle.custom(context, size: 19, leading: 26),
        ),
        if (word.example.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(word.example),
        ],
        if (word.phrase.isNotEmpty ||
            word.synonyms.isNotEmpty ||
            word.root.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            [
              if (word.phrase.isNotEmpty) '短语：${word.phrase}',
              if (word.synonyms.isNotEmpty) '近义词：${word.synonyms}',
              if (word.root.isNotEmpty) '词根词源：${word.root}',
            ].join('\n'),
          ),
        ],
      ],
    );
  }

  Future<void> _showWordCard(AiWord word) async {
    if (_isLocked(word)) {
      await _showPaywall(reason: '该词在免费版限量之外');
      return;
    }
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
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                setState(() => _mode = _WordsMode.coach);
                _coachWord.text = word.word;
              },
              child: const Text('AI 陪练'),
            ),
          ],
          child: SizedBox(
            width: 480,
            child: SingleChildScrollView(child: _wordCard(word)),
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
                    // 第14项：与首页历史同一行样式与行距。
                    for (final day in days)
                      AiHistoryRow(
                        title: day,
                        subtitle:
                            '新词 ${_history[day]?['new'] ?? 0}，'
                            '复习 ${_history[day]?['review'] ?? 0}，'
                            '正确率 ${(_history[day]?['total'] ?? 0) == 0 ? '—' : '${((_history[day]?['correct'] ?? 0) * 100 / (_history[day]?['total'] ?? 1)).round()}%'}',
                        trailing: TextButton(
                          onPressed: () async {
                            setState(
                              () => _history = {..._history}..remove(day),
                            );
                            await _persist();
                            setDialogState(() {});
                          },
                          child: const Text('删除'),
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
            title: '雅思词书',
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
                          ? '只上雅思一本。词量、来源与许可以下方服务端下发为准；扩充词量走服务端导入后在此更新。'
                          : '服务端雅思词库尚未就绪，下载将在服务端上线后可用。',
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

  AiDailyPlan get _plan {
    final today = _history[_todayKey] ?? const <String, int>{};
    return aiDailyPlan(
      total: _words.length + _lockedPlaceholderCount,
      learned: _learnedCount,
      dueReview: _dueCount,
      dailyGoal: _dailyGoal,
      todayNew: today['new'] ?? 0,
      todayReview: today['review'] ?? 0,
      examDate: _examDate,
      now: DateTime.now(),
    );
  }

  Future<void> _setExamInDays(int? days) async {
    setState(() {
      _examDate = days == null
          ? null
          : DateTime.now().add(Duration(days: days));
    });
    await savePref('aiWordsExamDate', _examDate?.toIso8601String() ?? '');
    _startQueue();
  }

  List<Widget> _dailyPlanWidgets() {
    final today = _history[_todayKey] ?? const <String, int>{};
    final plan = _plan;
    return [
      const SizedBox(height: 14),
      sectionTitle('今日计划'),
      Text(
        '新词 ${today['new'] ?? 0}/${plan.newTargetToday} · '
        '复习 ${today['review'] ?? 0}/${plan.reviewTargetToday} · '
        '待复习 $_dueCount · 剩余 ${plan.remaining} 词 · '
        '连续打卡 $_streak 天',
      ),
      const SizedBox(height: 4),
      smallNote(
        _examDate == null
            ? '未设考试日期，按每日 $_dailyGoal 词推进；设日期后按剩余天数反推每日新词。'
            : '考试 ${_dateText(_examDate)}，还剩 ${plan.daysLeft} 天，'
                  '每日新词目标 ${plan.newTargetToday}，'
                  '${plan.onTrack ? '进度跟得上。' : '今日新词未达标。'}',
      ),
      const SizedBox(height: 8),
      actionButtons([
        (
          '学新词',
          () {
            setState(() => _mode = _WordsMode.learn);
            _startQueue();
          },
        ),
        (
          '复习 $_dueCount',
          () {
            setState(() => _mode = _WordsMode.review);
            _startQueue();
          },
        ),
        (
          '四题型练习',
          () {
            setState(() => _mode = _WordsMode.test);
            _startQueue();
          },
        ),
        (
          'AI陪练',
          () {
            setState(() => _mode = _WordsMode.coach);
            _startQueue();
          },
        ),
        (
          '生词本',
          () {
            setState(() => _mode = _WordsMode.notebook);
            _startQueue();
          },
        ),
      ]),
      const SizedBox(height: 8),
      actionButtons([
        for (final days in const [30, 60, 90, 180])
          ('考试在$days天后', () => unawaited(_setExamInDays(days))),
        if (_examDate != null)
          ('清除考试日期', () => unawaited(_setExamInDays(null))),
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return appScaffold(
      onHistory: () => unawaited(_showHistory()),
      body: pageList([
        if (_mode == _WordsMode.starmap) ...[
          ..._starMapWidgets(),
          ..._dailyPlanWidgets(),
          const SizedBox(height: 14),
          _entitlementBanner(),
        ] else ...[
          actionButtons([
            (
              '返回星图',
              () {
                setState(() => _mode = _WordsMode.starmap);
                _startQueue();
              },
            ),
          ]),
          const SizedBox(height: 10),
          if (_mode == _WordsMode.coach)
            ..._coachWidgets()
          else if (_mode == _WordsMode.notebook)
            ..._notebookWidgets()
          else if (_testDone)
            ..._testResultWidgets()
          else if (_current == null)
            ..._emptyQueueWidgets()
          else
            ..._cardWidgets(_current!),
        ],
        if (_mode == _WordsMode.starmap) ...[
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
                          : contentBoxColor,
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
        ],
      ]),
      bottom: inputBar(
        controller: _input,
        sendLabel: '查词',
        onSend: () => unawaited(_lookupInput()),
      ),
    );
  }

  List<Widget> _emptyQueueWidgets() {
    return [
      Text(switch (_mode) {
        _WordsMode.learn =>
          _lockedTotal > 0
              ? '免费版可学的新词已学完，还有 $_lockedTotal 词锁定，升级 Pro 解锁全部雅思词。'
              : '本词书新词已学完，或今日目标已完成。可调高每日目标。',
        _WordsMode.review => '暂无到期复习词。学新词后按 FSRS 自动排入复习。',
        _WordsMode.test => '暂无可测试的单词，先学几个新词。',
        _ => '',
      }),
      const SizedBox(height: 10),
      actionButtons([
        ('下载雅思词书', () => unawaited(_showBooks())),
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

  List<Widget> _optionWidgets(AiWord word) {
    return [
      for (final option in _options)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _answered
                ? null
                : () => _answer(
                    option.word.toLowerCase() == word.word.toLowerCase(),
                  ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: ShapeDecoration(
                color:
                    _answered &&
                        option.word.toLowerCase() == word.word.toLowerCase()
                    ? const Color(0xffdbeafe)
                    : contentBoxColor,
                shape: AppShape.all(14),
              ),
              child: Text(
                _questionType == AiQuestionType.chooseMeaning
                    ? (option.meaning.isEmpty ? option.word : option.meaning)
                    : option.word,
                style: AppTextStyle.custom(context, size: 18, leading: 24),
              ),
            ),
          ),
        ),
    ];
  }

  List<Widget> _questionWidgets(AiWord word) {
    final type = _questionType ?? AiQuestionType.chooseMeaning;
    return [
      sectionTitle(type.label),
      switch (type) {
        AiQuestionType.chooseMeaning => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              word.word,
              style: AppTextStyle.custom(
                context,
                size: 32,
                leading: 38,
                weight: FontWeight.w700,
              ),
            ),
            Text(
              [
                if (word.displayPhoneticUk.isNotEmpty)
                  '英 ${word.displayPhoneticUk}',
                if (word.displayPhoneticUs.isNotEmpty)
                  '美 ${word.displayPhoneticUs}',
                if (word.pos.isNotEmpty) word.pos,
              ].join('  '),
            ),
            const SizedBox(height: 6),
            const Text('选出正确释义。'),
          ],
        ),
        AiQuestionType.fillSentence => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _illustration(word, height: 140),
            const SizedBox(height: 10),
            Text(
              aiBlankExample(word),
              style: AppTextStyle.custom(context, size: 18, leading: 26),
            ),
            const SizedBox(height: 6),
            Text('释义提示：${word.meaning}'),
          ],
        ),
        AiQuestionType.listening => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('听发音，选出你听到的单词。'),
            const SizedBox(height: 8),
            actionButtons([
              ('播放英音', () => unawaited(_speak(word.word, uk: true))),
              ('播放美音', () => unawaited(_speak(word.word, uk: false))),
            ]),
          ],
        ),
        AiQuestionType.spelling => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${word.meaning.isEmpty ? '暂无释义' : word.meaning}'
              '${word.phonetic.isEmpty ? '' : '  ${word.phonetic}'}',
              style: AppTextStyle.custom(context, size: 20, leading: 28),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _spelling,
              decoration: const InputDecoration.collapsed(hintText: null),
              autocorrect: false,
              onSubmitted: (_) => _checkSpelling(word),
            ),
            const SizedBox(height: 10),
            actionButtons([('检查拼写', () => _checkSpelling(word))]),
          ],
        ),
      },
      const SizedBox(height: 12),
      if (type != AiQuestionType.spelling) ..._optionWidgets(word),
    ];
  }

  void _checkSpelling(AiWord word) {
    if (_answered) return;
    final typed = _spelling.text.trim().toLowerCase();
    if (typed.isEmpty) {
      dialogs.showBanner('先输入拼写再检查', level: BannerLevel.warning);
      return;
    }
    _answer(typed == word.word.toLowerCase());
  }

  List<Widget> _cardWidgets(AiWord word) {
    final progress = _of(word);
    final now = DateTime.now();
    final studying = _mode == _WordsMode.learn && _studyPhase;
    return [
      smallNote('第 ${_pos + 1}/${_queue.length} 个'),
      if (studying) ...[
        Container(
          padding: const EdgeInsets.all(20),
          decoration: ShapeDecoration(
            color: contentBoxColor,
            shape: AppShape.all(22).copyWith(
              side: BorderSide(color: context.colorScheme.outlineVariant),
            ),
          ),
          child: _wordCard(word),
        ),
        const SizedBox(height: 12),
        actionButtons([
          ('AI 例句', () => unawaited(_aiAssist('example', word))),
          ('AI 讲解', () => unawaited(_aiAssist('explain', word))),
          ('已掌握跳过', () => unawaited(_markMastered(word))),
          (
            '开始答题（${_questionType?.label ?? ''}）',
            () {
              setState(() {
                _studyPhase = false;
              });
              _autoSpeakCurrent();
            },
          ),
        ]),
      ] else if (!_answered) ...[
        ..._questionWidgets(word),
        if (_mode == _WordsMode.review)
          actionButtons([
            (
              '想不起来，看答案',
              () {
                _answer(false);
              },
            ),
          ]),
      ] else ...[
        Text(
          _firstCorrect == true
              ? '回答正确，这颗星点亮了。'
              : '回答错误，正确答案是 ${word.word}，已排入加强复习。',
          style: AppTextStyle.subheadline.of(context, emphasized: true),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: ShapeDecoration(
            color: contentBoxColor,
            shape: AppShape.all(22).copyWith(
              side: BorderSide(color: context.colorScheme.outlineVariant),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _wordCard(word),
              if (_aiExample != null) ...[
                const SizedBox(height: 10),
                Text('AI 生成（可能有误）：$_aiExample'),
              ],
              const SizedBox(height: 12),
              actionButtons([
                ('AI 例句', () => unawaited(_aiAssist('example', word))),
                ('AI 讲解', () => unawaited(_aiAssist('explain', word))),
                (
                  'AI 陪练',
                  () {
                    setState(() => _mode = _WordsMode.coach);
                    _coachWord.text = word.word;
                  },
                ),
              ]),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_mode == _WordsMode.test)
          actionButtons([('下一题', _next)])
        else ...[
          sectionTitle('记忆程度（FSRS 排复习）'),
          actionButtons([
            for (final rating in AiFsrsRating.values)
              (
                '${rating.label}${rating == AiFsrsRating.again ? ' 10分钟' : ' ${AiFsrs.previewDays(progress, rating, now)}天'}',
                () => unawaited(_rate(rating)),
              ),
          ]),
        ],
      ],
    ];
  }

  String _dateText(DateTime? time) => time == null
      ? ''
      : '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}';

  Widget _entitlementBanner() {
    final entitlement = _entitlement;
    final now = DateTime.now();
    final (title, detail) = switch (entitlement) {
      null => ('权益状态未同步', '免费版前 500 词可用，AI 陪练每日 10 次，以服务端为准。'),
      AiVocabEntitlement(isPro: true) => (
        'Pro 终身版',
        entitlement.refundableAt(now)
            ? '全部雅思词与 AI 陪练不限次；${_dateText(entitlement.refundableUntil)} 前可退回余额。'
            : '全部雅思词与 AI 陪练不限次。',
      ),
      AiVocabEntitlement(inTrial: true) => (
        'Pro 体验中 · 剩余 ${entitlement.trialDaysLeft(now)} 天',
        '体验到 ${_dateText(entitlement.trialEndsAt)}，全部词与 AI 陪练不限次，进度保留。',
      ),
      _ => (
        '免费版',
        '雅思前 ${entitlement.freeWordLimit} 词可用'
            '${_lockedTotal > 0 ? '，$_lockedTotal 词已锁定' : ''}；'
            'AI 陪练今日剩余 ${entitlement.coachRemaining}/${entitlement.coachFreeDaily} 次。',
      ),
    };
    final price = (entitlement ?? const AiVocabEntitlement()).priceCents;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: ShapeDecoration(
        color: const Color(0xff111827),
        shape: AppShape.all(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyle.subheadline
                .of(context, emphasized: true)
                .copyWith(color: const Color(0xfffbbf24)),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            style: AppTextStyle.footnote
                .of(context)
                .copyWith(color: const Color(0xffe5e7eb)),
          ),
          const SizedBox(height: 8),
          actionButtons([
            if (entitlement?.isPro != true)
              (
                '开通 Pro · ${formatCents(price)} 终身',
                () => unawaited(_showPaywall()),
              ),
            if (entitlement != null && entitlement.refundableAt(now))
              ('申请退款', () => unawaited(_refund())),
            ('刷新权益', () => unawaited(_refreshEntitlement())),
          ]),
        ],
      ),
    );
  }

  Future<void> _showPaywall({String? reason}) async {
    final entitlement = _entitlement ?? const AiVocabEntitlement();
    if (entitlement.isPro) return;
    final go = await dialogs.showCommonDialog<bool>(
      child: Builder(
        builder: (dialogContext) => AlertDialog(
          title: '雅思星图背单词 Pro',
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('先用免费版'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text('开通 · ${formatCents(entitlement.priceCents)}'),
            ),
          ],
          child: Text(
            [
              ?reason,
              '终身买断${entitlement.promoActive ? '特惠 ${formatCents(entitlement.promoPriceCents)}（常规 ${formatCents(entitlement.regularPriceCents)}）' : ' ${formatCents(entitlement.regularPriceCents)}'}，从账户余额扣除，赠送余额可抵。',
              '解锁全部雅思词、全部题型，AI 陪练不限次。',
              '买断后 7 天内可退回余额，逾期不退。',
              '余额不足可先充值 ¥600/¥900 档，充后买断，余款两边通用。',
            ].join('\n\n'),
          ),
        ),
      ),
    );
    if (go == true && mounted) await _purchase();
  }

  Future<void> _goRecharge() async {
    final go = await dialogs.showCommonDialog<bool>(
      child: Builder(
        builder: (dialogContext) => AlertDialog(
          title: '余额不足',
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('去充值'),
            ),
          ],
          child: const Text(
            '开通 Pro 需从账户余额扣除，当前余额不足。请先在「我的」充值'
            '（¥600/¥900 档，赠送余额可抵），再回来开通；余款在 '
            'OpenHubs 与 BestHubs 两边通用。',
          ),
        ),
      ),
    );
    if (go == true && mounted) {
      widget.onTabSelected?.call(PageLabel.mine);
    }
  }

  Future<void> _purchase() async {
    final entitlement = _entitlement ?? const AiVocabEntitlement();
    final balance = widget.balanceCents;
    if (balance != null && balance < entitlement.priceCents) {
      await _goRecharge();
      return;
    }
    final confirmed = await dialogs.showCommonDialog<bool>(
      child: Builder(
        builder: (dialogContext) => AlertDialog(
          title: '确认开通 Pro',
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('确认扣款'),
            ),
          ],
          child: Text(
            '将从账户余额扣除 ${formatCents(entitlement.priceCents)} 开通'
            '雅思星图背单词 Pro 终身版（赠送余额可抵）。'
            '${balance == null ? '' : '当前余额 ${formatCents(balance)}。'}'
            '7 天内可退回余额。',
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final updated = await ref.read(xboardProvider.notifier).aiVocabPurchase();
      if (!mounted) return;
      setState(() => _entitlement = updated);
      dialogs.showBanner('Pro 已开通，全部雅思词与 AI 陪练已解锁');
      _startQueue();
    } catch (failure) {
      if (!mounted) return;
      final raw = failure.toString();
      if (raw.contains('余额') || raw.toLowerCase().contains('balance')) {
        await _goRecharge();
      } else {
        dialogs.showBanner(
          aiAppHumanError(failure),
          level: BannerLevel.warning,
        );
      }
    }
  }

  Future<void> _refund() async {
    final confirmed = await dialogs.showCommonDialog<bool>(
      child: Builder(
        builder: (dialogContext) => AlertDialog(
          title: '申请退款',
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('确认退款'),
            ),
          ],
          child: const Text(
            '买断价将退回账户余额（赠送部分冲回），Pro 权益随即关闭，'
            '学习进度保留。确认退款？',
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final updated = await ref.read(xboardProvider.notifier).aiVocabRefund();
      if (!mounted) return;
      setState(() => _entitlement = updated);
      dialogs.showBanner('已退款到余额，回到免费版，进度保留');
      _startQueue();
    } catch (failure) {
      if (!mounted) return;
      dialogs.showBanner(aiAppHumanError(failure), level: BannerLevel.warning);
    }
  }

  List<({AiStarPoint point, AiStarState state})> _starPoints() {
    final now = DateTime.now();
    final words = [..._words];
    final placeholders = _lockedPlaceholderCount;
    if (placeholders > 0) {
      final arms = {for (final word in words) aiStarArmOf(word)}.toList();
      for (var i = 0; i < placeholders; i++) {
        words.add(
          AiWord(word: '', topic: arms.isEmpty ? '雅思' : arms[i % arms.length]),
        );
      }
    }
    final layout = aiStarLayout(words);
    final keys = _lockedKeys;
    return [
      for (final point in layout.stars)
        (
          point: point,
          state: aiStarStateOf(
            _of(point.word),
            locked: point.word.word.isEmpty || _isLocked(point.word, keys),
            now: now,
          ),
        ),
    ];
  }

  List<Widget> _starMapWidgets() {
    final total = _words.length + _lockedPlaceholderCount;
    if (_words.isEmpty) {
      return [
        Container(
          height: 420,
          decoration: ShapeDecoration(
            color: const Color(0xff050914),
            shape: AppShape.all(20),
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                _downloading
                    ? '正在下载雅思词书，星图马上点亮…'
                    : '雅思星图待点亮：下载词书后，全部词汇按 19 个话题星团排布，学会一词点亮一颗星。',
                style: const TextStyle(color: Color(0xffcbd5e1)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        actionButtons([('下载雅思词书', () => unawaited(_showBooks()))]),
      ];
    }
    final inviteCode =
        ref.read(xboardProvider).invite?.codes.firstOrNull?.code ?? '';
    return [
      Row(
        children: [
          Expanded(
            child: Text(
              '$_bookName星图 · 已点亮 $_learnedCount/$total · 已掌握 $_masteredCount'
              '${_lockedTotal > 0 ? ' · 锁定 $_lockedTotal' : ''}',
              style: AppTextStyle.subheadline.of(context, emphasized: true),
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _listMode = !_listMode),
            child: Text(_listMode ? '星图模式' : '列表模式'),
          ),
        ],
      ),
      const SizedBox(height: 6),
      if (_listMode)
        ..._starListWidgets()
      else ...[
        RepaintBoundary(
          key: _starKey,
          child: Container(
            height: 520,
            decoration: ShapeDecoration(
              color: const Color(0xff050914),
              shape: AppShape.all(20),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: InteractiveViewer(
                    minScale: 0.6,
                    maxScale: 6,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final size = Size(
                          constraints.maxWidth,
                          constraints.maxHeight,
                        );
                        final points = _starPoints();
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (details) =>
                              _tapStar(details.localPosition, size, points),
                          child: CustomPaint(
                            size: size,
                            painter: _StarMapPainter(
                              points,
                              labelStyle: AppTextStyle.caption1
                                  .of(context)
                                  .copyWith(color: const Color(0xff94a3b8)),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 10,
                  child: Text(
                    '雅思星图背单词 · 已点亮 $_learnedCount/$total 颗星'
                    '${inviteCode.isEmpty ? ' · OpenHubs' : ' · 邀请码 $inviteCode'}',
                    style: AppTextStyle.footnote
                        .of(context)
                        .copyWith(color: const Color(0xffcbd5e1)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        smallNote(
          '拖动缩放星图，点星开词卡。金色今日点亮，白色已掌握，蓝色学习中，灰色未学，暗红锁定。'
          '话题星团：${aiStarLayout(_words).arms.join('、')}。',
        ),
        actionButtons([
          ('分享星图', () => unawaited(_shareStarMap(save: false))),
          ('保存星图图片', () => unawaited(_shareStarMap(save: true))),
          (
            '开始学习',
            () {
              setState(() => _mode = _WordsMode.learn);
              _startQueue();
            },
          ),
        ]),
      ],
    ];
  }

  void _tapStar(
    Offset local,
    Size size,
    List<({AiStarPoint point, AiStarState state})> points,
  ) {
    ({AiStarPoint point, AiStarState state})? nearest;
    var best = 30.0;
    for (final entry in points) {
      final center = _StarMapPainter.centerOf(entry.point, size);
      final distance = (center - local).distance;
      if (distance < best) {
        best = distance;
        nearest = entry;
      }
    }
    if (nearest == null) return;
    if (nearest.state == AiStarState.locked ||
        nearest.point.word.word.isEmpty) {
      unawaited(_showPaywall(reason: '这颗星在免费版限量之外'));
      return;
    }
    unawaited(_showWordCard(nearest.point.word));
  }

  List<Widget> _starListWidgets() {
    final now = DateTime.now();
    final keys = _lockedKeys;
    final sorted = [..._words]
      ..sort((a, b) {
        int rank(AiWord word) => switch (aiStarStateOf(
          _of(word),
          locked: _isLocked(word, keys),
          now: now,
        )) {
          AiStarState.litToday => 0,
          AiStarState.mastered => 1,
          AiStarState.learning => 2,
          AiStarState.unlearned => 3,
          AiStarState.locked => 4,
        };
        final byRank = rank(a).compareTo(rank(b));
        return byRank != 0 ? byRank : a.word.compareTo(b.word);
      });
    final shown = sorted.take(300).toList();
    return [
      if (_lockedTotal > 0) smallNote('免费版锁定 $_lockedTotal 词，升级 Pro 后全部解锁。'),
      for (final word in shown)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => unawaited(_showWordCard(word)),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: ShapeDecoration(
                    color: _StarMapPainter.colorOf(
                      aiStarStateOf(
                        _of(word),
                        locked: _isLocked(word, keys),
                        now: now,
                      ),
                    ),
                    shape: AppShape.full,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _isLocked(word, keys)
                        ? '${word.word} · 已锁定'
                        : '${word.word}  ${word.meaning}',
                  ),
                ),
                if (word.topic.isNotEmpty) Text(word.topic),
              ],
            ),
          ),
        ),
      if (sorted.length > shown.length)
        smallNote('列表只显示前 ${shown.length} 词（已点亮优先），全部词汇请用星图模式查看。'),
    ];
  }

  Future<void> _shareStarMap({required bool save}) async {
    final boundary =
        _starKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) {
      dialogs.showBanner('星图尚未渲染完成，请稍后再试', level: BannerLevel.warning);
      return;
    }
    final image = await boundary.toImage(pixelRatio: 2.5);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return;
    final bytes = data.buffer.asUint8List();
    if (save) {
      await aiSaveImageToAlbum(bytes, 'openhubs-wordstar');
    } else {
      await aiShareBytes(bytes, 'openhubs-wordstar.png', 'image/png');
    }
  }

  AiWord? get _coachTarget {
    final text = _coachWord.text.trim().toLowerCase();
    if (text.isEmpty) return null;
    return _lookup(text) ?? AiWord(word: _coachWord.text.trim());
  }

  List<Widget> _coachWidgets() {
    if (_coachWord.text.trim().isEmpty) {
      final seed = _unlockedWords
          .where((word) => _of(word).due(DateTime.now()) || _of(word).isNew)
          .firstOrNull;
      if (seed != null) _coachWord.text = seed.word;
    }
    final entitlement = _entitlement;
    final remaining = entitlement == null
        ? '权益未同步，免费版每日 10 次'
        : entitlement.fullAccess
        ? 'Pro/体验期不限次'
        : '今日免费剩余 ${entitlement.coachRemaining}/${entitlement.coachFreeDaily} 次';
    final target = _coachTarget;
    final speakingTarget = target == null
        ? ''
        : (target.example.isNotEmpty ? target.example : target.word);
    return [
      sectionTitle('AI 陪练'),
      smallNote('$remaining。出题、造句批改、口语跟读合计计数，失败不计数。'),
      const Text('目标单词'),
      const SizedBox(height: 6),
      TextField(
        controller: _coachWord,
        decoration: const InputDecoration.collapsed(hintText: null),
        autocorrect: false,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 12),
      actionButtons([
        ('AI 出题', _coachBusy ? null : () => unawaited(_coachQuiz())),
      ]),
      const SizedBox(height: 16),
      const Text('造句批改：用目标单词造一个英文句子'),
      const SizedBox(height: 6),
      TextField(
        controller: _coachSentence,
        decoration: const InputDecoration.collapsed(hintText: null),
        autocorrect: false,
      ),
      const SizedBox(height: 8),
      actionButtons([
        ('提交批改', _coachBusy ? null : () => unawaited(_coachSentenceReview())),
      ]),
      const SizedBox(height: 16),
      const Text('口语跟读'),
      const SizedBox(height: 6),
      Text(speakingTarget.isEmpty ? '先填目标单词' : '跟读：$speakingTarget'),
      const SizedBox(height: 8),
      actionButtons([
        if (speakingTarget.isNotEmpty)
          ('播放示范', () => unawaited(_speak(speakingTarget))),
        (_listening ? '停止录音' : '开始跟读', () => unawaited(_toggleListening())),
        (
          '提交评分',
          _coachBusy || _transcript.trim().isEmpty
              ? null
              : () => unawaited(_coachSpeaking(speakingTarget)),
        ),
      ]),
      if (_transcript.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text('识别结果：$_transcript'),
      ],
      if (_coachResult != null) ...[
        const SizedBox(height: 16),
        sectionTitle('陪练结果'),
        SelectableText(_coachResult!),
      ],
    ];
  }

  Future<void> _runCoach(
    String action,
    String prompt,
    Map<String, Object?> extra,
  ) async {
    final target = _coachTarget;
    if (target == null) {
      dialogs.showBanner('先填目标单词', level: BannerLevel.warning);
      return;
    }
    if (_entitlement?.coachRemaining == 0) {
      await _showPaywall(reason: '今日免费 AI 陪练次数已用完');
      return;
    }
    setState(() => _coachBusy = true);
    final result = await runInternalApp(
      prompt,
      options: {'action': action, 'word': target.word, ...extra},
      runningStatus: 'AI 陪练正在处理…',
      entitlementCovered: true,
    );
    if (!mounted) return;
    setState(() => _coachBusy = false);
    if (result == null) {
      await _afterCoachFailure();
      return;
    }
    setState(() => _coachResult = result.text);
    unawaited(_refreshEntitlement());
  }

  Future<void> _coachQuiz() async {
    final target = _coachTarget;
    if (target == null) {
      dialogs.showBanner('先填目标单词', level: BannerLevel.warning);
      return;
    }
    final todayWords = [
      for (final word in _unlockedWords)
        if (!_of(word).isNew &&
            aiStarStateOf(_of(word), locked: false, now: DateTime.now()) ==
                AiStarState.litToday)
          word.word,
    ].take(10).join('、');
    await _runCoach(
      'ai_quiz',
      '围绕雅思单词 ${target.word}（${target.meaning}）出 3 道练习题：'
          '1 道选择、1 道填空、1 道造句，附答案与简短解析。'
          '${todayWords.isEmpty ? '' : '可结合今日新词：$todayWords。'}',
      const {},
    );
  }

  Future<void> _coachSentenceReview() async {
    final sentence = _coachSentence.text.trim();
    if (sentence.isEmpty) {
      dialogs.showBanner('先写一句英文再提交批改', level: BannerLevel.warning);
      return;
    }
    await _runCoach(
      'ai_sentence',
      '批改这句使用目标单词的英文造句：语法、搭配、地道程度逐项点评，'
          '给出修改后版本与一句中文说明。句子：$sentence',
      {'sentence': sentence},
    );
  }

  Future<void> _toggleListening() async {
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
      onError: (_) {
        if (mounted) setState(() => _listening = false);
      },
    );
    if (!available) {
      dialogs.showBanner('语音识别不可用，请检查麦克风权限后重试', level: BannerLevel.warning);
      return;
    }
    setState(() {
      _listening = true;
      _transcript = '';
    });
    await _speech.listen(
      listenOptions: SpeechListenOptions(localeId: 'en_US'),
      onResult: (result) {
        if (mounted) setState(() => _transcript = result.recognizedWords);
      },
    );
  }

  Future<void> _coachSpeaking(String targetSentence) async {
    await _runCoach(
      'ai_speaking',
      '口语跟读评分：目标句「$targetSentence」，学习者识别文本'
          '「${_transcript.trim()}」。按完整度、发音可懂度、流利度打分'
          '（百分制），指出读错或漏读的词，给一句纠正建议。',
      {'target': targetSentence, 'transcript': _transcript.trim()},
    );
  }

  List<Widget> _notebookWidgets() {
    final all = <String, AiWord>{
      for (final word in [..._words, ..._customWords])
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
        decoration: const InputDecoration.collapsed(hintText: null),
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
                    '${word.word}  ${_isLocked(word) ? '已锁定（Pro 解锁）' : word.meaning}'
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
                  _queue = [
                    for (final word in entries)
                      if (!_isLocked(word)) word,
                  ];
                  _studyPhase = false;
                  _answered = false;
                  _firstCorrect = null;
                  _pos = 0;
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

/// 星图画布：深空底、话题星团、词为星。数千颗星只用圆点绘制，
/// 发光只给已点亮的星画一圈光晕，保证低端设备帧率。
class _StarMapPainter extends CustomPainter {
  const _StarMapPainter(this.points, {required this.labelStyle});

  final List<({AiStarPoint point, AiStarState state})> points;
  final TextStyle labelStyle;

  static Offset centerOf(AiStarPoint point, Size size) => Offset(
    (point.x * 0.47 + 0.5) * size.width,
    (point.y * 0.47 + 0.5) * size.height,
  );

  static Color colorOf(AiStarState state) => switch (state) {
    AiStarState.unlearned => const Color(0xff475569),
    AiStarState.learning => const Color(0xff38bdf8),
    AiStarState.mastered => const Color(0xffffffff),
    AiStarState.litToday => const Color(0xfffbbf24),
    AiStarState.locked => const Color(0xff7f1d1d),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final corePaint = Paint()
      ..color = const Color(0xfffde68a).withValues(alpha: 0.9);
    canvas.drawCircle(center, 5, corePaint);
    canvas.drawCircle(
      center,
      16,
      Paint()..color = const Color(0xfff59e0b).withValues(alpha: 0.18),
    );
    final byArm = <String, List<Offset>>{};
    for (final entry in points) {
      byArm
          .putIfAbsent(entry.point.arm, () => [])
          .add(centerOf(entry.point, size));
    }
    for (final centers in byArm.values) {
      if (centers.length < 2) continue;
      var sum = Offset.zero;
      for (final point in centers) {
        sum += point;
      }
      final centroid = sum / centers.length.toDouble();
      canvas.drawCircle(
        centroid,
        34,
        Paint()..color = const Color(0xff1d4ed8).withValues(alpha: 0.07),
      );
    }
    final paint = Paint();
    for (final entry in points) {
      final offset = centerOf(entry.point, size);
      final color = colorOf(entry.state);
      final radius = switch (entry.state) {
        AiStarState.litToday => 3.4,
        AiStarState.mastered => 2.8,
        AiStarState.learning => 2.4,
        AiStarState.unlearned => 1.5,
        AiStarState.locked => 1.6,
      };
      if (entry.state == AiStarState.litToday ||
          entry.state == AiStarState.mastered) {
        canvas.drawCircle(
          offset,
          radius * 3,
          Paint()..color = color.withValues(alpha: 0.16),
        );
      }
      canvas.drawCircle(offset, radius, paint..color = color);
    }
    for (final entry in byArm.entries) {
      var sum = Offset.zero;
      for (final point in entry.value) {
        sum += point;
      }
      final anchor = sum / entry.value.length.toDouble();
      final painter = TextPainter(
        text: TextSpan(text: entry.key, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, anchor + Offset(-painter.width / 2, 10));
    }
  }

  @override
  bool shouldRepaint(_StarMapPainter oldDelegate) =>
      !identical(oldDelegate.points, points);
}
