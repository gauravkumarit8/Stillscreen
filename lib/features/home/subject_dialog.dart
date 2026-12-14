import 'package:flutter/material.dart';

import '../../core/subjects.dart';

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
      title: const Text('What are you working on?'),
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
            decoration: const InputDecoration(
              hintText: 'Or type your own',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, ''),
          child: const Text('No subject'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, typed ?? ''),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
