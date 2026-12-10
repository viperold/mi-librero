import 'package:sqflite/sqflite.dart';

import '../../models/book.dart';
import '../../models/book_copy.dart';
import '../database/database_schema.dart';

class BookCopyRepository {
  final Database _db;

  BookCopyRepository(this._db);

  // Convierte un registro SQLite en un objeto BookCopy.
  BookCopy _fromMap(Map<String, Object?> map) {
    final acquiredAt = map['acquired_at'] as String?;

    return BookCopy(
      id: map['id'] as int,
      bookId: map['book_id'] as int,
      isbn: map['isbn'] as String?,
      publisher: map['publisher'] as String?,
      edition: map['edition'] as String?,
      format: map['format'] as String?,
      pages: map['pages'] as int?,
      coverPath: map['cover_path'] as String?,
      acquiredAt: acquiredAt == null ? null : DateTime.parse(acquiredAt),
      notes: map['notes'] as String?,
    );
  }

  // Convierte un ejemplar en un registro SQLite.
  Map<String, Object?> _toMap(BookCopy copy) {
    return {
      'book_id': copy.bookId,
      'isbn': copy.isbn,
      'publisher': copy.publisher,
      'edition': copy.edition,
      'format': copy.format,
      'pages': copy.pages,
      'cover_path': copy.coverPath,
      'acquired_at': copy.acquiredAt?.toUtc().toIso8601String(),
      'notes': copy.notes,
    };
  }

  // Convierte textos opcionales vacíos en null.
  String? _cleanOptional(String? value) {
    final clean = value?.trim();

    return clean == null || clean.isEmpty ? null : clean;
  }

  // Comprueba la existencia y propiedad del libro.
  Future<void> _validateBook(DatabaseExecutor db, BookCopy copy) async {
    final rows = await db.query(
      DatabaseSchema.books,
      columns: ['ownership_status'],
      where: 'id = ?',
      whereArgs: [copy.bookId],
      limit: 1,
    );

    if (rows.isEmpty) {
      throw StateError('El libro no existe.');
    }

    final ownership = OwnershipStatus.values.byName(
      rows.first['ownership_status'] as String,
    );

    if (ownership == OwnershipStatus.wishlist) {
      if (copy.isbn != null) {
        throw StateError('Un libro deseado no puede tener ISBN registrado.');
      }

      if (copy.acquiredAt != null) {
        throw StateError(
          'Un libro deseado no puede tener '
          'fecha de adquisición.',
        );
      }
    }
  }

  // Busca un ejemplar utilizando la conexión recibida.
  Future<BookCopy?> _findById(DatabaseExecutor db, int id) async {
    final rows = await db.query(
      DatabaseSchema.bookCopies,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    return rows.isEmpty ? null : _fromMap(rows.first);
  }

  // Busca un ejemplar y exige que exista.
  Future<BookCopy> _requireCopy(DatabaseExecutor db, int id) async {
    final copy = await _findById(db, id);

    if (copy == null) {
      throw StateError('El ejemplar no existe.');
    }

    return copy;
  }

  // Obtiene todos los ejemplares.
  Future<List<BookCopy>> getAll() async {
    final rows = await _db.query(DatabaseSchema.bookCopies, orderBy: 'id ASC');

    return rows.map(_fromMap).toList();
  }

  // Obtiene un ejemplar específico.
  Future<BookCopy?> getById(int id) {
    return _findById(_db, id);
  }

  // Obtiene los ejemplares de un libro.
  Future<List<BookCopy>> getByBook(int bookId) async {
    final rows = await _db.query(
      DatabaseSchema.bookCopies,
      where: 'book_id = ?',
      whereArgs: [bookId],
      orderBy: 'id ASC',
    );

    return rows.map(_fromMap).toList();
  }

  // Registra un nuevo ejemplar.
  Future<BookCopy> create({
    required int bookId,
    String? isbn,
    String? publisher,
    String? edition,
    String? format,
    int? pages,
    String? coverPath,
    DateTime? acquiredAt,
    String? notes,
    Transaction? transaction,
  }) async {
    final copy = BookCopy(
      id: 0,
      bookId: bookId,
      isbn: _cleanOptional(isbn),
      publisher: _cleanOptional(publisher),
      edition: _cleanOptional(edition),
      format: _cleanOptional(format),
      pages: pages,
      coverPath: _cleanOptional(coverPath),
      acquiredAt: acquiredAt?.toUtc(),
      notes: _cleanOptional(notes),
    );

    Future<BookCopy> insert(Transaction txn) async {
      await _validateBook(txn, copy);

      final id = await txn.insert(DatabaseSchema.bookCopies, _toMap(copy));

      return _requireCopy(txn, id);
    }

    if (transaction != null) {
      return insert(transaction);
    }

    return _db.transaction(insert);
  }

  // Actualiza la información de un ejemplar.
  Future<BookCopy> update({
    required int id,
    String? isbn,
    String? publisher,
    String? edition,
    String? format,
    int? pages,
    String? coverPath,
    DateTime? acquiredAt,
    String? notes,
  }) async {
    return _db.transaction((txn) async {
      final original = await _requireCopy(txn, id);

      final updated = BookCopy(
        id: original.id,
        bookId: original.bookId,
        isbn: _cleanOptional(isbn),
        publisher: _cleanOptional(publisher),
        edition: _cleanOptional(edition),
        format: _cleanOptional(format),
        pages: pages,
        coverPath: _cleanOptional(coverPath),
        acquiredAt: acquiredAt?.toUtc(),
        notes: _cleanOptional(notes),
      );

      await _validateBook(txn, updated);

      await txn.update(
        DatabaseSchema.bookCopies,
        _toMap(updated),
        where: 'id = ?',
        whereArgs: [id],
      );

      return _requireCopy(txn, id);
    });
  }

  // Elimina un ejemplar sin eliminar el libro.
  Future<void> delete(int id) async {
    final deleted = await _db.delete(
      DatabaseSchema.bookCopies,
      where: 'id = ?',
      whereArgs: [id],
    );

    if (deleted == 0) {
      throw StateError('El ejemplar no existe.');
    }
  }
}
