import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mi_librero/models/book.dart';
import 'package:mi_librero/data/database/app_database.dart';
import 'package:mi_librero/data/repositories/book_repository.dart';
import 'package:mi_librero/data/repositories/book_copy_repository.dart';

void main() {
  late Database db;
  late BookRepository bookRepository;
  late BookCopyRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    db = await AppDatabase.openAt(
      inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );

    bookRepository = BookRepository(db);
    repository = BookCopyRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<Book> createOwnedBook() {
    return bookRepository.create(
      shelfId: 2,
      title: 'El Hobbit',
      author: 'J. R. R. Tolkien',
      ownershipStatus: OwnershipStatus.owned,
    );
  }

  Future<Book> createWishlistBook() {
    return bookRepository.create(
      shelfId: 1,
      title: 'Dune',
      author: 'Frank Herbert',
      ownershipStatus: OwnershipStatus.wishlist,
    );
  }

  group('BookCopyRepository', () {
    test('Crea un ejemplar con todos sus datos', () async {
      final book = await createOwnedBook();
      final acquiredAt = DateTime.utc(2026, 12, 8);

      final copy = await repository.create(
        bookId: book.id,
        isbn: '9780007458424',
        publisher: 'Editorial de prueba',
        edition: 'Ilustrada',
        format: 'Tapa dura',
        pages: 320,
        coverPath: 'covers/hobbit.jpg',
        acquiredAt: acquiredAt,
        notes: 'Ejemplar de prueba.',
      );

      expect(copy.id, greaterThan(0));
      expect(copy.bookId, book.id);
      expect(copy.isbn, '9780007458424');
      expect(copy.publisher, 'Editorial de prueba');
      expect(copy.edition, 'Ilustrada');
      expect(copy.format, 'Tapa dura');
      expect(copy.pages, 320);
      expect(copy.coverPath, 'covers/hobbit.jpg');
      expect(copy.acquiredAt, acquiredAt);
      expect(copy.notes, 'Ejemplar de prueba.');
    });

    test('Admite múltiples ejemplares de un libro', () async {
      final book = await createOwnedBook();
      final otherBook = await createWishlistBook();

      final first = await repository.create(
        bookId: book.id,
        format: 'Tapa dura',
      );

      final second = await repository.create(
        bookId: book.id,
        format: 'Tapa blanda',
      );

      await repository.create(bookId: otherBook.id, format: 'Bolsillo');

      final copies = await repository.getByBook(book.id);

      expect(first.id, isNot(second.id));
      expect(copies.length, 2);
      expect((await repository.getAll()).length, 3);

      final saved = await repository.getById(first.id);

      expect(saved?.format, 'Tapa dura');
      expect(await repository.getById(999), isNull);
    });

    test('Limpia los textos opcionales', () async {
      final book = await createOwnedBook();

      final copy = await repository.create(
        bookId: book.id,
        publisher: '  Minotauro  ',
        edition: '   ',
        notes: '',
      );

      expect(copy.publisher, 'Minotauro');
      expect(copy.edition, isNull);
      expect(copy.notes, isNull);
    });

    test('Rechaza libros inexistentes', () async {
      await expectLater(
        repository.create(bookId: 999, publisher: 'Editorial'),
        throwsStateError,
      );

      expect(await repository.getAll(), isEmpty);
    });

    test('Permite información de ediciones deseadas', () async {
      final book = await createWishlistBook();

      final copy = await repository.create(
        bookId: book.id,
        publisher: 'Editorial de prueba',
        edition: 'Especial',
        format: 'Tapa dura',
        pages: 500,
      );

      expect(copy.bookId, book.id);
      expect(copy.edition, 'Especial');
      expect(copy.pages, 500);
      expect(copy.isbn, isNull);
      expect(copy.acquiredAt, isNull);
    });

    test('Rechaza ISBN y adquisición en libros deseados', () async {
      final book = await createWishlistBook();

      await expectLater(
        repository.create(bookId: book.id, isbn: '9780007458424'),
        throwsStateError,
      );

      await expectLater(
        repository.create(
          bookId: book.id,
          acquiredAt: DateTime.utc(2026, 12, 8),
        ),
        throwsStateError,
      );

      expect(await repository.getByBook(book.id), isEmpty);
    });

    test('Rechaza cantidades de páginas inválidas', () async {
      final book = await createOwnedBook();

      for (final pages in [0, -10]) {
        await expectLater(
          repository.create(bookId: book.id, pages: pages),
          throwsArgumentError,
        );
      }

      final copy = await repository.create(bookId: book.id, pages: 300);

      await expectLater(
        repository.update(id: copy.id, pages: 0),
        throwsArgumentError,
      );

      final saved = await repository.getById(copy.id);

      expect(saved?.pages, 300);
    });

    test('Actualiza un ejemplar conservando su identidad', () async {
      final book = await createOwnedBook();

      final copy = await repository.create(
        bookId: book.id,
        publisher: 'Editorial original',
        pages: 300,
        notes: 'Nota anterior',
      );

      final updated = await repository.update(
        id: copy.id,
        publisher: 'Nueva editorial',
        edition: 'Segunda',
        format: 'Tapa dura',
        pages: 350,
        notes: null,
      );

      expect(updated.id, copy.id);
      expect(updated.bookId, book.id);
      expect(updated.publisher, 'Nueva editorial');
      expect(updated.edition, 'Segunda');
      expect(updated.pages, 350);
      expect(updated.notes, isNull);

      final saved = await repository.getById(copy.id);

      expect(saved?.publisher, 'Nueva editorial');
    });

    test('Protege las reglas al actualizar un deseado', () async {
      final book = await createWishlistBook();

      final copy = await repository.create(
        bookId: book.id,
        edition: 'Especial',
      );

      await expectLater(
        repository.update(id: copy.id, isbn: '9780007458424'),
        throwsStateError,
      );

      await expectLater(
        repository.update(id: copy.id, acquiredAt: DateTime.utc(2026, 12, 8)),
        throwsStateError,
      );

      final saved = await repository.getById(copy.id);

      expect(saved?.edition, 'Especial');
      expect(saved?.isbn, isNull);
      expect(saved?.acquiredAt, isNull);
    });

    test('Completa datos después de migrar un libro', () async {
      final book = await createWishlistBook();

      final copy = await repository.create(
        bookId: book.id,
        edition: 'Especial',
        publisher: 'Editorial de prueba',
        pages: 500,
      );

      await bookRepository.migrateToOwned(book.id, 2);

      final previous = await repository.getById(copy.id);

      expect(previous?.bookId, book.id);
      expect(previous?.edition, 'Especial');

      final acquiredAt = DateTime.utc(2026, 12, 8);

      final updated = await repository.update(
        id: copy.id,
        isbn: '9780007458424',
        edition: copy.edition,
        publisher: copy.publisher,
        pages: copy.pages,
        acquiredAt: acquiredAt,
      );

      expect(updated.id, copy.id);
      expect(updated.bookId, book.id);
      expect(updated.isbn, '9780007458424');
      expect(updated.acquiredAt, acquiredAt);
      expect(updated.edition, 'Especial');
      expect(updated.pages, 500);
    });

    test('Elimina un ejemplar sin eliminar el libro', () async {
      final book = await createOwnedBook();

      final first = await repository.create(
        bookId: book.id,
        format: 'Tapa dura',
      );

      final second = await repository.create(
        bookId: book.id,
        format: 'Tapa blanda',
      );

      await repository.delete(first.id);

      expect(await repository.getById(first.id), isNull);

      expect(await repository.getById(second.id), isNotNull);

      expect(await bookRepository.getById(book.id), isNotNull);

      expect((await repository.getByBook(book.id)).length, 1);
    });

    test('Rechaza operaciones en ejemplares inexistentes', () async {
      await expectLater(
        repository.update(id: 999, publisher: 'Editorial'),
        throwsStateError,
      );

      await expectLater(repository.delete(999), throwsStateError);
    });
  });
}
