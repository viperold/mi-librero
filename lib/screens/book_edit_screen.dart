import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/validation/book_form_validators.dart';
import '../models/book.dart';
import '../providers/library_providers.dart';
import '../providers/repository_providers.dart';

class BookEditScreen extends ConsumerStatefulWidget {
  final Book book;

  const BookEditScreen({super.key, required this.book});

  @override
  ConsumerState<BookEditScreen> createState() {
    return _BookEditScreenState();
  }
}

class _BookEditScreenState extends ConsumerState<BookEditScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _authorController;
  late final TextEditingController _genreController;
  late final TextEditingController _notesController;
  late final TextEditingController _ratingController;

  late ReadingStatus _readingStatus;

  bool _saving = false;

  @override
  void initState() {
    super.initState();

    final book = widget.book;

    _titleController = TextEditingController(text: book.title);

    _authorController = TextEditingController(text: book.author);

    _genreController = TextEditingController(text: book.genre ?? '');

    _notesController = TextEditingController(text: book.notes ?? '');

    _ratingController = TextEditingController(
      text: book.rating?.toStringAsFixed(1).replaceAll('.', ',') ?? '',
    );

    _readingStatus = book.readingStatus ?? ReadingStatus.pending;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _genreController.dispose();
    _notesController.dispose();
    _ratingController.dispose();

    super.dispose();
  }

  Widget _buildField({
    required String id,
    required String label,
    required TextEditingController controller,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        key: ValueKey(id),
        controller: controller,
        enabled: !_saving,
        validator: validator,
        keyboardType: keyboardType,
        maxLines: maxLines,

        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  // Guarda los cambios del libro.
  Future<void> _save() async {
    if (_saving) {
      return;
    }

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final book = widget.book;

    setState(() {
      _saving = true;
    });

    try {
      final repository = await ref.read(bookRepositoryProvider.future);

      if (!mounted) {
        return;
      }

      final updated = await repository.updateBookInformation(
        id: book.id,
        title: _titleController.text,
        author: _authorController.text,
        genre: _genreController.text,
        notes: _notesController.text,

        readingStatus: book.isOwned ? _readingStatus : null,

        rating: book.isOwned
            ? double.tryParse(
                _ratingController.text.trim().replaceAll(',', '.'),
              )
            : null,
      );

      if (!mounted) {
        return;
      }

      // Actualiza las consultas relacionadas.
      ref.invalidate(booksProvider);

      ref.invalidate(bookByIdProvider(updated.id));

      ref.invalidate(booksByShelfProvider(updated.shelfId));

      if (book.shelfId != updated.shelfId) {
        ref.invalidate(booksByShelfProvider(book.shelfId));
      }

      setState(() {
        _saving = false;
      });

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _saving = false;
      });

      debugPrint('Error al editar libro: $error');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudieron guardar los cambios.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;

    return PopScope(
      canPop: !_saving,

      child: Scaffold(
        appBar: AppBar(title: const Text('Editar libro')),

        body: Form(
          key: _formKey,

          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Información general',
                style: Theme.of(context).textTheme.titleLarge,
              ),

              const SizedBox(height: 8),

              Text(book.isOwned ? 'Libro adquirido' : 'Libro deseado'),

              const SizedBox(height: 24),

              _buildField(
                id: 'editTitle',
                label: 'Título *',
                controller: _titleController,
                validator: BookFormValidators.requiredText,
              ),

              _buildField(
                id: 'editAuthor',
                label: 'Autor *',
                controller: _authorController,
                validator: BookFormValidators.requiredText,
              ),

              _buildField(
                id: 'editGenre',
                label: 'Género',
                controller: _genreController,
              ),

              if (book.isOwned) ...[
                DropdownButtonFormField<ReadingStatus>(
                  key: const ValueKey('editReading'),

                  initialValue: _readingStatus,

                  decoration: const InputDecoration(
                    labelText: 'Estado de lectura',
                    border: OutlineInputBorder(),
                  ),

                  items: const [
                    DropdownMenuItem(
                      value: ReadingStatus.pending,
                      child: Text('Pendiente'),
                    ),
                    DropdownMenuItem(
                      value: ReadingStatus.read,
                      child: Text('Leído'),
                    ),
                  ],

                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value == null) {
                            return;
                          }

                          setState(() {
                            _readingStatus = value;
                          });
                        },
                ),

                const SizedBox(height: 16),

                _buildField(
                  id: 'editRating',
                  label: 'Clasificación (1 a 10)',
                  controller: _ratingController,
                  validator: BookFormValidators.rating,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ],

              _buildField(
                id: 'editNotes',
                label: 'Notas del libro',
                controller: _notesController,
                maxLines: 3,
              ),

              const SizedBox(height: 16),

              FilledButton.icon(
                key: const ValueKey('saveChanges'),

                onPressed: _saving ? null : _save,

                icon: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),

                label: Text(_saving ? 'Guardando...' : 'Guardar cambios'),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
