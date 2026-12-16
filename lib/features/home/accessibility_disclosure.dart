import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';

/// Google Play requires a prominent in-app disclosure, with explicit consent,
/// before sending someone to enable an Accessibility service. The text lives in
/// lib/l10n/app_en.arb (accessibilityBody). Keep it in sync with
/// docs/ACCESSIBILITY_DECLARATION.md and the Play Console form, in every
/// language.
Future<bool> confirmAccessibilityDisclosure(BuildContext context) async {
  final l10n = context.l10n;
  final agreed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlertDialog(
      title: Text(l10n.accessibilityTitle),
      content: SingleChildScrollView(child: Text(l10n.accessibilityBody)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.notNow),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.agreeAndContinue),
        ),
      ],
    ),
  );
  return agreed ?? false;
}
