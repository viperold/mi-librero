import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/shelf.dart';
import '../models/book.dart';
import '../models/book_copy.dart';

import 'repository_providers.dart';

// Obtiene todos los libreros.
final shelvesProvider = FutureProvider<List<Shelf>>((ref) async {
  final repository = await ref.watch(shelfRepositoryProvider.future);

  return repository.getAll();
});

// Obtiene todos los libros.
final booksProvider = FutureProvider<List<Book>>((ref) async {
  final repository = await ref.watch(bookRepositoryProvider.future);

  return repository.getAll();
});

// Obtiene los libros de un librero específico.
final booksByShelfProvider = FutureProvider.family<List<Book>, int>((
  ref,
  shelfId,
) async {
  final repository = await ref.watch(bookRepositoryProvider.future);

  return repository.getByShelf(shelfId);
});

// Obtiene un libro específico.
final bookByIdProvider = FutureProvider.family<Book?, int>((ref, bookId) async {
  final repository = await ref.watch(bookRepositoryProvider.future);

  return repository.getById(bookId);
});

// Obtiene los ejemplares de un libro.
final copiesByBookProvider = FutureProvider.family<List<BookCopy>, int>((
  ref,
  bookId,
) async {
  final repository = await ref.watch(bookCopyRepositoryProvider.future);

  return repository.getByBook(bookId);
});
