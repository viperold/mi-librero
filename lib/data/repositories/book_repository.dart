import 'package:sqflite/sqflite.dart';

import '../../models/book.dart';
import '../../models/shelf.dart';
import '../database/database_schema.dart';

class BookRepository {
  final Database _db;

  BookRepository(this._db);

  // Convierte un registro SQLite en un objeto Book.
  Book _fromMap(Map<String, Object?> map) {
    final readingStatus = map['reading_status'] as String?;
    final migratedAt = map['migrated_at'] as String?;

    return Book(
      id: map['id'] as int,
      shelfId: map['shelf_id'] as int,
      title: map['title'] as String,
      author: map['author'] as String,
      genre: map['genre'] as String?,
      notes: map['notes'] as String?,
      registeredAt: DateTime.parse(map['registered_at'] as String),
      migratedAt: migratedAt == null ? null : DateTime.parse(migratedAt),
      ownershipStatus: OwnershipStatus.values.byName(
        map['ownership_status'] as String,
      ),
      readingStatus: readingStatus == null
          ? null
          : ReadingStatus.values.byName(readingStatus),
      rating: (map['rating'] as num?)?.toDouble(),
    );
  }

  // Convierte textos opcionales vacíos en null.
  String? _cleanOptional(String? value) {
    final clean = value?.trim();

    return clean == null || clean.isEmpty ? null : clean;
  }

  // Valida que el librero exista y sea compatible.
  Future<void> _validateShelf(
    DatabaseExecutor db,
    int shelfId,
    OwnershipStatus ownership,
  ) async {
    final rows = await db.query(
      DatabaseSchema.shelves,
      where: 'id = ?',
      whereArgs: [shelfId],
      limit: 1,
    );

    if (rows.isEmpty) {
      throw StateError('El librero no existe.');
    }

    final type = ShelfType.values.byName(rows.first['type'] as String);

    if (type == ShelfType.wishlist && ownership != OwnershipStatus.wishlist) {
      throw StateError('Este librero solo admite libros deseados.');
    }

    if (type == ShelfType.owned && ownership != OwnershipStatus.owned) {
      throw StateError('Este librero solo admite libros adquiridos.');
    }
  }

