import 'dart:convert';
import 'dart:io';

import 'package:bei_bei_word/data/database.dart';
import 'package:bei_bei_word/data/seed_importer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  test('首次导入两本词书，二次导入幂等', () async {
    final cet4 =
        jsonDecode(File('assets/books/cet4_high_freq.json').readAsStringSync())
            as Map<String, dynamic>;
    final cet6 =
        jsonDecode(File('assets/books/cet6_high_freq.json').readAsStringSync())
            as Map<String, dynamic>;
    final n4 = (cet4['words'] as List<dynamic>).length;
    final n6 = (cet6['words'] as List<dynamic>).length;
    expect(n4, greaterThan(0));
    expect(n6, greaterThan(0));

    final db = await openDatabase(
      inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(db.close);

    final first = await SeedImporter.importAll(db);
    expect(first.success, isTrue);
    expect(first.errorCode, isNull);
    expect(first.booksImported, 2);
    expect(first.wordsImported, n4 + n6);
    expect(first.cet4Count, n4);
    expect(first.cet6Count, n6);

    final wordRows = await db.query('word');
    expect(wordRows.length, n4 + n6);

    final second = await SeedImporter.importAll(db);
    expect(second.success, isTrue);
    expect(second.booksImported, 0);
    expect(second.wordsImported, 0);
    final wordRowsAfter = await db.query('word');
    expect(wordRowsAfter.length, n4 + n6);
  });

  test('createSchema 幂等且默认 seed_imported 为 0', () async {
    final db = await openDatabase(
      inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(db.close);
    await createSchema(db);
    await createSchema(db);
    final rows = await db.query(
      'app_meta',
      where: 'key = ?',
      whereArgs: const <Object?>['seed_imported'],
    );
    expect(rows.single['value'], '0');
  });
}
