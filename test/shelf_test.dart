import 'package:flutter_test/flutter_test.dart';
import 'package:mi_librero/models/shelf.dart';

void main() {
  group('Modelo Shelf', () {
    test('Identifica los libreros predeterminados', () {
      final wishlist = Shelf(
        id: 1,
        name: 'Lo quiero',
        type: ShelfType.wishlist,
        createdAt: DateTime(2026, 1, 1),
      );

      final owned = Shelf(
        id: 2,
        name: 'Lo tengo',
        type: ShelfType.owned,
        createdAt: DateTime(2026, 1, 1),
      );

      expect(wishlist.isDefault, isTrue);
      expect(owned.isDefault, isTrue);
    });

    test('Identifica un librero personalizado', () {
      final shelf = Shelf(
        id: 3,
        name: 'Fantasía',
        type: ShelfType.custom,
        createdAt: DateTime(2026, 1, 1),
      );

      expect(shelf.isDefault, isFalse);
    });

    test('Permite renombrar sin perder información', () {
      final original = Shelf(
        id: 1,
        name: 'Lo quiero',
        type: ShelfType.wishlist,
        createdAt: DateTime(2026, 1, 1),
      );

      final renamed = original.copyWith(name: 'Próximas compras');

      expect(renamed.name, 'Próximas compras');
      expect(renamed.id, original.id);
      expect(renamed.type, original.type);
      expect(renamed.createdAt, original.createdAt);
      expect(renamed.isDefault, isTrue);
      expect(original.name, 'Lo quiero');
    });
  });
}
