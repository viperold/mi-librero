import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mi_librero/models/book.dart';
import 'package:mi_librero/models/book_copy.dart';
import 'package:mi_librero/data/repositories/book_repository.dart';
import 'package:mi_librero/providers/library_providers.dart';
import 'package:mi_librero/providers/repository_providers.dart';
import 'package:mi_librero/screens/shelf_screen.dart';

class FakeBookRepository implements BookRepository {
  Book currentBook;

  int calls = 0;

  bool shouldFail = false;

  FakeBookRepository(this.currentBook);

  @override
  Future<Book> updateBookInformation({
    required int id,
    required String title,
    required String author,
    String? genre,
    String? notes,
    required ReadingStatus? readingStatus,
    required double? rating,
  }) async {
    calls++;

    if (shouldFail) {
      throw StateError('Error de prueba');
    }

    final original = currentBook;

    currentBook = Book(
      id: original.id,
      shelfId: original.shelfId,
      title: title.trim(),
      author: author.trim(),
      genre: genre,
      notes: notes,
      registeredAt: original.registeredAt,
      migratedAt: original.migratedAt,
      ownershipStatus: original.ownershipStatus,
      readingStatus: readingStatus,
      rating: rating,
    );

    return currentBook;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}

Book _testBook({bool owned = true}) {
  return Book(
    id: 7,
    shelfId: owned ? 2 : 1,
    title: 'El Hobbit',
    author: 'J. R. R. Tolkien',
    genre: 'Fantasía',
    registeredAt: DateTime.utc(2026, 1, 1),
    ownershipStatus: owned ? OwnershipStatus.owned : OwnershipStatus.wishlist,
    readingStatus: owned ? ReadingStatus.pending : null,
    rating: owned ? 9.5 : null,
  );
}

Widget _testApp(FakeBookRepository repository) {
  return ProviderScope(
    retry: (retryCount, error) => null,

    overrides: [
      bookRepositoryProvider.overrideWith((ref) async => repository),

      bookByIdProvider.overrideWith((ref, id) async {
        return repository.currentBook;
      }),

      booksByShelfProvider.overrideWith((ref, shelfId) async {
        return [repository.currentBook];
      }),

      copiesByBookProvider.overrideWith((ref, bookId) async {
        return <BookCopy>[];
      }),
    ],

    child: MaterialApp(
      home: ShelfScreen(
        shelfId: repository.currentBook.shelfId,
        title: repository.currentBook.isOwned ? 'Lo tengo' : 'Lo quiero',
      ),
    ),
  );
}

Future<void> _openEdit(
  WidgetTester tester,
  FakeBookRepository repository,
) async {
  await tester.pumpWidget(_testApp(repository));
  await tester.pumpAndSettle();

  await tester.tap(find.text('El Hobbit'));
  await tester.pumpAndSettle();

  await tester.tap(find.byTooltip('Editar libro'));

  await tester.pumpAndSettle();
}

Future<void> _enterText(WidgetTester tester, String key, String value) async {
  final field = find.byKey(ValueKey(key));

  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pump();
}

Future<void> _save(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();

  await tester.pumpAndSettle();

  final button = find.byKey(const ValueKey('saveChanges'));

  // Desplaza la lista hasta el botón.
  await tester.scrollUntilVisible(
    button,
    150,
    scrollable: find.byType(Scrollable).first,
  );

  await tester.ensureVisible(button);
  await tester.pumpAndSettle();

  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Carga los datos y actualiza el detalle y librero', (
    tester,
  ) async {
    final repository = FakeBookRepository(_testBook());

    await _openEdit(tester, repository);

    expect(find.text('Editar libro'), findsOneWidget);
    expect(find.text('El Hobbit'), findsOneWidget);
    expect(find.text('J. R. R. Tolkien'), findsOneWidget);

    await _enterText(tester, 'editTitle', 'El Hobbit revisado');

    await _enterText(tester, 'editRating', '10');

    await _save(tester);

    expect(repository.calls, 1);
    expect(repository.currentBook.id, 7);
    expect(repository.currentBook.rating, 10.0);

    expect(find.text('Detalle del libro'), findsOneWidget);

    expect(find.text('El Hobbit revisado'), findsOneWidget);

    expect(find.text('10,0/10'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('El Hobbit revisado'), findsOneWidget);

    expect(find.text('Pendiente · 10,0/10'), findsOneWidget);
  });

  testWidgets('Rechaza títulos vacíos durante la edición', (tester) async {
    final repository = FakeBookRepository(_testBook());

    await _openEdit(tester, repository);

    await _enterText(tester, 'editTitle', '');

    await _save(tester);

    expect(repository.calls, 0);

    expect(find.text('Este campo es obligatorio.'), findsOneWidget);

    expect(find.text('Editar libro'), findsOneWidget);
  });

  testWidgets('Permite editar un libro deseado', (tester) async {
    final repository = FakeBookRepository(_testBook(owned: false));

    await _openEdit(tester, repository);

    expect(find.byKey(const ValueKey('editReading')), findsNothing);

    expect(find.byKey(const ValueKey('editRating')), findsNothing);

    await _enterText(tester, 'editTitle', 'El Hobbit ilustrado');

    await _save(tester);

    expect(repository.calls, 1);
    expect(repository.currentBook.isOwned, isFalse);
    expect(repository.currentBook.readingStatus, isNull);
    expect(repository.currentBook.rating, isNull);

    expect(find.text('El Hobbit ilustrado'), findsOneWidget);
  });

  testWidgets('Conserva el formulario cuando falla la edición', (tester) async {
    final repository = FakeBookRepository(_testBook())..shouldFail = true;

    await _openEdit(tester, repository);

    await _enterText(tester, 'editTitle', 'Título modificado');

    await _save(tester);

    expect(repository.calls, 1);
    expect(repository.currentBook.title, 'El Hobbit');

    expect(find.text('Editar libro'), findsOneWidget);

    expect(find.text('No se pudieron guardar los cambios.'), findsOneWidget);

    repository.shouldFail = false;

    await _save(tester);

    expect(repository.calls, 2);

    expect(repository.currentBook.title, 'Título modificado');
  });
}
