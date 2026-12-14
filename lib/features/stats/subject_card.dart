import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/share/share_text.dart';
import '../../core/subjects.dart';

/// Time per subject over the last 7 days. Shows the top five.
class SubjectCard extends StatelessWidget {
  const SubjectCard({super.key, required this.totals});

  final List<SubjectMinutes> totals;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shown = totals.take(5).toList();
    final most = shown.first.minutes;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'By subject, last 7 days',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          for (final item in shown) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.subject,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(formatMinutes(item.minutes), style: text.bodySmall),
              ],
            ),
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: most == 0 ? 0 : item.minutes / most,
              minHeight: 8,
              color: stillTeal,
              backgroundColor: context.line,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
