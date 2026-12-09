import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mi_librero/models/book.dart';
import 'package:mi_librero/data/database/app_database.dart';
import 'package:mi_librero/data/database/database_schema.dart';
import 'package:mi_librero/data/repositories/book_repository.dart';
import 'package:mi_librero/data/repositories/shelf_repository.dart';

void main() {
  late Database db;
  late BookRepository repository;
  late ShelfRepository shelfRepository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    db = await AppDatabase.openAt(
      inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );

    repository = BookRepository(db);
    shelfRepository = ShelfRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<Book> createOwnedBook() {
    return repository.create(
      shelfId: 2,
      title: 'El Hobbit',
      author: 'J. R. R. Tolkien',
      ownershipStatus: OwnershipStatus.owned,
    );
  }

  Future<Book> createWishlistBook() {
    return repository.create(
      shelfId: 1,
      title: 'Dune',
      author: 'Frank Herbert',
      ownershipStatus: OwnershipStatus.wishlist,
    );
  }

  group('BookRepository', () {
    test('Crea un libro adquirido', () async {
      final book = await createOwnedBook();

      expect(book.id, greaterThan(0));
      expect(book.title, 'El Hobbit');
      expect(book.shelfId, 2);
      expect(book.isOwned, isTrue);
      expect(book.readingStatus, ReadingStatus.pending);
      expect(book.rating, isNull);
      expect(book.migratedAt, isNull);
    });

    test('Crea un libro deseado', () async {
      final book = await createWishlistBook();

      expect(book.isOwned, isFalse);
      expect(book.shelfId, 1);
      expect(book.readingStatus, isNull);
      expect(book.rating, isNull);
    });

    test('Consulta y filtra los libros', () async {
      final owned = await createOwnedBook();
      final wishlist = await createWishlistBook();

      expect((await repository.getAll()).length, 2);

      expect((await repository.getById(owned.id))?.title, 'El Hobbit');

      expect((await repository.getByShelf(1)).single.id, wishlist.id);

      final acquired = await repository.getByOwnership(OwnershipStatus.owned);

      expect(acquired.single.id, owned.id);
      expect(await repository.getById(999), isNull);
    });

    test('Rechaza títulos y autores vacíos', () async {
      await expectLater(
        repository.create(
          shelfId: 1,
          title: '   ',
          author: 'Frank Herbert',
          ownershipStatus: OwnershipStatus.wishlist,
        ),
        throwsArgumentError,
      );

      await expectLater(
        repository.create(
          shelfId: 1,
          title: 'Dune',
          author: '',
          ownershipStatus: OwnershipStatus.wishlist,
        ),
        throwsArgumentError,
      );
    });

    test('Rechaza libreros incompatibles o inexistentes', () async {
      await expectLater(
        repository.create(
          shelfId: 1,
          title: 'El Hobbit',
          author: 'J. R. R. Tolkien',
          ownershipStatus: OwnershipStatus.owned,
        ),
        throwsStateError,
      );

      await expectLater(
        repository.create(
          shelfId: 2,
          title: 'Dune',
          author: 'Frank Herbert',
          ownershipStatus: OwnershipStatus.wishlist,
        ),
        throwsStateError,
      );

      await expectLater(
        repository.create(
          shelfId: 999,
          title: 'Dune',
          author: 'Frank Herbert',
          ownershipStatus: OwnershipStatus.wishlist,
        ),
        throwsStateError,
      );
    });

    test('Admite ambos estados en libreros personalizados', () async {
      final shelf = await shelfRepository.createCustom('Fantasía');

      await repository.create(
        shelfId: shelf.id,
        title: 'El Hobbit',
        author: 'J. R. R. Tolkien',
        ownershipStatus: OwnershipStatus.owned,
      );

      await repository.create(
        shelfId: shelf.id,
        title: 'El Silmarillion',
        author: 'J. R. R. Tolkien',
        ownershipStatus: OwnershipStatus.wishlist,
      );

      final books = await repository.getByShelf(shelf.id);

      expect(books.length, 2);
      expect(books.any((book) => book.isOwned), isTrue);
      expect(books.any((book) => !book.isOwned), isTrue);
    });

    test('Actualiza la información general', () async {
      final book = await createOwnedBook();

      await repository.updateDetails(
        id: book.id,
        title: '  El Hobbit: edición ilustrada  ',
        author: 'J. R. R. Tolkien',
        genre: 'Fantasía',
        notes: 'Una lectura recomendada.',
      );

      final updated = await repository.getById(book.id);

      expect(updated?.title, 'El Hobbit: edición ilustrada');
      expect(updated?.genre, 'Fantasía');
      expect(updated?.notes, 'Una lectura recomendada.');
      expect(updated?.registeredAt, book.registeredAt);
      expect(updated?.ownershipStatus, book.ownershipStatus);
    });

    test('Actualiza lectura y clasificación', () async {
      final book = await createOwnedBook();

      await repository.updateReading(
        id: book.id,
        status: ReadingStatus.read,
        rating: 9.5,
      );

      final updated = await repository.getById(book.id);

      expect(updated?.isRead, isTrue);
      expect(updated?.rating, 9.5);

      await repository.updateReading(
        id: book.id,
        status: ReadingStatus.read,
        rating: null,
      );

      expect((await repository.getById(book.id))?.rating, isNull);
    });

    test('Rechaza lectura y clasificación inválidas', () async {
      final wishlist = await createWishlistBook();
      final owned = await createOwnedBook();

      await expectLater(
        repository.updateReading(
          id: wishlist.id,
          status: ReadingStatus.read,
          rating: 8.0,
        ),
        throwsStateError,
      );

      for (final rating in [0.0, 10.1, 8.55]) {
        await expectLater(
          repository.updateReading(
            id: owned.id,
            status: ReadingStatus.read,
            rating: rating,
          ),
          throwsArgumentError,
        );
      }

      final saved = await repository.getById(owned.id);

      expect(saved?.readingStatus, ReadingStatus.pending);
      expect(saved?.rating, isNull);
    });

    test('Mueve libros sin cambiar su propiedad', () async {
      final book = await createOwnedBook();

      final shelf = await shelfRepository.createCustom('Mis favoritos');

      await repository.moveToShelf(book.id, shelf.id);

      final updated = await repository.getById(book.id);

      expect(updated?.shelfId, shelf.id);
      expect(updated?.isOwned, isTrue);
      expect(updated?.migratedAt, isNull);

      await expectLater(repository.moveToShelf(book.id, 1), throwsStateError);

      expect((await repository.getById(book.id))?.shelfId, shelf.id);
    });

    test('Migra un libro deseado a adquirido', () async {
      final book = await createWishlistBook();

      await repository.migrateToOwned(book.id, 2);

      final updated = await repository.getById(book.id);

      expect(updated?.id, book.id);
      expect(updated?.shelfId, 2);
      expect(updated?.isOwned, isTrue);
      expect(updated?.registeredAt, book.registeredAt);
      expect(updated?.readingStatus, ReadingStatus.pending);
      expect(updated?.rating, isNull);
      expect(updated?.migratedAt, isNotNull);
      expect(updated?.title, book.title);
    });

    test('Rechaza migraciones inválidas', () async {
      final owned = await createOwnedBook();
      final wishlist = await createWishlistBook();

      await expectLater(
        repository.migrateToOwned(owned.id, 2),
        throwsStateError,
      );

      await expectLater(
        repository.migrateToOwned(wishlist.id, 1),
        throwsStateError,
      );

      final saved = await repository.getById(wishlist.id);

      expect(saved?.isOwned, isFalse);
      expect(saved?.shelfId, 1);
      expect(saved?.migratedAt, isNull);
    });

    test('Elimina un libro y sus ejemplares', () async {
      final book = await createOwnedBook();

      await db.insert(DatabaseSchema.bookCopies, {
        'book_id': book.id,
        'publisher': 'Editorial de prueba',
        'pages': 300,
      });

      await repository.delete(book.id);

      expect(await repository.getById(book.id), isNull);

      final copies = await db.query(
        DatabaseSchema.bookCopies,
        where: 'book_id = ?',
        whereArgs: [book.id],
      );

      expect(copies, isEmpty);
    });

    test('Rechaza operaciones en libros inexistentes', () async {
      await expectLater(repository.delete(999), throwsStateError);

      await expectLater(repository.moveToShelf(999, 2), throwsStateError);

      await expectLater(repository.migrateToOwned(999, 2), throwsStateError);

      await expectLater(
        repository.updateDetails(id: 999, title: 'Libro', author: 'Autor'),
        throwsStateError,
      );

      await expectLater(
        repository.updateReading(
          id: 999,
          status: ReadingStatus.read,
          rating: 8.0,
        ),
        throwsStateError,
      );
    });
  });

  test('Edita el libro conservando sus ejemplares', () async {
    final book = await createOwnedBook();

    await db.insert(DatabaseSchema.bookCopies, {
      'book_id': book.id,
      'publisher': 'Editorial de prueba',
      'pages': 320,
    });

    final updated = await repository.updateBookInformation(
      id: book.id,
      title: '  El Hobbit revisado  ',
      author: 'J. R. R. Tolkien',
      genre: 'Fantasía',
      notes: 'Libro editado.',
      readingStatus: ReadingStatus.read,
      rating: 9.5,
    );

    expect(updated.id, book.id);
    expect(updated.shelfId, book.shelfId);
    expect(updated.registeredAt, book.registeredAt);
    expect(updated.migratedAt, book.migratedAt);
    expect(updated.ownershipStatus, book.ownershipStatus);

    expect(updated.title, 'El Hobbit revisado');
    expect(updated.genre, 'Fantasía');
    expect(updated.notes, 'Libro editado.');
    expect(updated.isRead, isTrue);
    expect(updated.rating, 9.5);

    final copies = await db.query(
      DatabaseSchema.bookCopies,
      where: 'book_id = ?',
      whereArgs: [book.id],
    );

    expect(copies.length, 1);
    expect(copies.single['pages'], 320);
  });

  test('No modifica el libro si la edición es inválida', () async {
    final book = await createOwnedBook();

    await expectLater(
      repository.updateBookInformation(
        id: book.id,
        title: 'Nuevo título',
        author: 'Nuevo autor',
        readingStatus: ReadingStatus.read,
        rating: 11,
      ),
      throwsArgumentError,
    );

    final saved = await repository.getById(book.id);

    expect(saved?.title, book.title);
    expect(saved?.author, book.author);
    expect(saved?.readingStatus, ReadingStatus.pending);
    expect(saved?.rating, isNull);
  });

  test('Edita libros deseados sin datos de lectura', () async {
    final book = await createWishlistBook();

    final updated = await repository.updateBookInformation(
      id: book.id,
      title: 'Dune revisado',
      author: 'Frank Herbert',
      notes: 'Quiero comprarlo.',
      readingStatus: null,
      rating: null,
    );

    expect(updated.title, 'Dune revisado');
    expect(updated.isOwned, isFalse);
    expect(updated.readingStatus, isNull);
    expect(updated.rating, isNull);

    await expectLater(
      repository.updateBookInformation(
        id: book.id,
        title: 'Dune',
        author: 'Frank Herbert',
        readingStatus: ReadingStatus.read,
        rating: 9.0,
      ),
      throwsArgumentError,
    );

    expect((await repository.getById(book.id))?.title, 'Dune revisado');
  });

  test('Rechaza editar un libro inexistente', () async {
    await expectLater(
      repository.updateBookInformation(
        id: 999,
        title: 'Libro',
        author: 'Autor',
        readingStatus: null,
        rating: null,
      ),
      throwsStateError,
    );
  });
}
