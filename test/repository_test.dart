import 'dart:io';

import 'package:beibei_words/data/app_database.dart';
import 'package:beibei_words/domain/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;
  Future<String> load(String key) => File(key).readAsString();

  test('bundled wordbooks seed once and survive repeated startup import',
      () async {
    final appDb = AppDatabase(
      factory: factory,
      databasePath: inMemoryDatabasePath,
      assetLoader: load,
    );
    await appDb.openAndSeed();
    final repo = WordRepository(appDb);
    final cet4 = await repo.wordsForBook('cet4');
    final cet6 = await repo.wordsForBook('cet6');
    expect(cet4.length, 79);
    expect(cet6.length, 82);
    expect(
        cet4.every((w) =>
            w.word.isNotEmpty &&
            w.definition.isNotEmpty &&
            w.example.isNotEmpty),
        isTrue);
    expect(await AppDatabase.seedWords(appDb.db, load), 0);
    expect((await repo.wordsForBook('cet4')).length, 79);
    expect((await repo.wordsForBook('cet6')).length, 82);
    await appDb.close();
  });

  test('invalid bundled data rejects the entire seed transaction', () async {
    final appDb = AppDatabase(
        factory: factory,
        databasePath: inMemoryDatabasePath,
        assetLoader: load);
    await appDb.openAndSeed();
    await appDb.db.delete('words');
    Future<String> broken(String key) async => key.contains('cet4')
        ? '[{"word":"ok","phonetic":"","definition":"好","example":"ok"},{"word":"bad","definition":""}]'
        : '[]';
    await expectLater(AppDatabase.seedWords(appDb.db, broken),
        throwsA(isA<WordValidationException>()));
    expect(
        Sqflite.firstIntValue(
            await appDb.db.rawQuery('SELECT COUNT(*) FROM words')),
        0);
    await appDb.close();
  });

  test(
      'learning, reviewing, scheduling, statistics and sign-in work end to end',
      () async {
    final appDb = AppDatabase(
        factory: factory,
        databasePath: inMemoryDatabasePath,
        assetLoader: load);
    await appDb.openAndSeed();
    final repo = WordRepository(appDb);
    final t0 = DateTime(2026, 1, 1, 10);
    final fresh = await repo.newWords('cet4', limit: 5);
    expect(fresh.length, 5);
    expect(await repo.dueWords('cet4', t0), isEmpty);
    final first = await repo.recordReview(
        wordId: fresh.first.id,
        quality: 4,
        durationMs: 4200,
        kind: 'learn',
        now: t0);
    expect(first.intervalDays, 1);
    expect(await repo.newWords('cet4', limit: 5),
        isNot(contains(predicate<Word>((w) => w.id == fresh.first.id))));
    expect((await repo.newWords('cet4', limit: 5)).length, 5);
    expect(await repo.dueWords('cet4', t0.add(const Duration(hours: 12))),
        isEmpty);
    final due = await repo.dueWords('cet4', t0.add(const Duration(days: 1)));
    expect(due.single.id, fresh.first.id);
    final second = await repo.recordReview(
        wordId: fresh.first.id,
        quality: 4,
        durationMs: 3800,
        kind: 'review',
        now: t0.add(const Duration(days: 1)));
    expect(second.repetitions, 2);
    expect(second.intervalDays, 6);
    final stats = await repo.stats();
    expect(stats.learnedWords, 1);
    expect(stats.totalReviews, 2);
    expect(stats.reviewCount, 1);
    expect(stats.totalDurationMs, 8000);
    final sign1 = await repo.signIn(t0);
    expect(sign1.alreadySigned, isFalse);
    expect(sign1.streak, 1);
    final repeat = await repo.signIn(t0.add(const Duration(hours: 1)));
    expect(repeat.alreadySigned, isTrue);
    expect(repeat.streak, 1);
    final sign2 = await repo.signIn(t0.add(const Duration(days: 1)));
    expect(sign2.alreadySigned, isFalse);
    expect(sign2.streak, 2);
    expect(await repo.currentStreak(t0.add(const Duration(days: 2))), 2);
    await repo.resetProgress();
    final reset = await repo.stats();
    expect(reset.learnedWords, 0);
    expect(reset.totalReviews, 0);
    expect((await repo.signIn(t0.add(const Duration(days: 1)))).alreadySigned,
        isTrue);
    await appDb.close();
  });

  test('local account is created once, password is salted and verified',
      () async {
    final appDb = AppDatabase(
        factory: factory,
        databasePath: inMemoryDatabasePath,
        assetLoader: load);
    await appDb.openAndSeed();
    final repo = WordRepository(appDb);
    final user =
        await repo.loginOrCreate(nickname: ' 小贝 ', password: 'word1234');
    expect(user.nickname, '小贝');
    expect(user.id, 1);
    final row = (await appDb.db.query('users')).single;
    expect(row['password_hash'], isNot('word1234'));
    expect((row['password_hash'] as String).length, 64);
    expect((row['salt'] as String).isNotEmpty, isTrue);
    expect(
        (await repo.loginOrCreate(nickname: '小贝', password: 'word1234')).id, 1);
    await expectLater(
      repo.loginOrCreate(nickname: '小贝', password: 'wrong'),
      throwsA(isA<AuthException>()),
    );
    await expectLater(repo.loginOrCreate(nickname: '小贝', password: '1'),
        throwsA(isA<AuthException>()));
    expect((await repo.currentUser())!.nickname, '小贝');
    await repo.saveSetting('selected_book', 'cet6');
    expect(await repo.setting('selected_book', 'cet4'), 'cet6');
    await appDb.close();
  });
}