  // Busca un libro utilizando la conexión recibida.
  Future<Book?> _findById(DatabaseExecutor db, int id) async {
    final rows = await db.query(
      DatabaseSchema.books,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    return rows.isEmpty ? null : _fromMap(rows.first);
  }

  // Busca un libro y exige que exista.
  Future<Book> _requireBook(DatabaseExecutor db, int id) async {
    final book = await _findById(db, id);

    if (book == null) {
      throw StateError('El libro no existe.');
    }

    return book;
  }

  // Obtiene todos los libros.
  Future<List<Book>> getAll() async {
    final rows = await _db.query(DatabaseSchema.books, orderBy: 'id DESC');

    return rows.map(_fromMap).toList();
  }

  // Obtiene un libro por su identificador.
  Future<Book?> getById(int id) {
    return _findById(_db, id);
  }

  // Obtiene los libros de un librero.
  Future<List<Book>> getByShelf(int shelfId) async {
    final rows = await _db.query(
      DatabaseSchema.books,
      where: 'shelf_id = ?',
      whereArgs: [shelfId],
      orderBy: 'id DESC',
    );

    return rows.map(_fromMap).toList();
  }

  // Obtiene libros según su estado de propiedad.
  Future<List<Book>> getByOwnership(OwnershipStatus ownership) async {
    final rows = await _db.query(
      DatabaseSchema.books,
      where: 'ownership_status = ?',
      whereArgs: [ownership.name],
      orderBy: 'id DESC',
    );

    return rows.map(_fromMap).toList();
  }

  // Crea un libro.

  // Crea un libro.
  Future<Book> create({
    required int shelfId,
    required String title,
    required String author,
    required OwnershipStatus ownershipStatus,
    String? genre,
    String? notes,
    ReadingStatus? readingStatus,
    double? rating,
    Transaction? transaction,
  }) async {
    final book = Book(
      id: 0,
      shelfId: shelfId,
      title: title.trim(),
      author: author.trim(),
      genre: _cleanOptional(genre),
      notes: _cleanOptional(notes),
      registeredAt: DateTime.now().toUtc(),
      ownershipStatus: ownershipStatus,
      readingStatus: readingStatus,
      rating: rating,
    );

    Future<Book> insert(Transaction txn) async {
      await _validateShelf(txn, book.shelfId, book.ownershipStatus);

      final id = await txn.insert(DatabaseSchema.books, {
        'shelf_id': book.shelfId,
        'title': book.title,
        'author': book.author,
        'genre': book.genre,
        'notes': book.notes,
        'registered_at': book.registeredAt.toIso8601String(),
        'migrated_at': null,
        'ownership_status': book.ownershipStatus.name,
        'reading_status': book.readingStatus?.name,
        'rating': book.rating,
      });

      return _requireBook(txn, id);
    }

    if (transaction != null) {
      return insert(transaction);
    }

    return _db.transaction(insert);
  }

  // Actualiza la información general del libro.
  Future<void> updateDetails({
    required int id,
    required String title,
    required String author,
    String? genre,
    String? notes,
  }) async {
    final cleanTitle = title.trim();
    final cleanAuthor = author.trim();

    if (cleanTitle.isEmpty) {
      throw ArgumentError('El título es obligatorio.');
    }

    if (cleanAuthor.isEmpty) {
      throw ArgumentError('El autor es obligatorio.');
    }

    final updated = await _db.update(
      DatabaseSchema.books,
      {
        'title': cleanTitle,
        'author': cleanAuthor,
        'genre': _cleanOptional(genre),
        'notes': _cleanOptional(notes),
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    if (updated == 0) {
      throw StateError('El libro no existe.');
    }
  }

  // Actualiza el estado de lectura y la clasificación.
  Future<void> updateReading({
    required int id,
    required ReadingStatus status,
    required double? rating,
  }) async {
    await _db.transaction((txn) async {
      final book = await _requireBook(txn, id);

      if (!book.isOwned) {
        throw StateError(
          'Solo los libros adquiridos pueden '
          'tener estado de lectura y clasificación.',
        );
      }

      if (rating != null) {
        if (!rating.isFinite || rating < 1 || rating > 10) {
          throw ArgumentError('La clasificación debe estar entre 1 y 10.');
        }

        final scaled = rating * 10;

        if ((scaled - scaled.round()).abs() >= 0.00000001) {
          throw ArgumentError(
            'La clasificación admite como máximo '
            'un decimal.',
          );
        }
      }

      await txn.update(
        DatabaseSchema.books,
        {'reading_status': status.name, 'rating': rating},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  // Mueve un libro sin cambiar su propiedad.
  Future<void> moveToShelf(int id, int targetShelfId) async {
    await _db.transaction((txn) async {
      final book = await _requireBook(txn, id);

      await _validateShelf(txn, targetShelfId, book.ownershipStatus);

      await txn.update(
        DatabaseSchema.books,
        {'shelf_id': targetShelfId},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  // Migra un libro deseado a adquirido.
  Future<void> migrateToOwned(int id, int targetShelfId) async {
    await _db.transaction((txn) async {
      final book = await _requireBook(txn, id);

      if (book.isOwned) {
        throw StateError('El libro ya está registrado como adquirido.');
      }

      await _validateShelf(txn, targetShelfId, OwnershipStatus.owned);

      await txn.update(
        DatabaseSchema.books,
        {
          'shelf_id': targetShelfId,
          'ownership_status': OwnershipStatus.owned.name,
          'reading_status': ReadingStatus.pending.name,
          'rating': null,
          'migrated_at': DateTime.now().toUtc().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  // Actualiza conjuntamente la información del libro.
  Future<Book> updateBookInformation({
    required int id,
    required String title,
    required String author,
    String? genre,
    String? notes,
    required ReadingStatus? readingStatus,
    required double? rating,
  }) async {
    return _db.transaction((txn) async {
      final original = await _requireBook(txn, id);

      final updated = Book(
        id: original.id,
        shelfId: original.shelfId,
        title: title.trim(),
        author: author.trim(),
        genre: _cleanOptional(genre),
        notes: _cleanOptional(notes),
        registeredAt: original.registeredAt,
        migratedAt: original.migratedAt,
        ownershipStatus: original.ownershipStatus,
        readingStatus: readingStatus,
        rating: rating,
      );

      await txn.update(
        DatabaseSchema.books,
        {
          'title': updated.title,
          'author': updated.author,
          'genre': updated.genre,
          'notes': updated.notes,
          'reading_status': updated.readingStatus?.name,
          'rating': updated.rating,
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      return _requireBook(txn, id);
    });
  }

  // Elimina un libro y sus ejemplares relacionados.
  Future<void> delete(int id) async {
    final deleted = await _db.delete(
      DatabaseSchema.books,
      where: 'id = ?',
      whereArgs: [id],
    );

    if (deleted == 0) {
      throw StateError('El libro no existe.');
    }
  }
}
