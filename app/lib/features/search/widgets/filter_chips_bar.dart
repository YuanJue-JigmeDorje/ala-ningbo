import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../search_provider.dart';

class FilterChipsBar extends ConsumerWidget {
  const FilterChipsBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(searchProvider).filter;

    const filters = [
      ('all',   '全部'),
      ('char',  '字'),
      ('word',  '詞'),
      ('idiom', '俗語'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: filters.map((item) {
          final (value, label) = item;
          final selected = filter == value;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(label),
              selected: selected,
              onSelected: (_) =>
                  ref.read(searchProvider.notifier).setFilter(value),
            ),
          );
        }).toList(),
      ),
    );
  }
}
