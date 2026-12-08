import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mi_librero/models/shelf.dart';
import 'package:mi_librero/data/database/app_database.dart';
import 'package:mi_librero/data/database/database_schema.dart';
import 'package:mi_librero/data/repositories/shelf_repository.dart';

void main() {
  late Database db;
  late ShelfRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    db = await AppDatabase.openAt(
      inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );

    repository = ShelfRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('ShelfRepository', () {
    test('Obtiene los libreros predeterminados', () async {
      final shelves = await repository.getAll();

      expect(shelves.length, 2);
      expect(shelves[0].name, 'Lo quiero');
      expect(shelves[1].name, 'Lo tengo');
      expect(shelves[0].type, ShelfType.wishlist);
      expect(shelves[1].type, ShelfType.owned);
    });

    test('Devuelve null si el librero no existe', () async {
      final shelf = await repository.getById(999);

      expect(shelf, isNull);
    });

    test('Crea un librero personalizado', () async {
      final shelf = await repository.createCustom('  Fantasía  ');

      expect(shelf.name, 'Fantasía');
      expect(shelf.type, ShelfType.custom);
      expect(shelf.isDefault, isFalse);

      final saved = await repository.getById(shelf.id);

      expect(saved, isNotNull);
      expect(saved?.name, 'Fantasía');
      expect(saved?.type, ShelfType.custom);

      final shelves = await repository.getAll();

      expect(shelves.length, 3);
    });

    test('Rechaza nombres vacíos', () async {
      await expectLater(repository.createCustom('   '), throwsArgumentError);

      await expectLater(repository.rename(1, ''), throwsArgumentError);
    });

    test('Renombra sin alterar el tipo del librero', () async {
      final original = await repository.getById(1);

      await repository.rename(1, 'Próximas compras');

      final updated = await repository.getById(1);

      expect(updated?.name, 'Próximas compras');
      expect(updated?.id, original?.id);
      expect(updated?.type, ShelfType.wishlist);
      expect(updated?.createdAt, original?.createdAt);
      expect(updated?.isDefault, isTrue);
    });

    test('Protege los libreros predeterminados', () async {
      for (final id in [1, 2]) {
        await expectLater(repository.deleteCustom(id), throwsStateError);
      }

      expect((await repository.getAll()).length, 2);
    });

    test('Elimina un librero personalizado vacío', () async {
      final shelf = await repository.createCustom('Literatura');

      await repository.deleteCustom(shelf.id);

      final deleted = await repository.getById(shelf.id);

      expect(deleted, isNull);

      expect((await repository.getAll()).length, 2);
    });

    test('Protege libreros que contienen libros', () async {
      final shelf = await repository.createCustom('Fantasía');

      await db.insert(DatabaseSchema.books, {
        'shelf_id': shelf.id,
        'title': 'El Hobbit',
        'author': 'J. R. R. Tolkien',
        'registered_at': DateTime.now().toUtc().toIso8601String(),
        'ownership_status': 'owned',
        'reading_status': 'pending',
      });

      await expectLater(repository.deleteCustom(shelf.id), throwsStateError);

      expect(await repository.getById(shelf.id), isNotNull);

      final books = await db.query(
        DatabaseSchema.books,
        where: 'shelf_id = ?',
        whereArgs: [shelf.id],
      );

      expect(books.length, 1);
    });

    test('Rechaza operaciones sobre libreros inexistentes', () async {
      await expectLater(
        repository.rename(999, 'Nuevo nombre'),
        throwsStateError,
      );

      await expectLater(repository.deleteCustom(999), throwsStateError);
    });
  });
}
