import 'dart:io';

import 'package:bei_bei_word/core/constants.dart';
import 'package:bei_bei_word/data/dao/book_dao.dart';
import 'package:bei_bei_word/data/dao/session_dao.dart';
import 'package:bei_bei_word/data/dao/stats_dao.dart';
import 'package:bei_bei_word/data/dao/study_dao.dart';
import 'package:bei_bei_word/data/dao/word_dao.dart';
import 'package:bei_bei_word/data/database.dart';
import 'package:bei_bei_word/data/models/book.dart';
import 'package:bei_bei_word/data/models/study_word.dart';
import 'package:bei_bei_word/data/models/word.dart';
import 'package:bei_bei_word/pages/review_page.dart';
import 'package:bei_bei_word/pages/study_page.dart';
import 'package:bei_bei_word/services/stats_service.dart';
import 'package:bei_bei_word/services/study_service.dart';
import 'package:bei_bei_word/services/word_picker.dart';
import 'package:bei_bei_word/widgets/stats_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;
  final DateTime fixedNow = DateTime(2026, 1, 5, 9);

  setUp(() async {
    sqfliteFfiInit();
    db = await openDatabase(
      inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    await createSchema(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<List<Word>> seedBook(
    String bookId,
    String bookName,
    List<String> words,
  ) async {
    await BookDao.insertBook(
      db,
      Book(
        bookId: bookId,
        bookName: bookName,
        level: bookId.toUpperCase(),
        version: '2024.1',
        wordCount: words.length,
      ),
    );
    for (var i = 0; i < words.length; i++) {
      await WordDao.insertWord(
        db,
        Word(
          bookId: bookId,
          word: words[i],
          phonetic: '/${words[i]}/',
          meaning: '释义${i + 1}',
          sentence: 'Sentence for ${words[i]}.',
        ),
      );
    }
    return WordDao.getWordsByBook(db, bookId);
  }

  Future<int> countRows(String table) async {
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM $table');
    return (rows.first['c'] as num?)?.toInt() ?? 0;
  }

  Future<void> insertStudyEvent({
    required int wordId,
    required DateTime occurredAt,
    int? sessionId,
  }) async {
    await db.insert('study_event', <String, Object?>{
      'word_id': wordId,
      'session_id': sessionId,
      'event_type': AppConstants.eventStudyCompleted,
      'event': AppConstants.eventDone,
      'occurred_at': occurredAt.millisecondsSinceEpoch,
      'created_at': occurredAt.millisecondsSinceEpoch,
    });
  }

  Future<void> flushAsync(WidgetTester tester, {int rounds = 12}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
    }
    await tester.pumpAndSettle();
  }

  // ---------------------------------------------------------------------------
  // TC-04 统计汇总口径与统计面板
  // ---------------------------------------------------------------------------

  test('StatsService.getSummary 与 StatsDao.querySummary 口径一致，悬挂会话不计时长',
      () async {
    await db.insert('study_word', <String, Object?>{
      'book_id': 'cet4',
      'word': 'abandon',
      'repetitions': 1,
      'interval_days': 1,
      'ease_factor': 2.5,
      'status': 'LEARNING',
    });
    await db.insert('study_word', <String, Object?>{
      'book_id': 'cet4',
      'word': 'absorb',
      'repetitions': 2,
      'interval_days': 6,
      'ease_factor': 2.6,
      'status': 'REVIEWING',
    });
    await db.insert('study_word', <String, Object?>{
      'book_id': 'cet4',
      'word': 'academic',
      'repetitions': 0,
      'interval_days': 0,
      'ease_factor': 2.5,
      'status': 'NEW',
    });
    await db.insert('review_log', <String, Object?>{
      'word_id': 1,
      'grade': 5,
      'reviewed_at': '2026-01-01T09:00:00',
    });
    await db.insert('review_log', <String, Object?>{
      'word_id': 1,
      'grade': 5,
      'reviewed_at': '2026-01-02T09:00:00',
    });
    await db.insert('study_event', <String, Object?>{
      'word_id': 1,
      'event': 'DONE',
      'created_at': '2026-01-01T09:00:00',
    });
    await db.insert('study_event', <String, Object?>{
      'word_id': 1,
      'event': 'DONE',
      'created_at': '2026-01-02T09:00:00',
    });
    await db.insert('study_session', <String, Object?>{
      'started_at': DateTime(2026, 1, 1, 9).millisecondsSinceEpoch,
      'ended_at': DateTime(2026, 1, 1, 9, 10).millisecondsSinceEpoch,
    });
    await db.insert('study_session', <String, Object?>{
      'started_at': DateTime(2026, 1, 3, 9).millisecondsSinceEpoch,
      'ended_at': null,
    });

    final StatsSnapshot snapshot = await StatsService.getSummary(db);
    final StatsSummary raw = await StatsDao.querySummary(db);

    expect(snapshot.learnedWordCount, 2);
    expect(snapshot.reviewedWordCount, 1);
    expect(snapshot.totalStudyWordCount, 2);
    expect(snapshot.totalStudyDurationSec, 600);

    expect(snapshot.learnedWordCount, raw.learnedWordCount);
    expect(snapshot.reviewedWordCount, raw.reviewedWordCount);
    expect(snapshot.totalStudyWordCount, raw.totalStudyWordCount);
    expect(snapshot.totalStudyDurationSec, raw.totalStudyDurationSec);
    expect(snapshot.toMap(), raw.toMap());
  });

  test('StatsService.getSummary 累加多段已结束会话时长（420 秒），悬挂会话不参与', () async {
    await db.insert('study_session', <String, Object?>{
      'started_at': fixedNow.millisecondsSinceEpoch,
      'ended_at': fixedNow.add(const Duration(minutes: 2)).millisecondsSinceEpoch,
    });
    await db.insert('study_session', <String, Object?>{
      'started_at': fixedNow.millisecondsSinceEpoch,
      'ended_at': fixedNow.add(const Duration(minutes: 5)).millisecondsSinceEpoch,
    });
    await db.insert('study_session', <String, Object?>{
      'started_at': fixedNow.millisecondsSinceEpoch,
      'ended_at': null,
    });

    final StatsSnapshot snapshot = await StatsService.getSummary(db);
    expect(snapshot.learnedWordCount, 0);
    expect(snapshot.reviewedWordCount, 0);
    expect(snapshot.totalStudyWordCount, 0);
    expect(snapshot.totalStudyDurationSec, 420);
  });

  testWidgets('StatsPanel 通过服务层渲染四项统计指标', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await db.insert('study_word', <String, Object?>{
        'book_id': 'cet4',
        'word': 'abandon',
        'repetitions': 1,
        'interval_days': 1,
        'ease_factor': 2.5,
        'status': 'LEARNING',
      });
      await db.insert('study_word', <String, Object?>{
        'book_id': 'cet4',
        'word': 'absorb',
        'repetitions': 2,
        'interval_days': 6,
        'ease_factor': 2.6,
        'status': 'REVIEWING',
      });
      await db.insert('review_log', <String, Object?>{
        'word_id': 1,
        'grade': 5,
        'reviewed_at': '2026-01-01T09:00:00',
      });
      await db.insert('study_event', <String, Object?>{
        'word_id': 1,
        'event': 'DONE',
        'created_at': '2026-01-01T09:00:00',
      });
      await db.insert('study_event', <String, Object?>{
        'word_id': 1,
        'event': 'DONE',
        'created_at': '2026-01-02T09:00:00',
      });
      await db.insert('study_session', <String, Object?>{
        'started_at': DateTime(2026, 1, 1, 9).millisecondsSinceEpoch,
        'ended_at': DateTime(2026, 1, 1, 9, 10).millisecondsSinceEpoch,
      });
      await db.insert('study_session', <String, Object?>{
        'started_at': DateTime(2026, 1, 3, 9).millisecondsSinceEpoch,
        'ended_at': null,
      });
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: StatsPanel(database: db, clock: () => fixedNow),
          ),
        ),
      ),
    );
    await flushAsync(tester);

    expect(find.byKey(const Key('stats_panel')), findsOneWidget);
    String valueOf(String key) => tester
        .widget<Text>(find.byKey(Key(key)))
        .data!;
    expect(valueOf('stats_learned_count'), '2');
    expect(valueOf('stats_reviewed_count'), '1');
    expect(valueOf('stats_total_study_count'), '2');
    expect(valueOf('stats_total_duration'), '600 秒');
    expect(find.text('已背单词数'), findsOneWidget);
    expect(find.text('已复习单词数'), findsOneWidget);
    expect(find.text('累计背单词数'), findsOneWidget);
    expect(find.text('累计背单词时长'), findsOneWidget);
  });

  test('依赖合同：StatsPanel 不直接 import DAO，通过 StatsService 读取统计', () {
    final String panelSource =
        File('lib/widgets/stats_panel.dart').readAsStringSync();
    expect(panelSource.contains('data/dao'), isFalse);
    expect(panelSource.contains('stats_dao'), isFalse);
    expect(panelSource.contains('StatsDao'), isFalse);
    expect(
      panelSource.contains("import '../services/stats_service.dart';"),
      isTrue,
    );
    expect(panelSource.contains('StatsService.getSummary'), isTrue);
    expect(panelSource.contains('StatsSnapshot'), isTrue);

    final String serviceSource =
        File('lib/services/stats_service.dart').readAsStringSync();
    expect(serviceSource.contains('StatsDao.querySummary'), isTrue);
  });

  // ---------------------------------------------------------------------------
  // 取词规则
  // ---------------------------------------------------------------------------

  test('WordPicker.pickStudyQueue 过滤当前词书 NEW/LEARNING 并按每日目标剩余名额截断',
      () async {
    final List<Word> cet4 = await seedBook(
      'cet4',
      'CET-4 高频词',
      <String>['abandon', 'absorb', 'academic', 'access', 'accident'],
    );
    final List<Word> cet6 = await seedBook(
      'cet6',
      'CET-6 高频词',
      <String>['ability'],
    );
    final List<String> statuses = <String>[
      AppConstants.statusNew,
      AppConstants.statusLearning,
      AppConstants.statusReviewing,
      AppConstants.statusNew,
      AppConstants.statusLearning,
    ];
    for (var i = 0; i < cet4.length; i++) {
      final int wordId = cet4[i].id!;
      await StudyDao.upsert(
        db,
        StudyWord(
          wordId: wordId,
          bookId: 'cet4',
          word: cet4[i].word,
          status: statuses[i],
          repetitions: statuses[i] == AppConstants.statusNew ? 0 : 1,
          nextReviewAt: fixedNow.subtract(const Duration(hours: 1)),
        ),
      );
    }
    await StudyDao.upsert(
      db,
      StudyWord(
        wordId: cet6.first.id!,
        bookId: 'cet6',
        word: cet6.first.word,
        status: AppConstants.statusNew,
      ),
    );

    // 每日目标 20，今日已完成 16 个学习事件 → 剩余 4 个名额。
    for (var i = 0; i < 16; i++) {
      await insertStudyEvent(
        wordId: cet4.first.id!,
        occurredAt: fixedNow.subtract(Duration(minutes: i + 1)),
      );
    }
    final List<WordItem> queue = await WordPicker.pickStudyQueue(
      db,
      now: fixedNow,
      bookId: 'cet4',
    );
    expect(
      queue.map((WordItem item) => item.wordId).toList(),
      <int>[
        cet4[0].id!,
        cet4[1].id!,
        cet4[3].id!,
        cet4[4].id!,
      ],
    );
    expect(queue.every((WordItem item) => item.status != AppConstants.statusReviewing), isTrue);

    // 再完成 1 个 → 剩余 3 个名额。
    await insertStudyEvent(
      wordId: cet4.first.id!,
      occurredAt: fixedNow.subtract(const Duration(seconds: 10)),
    );
    final List<WordItem> limited = await WordPicker.pickStudyQueue(
      db,
      now: fixedNow,
      bookId: 'cet4',
    );
    expect(
      limited.map((WordItem item) => item.wordId).toList(),
      <int>[cet4[0].id!, cet4[1].id!, cet4[3].id!],
    );

    // 达到每日目标 → 队列为空。
    for (var i = 0; i < 3; i++) {
      await insertStudyEvent(
        wordId: cet4.first.id!,
        occurredAt: fixedNow.subtract(Duration(seconds: i + 1)),
      );
    }
    final List<WordItem> exhausted = await WordPicker.pickStudyQueue(
      db,
      now: fixedNow,
      bookId: 'cet4',
    );
    expect(exhausted, isEmpty);
  });

  test('WordPicker.countTodayStudyEvents 按本地自然日边界统计并按词书过滤', () async {
    final List<Word> cet4 =
        await seedBook('cet4', 'CET-4 高频词', <String>['abandon']);
    final List<Word> cet6 =
        await seedBook('cet6', 'CET-6 高频词', <String>['ability']);
    final DateTime dayStart = DateTime(2026, 1, 5);
    final DateTime nextDayStart = DateTime(2026, 1, 6);

    // 昨日最后一个毫秒：不计入。
    await insertStudyEvent(
      wordId: cet4.first.id!,
      occurredAt: dayStart.subtract(const Duration(milliseconds: 1)),
    );
    // 今日零点：计入。
    await insertStudyEvent(
      wordId: cet4.first.id!,
      occurredAt: dayStart,
    );
    // 今日结束前最后一个毫秒：计入。
    await insertStudyEvent(
      wordId: cet4.first.id!,
      occurredAt: nextDayStart.subtract(const Duration(milliseconds: 1)),
    );
    // 明日零点：不计入。
    await insertStudyEvent(
      wordId: cet4.first.id!,
      occurredAt: nextDayStart,
    );
    // 今日其他词书事件：按词书过滤时不计入 cet4。
    await insertStudyEvent(
      wordId: cet6.first.id!,
      occurredAt: dayStart.add(const Duration(hours: 10)),
    );

    expect(
      await WordPicker.countTodayStudyEvents(
        db,
        fixedNow,
        bookId: 'cet4',
      ),
      2,
    );
    expect(
      await WordPicker.countTodayStudyEvents(
        db,
        fixedNow,
        bookId: 'cet6',
      ),
      1,
    );
    expect(
      await WordPicker.countTodayStudyEvents(db, fixedNow),
      3,
    );

    final DailyProgress progress = await WordPicker.getDailyProgress(
      db,
      fixedNow,
      bookId: 'cet4',
    );
    expect(progress.dailyGoal, AppConstants.defaultDailyGoal);
    expect(progress.studiedToday, 2);
    expect(progress.remaining, 18);
  });

  test('WordPicker.pickReviewQueue 仅当前词书 next_review_at<=now 的已学词条并按到期时间升序',
      () async {
    final List<Word> cet4 = await seedBook(
      'cet4',
      'CET-4 高频词',
      <String>['abandon', 'absorb', 'academic', 'access'],
    );
    final List<Word> cet6 =
        await seedBook('cet6', 'CET-6 高频词', <String>['ability']);

    Future<void> seedStudy(
      Word word,
      String bookId, {
      required String status,
      required DateTime? nextReviewAt,
    }) async {
      await StudyDao.upsert(
        db,
        StudyWord(
          wordId: word.id!,
          bookId: bookId,
          word: word.word,
          status: status,
          repetitions: status == AppConstants.statusNew ? 0 : 1,
          intervalDays: status == AppConstants.statusNew ? 0 : 1,
          nextReviewAt: nextReviewAt,
        ),
      );
    }

    await seedStudy(
      cet4[0],
      'cet4',
      status: AppConstants.statusReviewing,
      nextReviewAt: fixedNow.subtract(const Duration(hours: 1)),
    );
    await seedStudy(
      cet4[1],
      'cet4',
      status: AppConstants.statusReviewing,
      nextReviewAt: fixedNow.subtract(const Duration(hours: 2)),
    );
    await seedStudy(
      cet4[2],
      'cet4',
      status: AppConstants.statusReviewing,
      nextReviewAt: fixedNow.add(const Duration(hours: 1)),
    );
    await seedStudy(
      cet4[3],
      'cet4',
      status: AppConstants.statusNew,
      nextReviewAt: fixedNow.subtract(const Duration(hours: 3)),
    );
    await seedStudy(
      cet6.first,
      'cet6',
      status: AppConstants.statusReviewing,
      nextReviewAt: fixedNow.subtract(const Duration(hours: 4)),
    );

    final List<WordItem> cet4Queue = await WordPicker.pickReviewQueue(
      db,
      now: fixedNow,
      bookId: 'cet4',
    );
    expect(
      cet4Queue.map((WordItem item) => item.wordId).toList(),
      <int>[cet4[1].id!, cet4[0].id!],
    );
    expect(cet4Queue[0].word.word, 'absorb');
    expect(cet4Queue[1].word.word, 'abandon');

    final List<WordItem> cet6Queue = await WordPicker.pickReviewQueue(
      db,
      now: fixedNow,
      bookId: 'cet6',
    );
    expect(
      cet6Queue.map((WordItem item) => item.wordId).toList(),
      <int>[cet6.first.id!],
    );
  });

  // ---------------------------------------------------------------------------
  // 学习/复习流程真实落库
  // ---------------------------------------------------------------------------

  test('StudyService.answer 学习入口单事务写入 study_word/review_log/study_event',
      () async {
    final List<Word> words =
        await seedBook('cet4', 'CET-4 高频词', <String>['abandon']);
    final int wordId = words.first.id!;
    final int sessionId = await StudyService.startSession(db, fixedNow);

    final StudyAnswerResult result = await StudyService.answer(
      db,
      wordId,
      StudyService.gradeKnow,
      fixedNow,
      sessionId: sessionId,
    );

    expect(result.success, isTrue);
    expect(result.status, AppConstants.statusLearning);
    expect(result.schedule, isNotNull);
    expect(result.schedule!.repetitions, 1);
    expect(result.schedule!.intervalDays, 1);
    expect(result.schedule!.easeFactor, closeTo(2.6, 0.0001));
    expect(
      result.schedule!.nextReviewAt,
      fixedNow.add(const Duration(days: 1)),
    );

    final StudyWord? row = await StudyDao.getByWordId(db, wordId);
    expect(row, isNotNull);
    expect(row!.wordId, wordId);
    expect(row.bookId, 'cet4');
    expect(row.word, 'abandon');
    expect(row.status, AppConstants.statusLearning);
    expect(row.repetitions, 1);
    expect(row.intervalDays, 1);
    expect(row.easeFactor, closeTo(2.6, 0.0001));
    expect(row.lastReviewedAt, fixedNow);
    expect(row.nextReviewAt, fixedNow.add(const Duration(days: 1)));
    expect(row.learnedAt, fixedNow);

    final List<Map<String, Object?>> logs = await db.query('review_log');
    expect(logs.length, 1);
    expect(logs.single['word_id'], wordId);
    expect(logs.single['grade'], StudyService.gradeKnow);
    expect(logs.single['repetitions'], 1);
    expect(logs.single['interval_days'], 1);
    expect((logs.single['ease_factor'] as num).toDouble(), closeTo(2.6, 0.0001));
    expect(logs.single['reviewed_at'], fixedNow.millisecondsSinceEpoch);
    expect(
      logs.single['next_review_at'],
      fixedNow.add(const Duration(days: 1)).millisecondsSinceEpoch,
    );

    final List<Map<String, Object?>> events = await db.query('study_event');
    expect(events.length, 1);
    expect(events.single['word_id'], wordId);
    expect(events.single['session_id'], sessionId);
    expect(events.single['event_type'], AppConstants.eventStudyCompleted);
    expect(events.single['occurred_at'], fixedNow.millisecondsSinceEpoch);
  });

  test('StudyService.answer 复习入口写 review_log 与 study_word、不追加 study_event，状态进入 REVIEWING',
      () async {
    final List<Word> words =
        await seedBook('cet4', 'CET-4 高频词', <String>['abandon']);
    final int wordId = words.first.id!;
    await StudyDao.upsert(
      db,
      StudyWord(
        wordId: wordId,
        bookId: 'cet4',
        word: 'abandon',
        status: AppConstants.statusLearning,
        easeFactor: 2.6,
        repetitions: 1,
        intervalDays: 1,
        lastReviewedAt: fixedNow,
        nextReviewAt: fixedNow.add(const Duration(days: 1)),
        learnedAt: fixedNow,
      ),
    );
    final DateTime later = fixedNow.add(const Duration(days: 1));

    final StudyAnswerResult result = await StudyService.answer(
      db,
      wordId,
      StudyService.gradeKnow,
      later,
      fromReview: true,
    );

    expect(result.success, isTrue);
    expect(result.status, AppConstants.statusReviewing);
    expect(result.schedule!.repetitions, 2);
    expect(result.schedule!.intervalDays, 6);
    expect(result.schedule!.easeFactor, closeTo(2.7, 0.0001));

    final StudyWord? row = await StudyDao.getByWordId(db, wordId);
    expect(row!.status, AppConstants.statusReviewing);
    expect(row.repetitions, 2);
    expect(row.intervalDays, 6);
    expect(row.easeFactor, closeTo(2.7, 0.0001));
    expect(row.learnedAt, fixedNow);
    expect(row.lastReviewedAt, later);
    expect(row.nextReviewAt, later.add(const Duration(days: 6)));

    expect(await countRows('review_log'), 1);
    expect(await countRows('study_event'), 0);
  });

  test('StudyService.answer 答错从任意状态回退 LEARNING 并按 SM-2 重置间隔为 1 天',
      () async {
    final List<Word> words = await seedBook(
      'cet4',
      'CET-4 高频词',
      <String>['abandon', 'absorb'],
    );
    final int masteredId = words[0].id!;
    final int reviewingId = words[1].id!;
    await StudyDao.upsert(
      db,
      StudyWord(
        wordId: masteredId,
        bookId: 'cet4',
        word: 'abandon',
        status: AppConstants.statusMastered,
        easeFactor: 2.5,
        repetitions: 5,
        intervalDays: 60,
        lastReviewedAt: fixedNow.subtract(const Duration(days: 60)),
        nextReviewAt: fixedNow.subtract(const Duration(days: 1)),
        learnedAt: fixedNow.subtract(const Duration(days: 120)),
      ),
    );
    await StudyDao.upsert(
      db,
      StudyWord(
        wordId: reviewingId,
        bookId: 'cet4',
        word: 'absorb',
        status: AppConstants.statusReviewing,
        easeFactor: 2.5,
        repetitions: 3,
        intervalDays: 15,
        lastReviewedAt: fixedNow.subtract(const Duration(days: 15)),
        nextReviewAt: fixedNow.subtract(const Duration(hours: 1)),
        learnedAt: fixedNow.subtract(const Duration(days: 60)),
      ),
    );

    final StudyAnswerResult fromMastered = await StudyService.answer(
      db,
      masteredId,
      StudyService.gradeForget,
      fixedNow,
      fromReview: true,
    );
    expect(fromMastered.success, isTrue);
    expect(fromMastered.status, AppConstants.statusLearning);
    expect(fromMastered.schedule!.repetitions, 0);
    expect(fromMastered.schedule!.intervalDays, 1);
    expect(fromMastered.schedule!.easeFactor, closeTo(1.96, 0.0001));
    expect(
      fromMastered.schedule!.nextReviewAt,
      fixedNow.add(const Duration(days: 1)),
    );
    final StudyWord? masteredRow = await StudyDao.getByWordId(db, masteredId);
    expect(masteredRow!.status, AppConstants.statusLearning);
    expect(masteredRow.repetitions, 0);
    expect(masteredRow.intervalDays, 1);

    final StudyAnswerResult fromReviewing = await StudyService.answer(
      db,
      reviewingId,
      StudyService.gradeForget,
      fixedNow,
      fromReview: true,
    );
    expect(fromReviewing.status, AppConstants.statusLearning);
    expect(fromReviewing.schedule!.repetitions, 0);
    expect(fromReviewing.schedule!.intervalDays, 1);
    final StudyWord? reviewingRow = await StudyDao.getByWordId(db, reviewingId);
    expect(reviewingRow!.status, AppConstants.statusLearning);
    expect(reviewingRow.intervalDays, 1);

    expect(await countRows('review_log'), 2);
    expect(await countRows('study_event'), 0);
  });

  test('StudyService.answer 满足 repetitions>=5 且 intervalDays>=30 进入 MASTERED',
      () async {
    final List<Word> words =
        await seedBook('cet4', 'CET-4 高频词', <String>['abandon']);
    final int wordId = words.first.id!;
    await StudyDao.upsert(
      db,
      StudyWord(
        wordId: wordId,
        bookId: 'cet4',
        word: 'abandon',
        status: AppConstants.statusReviewing,
        easeFactor: 2.5,
        repetitions: 4,
        intervalDays: 20,
        lastReviewedAt: fixedNow.subtract(const Duration(days: 20)),
        nextReviewAt: fixedNow.subtract(const Duration(hours: 1)),
        learnedAt: fixedNow.subtract(const Duration(days: 60)),
      ),
    );

    final StudyAnswerResult result = await StudyService.answer(
      db,
      wordId,
      StudyService.gradeKnow,
      fixedNow,
      fromReview: true,
    );
    expect(result.success, isTrue);
    expect(result.schedule!.repetitions, 5);
    expect(result.schedule!.intervalDays, 52);
    expect(result.status, AppConstants.statusMastered);
    final StudyWord? row = await StudyDao.getByWordId(db, wordId);
    expect(row!.status, AppConstants.statusMastered);
    expect(row.repetitions, 5);
    expect(row.intervalDays, 52);
  });

  test('StudyService.answer 评分越界先抛 ArgumentError 且不写入任何表', () async {
    final List<Word> words =
        await seedBook('cet4', 'CET-4 高频词', <String>['abandon']);
    final int wordId = words.first.id!;

    await expectLater(
      StudyService.answer(db, wordId, 6, fixedNow),
      throwsArgumentError,
    );
    await expectLater(
      StudyService.answer(db, wordId, -1, fixedNow, fromReview: true),
      throwsArgumentError,
    );

    expect(await countRows('study_word'), 0);
    expect(await countRows('review_log'), 0);
    expect(await countRows('study_event'), 0);
  });

  test('StudyService 会话开始/结束与不存在会话 E_SESSION_NOT_FOUND', () async {
    final int sessionId = await StudyService.startSession(db, fixedNow);
    final DateTime endedAt = fixedNow.add(const Duration(seconds: 90));
    final SessionResult result =
        await StudyService.endSession(db, sessionId, endedAt);
    expect(result.success, isTrue);
    expect(result.durationSec, 90);
    final session = await SessionDao.getById(db, sessionId);
    expect(session, isNotNull);
    expect(session!.endedAt, endedAt);

    final SessionResult missing =
        await StudyService.endSession(db, 9999, endedAt);
    expect(missing.success, isFalse);
    expect(missing.errorCode, 'E_SESSION_NOT_FOUND');
  });

  test('StudyService.resolveStatus 状态机：NEW/LEARNING→LEARNING，复习→REVIEWING，阈值→MASTERED，答错回退',
      () {
    expect(
      StudyService.resolveStatus(
        grade: 5,
        repetitions: 1,
        intervalDays: 1,
        fromReview: false,
      ),
      AppConstants.statusLearning,
    );
    expect(
      StudyService.resolveStatus(
        grade: 5,
        repetitions: 1,
        intervalDays: 1,
        fromReview: true,
      ),
      AppConstants.statusReviewing,
    );
    expect(
      StudyService.resolveStatus(
        grade: 5,
        repetitions: 5,
        intervalDays: 30,
        fromReview: true,
      ),
      AppConstants.statusMastered,
    );
    expect(
      StudyService.resolveStatus(
        grade: 5,
        repetitions: 5,
        intervalDays: 29,
        fromReview: true,
      ),
      AppConstants.statusReviewing,
    );
    expect(
      StudyService.resolveStatus(
        grade: 2,
        repetitions: 8,
        intervalDays: 180,
        fromReview: true,
      ),
      AppConstants.statusLearning,
    );
  });

  // ---------------------------------------------------------------------------
  // 学习页 / 复习页流程
  // ---------------------------------------------------------------------------

  testWidgets('StudyPage 展示学习队列，作答落库并在退出时结束会话',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await seedBook('cet4', 'CET-4 高频词', <String>['abandon']);
    });
    var exited = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StudyPage(
          database: db,
          clock: () => fixedNow,
          onExit: () => exited += 1,
        ),
      ),
    );
    await flushAsync(tester);

    expect(find.byKey(const Key('study_page')), findsOneWidget);
    expect(find.text('今日学习 · CET-4 高频词'), findsOneWidget);
    expect(find.text('abandon'), findsOneWidget);
    expect(find.byKey(const Key('study_phonetic_text')), findsOneWidget);
    expect(find.text('1 / 1'), findsOneWidget);
    expect(find.text('今日已学 0 / 20'), findsOneWidget);

    await tester.tap(find.byKey(const Key('study_grade_know')));
    await flushAsync(tester);

    expect(find.text('本轮学习完成'), findsOneWidget);
    final logs = await tester.runAsync(() => db.query('review_log'));
    expect(logs!.length, 1);
    final events = await tester.runAsync(() => db.query('study_event'));
    expect(events!.length, 1);
    final studyRows = await tester.runAsync(() => db.query('study_word'));
    expect(studyRows!.length, 1);
    expect(studyRows.single['status'], AppConstants.statusLearning);
    expect(studyRows.single['repetitions'], 1);

    await tester.ensureVisible(find.byKey(const Key('study_done_button')));
    await tester.tap(find.byKey(const Key('study_done_button')));
    await flushAsync(tester);
    expect(exited, 1);
    final sessions = await tester.runAsync(() => db.query('study_session'));
    expect(sessions!.length, 1);
    expect(sessions.single['ended_at'], isNotNull);
  });

  testWidgets('StudyPage 今日学习事件达到每日目标时展示目标已完成',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      final List<Word> words =
          await seedBook('cet4', 'CET-4 高频词', <String>['abandon']);
      for (var i = 0; i < AppConstants.defaultDailyGoal; i++) {
        await insertStudyEvent(
          wordId: words.first.id!,
          occurredAt: fixedNow.subtract(Duration(minutes: i + 1)),
        );
      }
    });
    await tester.pumpWidget(
      MaterialApp(
        home: StudyPage(
          database: db,
          clock: () => fixedNow,
        ),
      ),
    );
    await flushAsync(tester);

    expect(find.byKey(const Key('study_empty_text')), findsOneWidget);
    expect(find.text('今日学习目标已完成'), findsOneWidget);
    expect(find.byKey(const Key('study_word_text')), findsNothing);
    expect(find.text('今日已学 20 / 20'), findsOneWidget);
  });

  testWidgets('ReviewPage 按到期顺序展示复习队列，作答写 review_log 且不写 study_event',
      (WidgetTester tester) async {
    late int word0;
    late int word1;
    await tester.runAsync(() async {
      final List<Word> words = await seedBook(
        'cet4',
        'CET-4 高频词',
        <String>['abandon', 'absorb'],
      );
      word0 = words[0].id!;
      word1 = words[1].id!;
      await StudyDao.upsert(
        db,
        StudyWord(
          wordId: word0,
          bookId: 'cet4',
          word: 'abandon',
          status: AppConstants.statusReviewing,
          easeFactor: 2.6,
          repetitions: 1,
          intervalDays: 1,
          lastReviewedAt: fixedNow.subtract(const Duration(days: 1)),
          nextReviewAt: fixedNow.subtract(const Duration(hours: 1)),
          learnedAt: fixedNow.subtract(const Duration(days: 2)),
        ),
      );
      await StudyDao.upsert(
        db,
        StudyWord(
          wordId: word1,
          bookId: 'cet4',
          word: 'absorb',
          status: AppConstants.statusReviewing,
          easeFactor: 2.6,
          repetitions: 1,
          intervalDays: 1,
          lastReviewedAt: fixedNow.subtract(const Duration(days: 1)),
          nextReviewAt: fixedNow.subtract(const Duration(hours: 2)),
          learnedAt: fixedNow.subtract(const Duration(days: 2)),
        ),
      );
    });
    var exited = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewPage(
          database: db,
          clock: () => fixedNow,
          onExit: () => exited += 1,
        ),
      ),
    );
    await flushAsync(tester);

    expect(find.byKey(const Key('review_page')), findsOneWidget);
    expect(find.text('待复习 2 个'), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('review_word_text'))).data,
      'absorb',
    );

    await tester.tap(find.byKey(const Key('review_grade_know')));
    await flushAsync(tester);

    expect(find.text('2 / 2'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('review_word_text'))).data,
      'abandon',
    );
    final logsAfterFirst = await tester.runAsync(() => db.query('review_log'));
    expect(logsAfterFirst!.length, 1);
    expect(logsAfterFirst.single['word_id'], word1);
    final events = await tester.runAsync(() => db.query('study_event'));
    expect(events!.length, 0);
    final firstRow = await tester.runAsync(() => StudyDao.getByWordId(db, word1));
    expect(firstRow!.status, AppConstants.statusReviewing);
    expect(firstRow.repetitions, 2);
    expect(firstRow.intervalDays, 6);

    await tester.tap(find.byKey(const Key('review_grade_fuzzy')));
    await flushAsync(tester);

    expect(find.text('本轮复习完成'), findsOneWidget);
    final logsAfterSecond =
        await tester.runAsync(() => db.query('review_log'));
    expect(logsAfterSecond!.length, 2);
    expect(logsAfterSecond.last['word_id'], word0);
    final eventsAfter = await tester.runAsync(() => db.query('study_event'));
    expect(eventsAfter!.length, 0);

    await tester.ensureVisible(find.byKey(const Key('review_done_button')));
    await tester.tap(find.byKey(const Key('review_done_button')));
    await flushAsync(tester);
    expect(exited, 1);
    final sessions = await tester.runAsync(() => db.query('study_session'));
    expect(sessions!.length, 1);
    expect(sessions.single['ended_at'], isNotNull);
  });

  testWidgets('ReviewPage 无到期词条时展示暂无待复习单词并可返回',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await seedBook('cet6', 'CET-6 高频词', <String>['ability']);
    });
    var exited = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewPage(
          database: db,
          clock: () => fixedNow,
          onExit: () => exited += 1,
        ),
      ),
    );
    await flushAsync(tester);

    expect(find.text('暂无待复习单词'), findsOneWidget);
    expect(find.byKey(const Key('review_word_text')), findsNothing);
    await tester.tap(find.byKey(const Key('review_empty_exit_button')));
    await flushAsync(tester);
    expect(exited, 1);
  });
}
