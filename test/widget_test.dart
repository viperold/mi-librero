import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mi_librero/main.dart';
import 'package:mi_librero/models/shelf.dart';
import 'package:mi_librero/providers/library_providers.dart';

import 'package:mi_librero/models/book.dart';

List<Shelf> _testShelves() {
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
}

Widget _testApp({
  MiLibreroApp app = const MiLibreroApp(),
  Future<List<Shelf>> Function()? loadShelves,
}) {
  return ProviderScope(
    overrides: [
      shelvesProvider.overrideWith((ref) {
        return loadShelves?.call() ?? Future.value(_testShelves());
      }),

      booksByShelfProvider.overrideWith((ref, shelfId) async {
        return <Book>[];
      }),
    ],
    child: app,
  );
}

void main() {
  testWidgets('La pantalla principal muestra ambos libreros', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();

    expect(find.text('Mi Librero'), findsOneWidget);
    expect(find.text('Lo quiero'), findsOneWidget);
    expect(find.text('Lo tengo'), findsOneWidget);
  });

  testWidgets('Permite cambiar entre modo oscuro y claro', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configuración'));

    await tester.pumpAndSettle();

    expect(find.text('Apariencia'), findsOneWidget);

    await tester.tap(find.text('Modo oscuro'));
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.text('Apariencia'))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.text('Modo claro'));
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.text('Apariencia'))).brightness,
      Brightness.light,
    );
  });

  testWidgets('Recupera el tema inicial y comunica los cambios', (
    WidgetTester tester,
  ) async {
    ThemeMode? savedMode;

    await tester.pumpWidget(
      _testApp(
        app: MiLibreroApp(
          initialThemeMode: ThemeMode.dark,
          onThemeChanged: (mode) async {
            savedMode = mode;
          },
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.text('Mi biblioteca'))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.byTooltip('Configuración'));

    await tester.pumpAndSettle();

    await tester.tap(find.text('Modo claro'));
    await tester.pumpAndSettle();

    expect(savedMode, ThemeMode.light);
  });

  testWidgets('Muestra libreros personalizados dinámicamente', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _testApp(
        loadShelves: () async {
          return [
            ..._testShelves(),

            Shelf(
              id: 3,
              name: 'Fantasía',
              type: ShelfType.custom,
              createdAt: DateTime.utc(2026, 1, 1),
            ),
          ];
        },
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Lo quiero'), findsOneWidget);
    expect(find.text('Lo tengo'), findsOneWidget);
    expect(find.text('Fantasía'), findsOneWidget);

    expect(find.text('Librero personalizado'), findsOneWidget);
  });

  testWidgets('Muestra el indicador mientras carga los libreros', (
    WidgetTester tester,
  ) async {
    final completer = Completer<List<Shelf>>();

    await tester.pumpWidget(_testApp(loadShelves: () => completer.future));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(_testShelves());

    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);

    expect(find.text('Lo quiero'), findsOneWidget);
  });

  testWidgets('Permite navegar hacia un librero', (WidgetTester tester) async {
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lo tengo'));
    await tester.pumpAndSettle();

    expect(find.text('Tu librero "Lo tengo" está vacío'), findsOneWidget);

    expect(find.text('Aquí aparecerán tus libros.'), findsOneWidget);
  });
}
