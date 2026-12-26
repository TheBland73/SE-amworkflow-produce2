import 'package:bei_bei_word/data/dao/book_dao.dart';
import 'package:bei_bei_word/data/dao/pref_dao.dart';
import 'package:bei_bei_word/data/dao/session_dao.dart';
import 'package:bei_bei_word/data/dao/stats_dao.dart';
import 'package:bei_bei_word/data/dao/word_dao.dart';
import 'package:bei_bei_word/data/database.dart';
import 'package:bei_bei_word/data/models/book.dart';
import 'package:bei_bei_word/data/models/word.dart';
import 'package:bei_bei_word/pages/login_page.dart';
import 'package:bei_bei_word/services/app_bootstrap.dart';
import 'package:bei_bei_word/services/seed_importer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// 真实接线集成测试：启动门控 → 登录 → 主界面 → 学习 / 复习 / 设置。
void main() {
  final DateTime fixedNow = DateTime(2026, 1, 5, 9);
  late Database db;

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

  Future<void> flushAsync(WidgetTester tester, {int rounds = 10}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
    }
    await tester.pumpAndSettle();
  }

  Future<void> pumpUntilFound(
    WidgetTester tester,
    Finder finder, {
    int maxRounds = 80,
  }) async {
    for (var i = 0; i < maxRounds; i++) {
      await tester.pump();
      if (finder.evaluate().isNotEmpty) {
        return;
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
    }
    await tester.pumpAndSettle();
  }

  test('AppBootstrap 执行门控：清理悬挂会话、首次导入两本词书并进入 READY', () async {
    final DateTime started = fixedNow.subtract(const Duration(hours: 3));
    await SessionDao.startSession(db, started);
    final AppBootstrap bootstrap = AppBootstrap(
      database: db,
      clock: () => fixedNow,
    );

    expect(bootstrap.state.value, GateState.idle);
    await bootstrap.run();

    expect(bootstrap.state.value, GateState.ready);
    expect(bootstrap.isReady, isTrue);
    expect(bootstrap.database, db);

    // 超过 2 小时的悬挂会话被补写为 started_at + 2 小时。
    final sessions = await db.query('study_session');
    expect(sessions.single['ended_at'], isNotNull);
    final stats = await StatsDao.querySummary(db);
    expect(stats.totalStudyDurationSec, 7200);

    final repeat = await SeedImporter.importAll(db);
    expect(repeat.success, isTrue);
    expect(repeat.booksImported, 0);
    expect(repeat.cet4Count, 2100);
    expect(repeat.cet6Count, 2050);
    expect(await WordDao.countByBook(db, 'cet4'), 2100);
    expect(await WordDao.countByBook(db, 'cet6'), 2050);
    expect(bootstrap.state.value, GateState.ready);
  });

  testWidgets('登录页等待门控 READY 后进入主界面，并可真实进入学习/复习/设置页',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await BookDao.insertBook(
        db,
        const Book(
          bookId: 'cet4',
          bookName: 'CET-4 高频词',
          level: 'CET4',
          version: '2024.1',
          wordCount: 2,
        ),
      );
      await WordDao.insertWord(
        db,
        const Word(
          bookId: 'cet4',
          word: 'abandon',
          phonetic: 'əˈbændən',
          meaning: 'v. 放弃；抛弃',
          sentence: 'He abandoned the plan.',
        ),
      );
      await WordDao.insertWord(
        db,
        const Word(
          bookId: 'cet4',
          word: 'absorb',
          phonetic: 'əbˈsɔːb',
          meaning: 'v. 吸收；使专注',
          sentence: 'Plants absorb sunlight.',
        ),
      );
      await PrefDao.setSeedImported(db, imported: true);
    });

    final AppBootstrap bootstrap = AppBootstrap(
      database: db,
      clock: () => fixedNow,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(
          database: db,
          clock: () => fixedNow,
          bootstrap: bootstrap,
        ),
      ),
    );
    await flushAsync(tester);
    expect(bootstrap.state.value, GateState.ready);

    await tester.enterText(find.byType(TextField), '小贝');
    await tester.pump();
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await pumpUntilFound(tester, find.text('今日单词'));
    await flushAsync(tester, rounds: 6);

    expect(find.text('你好，小贝'), findsOneWidget);
    expect(find.byKey(const Key('home_settings_button')), findsOneWidget);

    // 学习入口 → 学习页作答并退出。
    await tester.tap(find.byKey(const Key('home_study_button')));
    await pumpUntilFound(tester, find.byKey(const Key('study_page')));
    await flushAsync(tester, rounds: 6);
    expect(find.byKey(const Key('study_word_text')), findsOneWidget);
    expect(find.text('abandon'), findsOneWidget);

    await tester.tap(find.byKey(const Key('study_grade_know')));
    await flushAsync(tester, rounds: 8);
    expect(await tester.runAsync(() => StatsDao.querySummary(db)),
        isA<StatsSummary>());
    final statsAfterStudy =
        await tester.runAsync(() => StatsDao.querySummary(db));
    expect(statsAfterStudy!.totalStudyWordCount, 1);

    await tester.tap(find.byKey(const Key('study_exit_button')));
    await pumpUntilFound(tester, find.byKey(const Key('home_study_button')));
    await flushAsync(tester, rounds: 8);

    // 复习入口 → 复习页（刚答对 1 天的词未到期，队列为空）并退出。
    final sessionsAfterStudy =
        await tester.runAsync(() => db.query('study_session'));
    expect(
      sessionsAfterStudy!.every((row) => row['ended_at'] != null),
      isTrue,
    );

    await tester.tap(find.byKey(const Key('home_review_button')));
    await pumpUntilFound(tester, find.byKey(const Key('review_page')));
    await flushAsync(tester, rounds: 6);
    expect(find.byKey(const Key('review_page')), findsOneWidget);
    await tester.tap(find.byKey(const Key('review_exit_button')));
    await pumpUntilFound(tester, find.byKey(const Key('home_review_button')));
    await flushAsync(tester, rounds: 6);

    // 设置入口 → 设置页并返回。
    await tester.tap(find.byKey(const Key('home_settings_button')));
    await pumpUntilFound(tester, find.byKey(const Key('settings_page')));
    await flushAsync(tester, rounds: 6);
    expect(find.byKey(const Key('settings_title')), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings_back_button')));
    await pumpUntilFound(tester, find.byKey(const Key('home_settings_button')));
    await flushAsync(tester, rounds: 6);

    expect(find.text('今日单词'), findsOneWidget);
  });
}
