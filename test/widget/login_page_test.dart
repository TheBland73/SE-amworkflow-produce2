import 'package:bei_bei_word/data/dao/book_dao.dart';
import 'package:bei_bei_word/data/dao/pref_dao.dart';
import 'package:bei_bei_word/data/dao/word_dao.dart';
import 'package:bei_bei_word/data/database.dart';
import 'package:bei_bei_word/data/models/book.dart';
import 'package:bei_bei_word/data/models/word.dart';
import 'package:bei_bei_word/pages/login_page.dart';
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
    int maxRounds = 60,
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

  Future<void> pumpLogin(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(
          database: db,
          clock: () => fixedNow,
        ),
      ),
    );
    await tester.pump();
  }

  Finder submitButton() => find.byKey(const Key('login_submit_button'));

  FilledButton filledButtonOf(WidgetTester tester, Finder button) {
    return tester.widget<FilledButton>(
      find.descendant(of: button, matching: find.byType(FilledButton)),
    );
  }

  testWidgets('空昵称时登录按钮禁用，输入空白后提示昵称不能为空且不进入主界面',
      (WidgetTester tester) async {
    await pumpLogin(tester);

    expect(find.text('贝贝单词'), findsOneWidget);
    expect(submitButton(), findsOneWidget);
    expect(filledButtonOf(tester, submitButton()).onPressed, isNull);

    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();

    expect(find.text('昵称不能为空'), findsOneWidget);
    expect(filledButtonOf(tester, submitButton()).onPressed, isNull);
    expect(find.text('今日单词'), findsNothing);
  });

  testWidgets('昵称超过 20 字符提示过长且不写入偏好、不进入主界面',
      (WidgetTester tester) async {
    await pumpLogin(tester);

    await tester.enterText(find.byType(TextField), 'a' * 21);
    await tester.pump();
    expect(filledButtonOf(tester, submitButton()).onPressed, isNotNull);

    await tester.tap(submitButton());
    await tester.pump();

    expect(find.text('昵称长度不能超过 20 个字符'), findsOneWidget);
    expect(find.text('今日单词'), findsNothing);
    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);

    final stored = await tester.runAsync(() => PrefDao.getNickname(db));
    expect(stored, isEmpty);
  });

  testWidgets('选择头像并输入合法昵称后写入 user_pref 并进入主界面展示当日单词',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await BookDao.insertBook(
        db,
        const Book(
          bookId: 'cet4',
          bookName: 'CET-4 高频词',
          level: 'CET4',
          version: '2024.1',
          wordCount: 1,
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
    });
    await pumpLogin(tester);

    await tester.tap(find.byKey(const ValueKey<String>('avatar_3')));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '小贝');
    await tester.pump();

    await tester.tap(submitButton());
    await tester.pump();
    await pumpUntilFound(tester, find.text('今日单词'));
    await flushAsync(tester, rounds: 4);

    expect(find.text('你好，小贝'), findsOneWidget);
    expect(find.text('CET-4 高频词'), findsOneWidget);
    expect(find.text('abandon'), findsOneWidget);
    expect(find.text('əˈbændən'), findsOneWidget);
    expect(find.text('v. 放弃；抛弃'), findsOneWidget);
    expect(find.byKey(const Key('login_submit_button')), findsNothing);

    final stored = await tester.runAsync(() async {
      return <String>[
        await PrefDao.getNickname(db),
        await PrefDao.getAvatarId(db),
      ];
    });
    expect(stored, <String>['小贝', '3']);
  });
}
