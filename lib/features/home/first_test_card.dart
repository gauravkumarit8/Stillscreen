import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/blocking/blocking_engine.dart';
import '../../core/first_test.dart';
import '../../core/installed_apps.dart';
import '../../core/prefs.dart';
import '../../l10n/l10n.dart';

/// Shown on Home while the setup test session runs. It watches for the first
/// blocked app being opened, and says what to do if nothing happens.
class FirstTestCard extends ConsumerStatefulWidget {
  const FirstTestCard({super.key, required this.onDone});

  /// Called after the person taps "Got it", so Home can hide the card.
  final VoidCallback onDone;

  @override
  ConsumerState<FirstTestCard> createState() => _FirstTestCardState();
}

class _FirstTestCardState extends ConsumerState<FirstTestCard>
    with WidgetsBindingObserver {
  Timer? _timer;
  FirstTestStatus _status = FirstTestStatus.waiting;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _check());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final prefs = ref.read(sharedPrefsProvider);
    final diagnostics = await ref.read(blockingEngineProvider).blockDiagnostics();
    final status = evaluateFirstTest(
      startedAt: prefs.getInt(firstTestStartKey),
      done: prefs.getBool(firstTestDoneKey) ?? false,
      attemptAt: diagnostics.attemptAt,
      attemptResult: diagnostics.attemptResult,
      now: DateTime.now().millisecondsSinceEpoch,
    );
    if (mounted && status != _status) setState(() => _status = status);
  }

  Future<void> _finish() async {
    await ref.read(sharedPrefsProvider).setBool(firstTestDoneKey, true);
    widget.onDone();
  }

  /// The label of the first chosen app that is installed, for the hint.
  String? _firstAppLabel() {
    final apps = ref.read(installedAppsProvider).valueOrNull;
    final chosen = ref.read(blockedAppsProvider);
    if (apps == null) return null;
    for (final app in apps) {
      if (chosen.contains(app.package)) return app.label;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final worked = _status == FirstTestStatus.worked;
    final needsHelp = _status == FirstTestStatus.needsHelp;
    final app = _firstAppLabel();

    final title = worked
        ? l10n.firstTestWorkedTitle
        : needsHelp
            ? l10n.firstTestHelpTitle
            : l10n.firstTestRunningTitle;
    final body = worked
        ? l10n.firstTestWorkedBody
        : needsHelp
            ? l10n.firstTestHelpBody
            : (app == null
                ? l10n.firstTestRunningBodyGeneric
                : l10n.firstTestRunningBody(app));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: worked ? stillTeal : context.line, width: worked ? 2 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                worked
                    ? Icons.check_circle_outline
                    : needsHelp
                        ? Icons.help_outline
                        : Icons.play_circle_outline,
                color: stillTeal,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(body),
          if (worked) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _finish, child: Text(l10n.gotIt)),
          ],
          if (needsHelp) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => context.push('/health'),
                  child: Text(l10n.firstTestCheck),
                ),
                OutlinedButton(
                  onPressed: () => context.push('/battery'),
                  child: Text(l10n.firstTestPhoneSteps),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
