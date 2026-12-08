import 'package:flutter/material.dart';
import 'core/storage/theme_preferences.dart';
import 'core/theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'data/database/app_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final themePreferences = ThemePreferences();

  ThemeMode savedTheme = ThemeMode.system;

  try {
    savedTheme = await themePreferences.loadTheme();
  } catch (error) {
    debugPrint('Error al cargar el tema: $error');
  }

  runApp(
    ProviderScope(
      child: MiLibreroApp(
        initialThemeMode: savedTheme,
        onThemeChanged: themePreferences.saveTheme,
      ),
    ),
  );

  try {
    await AppDatabase.instance.database;
  } catch (error) {
    debugPrint('Error al inicializar SQLite: $error');
  }
}

class MiLibreroApp extends StatefulWidget {
  final ThemeMode initialThemeMode;
  final Future<void> Function(ThemeMode)? onThemeChanged;

  const MiLibreroApp({
    super.key,
    this.initialThemeMode = ThemeMode.system,
    this.onThemeChanged,
  });

  @override
  State<MiLibreroApp> createState() {
    return _MiLibreroAppState();
  }
}

class _MiLibreroAppState extends State<MiLibreroApp> {
  late final ValueNotifier<ThemeMode> _themeNotifier;

  Future<void> _pendingSave = Future<void>.value();

  @override
  void initState() {
    super.initState();

    _themeNotifier = ValueNotifier(widget.initialThemeMode);

    _themeNotifier.addListener(_persistTheme);
  }

  void _persistTheme() {
    final saveTheme = widget.onThemeChanged;

    if (saveTheme == null) {
      return;
    }

    final mode = _themeNotifier.value;

    _pendingSave = _pendingSave.then((_) async {
      try {
        await saveTheme(mode);
      } catch (error) {
        debugPrint('Error al guardar el tema: $error');
      }
    });
  }

  @override
  void dispose() {
    _themeNotifier.removeListener(_persistTheme);
    _themeNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeNotifier,
      builder: (context, themeMode, child) {
        return MaterialApp(
          title: 'Mi Librero',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          home: HomeScreen(themeNotifier: _themeNotifier),
        );
      },
    );
  }
}
