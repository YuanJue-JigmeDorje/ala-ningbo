import 'package:sqflite/sqflite.dart';
import '../models/entry.dart';

class FavoriteDao {
  const FavoriteDao(this._db);
  final Database _db;

  Future<void> add(int entryId) async {
    await _db.execute(
      'INSERT OR IGNORE INTO favorites (entry_id, added_at) VALUES (?, ?)',
      [entryId, DateTime.now().millisecondsSinceEpoch],
    );
  }

  Future<void> remove(int entryId) async {
    await _db.delete('favorites', where: 'entry_id = ?', whereArgs: [entryId]);
  }

  Future<bool> isFavorited(int entryId) async {
    final rows = await _db.query(
      'favorites',
      where: 'entry_id = ?',
      whereArgs: [entryId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<List<Entry>> getAll({bool sortByWupin = false}) async {
    final orderBy = sortByWupin
        ? '(SELECT wupin FROM pronunciations WHERE entry_id = e.id AND region IS NULL LIMIT 1) ASC'
        : 'f.added_at DESC';
    final rows = await _db.rawQuery('''
      SELECT e.id, e.traditional, e.simplified, e.entry_type, e.frequency,
             (SELECT wupin FROM pronunciations
              WHERE entry_id = e.id AND region IS NULL LIMIT 1) AS wupin,
             (SELECT definition FROM definitions
              WHERE entry_id = e.id AND definition IS NOT NULL LIMIT 1) AS definition
      FROM favorites f
      JOIN entries e ON e.id = f.entry_id
      ORDER BY $orderBy
    ''');
    return rows.map(Entry.fromMap).toList();
  }
}
