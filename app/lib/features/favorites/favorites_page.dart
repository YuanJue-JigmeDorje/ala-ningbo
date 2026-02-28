import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/db/database.dart';
import '../../core/db/favorite_dao.dart';
import '../../core/models/entry.dart';
import '../search/widgets/entry_card.dart';

// ─── Provider ────────────────────────────────────────────────────────────────

/// 每次收藏狀態改變時遞增，觸發收藏列表重新查詢。
/// detail_page.dart 在 toggle 後讀取並遞增此值。
final favoritesRefreshProvider = StateProvider<int>((ref) => 0);

final _sortByWupinProvider = StateProvider<bool>((ref) => false);

final _favListProvider = FutureProvider.autoDispose.family<List<Entry>, bool>(
  (ref, sortByWupin) async {
    ref.watch(favoritesRefreshProvider); // 監聽 refresh 信號
    final db = await ref.watch(
      FutureProvider((r) => AppDatabase.instance).future,
    );
    return FavoriteDao(db).getAll(sortByWupin: sortByWupin);
  },
);

// ─── 頁面 ─────────────────────────────────────────────────────────────────────

class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sortByWupin = ref.watch(_sortByWupinProvider);
    final favAsync = ref.watch(_favListProvider(sortByWupin));

    return Scaffold(
      appBar: AppBar(
        title: const Text('收藏'),
        actions: [
          // 排序切換
          IconButton(
            tooltip: sortByWupin ? '按時間排序' : '按吳拼排序',
            icon: Icon(
              sortByWupin ? Icons.access_time : Icons.sort_by_alpha,
            ),
            onPressed: () => ref
                .read(_sortByWupinProvider.notifier)
                .state = !sortByWupin,
          ),
        ],
      ),
      body: favAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (entries) {
          if (entries.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bookmark_border, size: 56, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('還沒有收藏',
                      style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            itemCount: entries.length,
            itemBuilder: (context, i) => EntryCard(
              entry: entries[i],
              onTap: () => context.push('/entry/${entries[i].id}'),
            ),
          );
        },
      ),
    );
  }
}
