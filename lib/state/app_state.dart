import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../domain/day_key.dart';
import '../domain/models.dart';
import '../domain/sm2.dart';

class AppState extends ChangeNotifier {
  AppState(this.repo, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final WordRepository repo;
  final DateTime Function() _clock;

  bool initialized = false;
  AuthUser? user;
  String selectedBook = 'cet4';
  int dailyGoal = 10;
  StudyStats stats = const StudyStats();
  int dueCount = 0;
  int newAvailable = 0;
  bool signedToday = false;
  int streak = 0;
  Word? dailyWord;
  List<WordProgress> duePreview = const [];

  DateTime get now => _clock();

  String get bookTitle => selectedBook == 'cet6' ? 'CET-6 高频词' : 'CET-4 高频词';

  Future<void> init() async {
    selectedBook = await repo.setting('selected_book', 'cet4');
    if (selectedBook != 'cet4' && selectedBook != 'cet6') selectedBook = 'cet4';
    dailyGoal = int.tryParse(await repo.setting('daily_goal', '10')) ?? 10;
    if (dailyGoal < 1 || dailyGoal > 50) dailyGoal = 10;
    user = await repo.currentUser();
    initialized = true;
    await refresh();
  }

  Future<void> refresh() async {
    final at = now;
    final words = await repo.wordsForBook(selectedBook);
    final progress = await repo.progressMap();
    final due = sortDueWords(words, progress, at.millisecondsSinceEpoch);
    stats = await repo.stats();
    dueCount = due.length;
    duePreview = due.take(3).map((w) => progress[w.id]!).toList();
    newAvailable = words.where((w) => !progress.containsKey(w.id)).length;
    signedToday = await repo.signedToday(at);
    streak = await repo.currentStreak(at);
    if (words.isEmpty) {
      dailyWord = null;
    } else {
      final seed = '${dayKey(at)}|$selectedBook';
      var h = 17;
      for (final c in seed.codeUnits) {
        h = (h * 31 + c) & 0x7fffffff;
      }
      dailyWord = words[h % words.length];
    }
    notifyListeners();
  }

  Future<String?> login(String nickname, String password) async {
    try {
      user = await repo.loginOrCreate(
          nickname: nickname, password: password, now: now);
      await refresh();
      return null;
    } on AuthException catch (e) {
      return e.message;
    }
  }

  void logout() {
    user = null;
    notifyListeners();
  }

  Future<SignResult> signIn() async {
    final result = await repo.signIn(now);
    await refresh();
    return result;
  }

  Future<void> updateSettings({required String book, required int goal}) async {
    selectedBook = book;
    dailyGoal = goal;
    await repo.saveSetting('selected_book', selectedBook);
    await repo.saveSetting('daily_goal', '$dailyGoal');
    await refresh();
  }

  Future<void> resetProgress() async {
    await repo.resetProgress();
    await refresh();
  }

  Future<List<Word>> studyQueue({required bool review}) async {
    if (review) return repo.dueWords(selectedBook, now);
    return repo.newWords(selectedBook, limit: dailyGoal);
  }

  Future<WordProgress> recordReview(
    Word word,
    int quality,
    int durationMs, {
    required bool isReview,
  }) async {
    final result = await repo.recordReview(
      wordId: word.id,
      quality: quality,
      durationMs: durationMs < 0 ? 0 : durationMs,
      kind: isReview ? 'review' : 'learn',
      now: now,
    );
    await refresh();
    return result;
  }
}
