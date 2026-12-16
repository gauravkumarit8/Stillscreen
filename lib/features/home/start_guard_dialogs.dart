import 'package:flutter/material.dart';

import '../../core/start_guard.dart';
import '../../l10n/l10n.dart';

enum StartChoice { fix, timerOnly, cancel }

/// Shown when Start is tapped but nothing would actually be blocked.
Future<StartChoice> askBeforeStart(BuildContext context, StartCheck check) async {
  final l10n = context.l10n;
  final (title, body, fixLabel) = switch (check) {
    StartCheck.needsPermission => (
        l10n.permissionTitle,
        l10n.guardPermissionBody,
        l10n.permissionTurnOn,
      ),
    StartCheck.serviceStopped => (
        l10n.blockingStoppedTitle,
        l10n.guardStoppedBody,
        l10n.openSettings,
      ),
    _ => (
        l10n.guardNoAppsTitle,
        l10n.guardNoAppsBody,
        l10n.guardNoAppsFix,
      ),
  };

  final choice = await showDialog<StartChoice>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(StartChoice.cancel),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(StartChoice.timerOnly),
          child: Text(l10n.timerOnly),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(StartChoice.fix),
          child: Text(fixLabel),
        ),
      ],
    ),
  );
  return choice ?? StartChoice.cancel;
}
