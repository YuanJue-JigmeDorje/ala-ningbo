import 'package:sqflite/sqflite.dart';
import '../models/entry.dart';
import '../models/pronunciation.dart';
import '../models/definition.dart';
import '../models/entry_detail.dart';

class EntryDao {
  const EntryDao(this._db);
  final Database _db;

  static const _searchLimit = 60;

  // ─── 搜索 ───────────────────────────────────────────────────────────────────

  /// 判斷是否為吳拼查詢（純 ASCII）
  static bool _isWupinQuery(String query) =>
      RegExp(r'^[a-zA-Z0-9 ]+$').hasMatch(query);

  Future<List<Entry>> search(String query, {String filter = 'all'}) async {
    if (query.trim().isEmpty) return [];
    final q = query.trim().toLowerCase();

    if (_isWupinQuery(q)) {
      return _searchByWupin(q, filter: filter);
    } else {
      return _searchByHanzi(q, filter: filter);
    }
  }

  Future<List<Entry>> _searchByHanzi(String q, {required String filter}) async {
    final typeWhere = _typeWhere(filter);
    final rows = await _db.rawQuery('''
      SELECT e.id, e.traditional, e.simplified, e.entry_type, e.frequency,
             (SELECT wupin FROM pronunciations
              WHERE entry_id = e.id AND region IS NULL LIMIT 1) AS wupin,
             (SELECT definition FROM definitions
              WHERE entry_id = e.id AND definition IS NOT NULL LIMIT 1) AS definition
      FROM entries e
      WHERE (e.traditional LIKE ? OR e.simplified LIKE ?)
        $typeWhere
      ORDER BY
        CASE WHEN e.traditional = ? THEN 0 ELSE 1 END,
        e.frequency DESC
      LIMIT $_searchLimit
    ''', ['%$q%', '%$q%', q]);
    return rows.map(Entry.fromMap).toList();
  }

  Future<List<Entry>> _searchByWupin(String q, {required String filter}) async {
    final typeWhere = _typeWhere(filter);
    final rows = await _db.rawQuery('''
      SELECT DISTINCT e.id, e.traditional, e.simplified, e.entry_type, e.frequency,
             p.wupin,
             (SELECT definition FROM definitions
              WHERE entry_id = e.id AND definition IS NOT NULL LIMIT 1) AS definition
      FROM entries e
      JOIN pronunciations p ON p.entry_id = e.id
      WHERE p.wupin LIKE ?
        $typeWhere
      ORDER BY e.frequency DESC
      LIMIT $_searchLimit
    ''', ['%$q%']);
    return rows.map(Entry.fromMap).toList();
  }

  String _typeWhere(String filter) => switch (filter) {
        'char'  => "AND e.entry_type = 'char'",
        'word'  => "AND e.entry_type = 'word'",
        'idiom' => "AND e.entry_type = 'idiom'",
        _       => '',
      };

  // ─── 詞條詳情 ────────────────────────────────────────────────────────────────

  Future<EntryDetail?> getDetail(int id) async {
    final entryRows = await _db.rawQuery('''
      SELECT e.id, e.traditional, e.simplified, e.entry_type, e.frequency
      FROM entries e WHERE e.id = ?
    ''', [id]);

    if (entryRows.isEmpty) return null;
    final entry = Entry.fromMap(entryRows.first);

    final pronRows = await _db.rawQuery('''
      SELECT p.wupin, p.region, p.notes, s.name AS source_name
      FROM pronunciations p
      LEFT JOIN sources s ON s.id = p.source_id
      WHERE p.entry_id = ?
      ORDER BY CASE WHEN p.region IS NULL THEN 0 ELSE 1 END, p.region
    ''', [id]);

    final defRows = await _db.rawQuery('''
      SELECT d.definition, d.page_number, d.category, d.notes,
             s.name AS source_name
      FROM definitions d
      JOIN sources s ON s.id = d.source_id
      WHERE d.entry_id = ?
      ORDER BY s.id
    ''', [id]);

    return EntryDetail(
      entry: entry,
      pronunciations: pronRows.map(Pronunciation.fromMap).toList(),
      definitions: defRows.map(Definition.fromMap).toList(),
    );
  }

  // ─── 瀏覽：按類別 ──────────────────────────────────────────────────────────

  Future<List<String>> getCategories() async {
    final rows = await _db.rawQuery('''
      SELECT DISTINCT category FROM definitions
      WHERE category IS NOT NULL AND category != ''
      ORDER BY category
    ''');
    return rows.map((r) => r['category'] as String).toList();
  }

  Future<List<Entry>> getByCategoryGroup(List<String> categories) async {
    if (categories.isEmpty) return [];
    final placeholders = List.filled(categories.length, '?').join(', ');
    final rows = await _db.rawQuery('''
      SELECT DISTINCT e.id, e.traditional, e.simplified, e.entry_type, e.frequency,
             (SELECT wupin FROM pronunciations
              WHERE entry_id = e.id AND region IS NULL LIMIT 1) AS wupin,
             (SELECT definition FROM definitions
              WHERE entry_id = e.id AND definition IS NOT NULL LIMIT 1) AS definition
      FROM entries e
      JOIN definitions d ON d.entry_id = e.id
      WHERE d.category IN ($placeholders)
      ORDER BY e.frequency DESC
    ''', categories);
    return rows.map(Entry.fromMap).toList();
  }

  // ─── 瀏覽：按聲母 ──────────────────────────────────────────────────────────

  /// 取得所有出現過的吳拼聲母（前 1-4 個字母，截至第一個數字或空格）
  Future<List<String>> getInitials() async {
    final rows = await _db.rawQuery('''
      SELECT DISTINCT
        LOWER(TRIM(SUBSTR(wupin, 1,
          CASE
            WHEN INSTR(wupin, ' ') > 0 THEN INSTR(wupin, ' ') - 1
            ELSE LENGTH(wupin)
          END
        ))) AS syllable
      FROM pronunciations
      WHERE region IS NULL AND wupin IS NOT NULL
      ORDER BY syllable
    ''');
    // 只保留「第一個聲母音節」：去掉尾端數字
    return rows
        .map((r) => (r['syllable'] as String).replaceAll(RegExp(r'[0-9]$'), ''))
        .toSet()
        .toList()
      ..sort();
  }

  Future<List<Entry>> getByInitial(String initial) async {
    final rows = await _db.rawQuery('''
      SELECT DISTINCT e.id, e.traditional, e.simplified, e.entry_type, e.frequency,
             p.wupin,
             (SELECT definition FROM definitions
              WHERE entry_id = e.id AND definition IS NOT NULL LIMIT 1) AS definition
      FROM entries e
      JOIN pronunciations p ON p.entry_id = e.id
      WHERE p.region IS NULL
        AND (LOWER(p.wupin) LIKE ? OR LOWER(p.wupin) LIKE ?)
      ORDER BY p.wupin, e.frequency DESC
    ''', ['$initial%', '$initial[0-9]%']);
    return rows.map(Entry.fromMap).toList();
  }
}
