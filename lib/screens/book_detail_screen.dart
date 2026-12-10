import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/book.dart';
import '../models/book_copy.dart';
import '../providers/database_provider.dart';
import '../providers/library_providers.dart';

import 'book_edit_screen.dart';
import '../providers/repository_providers.dart';

class BookDetailScreen extends ConsumerStatefulWidget {
  final int bookId;

  const BookDetailScreen({super.key, required this.bookId});

  @override
  ConsumerState<BookDetailScreen> createState() {
    return _BookDetailScreenState();
  }
}

class _BookDetailScreenState extends ConsumerState<BookDetailScreen> {
  bool _deleting = false;

  int get bookId => widget.bookId;

  // Formatea las fechas para mostrarlas al usuario.
  String _formatDate(DateTime? date) {
    if (date == null) {
      return 'Sin registrar';
    }

    final local = date.toLocal();

    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');

    return '$day/$month/${local.year}';
  }

  // Formatea la clasificación.
  String _formatRating(double? rating) {
    if (rating == null) {
      return 'Sin clasificación';
    }

    return '${rating.toStringAsFixed(1).replaceAll('.', ',')}/10';
  }

  Future<void> _deleteBook(Book book) async {
    if (_deleting) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: Icon(
            Icons.delete_outline,
            color: Theme.of(dialogContext).colorScheme.error,
          ),

          title: const Text('¿Eliminar libro?'),

          content: Text(
            'Se eliminará "${book.title}" y todos '
            'sus ejemplares asociados.\n\n'
            'Esta acción no se puede deshacer.',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancelar'),
            ),

            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,

                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),

              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },

              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true || _deleting) {
      return;
    }

    setState(() {
      _deleting = true;
    });

    try {
      final repository = await ref.read(bookRepositoryProvider.future);

      if (!mounted) {
        return;
      }

      await repository.delete(book.id);

      if (!mounted) {
        return;
      }

      // Actualiza las consultas relacionadas.
      ref.invalidate(booksProvider);

      ref.invalidate(booksByShelfProvider(book.shelfId));

      ref.invalidate(bookByIdProvider(book.id));

      ref.invalidate(copiesByBookProvider(book.id));

      setState(() {
        _deleting = false;
      });

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _deleting = false;
      });

      debugPrint('Error al eliminar libro: $error');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo eliminar el libro.')),
      );
    }
  }

  // Construye un campo de información reutilizable.
  Widget _buildField(String label, String? value) {
    final text = value == null || value.trim().isEmpty
        ? 'Sin registrar'
        : value;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),

          const SizedBox(height: 4),

          Text(text),
        ],
      ),
    );
  }

  // Construye el encabezado del libro.
  Widget _buildHeader(BuildContext context, Book book) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 100,
          height: 140,
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),

          child: Icon(
            Icons.menu_book_outlined,
            size: 48,
            color: colors.onPrimaryContainer,
          ),
        ),

        const SizedBox(width: 16),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                book.title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Text(book.author, style: Theme.of(context).textTheme.titleMedium),

              if (book.genre != null) ...[
                const SizedBox(height: 8),
                Text(book.genre!),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // Construye la información general del libro.
  Widget _buildBookInformation(BuildContext context, Book book) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Información general',
              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 16),

            _buildField('Propiedad', book.isOwned ? 'Adquirido' : 'Deseado'),

            if (book.isOwned) ...[
              _buildField(
                'Estado de lectura',
                book.isRead ? 'Leído' : 'Pendiente',
              ),

              _buildField('Clasificación', _formatRating(book.rating)),
            ],

            _buildField('Fecha de registro', _formatDate(book.registeredAt)),

            if (book.migratedAt != null)
              _buildField('Fecha de migración', _formatDate(book.migratedAt)),

            _buildField('Notas del libro', book.notes),
          ],
        ),
      ),
    );
  }

  // Construye la tarjeta de un ejemplar.
  Widget _buildCopyCard(
    BuildContext context,
    BookCopy copy,
    int index,
    bool isOwned,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.library_books_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),

                const SizedBox(width: 12),

                Text(
                  'Ejemplar ${index + 1}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),

            const Divider(),

            if (isOwned) _buildField('ISBN', copy.isbn),

            _buildField('Editorial', copy.publisher),

            _buildField('Edición', copy.edition),

            _buildField('Formato', copy.format),

            _buildField('Cantidad de páginas', copy.pages?.toString()),

            if (isOwned)
              _buildField('Fecha de adquisición', _formatDate(copy.acquiredAt)),

            _buildField('Notas del ejemplar', copy.notes),
          ],
        ),
      ),
    );
  }

  // Construye un mensaje de error reutilizable.
  Widget _buildError(
    BuildContext context,
    String message,
    VoidCallback onRetry,
  ) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline,
            size: 48,
            color: Theme.of(context).colorScheme.error,
          ),

          const SizedBox(height: 16),

          Text(message, textAlign: TextAlign.center),

          const SizedBox(height: 16),

          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  // Construye la sección de ejemplares.
  Widget _buildCopies(BuildContext context, WidgetRef ref, Book book) {
    final copiesAsync = ref.watch(copiesByBookProvider(book.id));

    return copiesAsync.when(
      skipLoadingOnRefresh: false,

      loading: () {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(),
          ),
        );
      },

      error: (error, stackTrace) {
        return _buildError(
          context,
          'No se pudieron cargar los ejemplares.',
          () {
            ref.invalidate(databaseProvider);

            ref.invalidate(copiesByBookProvider(book.id));
          },
        );
      },

      data: (copies) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Ejemplares (${copies.length})',
              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 16),

            if (copies.isEmpty)
              const Text('Este libro no tiene ejemplares registrados.'),

            for (var index = 0; index < copies.length; index++)
              _buildCopyCard(context, copies[index], index, book.isOwned),
          ],
        );
      },
    );
  }

  Future<void> _openEditScreen(BuildContext context, Book book) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(builder: (context) => BookEditScreen(book: book)),
    );

    if (!context.mounted || saved != true) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cambios guardados correctamente.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookAsync = ref.watch(bookByIdProvider(bookId));

    final currentBook = bookAsync.asData?.value;

    return PopScope(
      canPop: !_deleting,

      child: Scaffold(
        appBar: AppBar(
          title: const Text('Detalle del libro'),

          automaticallyImplyLeading: !_deleting,

          actions: [
            if (currentBook != null) ...[
              IconButton(
                tooltip: 'Editar libro',

                icon: const Icon(Icons.edit_outlined),

                onPressed: _deleting
                    ? null
                    : () {
                        _openEditScreen(context, currentBook);
                      },
              ),

              IconButton(
                tooltip: 'Eliminar libro',

                icon: Icon(
                  Icons.delete_outline,
                  color: Theme.of(context).colorScheme.error,
                ),

                onPressed: _deleting ? null : () => _deleteBook(currentBook),
              ),
            ],
          ],
        ),

        body: _deleting
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),

                    SizedBox(height: 16),

                    Text('Eliminando libro...'),
                  ],
                ),
              )
            : bookAsync.when(
                skipLoadingOnRefresh: false,

                loading: () {
                  return const Center(child: CircularProgressIndicator());
                },

                error: (error, stackTrace) {
                  return Center(
                    child: _buildError(
                      context,
                      'No se pudo cargar el libro.',
                      () {
                        ref.invalidate(databaseProvider);

                        ref.invalidate(bookByIdProvider(bookId));
                      },
                    ),
                  );
                },

                data: (book) {
                  if (book == null) {
                    return const Center(child: Text('El libro no existe.'));
                  }

                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(20),

                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,

                      children: [
                        _buildHeader(context, book),

                        const SizedBox(height: 24),

                        _buildBookInformation(context, book),

                        const SizedBox(height: 24),

                        _buildCopies(context, ref, book),

                        const SizedBox(height: 24),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
