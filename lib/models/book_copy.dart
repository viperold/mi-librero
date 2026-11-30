class BookCopy {
  final int id;
  final int bookId;

  final String? isbn;
  final String? publisher;
  final String? edition;
  final String? format;

  final int? pages;
  final String? coverPath;

  final DateTime? acquiredAt;
  final String? notes;

  BookCopy({
    required this.id,
    required this.bookId,
    this.isbn,
    this.publisher,
    this.edition,
    this.format,
    this.pages,
    this.coverPath,
    this.acquiredAt,
    this.notes,
  }) {
    final pageCount = pages;

    if (pageCount != null && pageCount <= 0) {
      throw ArgumentError('El número de páginas debe ser mayor que cero.');
    }
  }
}
