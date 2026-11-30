import 'package:flutter_test/flutter_test.dart';
import 'package:mi_librero/models/book.dart';
import 'package:mi_librero/models/book_copy.dart';

void main() {
  Book createBook({
    String title = 'El Hobbit',
    String author = 'J. R. R. Tolkien',
    OwnershipStatus ownershipStatus = OwnershipStatus.wishlist,
    ReadingStatus? readingStatus,
    double? rating,
  }) {
    return Book(
      id: 1,
      shelfId: 1,
      title: title,
      author: author,
      registeredAt: DateTime(2026, 1, 1),
      ownershipStatus: ownershipStatus,
      readingStatus: readingStatus,
      rating: rating,
    );
  }

  group('Modelo Book', () {
    test('Crea un libro deseado correctamente', () {
      final book = createBook();

      expect(book.title, 'El Hobbit');
      expect(book.isOwned, isFalse);
      expect(book.readingStatus, isNull);
      expect(book.rating, isNull);
    });

    test('Un libro poseído queda pendiente por defecto', () {
      final book = createBook(ownershipStatus: OwnershipStatus.owned);

      expect(book.isOwned, isTrue);
      expect(book.readingStatus, ReadingStatus.pending);
      expect(book.isRead, isFalse);
    });

    test('Permite registrar un libro leído y clasificado', () {
      final book = createBook(
        ownershipStatus: OwnershipStatus.owned,
        readingStatus: ReadingStatus.read,
        rating: 9.5,
      );

      expect(book.isRead, isTrue);
      expect(book.rating, 9.5);
    });

    test('Rechaza una clasificación incorrecta', () {
      for (final rating in [0.0, 11.0, 8.55]) {
        expect(
          () => createBook(
            ownershipStatus: OwnershipStatus.owned,
            rating: rating,
          ),
          throwsArgumentError,
        );
      }
    });

    test('Rechaza estados de lectura en libros deseados', () {
      expect(
        () => createBook(readingStatus: ReadingStatus.read),
        throwsArgumentError,
      );

      expect(() => createBook(rating: 9.5), throwsArgumentError);
    });

    test('Rechaza títulos y autores vacíos', () {
      expect(() => createBook(title: ''), throwsArgumentError);

      expect(() => createBook(author: '   '), throwsArgumentError);
    });
  });

  group('Modelo BookCopy', () {
    test('Permite diferentes ejemplares del mismo libro', () {
      final firstCopy = BookCopy(
        id: 1,
        bookId: 1,
        format: 'Tapa dura',
        edition: 'Coleccionista',
      );

      final secondCopy = BookCopy(
        id: 2,
        bookId: 1,
        format: 'Tapa blanda',
        edition: 'Bolsillo',
      );

      expect(firstCopy.bookId, secondCopy.bookId);
      expect(firstCopy.id, isNot(secondCopy.id));
      expect(firstCopy.format, isNot(secondCopy.format));
    });

    test('Rechaza un número de páginas incorrecto', () {
      expect(() => BookCopy(id: 1, bookId: 1, pages: -10), throwsArgumentError);
    });
  });
}
