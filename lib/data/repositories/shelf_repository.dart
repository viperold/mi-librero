import 'package:sqflite/sqflite.dart';

import '../../models/shelf.dart';
import '../database/database_schema.dart';

class ShelfRepository {
  final Database _db;

  ShelfRepository(this._db);

  // Convierte un registro SQLite en un objeto Shelf.
  Shelf _fromMap(Map<String, Object?> map) {
    return Shelf(
      id: map['id'] as int,
      name: map['name'] as String,
      type: ShelfType.values.byName(map['type'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  // Obtiene todos los libreros.
  Future<List<Shelf>> getAll() async {
    final rows = await _db.query(DatabaseSchema.shelves, orderBy: 'id ASC');

    return rows.map(_fromMap).toList();
  }

  // Busca un librero mediante su identificador.
  Future<Shelf?> getById(int id) async {
    final rows = await _db.query(
      DatabaseSchema.shelves,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    return _fromMap(rows.first);
  }

  // Crea un librero personalizado.
  Future<Shelf> createCustom(String name) async {
    final cleanName = name.trim();

    if (cleanName.isEmpty) {
      throw ArgumentError('El nombre del librero es obligatorio.');
    }

    final createdAt = DateTime.now().toUtc();

    final id = await _db.insert(DatabaseSchema.shelves, {
      'name': cleanName,
      'type': ShelfType.custom.name,
      'created_at': createdAt.toIso8601String(),
    });

    return Shelf(
      id: id,
      name: cleanName,
      type: ShelfType.custom,
      createdAt: createdAt,
    );
  }

  // Permite renombrar cualquier librero.
  Future<void> rename(int id, String name) async {
    final cleanName = name.trim();

    if (cleanName.isEmpty) {
      throw ArgumentError('El nombre del librero es obligatorio.');
    }

    final updatedRows = await _db.update(
      DatabaseSchema.shelves,
      {'name': cleanName},
      where: 'id = ?',
      whereArgs: [id],
    );

    if (updatedRows == 0) {
      throw StateError('El librero no existe.');
    }
  }

  // Elimina únicamente libreros personalizados vacíos.
  Future<void> deleteCustom(int id) async {
    await _db.transaction((txn) async {
      final rows = await txn.query(
        DatabaseSchema.shelves,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (rows.isEmpty) {
        throw StateError('El librero no existe.');
      }

      final shelf = _fromMap(rows.first);

      if (shelf.isDefault) {
        throw StateError(
          'No se pueden eliminar los libreros '
          'predeterminados.',
        );
      }

      final books = await txn.query(
        DatabaseSchema.books,
        columns: ['id'],
        where: 'shelf_id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (books.isNotEmpty) {
        throw StateError(
          'Debes mover los libros antes de eliminar '
          'este librero.',
        );
      }

      await txn.delete(
        DatabaseSchema.shelves,
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }
}
