import 'package:bei_bei_word/data/database.dart';
import 'package:bei_bei_word/data/pref_dao.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  test('PrefDao 校验每日目标与词书切换', () async {
    final db = await openDatabase(
      inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(db.close);
    await createSchema(db);

    final ok = await PrefDao.setDailyGoal(db, 20);
    expect(ok.success, isTrue);
    expect(await PrefDao.getDailyGoal(db), 20);

    final low = await PrefDao.setDailyGoal(db, 3);
    expect(low.success, isFalse);
    expect(low.errorCode, 'E_INVALID_DAILY_GOAL');
    expect(await PrefDao.getDailyGoal(db), 20);

    final high = await PrefDao.setDailyGoal(db, 201);
    expect(high.success, isFalse);
    expect(high.errorCode, 'E_INVALID_DAILY_GOAL');
    expect(await PrefDao.getDailyGoal(db), 20);

    final bookOk = await PrefDao.setCurrentBook(db, 'cet4');
    expect(bookOk.success, isTrue);
    final bookBad = await PrefDao.setCurrentBook(db, 'cet99');
    expect(bookBad.success, isFalse);
    expect(bookBad.errorCode, 'E_BOOK_NOT_FOUND');
    expect(await PrefDao.getCurrentBook(db), 'cet4');
  });
}
