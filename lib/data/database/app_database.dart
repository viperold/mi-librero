import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'database_schema.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static const String _databaseName = 'mi_librero.db';
  static const int _databaseVersion = 1;

  Future<Database>? _database;

  Future<Database> get database {
    return _database ??= _initializeDatabase();
  }

  Future<Database> _initializeDatabase() async {
    try {
      final databasePath = await getDatabasesPath();

      final path = p.join(databasePath, _databaseName);

      return await openAt(path);
    } catch (_) {
      _database = null;
      rethrow;
    }
  }

  static Future<Database> openAt(String path, {DatabaseFactory? factory}) {
    return (factory ?? databaseFactory).openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _databaseVersion,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
      ),
    );
  }

  static Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute(DatabaseSchema.createShelves);
    await db.execute(DatabaseSchema.createBooks);
    await db.execute(DatabaseSchema.createBookCopies);

    await db.execute(DatabaseSchema.createDefaultShelfIndex);

    await db.execute(DatabaseSchema.createBookShelfIndex);

    await db.execute(DatabaseSchema.createCopyBookIndex);

    await _insertDefaultShelves(db);
  }

  static Future<void> _insertDefaultShelves(Database db) async {
    final now = DateTime.now().toUtc().toIso8601String();

    await db.insert(DatabaseSchema.shelves, {
      'name': 'Lo quiero',
      'type': 'wishlist',
      'created_at': now,
    });

    await db.insert(DatabaseSchema.shelves, {
      'name': 'Lo tengo',
      'type': 'owned',
      'created_at': now,
    });
  }
}
