class DatabaseSchema {
  static const String shelves = 'shelves';
  static const String books = 'books';
  static const String bookCopies = 'book_copies';

  static const String createShelves = '''
    CREATE TABLE shelves (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL CHECK(length(trim(name)) > 0),
      type TEXT NOT NULL CHECK(
        type IN ('wishlist', 'owned', 'custom')
      ),
      created_at TEXT NOT NULL
    )
  ''';

  static const String createBooks = '''
    CREATE TABLE books (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      shelf_id INTEGER NOT NULL,

      title TEXT NOT NULL CHECK(length(trim(title)) > 0),
      author TEXT NOT NULL CHECK(length(trim(author)) > 0),
      genre TEXT,
      notes TEXT,

      registered_at TEXT NOT NULL,
      migrated_at TEXT,

      ownership_status TEXT NOT NULL CHECK(
        ownership_status IN ('wishlist', 'owned')
      ),

      reading_status TEXT CHECK(
        reading_status IN ('pending', 'read')
      ),

      rating REAL CHECK(
        rating >= 1 AND
        rating <= 10 AND
        abs(rating * 10 - round(rating * 10)) < 0.00000001
      ),

      CHECK (
        (
          ownership_status = 'wishlist' AND
          reading_status IS NULL AND
          rating IS NULL
        )
        OR
        (
          ownership_status = 'owned' AND
          reading_status IS NOT NULL
        )
      ),

      FOREIGN KEY (shelf_id)
        REFERENCES shelves(id)
        ON DELETE RESTRICT
    )
  ''';

  static const String createBookCopies = '''
    CREATE TABLE book_copies (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      book_id INTEGER NOT NULL,

      isbn TEXT,
      publisher TEXT,
      edition TEXT,
      format TEXT,

      pages INTEGER CHECK(pages > 0),
      cover_path TEXT,

      acquired_at TEXT,
      notes TEXT,

      FOREIGN KEY (book_id)
        REFERENCES books(id)
        ON DELETE CASCADE
    )
  ''';

  static const String createDefaultShelfIndex = '''
    CREATE UNIQUE INDEX idx_default_shelf_type
    ON shelves(type)
    WHERE type IN ('wishlist', 'owned')
  ''';

  static const String createBookShelfIndex = '''
    CREATE INDEX idx_books_shelf_id
    ON books(shelf_id)
  ''';

  static const String createCopyBookIndex = '''
    CREATE INDEX idx_book_copies_book_id
    ON book_copies(book_id)
  ''';
}
