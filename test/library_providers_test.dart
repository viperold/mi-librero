import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mi_librero/data/database/app_database.dart';
import 'package:mi_librero/models/book.dart';
import 'package:mi_librero/models/shelf.dart';
import 'package:mi_librero/providers/database_provider.dart';
import 'package:mi_librero/providers/repository_providers.dart';
import 'package:mi_librero/providers/library_providers.dart';

void main() {
  late Database db;
  late ProviderContainer container;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    db = await AppDatabase.openAt(
      inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );

    container = ProviderContainer(
      overrides: [databaseProvider.overrideWith((ref) async => db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  group('Library providers', () {
    test('Obtiene los libreros desde SQLite', () async {
      final shelves = await container.read(shelvesProvider.future);

      expect(shelves.length, 2);
      expect(shelves[0].name, 'Lo quiero');
      expect(shelves[1].name, 'Lo tengo');
      expect(shelves[0].type, ShelfType.wishlist);
      expect(shelves[1].type, ShelfType.owned);
    });

    test('Consulta libros mediante los proveedores', () async {
      final repository = await container.read(bookRepositoryProvider.future);

      final book = await repository.create(
        shelfId: 2,
        title: 'El Hobbit',
        author: 'J. R. R. Tolkien',
        ownershipStatus: OwnershipStatus.owned,
      );

      final books = await container.read(booksProvider.future);

      expect(books.length, 1);
      expect(books.single.id, book.id);

      final shelfBooks = await container.read(booksByShelfProvider(2).future);

      expect(shelfBooks.single.title, 'El Hobbit');

      final wishlist = await container.read(booksByShelfProvider(1).future);

      expect(wishlist, isEmpty);

      final saved = await container.read(bookByIdProvider(book.id).future);

      expect(saved?.title, 'El Hobbit');
    });

    test('Consulta ejemplares de un libro', () async {
      final bookRepository = await container.read(
        bookRepositoryProvider.future,
      );

      final copyRepository = await container.read(
        bookCopyRepositoryProvider.future,
      );

      final book = await bookRepository.create(
        shelfId: 2,
        title: 'Dune',
        author: 'Frank Herbert',
        ownershipStatus: OwnershipStatus.owned,
      );

      await copyRepository.create(
        bookId: book.id,
        format: 'Tapa dura',
        pages: 500,
      );

      final copies = await container.read(copiesByBookProvider(book.id).future);

      expect(copies.length, 1);
      expect(copies.single.format, 'Tapa dura');
      expect(copies.single.pages, 500);
    });

    test('Actualiza datos al invalidar un proveedor', () async {
      final initial = await container.read(shelvesProvider.future);

      expect(initial.length, 2);

      final repository = await container.read(shelfRepositoryProvider.future);

      await repository.createCustom('Fantasía');

      container.invalidate(shelvesProvider);

      final updated = await container.read(shelvesProvider.future);

      expect(updated.length, 3);
      expect(updated.last.name, 'Fantasía');
    });
  });
}
