enum ShelfType { wishlist, owned, custom }

class Shelf {
  final int id;
  final String name;
  final ShelfType type;
  final DateTime createdAt;

  const Shelf({
    required this.id,
    required this.name,
    required this.type,
    required this.createdAt,
  });

  bool get isDefault {
    return type == ShelfType.wishlist || type == ShelfType.owned;
  }

  Shelf copyWith({String? name}) {
    return Shelf(
      id: id,
      name: name ?? this.name,
      type: type,
      createdAt: createdAt,
    );
  }
}
