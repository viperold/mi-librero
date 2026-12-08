import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mi_librero/data/database/app_database.dart';
import 'package:mi_librero/data/database/database_schema.dart';

void main() {
  late Database db;

  Map<String, Object?> bookData({
    int shelfId = 2,
    String ownership = 'owned',
    String? readingStatus = 'pending',
    double? rating,
  }) {
    return {
      'shelf_id': shelfId,
      'title': 'El Hobbit',
      'author': 'J. R. R. Tolkien',
      'registered_at': DateTime.now().toUtc().toIso8601String(),
      'ownership_status': ownership,
      'reading_status': readingStatus,
      'rating': rating,
    };
  }

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    db = await AppDatabase.openAt(
      inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('Crea las tres tablas principales', () async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master "
      "WHERE type = 'table'",
    );

    final names = tables.map((table) => table['name']);

    expect(names, containsAll(['shelves', 'books', 'book_copies']));
  });

  test('Crea los dos libreros predeterminados', () async {
    final shelves = await db.query(DatabaseSchema.shelves, orderBy: 'id ASC');

    expect(shelves.length, 2);
    expect(shelves[0]['name'], 'Lo quiero');
    expect(shelves[0]['type'], 'wishlist');
    expect(shelves[1]['name'], 'Lo tengo');
    expect(shelves[1]['type'], 'owned');
  });

  test('Impide duplicar libreros predeterminados', () async {
    await expectLater(
      db.insert(DatabaseSchema.shelves, {
        'name': 'Otro librero',
        'type': 'wishlist',
        'created_at': DateTime.now().toUtc().toIso8601String(),
      }),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('Permite registrar un libro poseído', () async {
    final id = await db.insert(DatabaseSchema.books, bookData());

    final books = await db.query(
      DatabaseSchema.books,
      where: 'id = ?',
      whereArgs: [id],
    );

    expect(books.length, 1);
    expect(books.first['title'], 'El Hobbit');
    expect(books.first['reading_status'], 'pending');
  });

  test('Rechaza un librero inexistente', () async {
    await expectLater(
      db.insert(DatabaseSchema.books, bookData(shelfId: 999)),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('Rechaza una clasificación inválida', () async {
    for (final rating in [0.0, 11.0, 8.55]) {
      await expectLater(
        db.insert(DatabaseSchema.books, bookData(rating: rating)),
        throwsA(isA<DatabaseException>()),
      );
    }
  });

  test('Un libro deseado no puede estar leído', () async {
    await expectLater(
      db.insert(
        DatabaseSchema.books,
        bookData(shelfId: 1, ownership: 'wishlist', readingStatus: 'read'),
      ),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('Protege libreros que contienen libros', () async {
    await db.insert(DatabaseSchema.books, bookData());

    await expectLater(
      db.delete(DatabaseSchema.shelves, where: 'id = ?', whereArgs: [2]),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('Elimina ejemplares asociados al borrar un libro', () async {
    final bookId = await db.insert(DatabaseSchema.books, bookData());

    await db.insert(DatabaseSchema.bookCopies, {
      'book_id': bookId,
      'edition': 'Coleccionista',
      'format': 'Tapa dura',
      'pages': 300,
    });

    await db.delete(DatabaseSchema.books, where: 'id = ?', whereArgs: [bookId]);

    final copies = await db.query(
      DatabaseSchema.bookCopies,
      where: 'book_id = ?',
      whereArgs: [bookId],
    );

    expect(copies, isEmpty);
  });

  test('Conserva datos y no duplica libreros al reabrir', () async {
    final directory = await Directory.systemTemp.createTemp('mi_librero_test_');

    final path = p.join(directory.path, 'test.db');

    Database? fileDb;

    try {
      fileDb = await AppDatabase.openAt(path, factory: databaseFactoryFfi);

      await fileDb.insert(DatabaseSchema.books, bookData());

      await fileDb.close();
      fileDb = null;

      fileDb = await AppDatabase.openAt(path, factory: databaseFactoryFfi);

      final shelves = await fileDb.query(DatabaseSchema.shelves);

      final books = await fileDb.query(DatabaseSchema.books);

      expect(shelves.length, 2);
      expect(books.length, 1);
      expect(books.first['title'], 'El Hobbit');
    } finally {
      await fileDb?.close();
      await directory.delete(recursive: true);
    }
  });
}
