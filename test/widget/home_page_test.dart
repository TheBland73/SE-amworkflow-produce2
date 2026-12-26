import 'package:bei_bei_word/data/dao/book_dao.dart';
import 'package:bei_bei_word/data/dao/pref_dao.dart';
import 'package:bei_bei_word/data/dao/sign_dao.dart';
import 'package:bei_bei_word/data/dao/study_dao.dart';
import 'package:bei_bei_word/data/dao/word_dao.dart';
import 'package:bei_bei_word/data/database.dart';
import 'package:bei_bei_word/data/models/book.dart';
import 'package:bei_bei_word/data/models/study_word.dart';
import 'package:bei_bei_word/data/models/word.dart';
import 'package:bei_bei_word/pages/home_page.dart';
import 'package:bei_bei_word/widgets/flip_word_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;
  final DateTime fixedNow = DateTime(2026, 1, 5, 9);

  const Word abandon = Word(
    bookId: 'cet4',
    word: 'abandon',
    phonetic: 'əˈbændən',
    meaning: 'v. 放弃；抛弃',
    sentence: 'He abandoned the plan.',
  );
  const Word absorb = Word(
    bookId: 'cet4',
    word: 'absorb',
    phonetic: 'əbˈsɔːb',
    meaning: 'v. 吸收；使专注',
    sentence: 'Plants absorb sunlight.',
  );
  const Word ability = Word(
    bookId: 'cet6',
    word: 'ability',
    phonetic: 'əˈbɪləti',
    meaning: 'n. 能力；才能',
    sentence: 'She has great ability.',
  );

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

  Future<void> seedBook(
    String bookId,
    String bookName,
    List<Word> words,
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
    for (final Word word in words) {
      await WordDao.insertWord(db, word);
    }
  }

  /// 让 FakeAsync 下由 sqflite_common_ffi 后台 isolate 驱动的异步调用有机会完成。
  Future<void> flushAsync(WidgetTester tester, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
    }
    await tester.pumpAndSettle();
  }

  Future<void> pumpHome(
    WidgetTester tester, {
    DateTime? now,
    VoidCallback? onStudy,
    VoidCallback? onReview,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          database: db,
          clock: () => now ?? fixedNow,
          onStudy: onStudy,
          onReview: onReview,
        ),
      ),
    );
    await flushAsync(tester);
  }

  int dayOrdinal(DateTime now) =>
      DateTime.utc(now.year, now.month, now.day)
          .difference(DateTime.utc(1970, 1, 1))
          .inDays;

  testWidgets('主界面展示当天单词（英文、音标、释义），左下学习、右下复习',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await seedBook('cet4', 'CET-4 高频词', <Word>[abandon, absorb]);
      await PrefDao.setNickname(db, '小贝');
    });
    await pumpHome(tester);

    expect(find.text('今日单词'), findsOneWidget);
    expect(find.text('CET-4 高频词'), findsOneWidget);
    expect(find.text('你好，小贝'), findsOneWidget);

    final List<Word> candidates = <Word>[abandon, absorb];
    final Word expected = candidates[dayOrdinal(fixedNow) % candidates.length];
    expect(find.byKey(const Key('daily_word_text')), findsOneWidget);
    expect(find.text(expected.word), findsOneWidget);
    expect(find.text(expected.phonetic), findsOneWidget);
    expect(find.text(expected.meaning), findsOneWidget);

    final Finder study = find.byKey(const Key('home_study_button'));
    final Finder review = find.byKey(const Key('home_review_button'));
    expect(study, findsOneWidget);
    expect(review, findsOneWidget);
    expect(find.text('学习'), findsOneWidget);
    expect(find.text('复习'), findsOneWidget);

    final Offset studyCenter = tester.getCenter(study);
    final Offset reviewCenter = tester.getCenter(review);
    final Offset wordCenter =
        tester.getCenter(find.byKey(const Key('daily_word_text')));
    // 左下角：位于画面左半区且低于中部单词。
    expect(studyCenter.dx, lessThan(400));
    expect(studyCenter.dy, greaterThan(wordCenter.dy));
    expect(studyCenter.dy, greaterThan(300));
    // 右下角：位于画面右半区且低于中部单词，且在学习入口右侧。
    expect(reviewCenter.dx, greaterThan(400));
    expect(reviewCenter.dx, greaterThan(studyCenter.dx));
    expect(reviewCenter.dy, greaterThan(wordCenter.dy));
    expect(reviewCenter.dy, greaterThan(300));
  });

  testWidgets('签到按钮写入签到记录并刷新连续天数；同日重复签到不新增记录',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await seedBook('cet4', 'CET-4 高频词', <Word>[abandon]);
      // 历史签到：1/1、1/2、1/3，今日 1/5 断档（缺少 1/4）。
      await SignDao.signToday(db, DateTime(2026, 1, 1, 8));
      await SignDao.signToday(db, DateTime(2026, 1, 2, 8));
      await SignDao.signToday(db, DateTime(2026, 1, 3, 8));
    });
    await pumpHome(tester);

    expect(find.text('已连续签到 0 天 · 最长 3 天'), findsOneWidget);
    expect(find.text('签到'), findsOneWidget);

    await tester.tap(find.byKey(const Key('home_sign_in_button')));
    await flushAsync(tester, rounds: 10);

    expect(find.text('已连续签到 1 天 · 最长 3 天'), findsOneWidget);
    expect(find.text('今日已签到'), findsOneWidget);
    expect(find.text('签到成功，已连续签到 1 天'), findsOneWidget);
    expect(await tester.runAsync(() => SignDao.countAll(db)), 4);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('签到成功，已连续签到 1 天'), findsNothing);

    await tester.tap(find.byKey(const Key('home_sign_in_button')));
    await flushAsync(tester, rounds: 10);

    expect(find.text('已连续签到 1 天 · 最长 3 天'), findsOneWidget);
    expect(find.text('今日已签到，已连续签到 1 天'), findsOneWidget);
    expect(await tester.runAsync(() => SignDao.countAll(db)), 4);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('今日已签到状态：展示连续天数与今日已签到，加载不写入新记录',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await seedBook('cet4', 'CET-4 高频词', <Word>[abandon]);
      await SignDao.signToday(db, DateTime(2026, 1, 4, 8));
      await SignDao.signToday(db, DateTime(2026, 1, 5, 8));
    });
    await pumpHome(tester);

    expect(find.text('已连续签到 2 天 · 最长 2 天'), findsOneWidget);
    expect(find.text('今日已签到'), findsOneWidget);
    expect(await tester.runAsync(() => SignDao.countAll(db)), 2);
  });

  testWidgets('学习与复习入口：注入回调时分别触发，未注入时给出占位提示',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await seedBook('cet4', 'CET-4 高频词', <Word>[abandon]);
    });
    var studyTaps = 0;
    var reviewTaps = 0;
    await pumpHome(
      tester,
      onStudy: () => studyTaps += 1,
      onReview: () => reviewTaps += 1,
    );

    await tester.tap(find.byKey(const Key('home_study_button')));
    await tester.pump();
    expect(studyTaps, 1);
    expect(reviewTaps, 0);

    await tester.tap(find.byKey(const Key('home_review_button')));
    await tester.pump();
    expect(studyTaps, 1);
    expect(reviewTaps, 1);

    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          key: const ValueKey<String>('home_without_callbacks'),
          database: db,
          clock: () => fixedNow,
        ),
      ),
    );
    await flushAsync(tester);

    await tester.tap(find.byKey(const Key('home_study_button')));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('学习入口已就绪，学习流程将在后续接入'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('home_review_button')));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('复习入口已就绪，复习流程将在后续接入'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('所有单词均 MASTERED：回退当日最近已学词条，无当日已学则展示「今日词库已学完」',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await seedBook('cet4', 'CET-4 高频词', <Word>[abandon, absorb]);
      final List<Word> words = await WordDao.getWordsByBook(db, 'cet4');
      await StudyDao.upsert(
        db,
        StudyWord(
          wordId: words[0].id!,
          bookId: 'cet4',
          word: words[0].word,
          status: StudyStatus.mastered,
          repetitions: 5,
          intervalDays: 60,
          learnedAt: DateTime(2026, 1, 5, 8, 30),
        ),
      );
      await StudyDao.upsert(
        db,
        StudyWord(
          wordId: words[1].id!,
          bookId: 'cet4',
          word: words[1].word,
          status: StudyStatus.mastered,
          repetitions: 5,
          intervalDays: 60,
          learnedAt: DateTime(2026, 1, 4, 20),
        ),
      );
    });
    await pumpHome(tester);

    expect(find.byKey(const Key('daily_word_text')), findsOneWidget);
    expect(find.text('abandon'), findsOneWidget);
    expect(find.byKey(const Key('daily_word_placeholder')), findsNothing);

    // 所有已学词条的最近学习时间都落在昨天，并清除当日缓存后重建页面。
    await tester.runAsync(() async {
      await db.update(
        'study_word',
        <String, Object?>{
          'learned_at': DateTime(2026, 1, 4, 9).millisecondsSinceEpoch,
        },
      );
      await db.delete(
        'app_meta',
        where: 'key IN (?, ?)',
        whereArgs: <Object?>['last_daily_word_date', 'last_daily_word_id'],
      );
    });
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          key: const ValueKey<String>('home_all_mastered_no_today'),
          database: db,
          clock: () => fixedNow,
        ),
      ),
    );
    await flushAsync(tester);

    expect(find.byKey(const Key('daily_word_placeholder')), findsOneWidget);
    expect(find.text('今日词库已学完'), findsOneWidget);
    expect(find.byKey(const Key('daily_word_text')), findsNothing);
  });

  testWidgets('切换词书后按新词书展示当日单词，并遵循音标显示偏好',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await seedBook('cet4', 'CET-4 高频词', <Word>[abandon]);
      await seedBook('cet6', 'CET-6 高频词', <Word>[ability]);
    });
    await pumpHome(tester);

    expect(find.text('CET-4 高频词'), findsOneWidget);
    expect(find.text('abandon'), findsOneWidget);
    expect(find.byKey(const Key('daily_word_phonetic')), findsOneWidget);

    await tester.runAsync(() async {
      await PrefDao.setCurrentBook(db, 'cet6');
      await PrefDao.setShowPhonetic(db, enabled: false);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          key: const ValueKey<String>('home_cet6'),
          database: db,
          clock: () => fixedNow,
        ),
      ),
    );
    await flushAsync(tester);

    expect(find.text('CET-6 高频词'), findsOneWidget);
    expect(find.text('ability'), findsOneWidget);
    expect(find.text('n. 能力；才能'), findsOneWidget);
    expect(find.byKey(const Key('daily_word_phonetic')), findsNothing);
    expect(find.text('əˈbɪləti'), findsNothing);
  });

  testWidgets('可翻转单词卡片默认展示正面，点击翻到背面并可翻回正面',
      (WidgetTester tester) async {
    bool? lastFlipped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FlipWordCard(
            front: const Text('front-side'),
            back: const Text('back-side'),
            onFlip: (bool flipped) {
              lastFlipped = flipped;
            },
          ),
        ),
      ),
    );

    expect(find.text('front-side'), findsOneWidget);
    expect(find.text('back-side'), findsNothing);

    await tester.tap(find.byType(FlipWordCard));
    await tester.pumpAndSettle();
    expect(find.text('back-side'), findsOneWidget);
    expect(find.text('front-side'), findsNothing);
    expect(lastFlipped, isTrue);

    await tester.tap(find.byType(FlipWordCard));
    await tester.pumpAndSettle();
    expect(find.text('front-side'), findsOneWidget);
    expect(find.text('back-side'), findsNothing);
    expect(lastFlipped, isFalse);
  });
}
