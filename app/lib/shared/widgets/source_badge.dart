import 'package:flutter/material.dart';
import '../../shared/theme.dart';

class SourceBadge extends StatelessWidget {
  const SourceBadge(this.sourceName, {super.key});
  final String sourceName;

  @override
  Widget build(BuildContext context) {
    final color = sourceColor(sourceName);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        sourceName,
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
