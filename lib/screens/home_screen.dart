import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/shelf.dart';
import '../providers/library_providers.dart';

import 'shelf_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerWidget {
  final ValueNotifier<ThemeMode> themeNotifier;

  const HomeScreen({super.key, required this.themeNotifier});

  void _openShelf(BuildContext context, Shelf shelf) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ShelfScreen(shelfId: shelf.id, title: shelf.name),
      ),
    );
  }

  void _openSettings(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsScreen(themeNotifier: themeNotifier),
      ),
    );
  }

  IconData _getShelfIcon(ShelfType type) {
    switch (type) {
      case ShelfType.wishlist:
        return Icons.bookmark_outline;

      case ShelfType.owned:
        return Icons.library_books;

      case ShelfType.custom:
        return Icons.menu_book_outlined;
    }
  }

  String _getShelfSubtitle(ShelfType type) {
    switch (type) {
      case ShelfType.wishlist:
        return 'Libros que deseo tener';

      case ShelfType.owned:
        return 'Mi colección de libros';

      case ShelfType.custom:
        return 'Librero personalizado';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;

    final shelvesAsync = ref.watch(shelvesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Librero'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Configuración',
            onPressed: () => _openSettings(context),
          ),
        ],
      ),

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
                  Icon(Icons.error_outline, size: 64, color: colors.error),

                  const SizedBox(height: 16),

                  const Text(
                    'No se pudieron cargar los libreros.',
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 16),

                  FilledButton.icon(
                    onPressed: () {
                      ref.invalidate(shelvesProvider);
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          );
        },

        data: (shelves) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Mi biblioteca',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),

              const SizedBox(height: 24),

              if (shelves.isEmpty) const Text('Todavía no tienes libreros.'),

              for (final shelf in shelves) ...[
                Card(
                  child: ListTile(
                    leading: Icon(
                      _getShelfIcon(shelf.type),
                      size: 32,
                      color: colors.primary,
                    ),

                    title: Text(shelf.name),

                    subtitle: Text(_getShelfSubtitle(shelf.type)),

                    trailing: const Icon(Icons.chevron_right),

                    onTap: () => _openShelf(context, shelf),
                  ),
                ),

                const SizedBox(height: 12),
              ],
            ],
          );
        },
      ),
    );
  }
}
