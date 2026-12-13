import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_config.dart';
import 'share_service.dart';
import 'share_text.dart';

/// Opens the share sheet with a ready-made "7-day focus challenge" message.
Future<void> shareChallenge(
  BuildContext context,
  WidgetRef ref, {
  int streak = 0,
}) async {
  try {
    await ref
        .read(shareServiceProvider)
        .shareText(challengeText(streak: streak, link: storeLink));
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open the share menu.')),
    );
  }
}
