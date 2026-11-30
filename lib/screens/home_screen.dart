import 'package:flutter/material.dart';
import 'shelf_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  final ValueNotifier<ThemeMode> themeNotifier;

  const HomeScreen({super.key, required this.themeNotifier});

  void _openShelf(BuildContext context, String title) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ShelfScreen(title: title)),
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

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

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
      body: ListView(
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

          Card(
            child: ListTile(
              leading: Icon(
                Icons.bookmark_outline,
                size: 32,
                color: colors.primary,
              ),
              title: const Text('Lo quiero'),
              subtitle: const Text('Libros que deseo tener'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openShelf(context, 'Lo quiero'),
            ),
          ),

          const SizedBox(height: 12),

          Card(
            child: ListTile(
              leading: Icon(
                Icons.library_books,
                size: 32,
                color: colors.primary,
              ),
              title: const Text('Lo tengo'),
              subtitle: const Text('Mi colección de libros'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openShelf(context, 'Lo tengo'),
            ),
          ),
        ],
      ),
    );
  }
}
