import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mi_librero/models/book.dart';
import 'package:mi_librero/models/book_copy.dart';
import 'package:mi_librero/providers/library_providers.dart';
import 'package:mi_librero/screens/book_detail_screen.dart';
import 'package:mi_librero/screens/shelf_screen.dart';

Book _testBook({bool owned = true}) {
  return Book(
    id: 7,
    shelfId: owned ? 2 : 1,
    title: 'El Hobbit',
    author: 'J. R. R. Tolkien',
    genre: 'Fantasía',
    notes: 'Mi libro favorito.',
    registeredAt: DateTime.utc(2026, 1, 1),
    ownershipStatus: owned ? OwnershipStatus.owned : OwnershipStatus.wishlist,
    readingStatus: owned ? ReadingStatus.read : null,
    rating: owned ? 9.5 : null,
  );
}

List<BookCopy> _testCopies() {
  return [
    BookCopy(
      id: 1,
      bookId: 7,
      isbn: '9780007458424',
      publisher: 'Editorial de prueba',
      edition: 'Ilustrada',
      format: 'Tapa dura',
      pages: 320,
      notes: 'Primer ejemplar.',
    ),

    BookCopy(id: 2, bookId: 7, format: 'Tapa blanda', pages: 300),
  ];
}

Widget _testApp({
  Future<Book?> Function(int)? loadBook,
  Future<List<BookCopy>> Function(int)? loadCopies,
  Widget home = const BookDetailScreen(bookId: 7),
}) {
  return ProviderScope(
    retry: (retryCount, error) => null,

    overrides: [
      bookByIdProvider.overrideWith((ref, bookId) {
        return loadBook?.call(bookId) ?? Future.value(_testBook());
      }),

      copiesByBookProvider.overrideWith((ref, bookId) {
        return loadCopies?.call(bookId) ?? Future.value(_testCopies());
      }),

      booksByShelfProvider.overrideWith((ref, shelfId) async {
        return [_testBook()];
      }),
    ],

    child: MaterialApp(home: home),
  );
}

void main() {
  testWidgets('Muestra un libro adquirido y sus ejemplares', (tester) async {
    int? requestedBookId;
    int? requestedCopiesId;

    await tester.pumpWidget(
      _testApp(
        loadBook: (id) async {
          requestedBookId = id;
          return _testBook();
        },

        loadCopies: (id) async {
          requestedCopiesId = id;
          return _testCopies();
        },
      ),
    );

    await tester.pumpAndSettle();

    expect(requestedBookId, 7);
    expect(requestedCopiesId, 7);

    expect(find.text('El Hobbit'), findsOneWidget);
    expect(find.text('J. R. R. Tolkien'), findsOneWidget);
    expect(find.text('Fantasía'), findsOneWidget);
    expect(find.text('Adquirido'), findsOneWidget);
    expect(find.text('Leído'), findsOneWidget);
    expect(find.text('9,5/10'), findsOneWidget);
    expect(find.text('Mi libro favorito.'), findsOneWidget);

    expect(find.text('Ejemplares (2)'), findsOneWidget);
    expect(find.text('Ejemplar 1'), findsOneWidget);
    expect(find.text('Ejemplar 2'), findsOneWidget);
    expect(find.text('Tapa dura'), findsOneWidget);
    expect(find.text('Tapa blanda'), findsOneWidget);
    expect(find.text('320'), findsOneWidget);
    expect(find.text('9780007458424'), findsOneWidget);
  });

  testWidgets('Oculta los campos exclusivos de libros adquiridos', (
    tester,
  ) async {
    await tester.pumpWidget(
      _testApp(
        loadBook: (id) async {
          return _testBook(owned: false);
        },

        loadCopies: (id) async {
          return [
            BookCopy(
              id: 1,
              bookId: id,
              edition: 'Especial',
              format: 'Tapa dura',
            ),
          ];
        },
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Deseado'), findsOneWidget);
    expect(find.text('Especial'), findsOneWidget);
    expect(find.text('Ejemplares (1)'), findsOneWidget);

    expect(find.text('Estado de lectura'), findsNothing);
    expect(find.text('Clasificación'), findsNothing);
    expect(find.text('ISBN'), findsNothing);
    expect(find.text('Fecha de adquisición'), findsNothing);
  });

  testWidgets('Muestra un mensaje si el libro no existe', (tester) async {
    await tester.pumpWidget(_testApp(loadBook: (id) async => null));

    await tester.pumpAndSettle();

    expect(find.text('El libro no existe.'), findsOneWidget);

    expect(find.text('Información general'), findsNothing);
  });

  testWidgets('Permite reintentar la consulta del libro', (tester) async {
    int attempts = 0;

    await tester.pumpWidget(
      _testApp(
        loadBook: (id) async {
          attempts++;

          if (attempts == 1) {
            throw StateError('Error de prueba');
          }

          return _testBook();
        },
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('No se pudo cargar el libro.'), findsOneWidget);

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('El Hobbit'), findsOneWidget);

    expect(find.text('No se pudo cargar el libro.'), findsNothing);
  });

  testWidgets('Permite reintentar la consulta de ejemplares', (tester) async {
    int attempts = 0;

    await tester.pumpWidget(
      _testApp(
        loadCopies: (id) async {
          attempts++;

          if (attempts == 1) {
            throw StateError('Error de ejemplares');
          }

          return _testCopies();
        },
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('El Hobbit'), findsOneWidget);

    expect(find.text('No se pudieron cargar los ejemplares.'), findsOneWidget);

    final retryButton = find.text('Reintentar');

    await tester.ensureVisible(retryButton);
    await tester.pumpAndSettle();

    await tester.tap(retryButton);
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Ejemplares (2)'), findsOneWidget);
  });

  testWidgets('Permite navegar desde el librero a los detalles', (
    tester,
  ) async {
    await tester.pumpWidget(
      _testApp(home: const ShelfScreen(shelfId: 2, title: 'Lo tengo')),
    );

    await tester.pumpAndSettle();

    expect(find.text('Lo tengo'), findsOneWidget);

    await tester.tap(find.text('El Hobbit'));
    await tester.pumpAndSettle();

    expect(find.text('Detalle del libro'), findsOneWidget);

    expect(find.text('Información general'), findsOneWidget);

    expect(find.text('Ejemplares (2)'), findsOneWidget);
  });
}
