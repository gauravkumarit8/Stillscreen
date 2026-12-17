import 'package:flutter/material.dart';

import '../../core/subjects.dart';
import '../../l10n/l10n.dart';

/// Asks what the next session is for. Returns the chosen subject, an empty
/// string for "no subject", or null if the dialog was dismissed.
Future<String?> askSubject(
  BuildContext context, {
  required List<String> suggestions,
  String? current,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _SubjectDialog(suggestions: suggestions, current: current),
  );
}

class _SubjectDialog extends StatefulWidget {
  const _SubjectDialog({required this.suggestions, this.current});

  final List<String> suggestions;
  final String? current;

  @override
  State<_SubjectDialog> createState() => _SubjectDialogState();
}

class _SubjectDialogState extends State<_SubjectDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.current ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final typed = cleanSubject(_controller.text);
    return AlertDialog(
      scrollable: true,
      title: Text(context.l10n.subjectTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final name in widget.suggestions)
                ChoiceChip(
                  label: Text(name),
                  selected: typed?.toLowerCase() == name.toLowerCase(),
                  onSelected: (_) => setState(() => _controller.text = name),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            maxLength: maxSubjectLength,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: context.l10n.subjectHint,
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, ''),
          child: Text(context.l10n.subjectNone),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, typed ?? ''),
          child: Text(context.l10n.done),
        ),
      ],
    );
  }
}
