import 'package:beibei_words/data/app_database.dart';
import 'package:beibei_words/domain/models.dart';
import 'package:beibei_words/state/app_state.dart';
import 'package:beibei_words/ui/pages/home_page.dart';
import 'package:beibei_words/ui/pages/login_page.dart';
import 'package:beibei_words/ui/theme/mac_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  AppState fixture() => AppState(WordRepository(AppDatabase()));

  testWidgets(
      'login screen exposes brand, local-account explanation and both inputs',
      (tester) async {
    await tester.pumpWidget(
        MaterialApp(theme: buildMacTheme(), home: LoginPage(state: fixture())));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('贝贝单词'), findsOneWidget);
    expect(find.text('登录你的学习空间'), findsOneWidget);
    expect(find.byKey(const Key('nicknameField')), findsOneWidget);
    expect(find.byKey(const Key('passwordField')), findsOneWidget);
    expect(find.byKey(const Key('loginButton')), findsOneWidget);
    expect(find.textContaining('本地账号'), findsOneWidget);
  });

  testWidgets(
      'home screen renders signed-in identity, daily word and both study entry points',
      (tester) async {
    final state = fixture()
      ..user = const AuthUser(id: 7, nickname: '小贝')
      ..dailyWord = const Word(
        id: 1,
        bookCode: 'cet4',
        word: 'accomplish',
        phonetic: '/əˈkʌmplɪʃ/',
        definition: 'v. 完成；实现',
        example: 'She accomplished her goal.',
      )
      ..stats = const StudyStats(
          learnedWords: 12,
          reviewCount: 7,
          totalReviews: 19,
          totalDurationMs: 754000)
      ..dueCount = 3
      ..streak = 4;
    await tester.pumpWidget(
        MaterialApp(theme: buildMacTheme(), home: HomePage(state: state)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('Hi，小贝'), findsOneWidget);
    expect(find.byKey(const Key('dailyWord')), findsOneWidget);
    expect(find.text('accomplish'), findsOneWidget);
    expect(find.byKey(const Key('learnButton')), findsOneWidget);
    expect(find.byKey(const Key('reviewButton')), findsOneWidget);
    expect(find.byKey(const Key('signInButton')), findsOneWidget);
    expect(find.text('12'), findsWidgets);
  });
}
