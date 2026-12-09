import 'package:sqflite/sqflite.dart';

import '../../models/book.dart';
import '../repositories/book_repository.dart';
import '../repositories/book_copy_repository.dart';

class BookRegistrationService {
  final Database _db;
  final BookRepository _bookRepository;
  final BookCopyRepository _copyRepository;

  BookRegistrationService(Database db)
    : _db = db,
      _bookRepository = BookRepository(db),
      _copyRepository = BookCopyRepository(db);

  Future<Book> register({
    required int shelfId,
    required String title,
    required String author,
    required OwnershipStatus ownershipStatus,

    // Información general del libro.
    String? genre,
    String? notes,
    ReadingStatus? readingStatus,
    double? rating,

    // Información del ejemplar.
    String? isbn,
    String? publisher,
    String? edition,
    String? format,
    int? pages,
    String? coverPath,
    DateTime? acquiredAt,
    String? copyNotes,
  }) async {
    return _db.transaction((txn) async {
      final book = await _bookRepository.create(
        shelfId: shelfId,
        title: title,
        author: author,
        ownershipStatus: ownershipStatus,
        genre: genre,
        notes: notes,
        readingStatus: readingStatus,
        rating: rating,
        transaction: txn,
      );

      await _copyRepository.create(
        bookId: book.id,
        isbn: isbn,
        publisher: publisher,
        edition: edition,
        format: format,
        pages: pages,
        coverPath: coverPath,
        acquiredAt: acquiredAt,
        notes: copyNotes,
        transaction: txn,
      );

      return book;
    });
  }
}
