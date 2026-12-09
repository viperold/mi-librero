import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mi_librero/models/book.dart';
import 'package:mi_librero/models/shelf.dart';
import 'package:mi_librero/data/services/book_registration_service.dart';
import 'package:mi_librero/providers/library_providers.dart';
import 'package:mi_librero/providers/service_providers.dart';
import 'package:mi_librero/screens/shelf_screen.dart';

// Servicio simulado para las pruebas de interfaz.
class FakeBookRegistrationService implements BookRegistrationService {
  int calls = 0;

  bool shouldFail = false;

  Book? savedBook;

  String? savedIsbn;
  int? savedPages;

  @override
  Future<Book> register({
    required int shelfId,
    required String title,
    required String author,
    required OwnershipStatus ownershipStatus,
    String? genre,
    String? notes,
    ReadingStatus? readingStatus,
    double? rating,
    String? isbn,
    String? publisher,
    String? edition,
    String? format,
    int? pages,
    String? coverPath,
    DateTime? acquiredAt,
    String? copyNotes,
  }) async {
    calls++;

    if (shouldFail) {
      throw StateError('Error simulado');
    }

    savedIsbn = isbn;
    savedPages = pages;

    final book = Book(
      id: 1,
      shelfId: shelfId,
      title: title.trim(),
      author: author.trim(),
      registeredAt: DateTime.utc(2026, 1, 1),
      ownershipStatus: ownershipStatus,
      genre: genre,
      notes: notes,
      readingStatus: readingStatus,
      rating: rating,
    );

    savedBook = book;

    return book;
  }
}

Widget _testApp(FakeBookRegistrationService service, {int shelfId = 2}) {
  return ProviderScope(
    retry: (retryCount, error) => null,

    overrides: [
      shelvesProvider.overrideWith((ref) async {
        return [
          Shelf(
            id: 1,
            name: 'Lo quiero',
            type: ShelfType.wishlist,
            createdAt: DateTime.utc(2026, 1, 1),
          ),
          Shelf(
            id: 2,
            name: 'Lo tengo',
            type: ShelfType.owned,
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        ];
      }),

      booksByShelfProvider.overrideWith((ref, requestedShelfId) async {
        final book = service.savedBook;

        if (book != null && book.shelfId == requestedShelfId) {
          return [book];
        }

        return <Book>[];
      }),

      bookRegistrationServiceProvider.overrideWith((ref) async => service),
    ],

    child: MaterialApp(
      home: ShelfScreen(
        shelfId: shelfId,
        title: shelfId == 1 ? 'Lo quiero' : 'Lo tengo',
      ),
    ),
  );
}

Future<void> _openForm(
  WidgetTester tester,
  FakeBookRegistrationService service, {
  int shelfId = 2,
}) async {
  await tester.pumpWidget(_testApp(service, shelfId: shelfId));

  await tester.pumpAndSettle();

  await tester.tap(find.byTooltip('Agregar libro'));

  await tester.pumpAndSettle();
}

Future<void> _enterText(WidgetTester tester, String key, String value) async {
  final field = find.byKey(ValueKey(key));

  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pump();
}

Future<void> _save(WidgetTester tester) async {
  final button = find.byKey(const ValueKey('saveBook'));

  FocusManager.instance.primaryFocus?.unfocus();

  await tester.pumpAndSettle();

  await tester.ensureVisible(button);
  await tester.pumpAndSettle();

  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Valida los campos obligatorios', (tester) async {
    final service = FakeBookRegistrationService();

    await _openForm(tester, service);

    await _save(tester);

    expect(find.text('Este campo es obligatorio.'), findsNWidgets(2));

    expect(service.calls, 0);

    expect(find.text('Agregar libro'), findsOneWidget);
  });

  testWidgets('Registra un libro adquirido y actualiza el librero', (
    tester,
  ) async {
    final service = FakeBookRegistrationService();

    await _openForm(tester, service);

    await _enterText(tester, 'bookTitle', 'El Hobbit');

    await _enterText(tester, 'bookAuthor', 'J. R. R. Tolkien');

    await _enterText(tester, 'bookRating', '9,5');

    await _enterText(tester, 'copyPages', '320');

    await _save(tester);

    expect(service.calls, 1);
    expect(service.savedBook?.title, 'El Hobbit');
    expect(service.savedBook?.shelfId, 2);
    expect(service.savedBook?.isOwned, isTrue);
    expect(service.savedBook?.rating, 9.5);
    expect(service.savedPages, 320);

    expect(find.text('El Hobbit'), findsOneWidget);

    expect(find.text('Libro guardado correctamente.'), findsOneWidget);
  });

  testWidgets('Registra libros deseados sin campos de adquisición', (
    tester,
  ) async {
    final service = FakeBookRegistrationService();

    await _openForm(tester, service, shelfId: 1);

    expect(find.byKey(const ValueKey('copyIsbn')), findsNothing);

    expect(find.byKey(const ValueKey('bookRating')), findsNothing);

    expect(find.byKey(const ValueKey('readingSelector')), findsNothing);

    expect(find.text('Fecha de adquisición'), findsNothing);

    await _enterText(tester, 'bookTitle', 'Dune');

    await _enterText(tester, 'bookAuthor', 'Frank Herbert');

    await _save(tester);

    expect(service.calls, 1);
    expect(service.savedBook?.isOwned, isFalse);
    expect(service.savedBook?.readingStatus, isNull);
    expect(service.savedBook?.rating, isNull);
    expect(service.savedIsbn, isNull);
    expect(find.text('Dune'), findsOneWidget);
  });

  testWidgets('Rechaza páginas y clasificación inválidas', (tester) async {
    final service = FakeBookRegistrationService();

    await _openForm(tester, service);

    await _enterText(tester, 'bookTitle', 'Libro de prueba');

    await _enterText(tester, 'bookAuthor', 'Autor de prueba');

    await _enterText(tester, 'bookRating', '11');

    await _enterText(tester, 'copyPages', '-10');

    await _save(tester);

    expect(service.calls, 0);

    expect(
      find.text('Ingresa una clasificación entre 1 y 10.'),
      findsOneWidget,
    );

    expect(
      find.text('Ingresa una cantidad de páginas válida.'),
      findsOneWidget,
    );
  });

  testWidgets('Conserva el formulario si falla el registro', (tester) async {
    final service = FakeBookRegistrationService()..shouldFail = true;

    await _openForm(tester, service);

    await _enterText(tester, 'bookTitle', 'El Hobbit');

    await _enterText(tester, 'bookAuthor', 'J. R. R. Tolkien');

    await _save(tester);

    expect(service.calls, 1);
    expect(service.savedBook, isNull);

    expect(find.text('Agregar libro'), findsOneWidget);

    expect(find.text('El Hobbit'), findsOneWidget);

    expect(
      find.text('No se pudo guardar el libro. Inténtalo nuevamente.'),
      findsOneWidget,
    );

    final button = tester.widget<FilledButton>(
      find.byKey(const ValueKey('saveBook')),
    );

    expect(button.onPressed, isNotNull);
  });
}
