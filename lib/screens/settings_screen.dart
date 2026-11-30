import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  final ValueNotifier<ThemeMode> themeNotifier;

  const SettingsScreen({super.key, required this.themeNotifier});

  Widget _themeOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required ThemeMode mode,
    required ThemeMode currentMode,
  }) {
    final bool isSelected = currentMode == mode;

    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        selected: isSelected,
        trailing: isSelected
            ? const Icon(Icons.check_circle)
            : const Icon(Icons.circle_outlined),
        onTap: () {
          themeNotifier.value = mode;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ValueListenableBuilder<ThemeMode>(
        valueListenable: themeNotifier,
        builder: (context, currentMode, child) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Apariencia',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              const Text('Personaliza la apariencia de Mi Librero.'),
              const SizedBox(height: 24),

              _themeOption(
                title: 'Modo claro',
                subtitle: 'Colores claros y cálidos',
                icon: Icons.light_mode_outlined,
                mode: ThemeMode.light,
                currentMode: currentMode,
              ),

              _themeOption(
                title: 'Modo oscuro',
                subtitle: 'Colores oscuros y suaves',
                icon: Icons.dark_mode_outlined,
                mode: ThemeMode.dark,
                currentMode: currentMode,
              ),

              _themeOption(
                title: 'Según el sistema',
                subtitle: 'Utiliza el tema de tu dispositivo',
                icon: Icons.settings_suggest_outlined,
                mode: ThemeMode.system,
                currentMode: currentMode,
              ),
            ],
          );
        },
      ),
    );
  }
}
