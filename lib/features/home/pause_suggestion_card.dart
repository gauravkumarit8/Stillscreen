import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/pause_suggestion.dart';
import '../../l10n/l10n.dart';

/// Suggests the mindful pause once. It is a short breathing pause before the
/// apps the person picks, and it works outside focus sessions too.
class PauseSuggestionCard extends ConsumerWidget {
  const PauseSuggestionCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final notifier = ref.read(pauseSuggestionDismissedProvider.notifier);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: stillTeal),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.pauseSuggestTitle,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(context.l10n.pauseSuggestBody),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton(
                onPressed: () async {
                  await notifier.dismiss();
                  if (context.mounted) context.push('/pause');
                },
                child: Text(context.l10n.setItUp),
              ),
              TextButton(
                onPressed: notifier.dismiss,
                child: Text(context.l10n.notNow),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
