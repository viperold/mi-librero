import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/book.dart';
import '../models/shelf.dart';
import '../providers/library_providers.dart';
import '../providers/service_providers.dart';

class BookFormScreen extends ConsumerStatefulWidget {
  final int initialShelfId;

  const BookFormScreen({super.key, required this.initialShelfId});

  @override
  ConsumerState<BookFormScreen> createState() {
    return _BookFormScreenState();
  }
}

class _BookFormScreenState extends ConsumerState<BookFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // Información del libro.
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _genreController = TextEditingController();
  final _notesController = TextEditingController();
  final _ratingController = TextEditingController();

  // Información del ejemplar.
  final _isbnController = TextEditingController();
  final _publisherController = TextEditingController();
  final _editionController = TextEditingController();
  final _formatController = TextEditingController();
  final _pagesController = TextEditingController();
  final _copyNotesController = TextEditingController();

  late int _selectedShelfId;

  OwnershipStatus _customOwnership = OwnershipStatus.owned;

  ReadingStatus _readingStatus = ReadingStatus.pending;

  DateTime? _acquiredAt;

  bool _saving = false;

  @override
  void initState() {
    super.initState();

    _selectedShelfId = widget.initialShelfId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _genreController.dispose();
    _notesController.dispose();
    _ratingController.dispose();
    _isbnController.dispose();
    _publisherController.dispose();
    _editionController.dispose();
    _formatController.dispose();
    _pagesController.dispose();
    _copyNotesController.dispose();

    super.dispose();
  }

  // Determina la propiedad según el tipo de librero.
  OwnershipStatus _getOwnership(Shelf shelf) {
    switch (shelf.type) {
      case ShelfType.wishlist:
        return OwnershipStatus.wishlist;

      case ShelfType.owned:
        return OwnershipStatus.owned;

      case ShelfType.custom:
        return _customOwnership;
    }
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Este campo es obligatorio.';
    }

    return null;
  }

  String? _pagesValidator(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return null;
    }

    final pages = int.tryParse(text);

    if (pages == null || pages <= 0) {
      return 'Ingresa una cantidad de páginas válida.';
    }

    return null;
  }

  String? _ratingValidator(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return null;
    }

    final rating = double.tryParse(text.replaceAll(',', '.'));

    if (rating == null || !rating.isFinite || rating < 1 || rating > 10) {
      return 'Ingresa una clasificación entre 1 y 10.';
    }

    if (!RegExp(r'^\d{1,2}([.,]\d)?$').hasMatch(text)) {
      return 'Utiliza como máximo un decimal.';
    }

    return null;
  }

  // Construye un campo reutilizable.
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

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    );
  }

  // Selecciona la fecha de adquisición.
  Future<void> _selectAcquiredDate() async {
    final now = DateTime.now();

    final selected = await showDatePicker(
      context: context,
      initialDate: _acquiredAt ?? now,
      firstDate: DateTime(1800),
      lastDate: now,
    );

    if (!mounted || selected == null) {
      return;
    }

    setState(() {
      _acquiredAt = selected;
    });
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  // Registra el libro y su ejemplar.
  Future<void> _save(Shelf shelf) async {
    if (_saving) {
      return;
    }

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final ownership = _getOwnership(shelf);

    final isOwned = ownership == OwnershipStatus.owned;

    setState(() {
      _saving = true;
    });

    try {
      final service = await ref.read(bookRegistrationServiceProvider.future);

      if (!mounted) {
        return;
      }

      final book = await service.register(
        shelfId: shelf.id,
        title: _titleController.text,
        author: _authorController.text,
        genre: _genreController.text,
        notes: _notesController.text,
        ownershipStatus: ownership,

        readingStatus: isOwned ? _readingStatus : null,

        rating: isOwned
            ? double.tryParse(
                _ratingController.text.trim().replaceAll(',', '.'),
              )
            : null,

        isbn: isOwned ? _isbnController.text : null,

        publisher: _publisherController.text,
        edition: _editionController.text,
        format: _formatController.text,

        pages: int.tryParse(_pagesController.text.trim()),

        acquiredAt: isOwned ? _acquiredAt : null,

        copyNotes: _copyNotesController.text,
      );

      if (!mounted) {
        return;
      }

      // Actualiza las consultas de Riverpod.
      ref.invalidate(booksProvider);

      ref.invalidate(booksByShelfProvider(book.shelfId));

      ref.invalidate(bookByIdProvider(book.id));

      ref.invalidate(copiesByBookProvider(book.id));

      setState(() {
        _saving = false;
      });

      Navigator.of(context).pop(book);
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _saving = false;
      });

      debugPrint('Error al registrar libro: $error');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo guardar el libro. Inténtalo nuevamente.'),
        ),
      );
    }
  }

  Widget _buildForm(List<Shelf> shelves) {
    if (shelves.isEmpty) {
      return const Center(child: Text('No hay libreros disponibles.'));
    }

    final matchingShelves = shelves.where(
      (shelf) => shelf.id == _selectedShelfId,
    );

    final selectedShelf = matchingShelves.isEmpty
        ? null
        : matchingShelves.first;

    final ownership = selectedShelf == null
        ? null
        : _getOwnership(selectedShelf);

    final isOwned = ownership == OwnershipStatus.owned;

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSectionTitle('Información general'),

            _buildField(
              id: 'bookTitle',
              label: 'Título *',
              controller: _titleController,
              validator: _requiredValidator,
            ),

            _buildField(
              id: 'bookAuthor',
              label: 'Autor *',
              controller: _authorController,
              validator: _requiredValidator,
            ),

            _buildField(
              id: 'bookGenre',
              label: 'Género',
              controller: _genreController,
            ),

            DropdownButtonFormField<int>(
              key: const ValueKey('shelfSelector'),
              initialValue: selectedShelf?.id,
              isExpanded: true,

              decoration: const InputDecoration(
                labelText: 'Librero',
                border: OutlineInputBorder(),
              ),

              items: shelves.map((shelf) {
                return DropdownMenuItem<int>(
                  value: shelf.id,
                  child: Text(shelf.name),
                );
              }).toList(),

              onChanged: _saving
                  ? null
                  : (value) {
                      if (value == null) {
                        return;
                      }

                      setState(() {
                        _selectedShelfId = value;
                      });
                    },
            ),

            const SizedBox(height: 16),

            if (selectedShelf?.type == ShelfType.custom)
              DropdownButtonFormField<OwnershipStatus>(
                key: const ValueKey('ownershipSelector'),
                initialValue: _customOwnership,

                decoration: const InputDecoration(
                  labelText: 'Propiedad',
                  border: OutlineInputBorder(),
                ),

                items: const [
                  DropdownMenuItem(
                    value: OwnershipStatus.wishlist,
                    child: Text('Deseado'),
                  ),
                  DropdownMenuItem(
                    value: OwnershipStatus.owned,
                    child: Text('Adquirido'),
                  ),
                ],

                onChanged: _saving
                    ? null
                    : (value) {
                        if (value == null) {
                          return;
                        }

                        setState(() {
                          _customOwnership = value;
                        });
                      },
              )
            else if (selectedShelf != null)
              Text(
                'Propiedad: ${isOwned ? 'Adquirido' : 'Deseado'}',
                style: Theme.of(context).textTheme.titleSmall,
              ),

            const SizedBox(height: 16),

            if (isOwned) ...[
              DropdownButtonFormField<ReadingStatus>(
                key: const ValueKey('readingSelector'),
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
                id: 'bookRating',
                label: 'Clasificación (1 a 10)',
                controller: _ratingController,
                validator: _ratingValidator,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ],

            _buildField(
              id: 'bookNotes',
              label: 'Notas del libro',
              controller: _notesController,
              maxLines: 3,
            ),

            const Divider(),

            _buildSectionTitle('Información del ejemplar'),

            if (isOwned)
              _buildField(
                id: 'copyIsbn',
                label: 'ISBN',
                controller: _isbnController,
              ),

            _buildField(
              id: 'copyPublisher',
              label: 'Editorial',
              controller: _publisherController,
            ),

            _buildField(
              id: 'copyEdition',
              label: 'Edición',
              controller: _editionController,
            ),

            _buildField(
              id: 'copyFormat',
              label: 'Formato',
              controller: _formatController,
            ),

            _buildField(
              id: 'copyPages',
              label: 'Cantidad de páginas',
              controller: _pagesController,
              keyboardType: TextInputType.number,
              validator: _pagesValidator,
            ),

            if (isOwned) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,

                leading: const Icon(Icons.calendar_today_outlined),

                title: const Text('Fecha de adquisición'),

                subtitle: Text(
                  _acquiredAt == null
                      ? 'Seleccionar fecha'
                      : _formatDate(_acquiredAt!),
                ),

                trailing: _acquiredAt != null
                    ? IconButton(
                        tooltip: 'Quitar fecha',
                        onPressed: _saving
                            ? null
                            : () {
                                setState(() {
                                  _acquiredAt = null;
                                });
                              },
                        icon: const Icon(Icons.clear),
                      )
                    : null,

                onTap: _saving ? null : _selectAcquiredDate,
              ),

              const SizedBox(height: 16),
            ],

            _buildField(
              id: 'copyNotes',
              label: 'Notas del ejemplar',
              controller: _copyNotesController,
              maxLines: 3,
            ),

            const SizedBox(height: 16),

            FilledButton.icon(
              key: const ValueKey('saveBook'),

              onPressed: _saving || selectedShelf == null
                  ? null
                  : () => _save(selectedShelf),

              icon: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),

              label: Text(_saving ? 'Guardando...' : 'Guardar libro'),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shelvesAsync = ref.watch(shelvesProvider);

    return PopScope(
      canPop: !_saving,

      child: Scaffold(
        appBar: AppBar(title: const Text('Agregar libro')),

        body: shelvesAsync.when(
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
                    const Text(
                      'No se pudieron cargar los libreros.',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 16),

                    FilledButton(
                      onPressed: () {
                        ref.invalidate(shelvesProvider);
                      },
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            );
          },

          data: _buildForm,
        ),
      ),
    );
  }
}
