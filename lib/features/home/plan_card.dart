import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/models.dart';
import '../../l10n/l10n.dart';

/// The way into the Plan screen: exam, study hours or wind-down, and apps.
class PlanCard extends StatelessWidget {
  const PlanCard({super.key, required this.mode});

  final UserMode? mode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final subtitle = mode == UserMode.student
        ? l10n.planCardStudent
        : l10n.planCardProfessional;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.push('/plan'),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.line),
        ),
        child: Row(
          children: [
            const Icon(Icons.event_note_outlined, color: stillTeal),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.planTitle,
                      style: text.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  Text(subtitle),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
