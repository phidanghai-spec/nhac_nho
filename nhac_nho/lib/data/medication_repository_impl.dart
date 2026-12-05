// Triển khai MedicationRepository sử dụng AppDatabase (sqflite).

import 'package:sqflite/sqflite.dart';

import '../../domain/entities/medication_item.dart';
import '../../domain/repositories/medication_repository.dart';
import 'db/app_database.dart';

class MedicationRepositoryImpl implements MedicationRepository {
  MedicationRepositoryImpl(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<List<MedicationItem>> getAll() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.medicationsTable,
      orderBy: 'hour ASC, minute ASC, id ASC',
    );
    return rows.map(MedicationItem.fromMap).toList();
  }

  @override
  Future<MedicationItem?> getById(int id) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.medicationsTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return MedicationItem.fromMap(rows.first);
  }

  @override
  Future<int> insert(MedicationItem item) async {
    final db = await _appDatabase.database;
    final map = item.toMap()..remove('id');
    return db.insert(
      AppDatabase.medicationsTable,
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> update(MedicationItem item) async {
    if (item.id == null) {
      throw ArgumentError('MedicationItem id cannot be null on update');
    }
    final db = await _appDatabase.database;
    await db.update(
      AppDatabase.medicationsTable,
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  @override
  Future<void> delete(int id) async {
    final db = await _appDatabase.database;
    await db.delete(
      AppDatabase.medicationsTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> adjustStock(int id, int delta) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        AppDatabase.medicationsTable,
        columns: ['remainingDoses'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final current = rows.first['remainingDoses'] as int?;
      if (current == null) return;
      final next = (current + delta) < 0 ? 0 : (current + delta);
      await txn.update(
        AppDatabase.medicationsTable,
        {'remainingDoses': next},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }
}
