import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mi_librero/models/book.dart';
import 'package:mi_librero/providers/library_providers.dart';
import 'package:mi_librero/screens/shelf_screen.dart';

Book _testBook({
  required int id,
  required String title,
  required String author,
  required OwnershipStatus ownership,
  ReadingStatus? readingStatus,
  double? rating,
}) {
  return Book(
    id: id,
    shelfId: 3,
    title: title,
    author: author,
    registeredAt: DateTime.utc(2026, 1, 1),
    ownershipStatus: ownership,
    readingStatus: readingStatus,
    rating: rating,
  );
}

Widget _testApp(Future<List<Book>> Function(int shelfId) loadBooks) {
  return ProviderScope(
    retry: (retryCount, error) => null,

    overrides: [
      booksByShelfProvider.overrideWith((ref, shelfId) {
        return loadBooks(shelfId);
      }),
    ],

    child: const MaterialApp(home: ShelfScreen(shelfId: 3, title: 'Fantasía')),
  );
}

void main() {
  testWidgets('Muestra los libros del librero correspondiente', (tester) async {
    int? requestedShelfId;

    await tester.pumpWidget(
      _testApp((shelfId) async {
        requestedShelfId = shelfId;

        return [
          _testBook(
            id: 1,
            title: 'El Hobbit',
            author: 'J. R. R. Tolkien',
            ownership: OwnershipStatus.owned,
            readingStatus: ReadingStatus.read,
            rating: 9.5,
          ),

          _testBook(
            id: 2,
            title: 'El Silmarillion',
            author: 'J. R. R. Tolkien',
            ownership: OwnershipStatus.wishlist,
          ),

          _testBook(
            id: 3,
            title: 'El señor de los anillos',
            author: 'J. R. R. Tolkien',
            ownership: OwnershipStatus.owned,
          ),
        ];
      }),
    );

    await tester.pumpAndSettle();

    expect(requestedShelfId, 3);

    expect(find.text('Fantasía'), findsOneWidget);
    expect(find.text('El Hobbit'), findsOneWidget);
    expect(find.text('El Silmarillion'), findsOneWidget);

    expect(find.text('El señor de los anillos'), findsOneWidget);

    expect(find.text('Leído · 9,5/10'), findsOneWidget);

    expect(find.text('Deseado'), findsOneWidget);
    expect(find.text('Pendiente'), findsOneWidget);
  });

  testWidgets('Muestra un indicador durante la carga', (tester) async {
    final completer = Completer<List<Book>>();

    await tester.pumpWidget(_testApp((shelfId) => completer.future));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(<Book>[]);

    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);

    expect(find.text('Tu librero "Fantasía" está vacío'), findsOneWidget);
  });

  testWidgets('Muestra errores y permite reintentar', (tester) async {
    int attempts = 0;

    await tester.pumpWidget(
      _testApp((shelfId) async {
        attempts++;

        if (attempts == 1) {
          throw StateError('Error de prueba');
        }

        return [
          _testBook(
            id: 1,
            title: 'El Hobbit',
            author: 'J. R. R. Tolkien',
            ownership: OwnershipStatus.owned,
          ),
        ];
      }),
    );

    await tester.pumpAndSettle();

    expect(find.text('No se pudieron cargar los libros.'), findsOneWidget);

    expect(find.text('Reintentar'), findsOneWidget);

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(attempts, 2);

    expect(find.text('El Hobbit'), findsOneWidget);

    expect(find.text('No se pudieron cargar los libros.'), findsNothing);
  });
}
