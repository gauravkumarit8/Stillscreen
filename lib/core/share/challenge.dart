import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../app_config.dart';
import 'share_service.dart';

/// Opens the share sheet with a ready-made "7-day focus challenge" message.
Future<void> shareChallenge(
  BuildContext context,
  WidgetRef ref, {
  int streak = 0,
}) async {
  final l10n = context.l10n;
  try {
    await ref.read(shareServiceProvider).shareText(
          challengeTextOf(l10n, streak: streak, link: storeLink),
        );
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.shareMenuFailed)),
    );
  }
}
