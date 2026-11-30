enum OwnershipStatus { wishlist, owned }

enum ReadingStatus { pending, read }

class Book {
  final int id;
  final int shelfId;

  final String title;
  final String author;
  final String? genre;
  final String? notes;

  final DateTime registeredAt;
  final DateTime? migratedAt;

  final OwnershipStatus ownershipStatus;
  final ReadingStatus? readingStatus;
  final double? rating;

  Book({
    required this.id,
    required this.shelfId,
    required this.title,
    required this.author,
    required this.registeredAt,
    required this.ownershipStatus,
    this.genre,
    this.notes,
    this.migratedAt,
    ReadingStatus? readingStatus,
    this.rating,
  }) : readingStatus = ownershipStatus == OwnershipStatus.owned
           ? readingStatus ?? ReadingStatus.pending
           : readingStatus {
    if (title.trim().isEmpty) {
      throw ArgumentError('El título es obligatorio.');
    }

    if (author.trim().isEmpty) {
      throw ArgumentError('El autor es obligatorio.');
    }

    if (!isOwned && (this.readingStatus != null || rating != null)) {
      throw ArgumentError(
        'Un libro deseado no puede tener estado '
        'de lectura ni clasificación.',
      );
    }

    final value = rating;

    if (value != null) {
      if (!value.isFinite || value < 1 || value > 10) {
        throw ArgumentError('La clasificación debe estar entre 1 y 10.');
      }

      final scaled = value * 10;

      if ((scaled - scaled.round()).abs() > 0.00000001) {
        throw ArgumentError('La clasificación admite como máximo un decimal.');
      }
    }
  }

  bool get isOwned {
    return ownershipStatus == OwnershipStatus.owned;
  }

  bool get isRead {
    return readingStatus == ReadingStatus.read;
  }
}
