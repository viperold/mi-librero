import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mi_librero/models/book.dart';
import 'package:mi_librero/models/book_copy.dart';
import 'package:mi_librero/data/repositories/book_repository.dart';
import 'package:mi_librero/providers/library_providers.dart';
import 'package:mi_librero/providers/repository_providers.dart';
import 'package:mi_librero/screens/shelf_screen.dart';

class FakeDeleteBookRepository implements BookRepository {
  Book? currentBook;

  int calls = 0;

  int? deletedId;

  bool shouldFail = false;

  FakeDeleteBookRepository(this.currentBook);

  @override
  Future<void> delete(int id) async {
    calls++;

    if (shouldFail) {
      throw StateError('Error de eliminación simulado');
    }

    if (currentBook?.id != id) {
      throw StateError('El libro no existe.');
    }

    deletedId = id;
    currentBook = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}

Book _testBook() {
  return Book(
    id: 7,
    shelfId: 2,
    title: 'El Hobbit',
    author: 'J. R. R. Tolkien',
    registeredAt: DateTime.utc(2026, 1, 1),
    ownershipStatus: OwnershipStatus.owned,
  );
}

Widget _testApp(FakeDeleteBookRepository repository) {
  return ProviderScope(
    retry: (retryCount, error) => null,

    overrides: [
      bookRepositoryProvider.overrideWith((ref) async => repository),

      bookByIdProvider.overrideWith((ref, id) async {
        final book = repository.currentBook;

        return book?.id == id ? book : null;
      }),

      booksByShelfProvider.overrideWith((ref, shelfId) async {
        final book = repository.currentBook;

        if (book != null && book.shelfId == shelfId) {
          return [book];
        }

        return <Book>[];
      }),

      copiesByBookProvider.overrideWith((ref, bookId) async {
        if (repository.currentBook?.id != bookId) {
          return <BookCopy>[];
        }

        return [
          BookCopy(id: 1, bookId: bookId, format: 'Tapa dura', pages: 320),
        ];
      }),
    ],

    child: const MaterialApp(home: ShelfScreen(shelfId: 2, title: 'Lo tengo')),
  );
}

Future<void> _openDetail(
  WidgetTester tester,
  FakeDeleteBookRepository repository,
) async {
  await tester.pumpWidget(_testApp(repository));

  await tester.pumpAndSettle();

  await tester.tap(find.text('El Hobbit'));

  await tester.pumpAndSettle();
}

Future<void> _openDeleteDialog(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Eliminar libro'));

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Cancelar la eliminación conserva el libro', (tester) async {
    final repository = FakeDeleteBookRepository(_testBook());

    await _openDetail(tester, repository);

    await _openDeleteDialog(tester);

    expect(find.text('¿Eliminar libro?'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));

    await tester.pumpAndSettle();

    expect(repository.calls, 0);

    expect(repository.currentBook, isNotNull);

    expect(find.text('El Hobbit'), findsOneWidget);

    expect(find.text('Detalle del libro'), findsOneWidget);

    expect(find.text('¿Eliminar libro?'), findsNothing);
  });

  testWidgets('Confirma la eliminación y actualiza el librero', (tester) async {
    final repository = FakeDeleteBookRepository(_testBook());

    await _openDetail(tester, repository);

    await _openDeleteDialog(tester);

    await tester.tap(find.text('Eliminar'));

    await tester.pumpAndSettle();

    expect(repository.calls, 1);
    expect(repository.deletedId, 7);
    expect(repository.currentBook, isNull);

    expect(find.text('Detalle del libro'), findsNothing);

    expect(find.text('Lo tengo'), findsOneWidget);

    expect(find.text('El Hobbit'), findsNothing);

    expect(find.text('Tu librero "Lo tengo" está vacío'), findsOneWidget);

    expect(find.text('Libro eliminado correctamente.'), findsOneWidget);
  });

  testWidgets('Conserva el libro si falla la eliminación', (tester) async {
    final repository = FakeDeleteBookRepository(_testBook())..shouldFail = true;

    await _openDetail(tester, repository);

    await _openDeleteDialog(tester);

    await tester.tap(find.text('Eliminar'));

    await tester.pumpAndSettle();

    expect(repository.calls, 1);
    expect(repository.deletedId, isNull);
    expect(repository.currentBook, isNotNull);

    expect(find.text('Detalle del libro'), findsOneWidget);

    expect(find.text('El Hobbit'), findsOneWidget);

    expect(find.text('No se pudo eliminar el libro.'), findsOneWidget);

    final deleteButton = tester.widget<IconButton>(
      find.byWidgetPredicate(
        (widget) => widget is IconButton && widget.tooltip == 'Eliminar libro',
      ),
    );

    expect(deleteButton.onPressed, isNotNull);
  });
}
