import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/db/database.dart';
import '../../core/db/entry_dao.dart';
import '../../core/db/favorite_dao.dart';
import '../../core/db/history_dao.dart';
import '../../core/models/entry.dart';

// ─── 資料庫 ──────────────────────────────────────────────────────────────────

final databaseProvider = FutureProvider<Database>((ref) => AppDatabase.instance);

// ─── DAO providers ───────────────────────────────────────────────────────────

final entryDaoProvider = Provider<EntryDao>((ref) {
  throw StateError('entryDaoProvider used before database is ready');
});

final favoriteDaoProvider = Provider<FavoriteDao>((ref) {
  throw StateError('favoriteDaoProvider used before database is ready');
});

final historyDaoProvider = Provider<HistoryDao>((ref) {
  throw StateError('historyDaoProvider used before database is ready');
});

// ─── 搜尋狀態 ─────────────────────────────────────────────────────────────────

class SearchState {
  final String query;
  final String filter; // 'all' | 'char' | 'word' | 'idiom'
  final AsyncValue<List<Entry>> results;

  const SearchState({
    this.query = '',
    this.filter = 'all',
    this.results = const AsyncValue.data([]),
  });

  SearchState copyWith({
    String? query,
    String? filter,
    AsyncValue<List<Entry>>? results,
  }) =>
      SearchState(
        query: query ?? this.query,
        filter: filter ?? this.filter,
        results: results ?? this.results,
      );
}

class SearchNotifier extends StateNotifier<SearchState> {
  SearchNotifier(this._ref) : super(const SearchState());

  final Ref _ref;
  EntryDao? _dao;

  Future<EntryDao> _getDao() async {
    if (_dao != null) return _dao!;
    final db = await _ref.read(databaseProvider.future);
    _dao = EntryDao(db);
    return _dao!;
  }

  Future<void> search(String query) async {
    state = state.copyWith(
      query: query,
      results: const AsyncValue.loading(),
    );
    if (query.trim().isEmpty) {
      state = state.copyWith(results: const AsyncValue.data([]));
      return;
    }
    try {
      final dao = await _getDao();
      final results = await dao.search(query, filter: state.filter);
      state = state.copyWith(results: AsyncValue.data(results));

      // 記錄歷史
      final db = await _ref.read(databaseProvider.future);
      await HistoryDao(db).add(query);
    } catch (e, st) {
      state = state.copyWith(results: AsyncValue.error(e, st));
    }
  }

  Future<void> setFilter(String filter) async {
    state = state.copyWith(filter: filter);
    if (state.query.isNotEmpty) {
      await search(state.query);
    }
  }
}

final searchProvider = StateNotifierProvider<SearchNotifier, SearchState>(
  (ref) => SearchNotifier(ref),
);

// ─── 搜尋歷史 ─────────────────────────────────────────────────────────────────

final historyProvider = FutureProvider<List<String>>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return HistoryDao(db).getAll();
});

// ─── 收藏 ────────────────────────────────────────────────────────────────────

final favoritesProvider = FutureProvider.family<bool, int>((ref, entryId) async {
  final db = await ref.watch(databaseProvider.future);
  return FavoriteDao(db).isFavorited(entryId);
});

final favoritesListProvider = FutureProvider.family<List<Entry>, bool>(
  (ref, sortByWupin) async {
    final db = await ref.watch(databaseProvider.future);
    return FavoriteDao(db).getAll(sortByWupin: sortByWupin);
  },
);
