import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/shelf_repository.dart';
import '../data/repositories/book_repository.dart';
import '../data/repositories/book_copy_repository.dart';

import 'database_provider.dart';

final shelfRepositoryProvider = FutureProvider<ShelfRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);

  return ShelfRepository(db);
});

final bookRepositoryProvider = FutureProvider<BookRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);

  return BookRepository(db);
});

final bookCopyRepositoryProvider = FutureProvider<BookCopyRepository>((
  ref,
) async {
  final db = await ref.watch(databaseProvider.future);

  return BookCopyRepository(db);
});
