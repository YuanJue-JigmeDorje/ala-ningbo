import 'package:sqflite/sqflite.dart';

class HistoryDao {
  const HistoryDao(this._db);
  final Database _db;

  static const _maxHistory = 30;

  Future<void> add(String query) async {
    if (query.trim().isEmpty) return;
    final q = query.trim();

    // 先刪同一查詢的舊記錄，再插新的（確保最新排在最前）
    await _db.delete('search_history', where: 'query = ?', whereArgs: [q]);
    await _db.insert('search_history', {
      'query': q,
      'searched_at': DateTime.now().millisecondsSinceEpoch,
    });

    // 只保留最近 N 條
    await _db.execute('''
      DELETE FROM search_history WHERE id NOT IN (
        SELECT id FROM search_history ORDER BY searched_at DESC LIMIT $_maxHistory
      )
    ''');
  }

  Future<List<String>> getAll() async {
    final rows = await _db.query(
      'search_history',
      orderBy: 'searched_at DESC',
      limit: _maxHistory,
    );
    return rows.map((r) => r['query'] as String).toList();
  }

  Future<void> clear() async {
    await _db.delete('search_history');
  }
}
