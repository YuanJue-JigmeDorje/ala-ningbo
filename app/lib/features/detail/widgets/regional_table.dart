import 'package:flutter/material.dart';
import '../../../core/models/entry_detail.dart';

class RegionalTable extends StatefulWidget {
  const RegionalTable({super.key, required this.detail});
  final EntryDetail detail;

  @override
  State<RegionalTable> createState() => _RegionalTableState();
}

class _RegionalTableState extends State<RegionalTable> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final detail = widget.detail;
    final theme = Theme.of(context);

    // 甬城發音（region IS NULL）
    final yongchengProns =
        detail.pronunciations.where((p) => p.region == null).toList();

    // 地區變體
    final regional = detail.regionalPronunciations;

    // 若無任何地區變體，只顯示甬城（已在主卡顯示過），不重複
    if (regional.isEmpty && yongchengProns.length <= 1) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          // 標題列（可展開/收合）
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Text(
                    '地區發音',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(color: Colors.grey.shade600),
                  ),
                  const Spacer(),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: Colors.grey,
                  ),
                ],
              ),
            ),
          ),

          if (_expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Table(
                columnWidths: const {
                  0: IntrinsicColumnWidth(),
                  1: FlexColumnWidth(),
                },
                children: [
                  // 甬城（可能有多個讀音）
                  ...yongchengProns.map(
                    (p) => _buildRow(context, '甬城', p.wupin,
                        isHighlighted: true),
                  ),
                  // 各地區
                  ...regional.map(
                    (p) => _buildRow(context, p.regionLabel, p.wupin),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  TableRow _buildRow(BuildContext context, String region, String wupin,
      {bool isHighlighted = false}) {
    final theme = Theme.of(context);
    final style = isHighlighted
        ? theme.textTheme.bodyMedium
            ?.copyWith(color: theme.colorScheme.primary)
        : theme.textTheme.bodyMedium;

    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Text(
            region,
            style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Text(wupin, style: style?.copyWith(fontFamily: 'monospace')),
        ),
      ],
    );
  }
}
