import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mi_librero/data/database/app_database.dart';
import 'package:mi_librero/data/repositories/book_repository.dart';
import 'package:mi_librero/data/repositories/book_copy_repository.dart';
import 'package:mi_librero/data/services/book_registration_service.dart';
import 'package:mi_librero/models/book.dart';

void main() {
  late Database db;
  late BookRepository books;
  late BookCopyRepository copies;
  late BookRegistrationService service;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    db = await AppDatabase.openAt(
      inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );

    books = BookRepository(db);
    copies = BookCopyRepository(db);
    service = BookRegistrationService(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('BookRegistrationService', () {
    test('Registra un libro adquirido y su ejemplar', () async {
      final book = await service.register(
        shelfId: 2,
        title: 'El Hobbit',
        author: 'J. R. R. Tolkien',
        ownershipStatus: OwnershipStatus.owned,
        genre: 'Fantasía',
        readingStatus: ReadingStatus.read,
        rating: 9.5,
        isbn: '9780007458424',
        publisher: 'Editorial de prueba',
        edition: 'Ilustrada',
        format: 'Tapa dura',
        pages: 320,
        acquiredAt: DateTime.utc(2026, 1, 1),
        copyNotes: 'Ejemplar de prueba',
      );

      final savedBook = await books.getById(book.id);
      final savedCopies = await copies.getByBook(book.id);

      expect(savedBook?.title, 'El Hobbit');
      expect(savedBook?.isRead, isTrue);
      expect(savedBook?.rating, 9.5);

      expect(savedCopies.length, 1);
      expect(savedCopies.single.bookId, book.id);
      expect(savedCopies.single.pages, 320);
      expect(savedCopies.single.isbn, '9780007458424');
      expect(savedCopies.single.format, 'Tapa dura');
      expect(savedCopies.single.notes, 'Ejemplar de prueba');
    });

    test('Registra un libro deseado y su edición', () async {
      final book = await service.register(
        shelfId: 1,
        title: 'Dune',
        author: 'Frank Herbert',
        ownershipStatus: OwnershipStatus.wishlist,
        publisher: 'Editorial de prueba',
        edition: 'Especial',
        pages: 500,
      );

      final savedCopies = await copies.getByBook(book.id);

      expect(book.isOwned, isFalse);
      expect(book.readingStatus, isNull);
      expect(book.rating, isNull);

      expect(savedCopies.length, 1);
      expect(savedCopies.single.edition, 'Especial');
      expect(savedCopies.single.isbn, isNull);
      expect(savedCopies.single.acquiredAt, isNull);
    });

    test('Revierte el registro si las páginas son inválidas', () async {
      await expectLater(
        service.register(
          shelfId: 2,
          title: 'Libro de prueba',
          author: 'Autor de prueba',
          ownershipStatus: OwnershipStatus.owned,
          pages: -10,
        ),
        throwsArgumentError,
      );

      expect(await books.getAll(), isEmpty);
      expect(await copies.getAll(), isEmpty);
    });

    test('Revierte el registro si el ISBN no está permitido', () async {
      await expectLater(
        service.register(
          shelfId: 1,
          title: 'Dune',
          author: 'Frank Herbert',
          ownershipStatus: OwnershipStatus.wishlist,
          isbn: '9780007458424',
        ),
        throwsStateError,
      );

      expect(await books.getAll(), isEmpty);
      expect(await copies.getAll(), isEmpty);
    });

    test('Rechaza un librero incompatible', () async {
      await expectLater(
        service.register(
          shelfId: 1,
          title: 'El Hobbit',
          author: 'J. R. R. Tolkien',
          ownershipStatus: OwnershipStatus.owned,
        ),
        throwsStateError,
      );

      expect(await books.getAll(), isEmpty);
      expect(await copies.getAll(), isEmpty);
    });
  });
}
