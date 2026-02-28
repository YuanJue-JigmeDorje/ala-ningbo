import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/db/database.dart';
import '../../core/db/entry_dao.dart';
import '../../core/models/entry.dart';
import '../search/widgets/entry_card.dart';

// ─── 分類層級定義 ──────────────────────────────────────────────────────────────
//
// 原始數據來自多個來源書目，使用不同字形（繁/簡）及命名慣例。
// 此處統一對應到語義分組，供瀏覽頁顯示。

class _CategoryGroup {
  const _CategoryGroup(this.name, this.rawCategories);
  final String name;
  final List<String> rawCategories;
}

const _kGroups = [
  _CategoryGroup('天文地理', ['天文', '天象', '地理']),
  _CategoryGroup('動植物', ['動物', '动物', '植物', '禽言', '屬動物']),
  _CategoryGroup('身體健康', [
    '身體', '身体', '疾病', '感覺', '感觉',
    '屬身體', '屬手', '屬足', '屬目', '屬口'
  ]),
  _CategoryGroup('飲食味道', ['食品', '味道', '气味', '臭味']),
  _CategoryGroup('衣物器具', [
    '衣飾', '服饰', '器具', '器物用具', '用品', '屬器物'
  ]),
  _CategoryGroup('建築交通', ['建築', '建筑', '交通']),
  _CategoryGroup('人稱稱謂', ['人稱', '称谓', '姓氏', '嫛婗語']),
  _CategoryGroup('時間數量', [
    '歲時', '时间', '數量', '数量', '等差', '繫數字者', '市語數詞'
  ]),
  _CategoryGroup('形態色彩', [
    '形態', '形态', '形狀詞', '性質', '性质',
    '顏色', '颜色', '聲音', '声音、情貌'
  ]),
  _CategoryGroup('動詞', [
    '動作詞', '与人事有关的动词', '与人体有关的动词', '其他动词', '屬行爲'
  ]),
  _CategoryGroup('虛詞', [
    '介詞', '介词、连词', '副词', '助詞', '代名',
    '感歎詞', '接續詞', '接尾語', '接頭語',
    '其他虚词（附象声词、词缀）', '虛助詞'
  ]),
  _CategoryGroup('其他', [
    '其他', '其他各地流入詞語', '英國流入詞語', '蘇滬流入詞語',
    '偏旁', '切音', '反語', '短语', '象形會意諧聲詞語',
    '屬事業', '屬意念', '屬水', '屬火', '名物詞', '事類'
  ]),
];

// ─── Providers ───────────────────────────────────────────────────────────────

final _initialsProvider = FutureProvider<List<String>>((ref) async {
  final db = await ref.watch(FutureProvider((r) => AppDatabase.instance).future);
  return EntryDao(db).getInitials();
});

final _dbForBrowse = FutureProvider((ref) => AppDatabase.instance);

// 以 group name 為 key，查詢對應的所有原始分類
final _categoryEntriesProvider =
    FutureProvider.family<List<Entry>, String>((ref, groupName) async {
  final db = await ref.watch(_dbForBrowse.future);
  final group = _kGroups.firstWhere(
    (g) => g.name == groupName,
    orElse: () => _CategoryGroup(groupName, [groupName]),
  );
  return EntryDao(db).getByCategoryGroup(group.rawCategories);
});

final _initialEntriesProvider =
    FutureProvider.family<List<Entry>, String>((ref, initial) async {
  final db = await ref.watch(_dbForBrowse.future);
  return EntryDao(db).getByInitial(initial);
});

// ─── 頁面 ─────────────────────────────────────────────────────────────────────

class BrowsePage extends StatelessWidget {
  const BrowsePage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('瀏覽'),
          bottom: const TabBar(
            tabs: [
              Tab(text: '按類別'),
              Tab(text: '按聲母'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _CategoryTab(),
            _InitialTab(),
          ],
        ),
      ),
    );
  }
}

// ─── 按類別 ───────────────────────────────────────────────────────────────────

class _CategoryTab extends StatelessWidget {
  const _CategoryTab();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 2.2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: _kGroups.length,
      itemBuilder: (context, i) => _CategoryChip(
        label: _kGroups[i].name,
        onTap: () => _openCategory(context, _kGroups[i].name),
      ),
    );
  }

  void _openCategory(BuildContext context, String groupName) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _EntryListSheet(
        title: groupName,
        provider: _categoryEntriesProvider(groupName),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

// ─── 按聲母 ───────────────────────────────────────────────────────────────────

class _InitialTab extends ConsumerWidget {
  const _InitialTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initialsAsync = ref.watch(_initialsProvider);

    return initialsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (initials) => ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: initials.length,
        itemBuilder: (context, i) => ListTile(
          title: Text(
            initials[i],
            style: const TextStyle(fontFamily: 'monospace'),
          ),
          onTap: () => showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (_) => _EntryListSheet(
              title: initials[i],
              provider: _initialEntriesProvider(initials[i]),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── 通用：底部詞條列表 ───────────────────────────────────────────────────────

class _EntryListSheet extends ConsumerWidget {
  const _EntryListSheet({required this.title, required this.provider});
  final String title;
  final ProviderListenable<AsyncValue<List<Entry>>> provider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync = ref.watch(provider);

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Text(title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        )),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: entriesAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (entries) => entries.isEmpty
                  ? const Center(child: Text('暫無詞條'))
                  : ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      itemCount: entries.length,
                      itemBuilder: (ctx, i) => EntryCard(
                        entry: entries[i],
                        onTap: () {
                          Navigator.pop(context);
                          context.push('/entry/${entries[i].id}');
                        },
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
