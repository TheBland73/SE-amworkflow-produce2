import 'package:bei_bei_word/core/app_error.dart';
import 'package:bei_bei_word/core/constants.dart';
import 'package:bei_bei_word/data/dao/book_dao.dart';
import 'package:bei_bei_word/data/dao/pref_dao.dart';
import 'package:bei_bei_word/data/dao/word_dao.dart';
import 'package:bei_bei_word/data/database.dart';
import 'package:bei_bei_word/data/models/book.dart';
import 'package:bei_bei_word/data/models/word.dart';
import 'package:bei_bei_word/pages/settings_page.dart';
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

  Future<void> seedBooks() async {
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
    await BookDao.insertBook(
      db,
      const Book(
        bookId: 'cet6',
        bookName: 'CET-6 高频词',
        level: 'CET6',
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
    await WordDao.insertWord(
      db,
      const Word(
        bookId: 'cet6',
        word: 'ability',
        phonetic: 'əˈbɪləti',
        meaning: 'n. 能力；才能',
        sentence: 'She has great ability.',
      ),
    );
  }

  Future<void> seedStats() async {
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

  Future<void> pumpSettings(
    WidgetTester tester, {
    List<String> availableBookIds = AppConstants.bookIds,
    VoidCallback? onExit,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsPage(
          database: db,
          clock: () => fixedNow,
          availableBookIds: availableBookIds,
          onExit: onExit,
        ),
      ),
    );
    await flushAsync(tester);
  }

  Finder goalField() => find.descendant(
        of: find.byKey(const Key('settings_daily_goal_field')),
        matching: find.byType(TextField),
      );

  Finder nicknameField() => find.descendant(
        of: find.byKey(const Key('settings_nickname_field')),
        matching: find.byType(TextField),
      );

  Future<void> tapKey(WidgetTester tester, Key key) async {
    final Finder finder = find.byKey(key);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await flushAsync(tester);
  }

  test('TC-06 错误码语义直查：每日目标越界返回 E_INVALID_DAILY_GOAL，词书不存在返回 E_BOOK_NOT_FOUND',
      () async {
    final AppResult initial = await PrefDao.setDailyGoal(db, 20);
    expect(initial.success, isTrue);
    expect(await PrefDao.getDailyGoal(db), 20);

    final AppResult low = await PrefDao.setDailyGoal(db, 3);
    expect(low.success, isFalse);
    expect(low.errorCode, 'E_INVALID_DAILY_GOAL');
    expect(await PrefDao.getDailyGoal(db), 20);

    final AppResult high = await PrefDao.setDailyGoal(db, 201);
    expect(high.success, isFalse);
    expect(high.errorCode, 'E_INVALID_DAILY_GOAL');
    expect(await PrefDao.getDailyGoal(db), 20);

    await PrefDao.setCurrentBook(db, 'cet4');
    final AppResult badBook = await PrefDao.setCurrentBook(db, 'cet99');
    expect(badBook.success, isFalse);
    expect(badBook.errorCode, 'E_BOOK_NOT_FOUND');
    expect(await PrefDao.getCurrentBook(db), 'cet4');
  });

  testWidgets('设置页加载持久化设置并展示统计面板数据',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await seedBooks();
      await seedStats();
      await PrefDao.setCurrentBook(db, 'cet4');
      await PrefDao.setDailyGoal(db, 30);
      await PrefDao.setNickname(db, '小贝');
      await PrefDao.setAvatarId(db, '2');
      await PrefDao.setShowPhonetic(db, enabled: false);
      await PrefDao.setDarkMode(db, enabled: true);
    });
    await pumpSettings(tester);

    expect(find.byKey(const Key('settings_page')), findsOneWidget);
    expect(find.text('当前词书：CET-4 高频词'), findsOneWidget);
    expect(find.text('范围 5~200，当前 30'), findsOneWidget);
    expect(find.text('当前昵称：小贝'), findsOneWidget);
    expect(
      tester.widget<TextField>(goalField()).controller!.text,
      '30',
    );
    expect(
      tester.widget<TextField>(nicknameField()).controller!.text,
      '小贝',
    );
    expect(
      tester
          .widget<SwitchListTile>(
            find.byKey(const Key('settings_show_phonetic_switch')),
          )
          .value,
      isFalse,
    );
    expect(
      tester
          .widget<SwitchListTile>(
            find.byKey(const Key('settings_dark_mode_switch')),
          )
          .value,
      isTrue,
    );

    // 统计面板经服务层渲染与 TC-04 一致的四项口径。
    String valueOf(String key) =>
        tester.widget<Text>(find.byKey(Key(key))).data!;
    expect(valueOf('stats_learned_count'), '2');
    expect(valueOf('stats_reviewed_count'), '1');
    expect(valueOf('stats_total_study_count'), '2');
    expect(valueOf('stats_total_duration'), '600 秒');
  });

  testWidgets('每日目标 3 与 201 越界被拒：不落库、恢复原值并提示错误',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await seedBooks();
      await PrefDao.setDailyGoal(db, 20);
    });
    await pumpSettings(tester);

    await tester.enterText(goalField(), '3');
    await tapKey(tester, const Key('settings_daily_goal_save_button'));

    expect(find.text('每日学习目标需在 5~200 之间'), findsOneWidget);
    expect(await tester.runAsync(() => PrefDao.getDailyGoal(db)), 20);
    expect(tester.widget<TextField>(goalField()).controller!.text, '20');
    expect(find.text('范围 5~200，当前 20'), findsOneWidget);

    await tester.enterText(goalField(), '201');
    await tapKey(tester, const Key('settings_daily_goal_save_button'));

    expect(find.text('每日学习目标需在 5~200 之间'), findsOneWidget);
    expect(await tester.runAsync(() => PrefDao.getDailyGoal(db)), 20);
    expect(tester.widget<TextField>(goalField()).controller!.text, '20');
    expect(find.text('范围 5~200，当前 20'), findsOneWidget);

    // 回到合法值 20 可保存成功。
    await tester.enterText(goalField(), '20');
    await tapKey(tester, const Key('settings_daily_goal_save_button'));
    expect(find.text('每日学习目标已保存'), findsOneWidget);
    expect(await tester.runAsync(() => PrefDao.getDailyGoal(db)), 20);
  });

  testWidgets('非数字每日目标被拒并恢复原值',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await seedBooks();
      await PrefDao.setDailyGoal(db, 20);
    });
    await pumpSettings(tester);

    await tester.enterText(goalField(), 'abc');
    await tapKey(tester, const Key('settings_daily_goal_save_button'));

    expect(find.text('每日学习目标需为整数（5~200）'), findsOneWidget);
    expect(await tester.runAsync(() => PrefDao.getDailyGoal(db)), 20);
    expect(tester.widget<TextField>(goalField()).controller!.text, '20');
  });

  testWidgets('合法每日目标保存成功并落库，边界值 5 与 200 可保存',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await seedBooks();
      await PrefDao.setDailyGoal(db, 20);
    });
    await pumpSettings(tester);

    await tester.enterText(goalField(), '35');
    await tapKey(tester, const Key('settings_daily_goal_save_button'));
    expect(find.text('每日学习目标已保存'), findsOneWidget);
    expect(find.text('范围 5~200，当前 35'), findsOneWidget);
    expect(await tester.runAsync(() => PrefDao.getDailyGoal(db)), 35);

    await tester.enterText(goalField(), '5');
    await tapKey(tester, const Key('settings_daily_goal_save_button'));
    expect(await tester.runAsync(() => PrefDao.getDailyGoal(db)), 5);
    expect(find.text('范围 5~200，当前 5'), findsOneWidget);

    await tester.enterText(goalField(), '200');
    await tapKey(tester, const Key('settings_daily_goal_save_button'));
    expect(await tester.runAsync(() => PrefDao.getDailyGoal(db)), 200);
    expect(find.text('范围 5~200，当前 200'), findsOneWidget);
  });

  testWidgets('词书切换成功：写入 current_book 并更新显示文本',
      (WidgetTester tester) async {
    await tester.runAsync(seedBooks);
    await pumpSettings(tester);

    expect(find.text('当前词书：CET-4 高频词'), findsOneWidget);
    await tapKey(tester, const ValueKey<String>('settings_book_cet6'));

    expect(await tester.runAsync(() => PrefDao.getCurrentBook(db)), 'cet6');
    expect(find.text('当前词书：CET-6 高频词'), findsOneWidget);
    expect(find.text('已切换到 CET-6 高频词'), findsOneWidget);
  });

  testWidgets('词书切换失败（cet99）：回滚原词书、不落库并提示，随后仍可切 cet6',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await seedBooks();
      await PrefDao.setCurrentBook(db, 'cet4');
    });
    await pumpSettings(
      tester,
      availableBookIds: <String>['cet4', 'cet99', 'cet6'],
    );

    await tapKey(tester, const ValueKey<String>('settings_book_cet99'));

    expect(find.byKey(const Key('settings_book_error')), findsOneWidget);
    expect(find.text('词书不存在：cet99'), findsOneWidget);
    expect(find.text('当前词书：CET-4 高频词'), findsOneWidget);
    expect(await tester.runAsync(() => PrefDao.getCurrentBook(db)), 'cet4');

    await tapKey(tester, const ValueKey<String>('settings_book_cet6'));

    expect(await tester.runAsync(() => PrefDao.getCurrentBook(db)), 'cet6');
    expect(find.text('当前词书：CET-6 高频词'), findsOneWidget);
    expect(find.byKey(const Key('settings_book_error')), findsNothing);
  });

  testWidgets('昵称与头像保存：空白昵称被拒并提示，合法昵称与头像落库',
      (WidgetTester tester) async {
    await tester.runAsync(seedBooks);
    await pumpSettings(tester);

    expect(find.text('当前昵称：未设置'), findsOneWidget);

    await tester.enterText(nicknameField(), '   ');
    await tapKey(tester, const Key('settings_nickname_save_button'));
    expect(find.text('昵称不能为空'), findsOneWidget);
    expect(await tester.runAsync(() => PrefDao.getNickname(db)), '');

    await tester.enterText(nicknameField(), '贝贝');
    await tapKey(tester, const Key('settings_nickname_save_button'));
    expect(find.text('昵称已保存'), findsOneWidget);
    expect(find.text('当前昵称：贝贝'), findsOneWidget);
    expect(await tester.runAsync(() => PrefDao.getNickname(db)), '贝贝');

    await tapKey(tester, const ValueKey<String>('settings_avatar_3'));
    expect(find.text('头像已更新'), findsOneWidget);
    expect(await tester.runAsync(() => PrefDao.getAvatarId(db)), '3');
  });

  testWidgets('偏好开关持久化：显示音标与深色模式',
      (WidgetTester tester) async {
    await tester.runAsync(seedBooks);
    await pumpSettings(tester);

    expect(await tester.runAsync(() => PrefDao.getShowPhonetic(db)), isTrue);
    expect(await tester.runAsync(() => PrefDao.getDarkMode(db)), isFalse);

    await tapKey(tester, const Key('settings_show_phonetic_switch'));
    expect(await tester.runAsync(() => PrefDao.getShowPhonetic(db)), isFalse);
    expect(find.text('已关闭音标显示'), findsOneWidget);

    await tapKey(tester, const Key('settings_dark_mode_switch'));
    expect(await tester.runAsync(() => PrefDao.getDarkMode(db)), isTrue);
    expect(find.text('已开启深色模式'), findsOneWidget);

    await tapKey(tester, const Key('settings_show_phonetic_switch'));
    expect(await tester.runAsync(() => PrefDao.getShowPhonetic(db)), isTrue);
    expect(find.text('已开启音标显示'), findsOneWidget);

    await tapKey(tester, const Key('settings_dark_mode_switch'));
    expect(await tester.runAsync(() => PrefDao.getDarkMode(db)), isFalse);
    expect(find.text('已关闭深色模式'), findsOneWidget);
  });

  testWidgets('返回按钮触发 onExit 回调', (WidgetTester tester) async {
    await tester.runAsync(seedBooks);
    var exited = 0;
    await pumpSettings(tester, onExit: () => exited += 1);

    await tapKey(tester, const Key('settings_back_button'));
    expect(exited, 1);
  });
}
