import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mi_librero/main.dart';

void main() {
  testWidgets('La pantalla principal muestra ambos libreros', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MiLibreroApp());

    expect(find.text('Mi Librero'), findsOneWidget);
    expect(find.text('Lo quiero'), findsOneWidget);
    expect(find.text('Lo tengo'), findsOneWidget);
  });

  testWidgets('Permite cambiar entre modo oscuro y claro', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MiLibreroApp());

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
      MiLibreroApp(
        initialThemeMode: ThemeMode.dark,
        onThemeChanged: (mode) async {
          savedMode = mode;
        },
      ),
    );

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
}
