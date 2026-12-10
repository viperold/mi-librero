import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/book.dart';
import '../providers/database_provider.dart';
import '../providers/library_providers.dart';

import 'book_form_screen.dart';
import 'book_detail_screen.dart';

class ShelfScreen extends ConsumerWidget {
  final int shelfId;
  final String title;

  const ShelfScreen({super.key, required this.shelfId, required this.title});

  // Obtiene el texto del estado del libro.
  String _getBookStatus(Book book) {
    if (!book.isOwned) {
      return 'Deseado';
    }

    final status = book.isRead ? 'Leído' : 'Pendiente';

    final rating = book.rating;

    if (rating == null) {
      return status;
    }

    final formattedRating = rating.toStringAsFixed(1).replaceAll('.', ',');

    return '$status · $formattedRating/10';
  }

  // Construye la pantalla de un librero vacío.
  Widget _buildEmptyState(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.menu_book_outlined, size: 80, color: colors.primary),

            const SizedBox(height: 16),

            Text(
              'Tu librero "$title" está vacío',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Aquí aparecerán tus libros.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  // Construye la lista de libros.
  Widget _buildBookList(BuildContext context, List<Book> books) {
    final colors = Theme.of(context).colorScheme;

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: books.length,
      separatorBuilder: (context, index) {
        return const SizedBox(height: 8);
      },
      itemBuilder: (context, index) {
        final book = books[index];

        return Card(
          child: ListTile(
            leading: Icon(
              Icons.menu_book_outlined,
              size: 36,
              color: colors.primary,
            ),

            title: Text(
              book.title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),

            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(book.author),

                const SizedBox(height: 4),

                Text(_getBookStatus(book)),
              ],
            ),

            isThreeLine: true,
            trailing: const Icon(Icons.chevron_right),

            onTap: () => _openBookDetail(context, book),
          ),
        );
      },
    );
  }

  Future<void> _openBookForm(BuildContext context) async {
    final book = await Navigator.push<Book>(
      context,
      MaterialPageRoute(
        builder: (context) => BookFormScreen(initialShelfId: shelfId),
      ),
    );

    if (!context.mounted || book == null) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Libro guardado correctamente.')),
    );
  }

  Future<void> _openBookDetail(BuildContext context, Book book) async {
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (context) => BookDetailScreen(bookId: book.id),
      ),
    );

    if (!context.mounted || deleted != true) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Libro eliminado correctamente.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;

    final booksAsync = ref.watch(booksByShelfProvider(shelfId));

    return Scaffold(
      appBar: AppBar(title: Text(title)),

      floatingActionButton: FloatingActionButton(
        tooltip: 'Agregar libro',
        onPressed: () => _openBookForm(context),
        child: const Icon(Icons.add),
      ),

      body: booksAsync.when(
        skipLoadingOnRefresh: false,

        loading: () {
          return const Center(child: CircularProgressIndicator());
        },

        error: (error, stackTrace) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: colors.error),

                  const SizedBox(height: 16),

                  const Text(
                    'No se pudieron cargar los libros.',
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 16),

                  FilledButton.icon(
                    onPressed: () {
                      ref.invalidate(databaseProvider);
                      ref.invalidate(booksByShelfProvider(shelfId));
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          );
        },

        data: (books) {
          if (books.isEmpty) {
            return _buildEmptyState(context);
          }

          return _buildBookList(context, books);
        },
      ),
    );
  }
}
