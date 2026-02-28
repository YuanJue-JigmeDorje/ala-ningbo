import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/db/database.dart';
import '../../core/db/entry_dao.dart';
import '../../core/db/favorite_dao.dart';
import '../../core/models/entry_detail.dart';
import '../../shared/widgets/source_badge.dart';
import '../favorites/favorites_page.dart' show favoritesRefreshProvider;
import 'widgets/regional_table.dart';

// ─── Provider ────────────────────────────────────────────────────────────────

final _dbProvider = FutureProvider((ref) => AppDatabase.instance);

final _detailFetcher = FutureProvider.family<EntryDetail?, int>((ref, id) async {
  final db = await ref.watch(_dbProvider.future);
  return EntryDao(db).getDetail(id);
});

final _isFavoriteProvider = StateProvider.family<bool, int>((ref, id) => false);

// ─── 頁面 ─────────────────────────────────────────────────────────────────────

class EntryDetailPage extends ConsumerStatefulWidget {
  const EntryDetailPage({super.key, required this.entryId});
  final int entryId;

  @override
  ConsumerState<EntryDetailPage> createState() => _EntryDetailPageState();
}

class _EntryDetailPageState extends ConsumerState<EntryDetailPage> {
  @override
  void initState() {
    super.initState();
    _loadFavoriteStatus();
  }

  Future<void> _loadFavoriteStatus() async {
    final db = await AppDatabase.instance;
    final fav = await FavoriteDao(db).isFavorited(widget.entryId);
    if (mounted) {
      ref.read(_isFavoriteProvider(widget.entryId).notifier).state = fav;
    }
  }

  Future<void> _toggleFavorite(EntryDetail detail) async {
    final db = await AppDatabase.instance;
    final dao = FavoriteDao(db);
    final current = ref.read(_isFavoriteProvider(widget.entryId));
    if (current) {
      await dao.remove(widget.entryId);
    } else {
      await dao.add(widget.entryId);
    }
    ref.read(_isFavoriteProvider(widget.entryId).notifier).state = !current;
    // 通知收藏列表重新查詢
    ref.read(favoritesRefreshProvider.notifier).state++;
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(_detailFetcher(widget.entryId));
    final isFavorite = ref.watch(_isFavoriteProvider(widget.entryId));

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        actions: [
          detailAsync.whenData((detail) {
            if (detail == null) return const SizedBox.shrink();
            return IconButton(
              icon: Icon(
                isFavorite ? Icons.bookmark : Icons.bookmark_border,
                color: isFavorite
                    ? Theme.of(context).colorScheme.primary
                    : null,
              ),
              onPressed: () => _toggleFavorite(detail),
            );
          }).value ?? const SizedBox.shrink(),
        ],
      ),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('錯誤：$e')),
        data: (detail) {
          if (detail == null) {
            return const Center(child: Text('找不到詞條'));
          }
          return _DetailBody(detail: detail);
        },
      ),
    );
  }
}

// ─── 詳情內容 ─────────────────────────────────────────────────────────────────

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.detail});
  final EntryDetail detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entry = detail.entry;
    final primary = detail.primaryPronunciation;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ── 詞頭卡 ──────────────────────────────────────────────────────────
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 繁簡體
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      entry.traditional,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (entry.simplified != null &&
                        entry.simplified != entry.traditional) ...[
                      const SizedBox(width: 12),
                      Text(
                        entry.simplified!,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        entry.typeLabel,
                        style: TextStyle(
                          color: theme.colorScheme.onPrimaryContainer,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                // 主要發音
                if (primary != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    primary.wupin,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontFamily: 'monospace',
                      letterSpacing: 1,
                    ),
                  ),
                  Text(
                    '甬城',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: Colors.grey),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // ── 地區發音 ─────────────────────────────────────────────────────────
        if (detail.pronunciations.isNotEmpty)
          RegionalTable(detail: detail),

        const SizedBox(height: 12),

        // ── 釋義 ─────────────────────────────────────────────────────────────
        if (detail.definitions.isNotEmpty)
          _DefinitionsSection(detail: detail),
      ],
    );
  }
}

class _DefinitionsSection extends StatelessWidget {
  const _DefinitionsSection({required this.detail});
  final EntryDetail detail;

  @override
  Widget build(BuildContext context) {
    // 有實際釋義文字的條目
    final defs =
        detail.definitions.where((d) => d.definition != null).toList();
    // 只有頁碼索引、無釋義文字的條目
    final refs = detail.definitions
        .where((d) => d.definition == null && d.pageNumber != null)
        .toList();

    if (defs.isEmpty && refs.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (defs.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              '釋義',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Colors.grey.shade600,
                  ),
            ),
          ),
          ...defs.map((def) => _DefCard(def: def)),
          const SizedBox(height: 12),
        ],
        if (refs.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              '書目索引',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Colors.grey.shade600,
                  ),
            ),
          ),
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(
                children: refs
                    .map((ref) => _RefRow(def: ref))
                    .toList(),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DefCard extends StatelessWidget {
  const _DefCard({required this.def});
  final dynamic def;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SourceBadge(def.sourceName),
            if (def.definition != null) ...[
              const SizedBox(height: 8),
              Text(def.definition!, style: theme.textTheme.bodyMedium),
            ],
            if (def.notes != null) ...[
              const SizedBox(height: 4),
              Text(
                def.notes!,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: Colors.grey.shade600),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RefRow extends StatelessWidget {
  const _RefRow({required this.def});
  final dynamic def;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SourceBadge(def.sourceName),
          const Spacer(),
          Text(
            'p. ${def.pageNumber}',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}
