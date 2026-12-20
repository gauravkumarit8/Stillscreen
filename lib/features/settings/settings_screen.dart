import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/review_prompt.dart';
import '../../core/share/challenge.dart';
import '../../core/achievements.dart';
import '../../core/app_config.dart';
import '../../core/goal.dart';
import '../../core/installed_apps.dart';
import '../../core/models.dart';
import '../../core/pause.dart';
import '../../core/pomodoro.dart';
import '../../core/reason.dart';
import '../../core/prefs.dart';
import '../../core/reminder.dart';
import '../../core/session_log.dart';
import '../../core/support_service.dart';
import '../../core/theme_mode.dart';
import '../../core/winddown.dart';
import '../../l10n/l10n.dart';
import 'goal_dialog.dart';
import 'reason_dialog.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(userModeProvider);
    final pauseConfig = ref.watch(pauseConfigProvider);
    final pauseChosen = installedCount(
      ref.watch(installedAppsProvider).valueOrNull,
      ref.watch(pauseAppsProvider),
    );
    final reminder = ref.watch(reminderProvider);
    final windDown = ref.watch(windDownProvider);
    final info = ref.watch(appInfoProvider).valueOrNull;
    final dailyGoal = ref.watch(goalHistoryProvider).goalOn(DateTime.now());
    final achievements = computeAchievements(FocusStats(
      ref.watch(sessionLogProvider),
      goals: ref.watch(goalHistoryProvider),
    ));
    final unlockedCount = achievements.where((a) => a.unlocked).length;
    final reason = ref.watch(reasonProvider);
    final pomodoro = ref.watch(pomodoroEnabledProvider);
    final text = Theme.of(context).textTheme;

    Future<void> sendFeedback() async {
      final support = ref.read(supportServiceProvider);
      final AppInfo details;
      try {
        details = await ref.read(appInfoProvider.future);
      } catch (_) {
        return;
      }
      final opened = await support.sendFeedback(
        to: feedbackEmail,
        subject: 'Stillscreen feedback',
        body: feedbackBody(details),
      );
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No email app found. You can write to $feedbackEmail.'),
          ),
        );
      }
    }

    Future<void> rateOnPlay() async {
      final opened = await openPlayListing(ref.read(supportServiceProvider));
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open Google Play.')),
        );
      }
    }

    Future<void> openWebsite() async {
      final l10n = context.l10n;
      final opened = await ref.read(supportServiceProvider).openUrl(websiteUrl);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.linkOpenFailed)),
        );
      }
    }

    Future<void> openPolicy() async {
      final opened = await ref.read(supportServiceProvider).openUrl(privacyPolicyUrl);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the link.')),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _Header('I use Stillscreen as'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: SegmentedButton<UserMode>(
              showSelectedIcon: false,
              emptySelectionAllowed: true,
              segments: const [
                ButtonSegment(value: UserMode.student, label: Text('Student')),
                ButtonSegment(
                    value: UserMode.professional, label: Text('Professional')),
              ],
              selected: {if (mode != null) mode},
              onSelectionChanged: (s) {
                if (s.isNotEmpty) ref.read(userModeProvider.notifier).set(s.first);
              },
            ),
          ),
          _Header('Appearance'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('System')),
                ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ],
              selected: {ref.watch(themeModeProvider)},
              onSelectionChanged: (s) =>
                  ref.read(themeModeProvider.notifier).set(s.first),
            ),
          ),
          const SizedBox(height: 8),
          _Header('Focus'),
          ListTile(
            title: const Text('Daily goal'),
            subtitle: Text('$dailyGoal min a day'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showGoalDialog(context),
          ),
          SwitchListTile(
            title: const Text('Pomodoro rounds'),
            subtitle: const Text(
              'After each session, suggest a $shortBreakMinutes minute break, '
              'and a $longBreakMinutes minute one after every '
              '$pomodoroRoundsPerCycle rounds',
            ),
            value: pomodoro,
            onChanged: (v) => ref.read(pomodoroEnabledProvider.notifier).set(v),
          ),
          ListTile(
            title: const Text('Achievements'),
            subtitle: Text('$unlockedCount of ${achievements.length} unlocked'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/achievements'),
          ),
          ListTile(
            title: const Text('My reminder'),
            subtitle: Text(
              reason.isEmpty ? 'A note for the pause and block screens' : reason,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showReasonDialog(context),
          ),
          ListTile(
            title: const Text('Mindful pause'),
            subtitle: Text(pauseSubtitle(pauseConfig, pauseChosen)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/pause'),
          ),
          ListTile(
            title: Text(mode == UserMode.student
                ? 'Study hours'
                : 'End-of-day wind-down'),
            subtitle: Text(windDown.enabled
                ? '${formatMinute(context, windDown.startMinute)} to '
                    '${formatMinute(context, windDown.endMinute)}'
                : 'Off'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/winddown'),
          ),
          ListTile(
            title: const Text('Daily reminder'),
            subtitle: Text(reminder.enabled
                ? formatMinute(context, reminder.minuteOfDay)
                : 'Off'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/reminder'),
          ),
          _Header('Help'),
          ListTile(
            title: const Text('Blocking health check'),
            subtitle: const Text('Is everything working?'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/health'),
          ),
          ListTile(
            title: const Text('Set up blocking'),
            subtitle: const Text('Permission, apps and your first session'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/setup'),
          ),
          ListTile(
            title: const Text('Keep blocking reliable'),
            subtitle: const Text('Battery settings for your phone'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/battery'),
          ),
          ListTile(
            title: const Text('Send feedback'),
            subtitle: const Text('Opens your email app'),
            trailing: const Icon(Icons.chevron_right),
            onTap: sendFeedback,
          ),
          ListTile(
            title: const Text('Challenge a friend'),
            subtitle: const Text('Share a 7-day focus challenge'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => shareChallenge(context, ref),
          ),
          ListTile(
            title: const Text('Rate Stillscreen'),
            subtitle: const Text('Opens Google Play'),
            trailing: const Icon(Icons.chevron_right),
            onTap: rateOnPlay,
          ),
          _Header('About'),
          ListTile(
            title: Text(context.l10n.settingsWebsiteTitle),
            subtitle: Text(context.l10n.settingsWebsiteSubtitle),
            trailing: const Icon(Icons.open_in_new),
            onTap: openWebsite,
          ),
          ListTile(
            title: const Text('Privacy at a glance'),
            subtitle: const Text('What stays on your phone'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/privacy'),
          ),
          ListTile(
            title: const Text('Privacy policy'),
            trailing: const Icon(Icons.chevron_right),
            onTap: openPolicy,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Text(
              info == null
                  ? 'Stillscreen'
                  : 'Stillscreen ${info.versionName} (${info.versionCode})',
              style: text.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        label,
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}
