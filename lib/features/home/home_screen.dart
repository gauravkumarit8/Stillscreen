import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/pause_suggestion.dart';
import '../../core/streak_sync.dart';
import '../../core/exam.dart';
import '../../core/first_test.dart';
import '../../core/power/power_settings.dart';
import '../../core/session_tip.dart';
import '../../core/levels.dart';
import '../../core/review_prompt.dart';
import '../../core/achievements.dart';
import '../../core/battery_guide.dart';
import '../../core/blocking/blocking_engine.dart';
import '../../core/goal.dart';
import '../../core/installed_apps.dart';
import '../../core/models.dart';
import '../../core/pomodoro.dart';
import '../../core/prefs.dart';
import '../../core/subjects.dart';
import '../../core/winddown.dart';
import '../../l10n/l10n.dart';
import 'subject_dialog.dart';
import '../../core/reminder.dart';
import '../../core/reminder_service.dart';
import '../../core/session_length.dart';
import '../../core/session_log.dart';
import '../../core/start_guard.dart';
import '../../core/strict.dart';
import '../battery/battery_guide_card.dart';
import 'accessibility_disclosure.dart';
import 'custom_length_dialog.dart';
import 'demo_menu.dart';
import 'end_session_dialog.dart';
import 'first_test_card.dart';
import 'session_complete_dialog.dart';
import 'blocking_stopped_card.dart';
import 'pause_suggestion_card.dart';
import 'review_card.dart';
import 'plan_card.dart';
import 'session_ring.dart';
import 'start_guard_dialogs.dart';
import 'today_card.dart';

/// Set once the person has read what strict mode does.
const _strictExplainedKey = 'strict_explained';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  static const _lengthKey = 'picked_minutes';
  static const _maxSessionMinutes = 180;

  bool _permissionGranted = true;
  bool _serviceRunning = true;
  Timer? _watch;
  bool _settling = false;
  late int _pickedMinutes;
  String? _subject;

  @override
  void initState() {
    super.initState();
    _pickedMinutes =
        normalizeSessionMinutes(ref.read(sharedPrefsProvider).getInt(_lengthKey));
    _subject = cleanSubject(ref.read(sharedPrefsProvider).getString(lastSubjectKey));
    WidgetsBinding.instance.addObserver(this);
    _refreshPermission();
    // Make sure the block screens know about an exam saved before this version.
    Future.microtask(() => ref.read(examProvider.notifier).syncToBlockScreen());
    // While a session runs, keep an eye on whether the phone has stopped
    // the blocking service (for example after Stillscreen is swiped away).
    _watch = Timer.periodic(const Duration(seconds: 5), (_) {
      final end = _sessionEnd;
      if (end != null && end.isAfter(DateTime.now())) _refreshPermission();
    });
    // Start loading the app list now so the picker opens instantly.
    Future.microtask(() => ref.read(installedAppsProvider));
    Future.microtask(_syncReminder);
    // A session may have ended while the app was closed.
    Future.microtask(_settleIfFinished);
    // Opened from the shortcut or the Quick Settings tile.
    Future.microtask(_handleLaunchAction);
    // Sent here by setup to run the short test session.
    Future.microtask(_runFirstTestIfAsked);
  }

  @override
  void dispose() {
    _watch?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from system settings, or from a long time away.
    if (state == AppLifecycleState.resumed) {
      _refreshPermission();
      _settleIfFinished();
      _handleLaunchAction();
    }
  }

  /// The long-press shortcut and the Quick Settings tile open the app and ask
  /// for a session. The usual checks still run, so nothing starts blindly.
  Future<void> _handleLaunchAction() async {
    final action = await ref.read(blockingEngineProvider).consumeLaunchAction();
    if (action != 'start_focus' || !mounted) return;
    final end = _sessionEnd;
    if (end != null && end.isAfter(DateTime.now())) return;
    await _start();
  }

  Future<void> _refreshPermission() async {
    final engine = ref.read(blockingEngineProvider);
    final granted = await engine.isPermissionGranted();
    final running = granted ? await engine.isServiceConnected() : true;
    if (mounted) {
      setState(() {
        _permissionGranted = granted;
        _serviceRunning = running;
      });
    }
  }

  /// Once, when the first session starts on a phone that is known to stop
  /// blocking when the app is swiped away.
  Future<void> _maybeShowSessionTip() async {
    final prefs = ref.read(sharedPrefsProvider);
    final maker = await ref.read(powerSettingsProvider).manufacturer();
    if (!shouldShowSessionTip(
      manufacturer: maker,
      alreadyShown: prefs.getBool(sessionTipShownKey) ?? false,
    )) {
      return;
    }
    await prefs.setBool(sessionTipShownKey, true);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.l10n.keepBlockingTitle),
        content: SingleChildScrollView(child: Text(ctx.l10n.sessionTipBody)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(ctx.l10n.gotIt),
          ),
        ],
      ),
    );
  }

  DateTime? get _sessionEnd {
    final ms = ref.read(sharedPrefsProvider).getInt(sessionEndKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  DateTime? get _sessionStart {
    final ms = ref.read(sharedPrefsProvider).getInt(sessionStartKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Re-arms the daily reminder (phones forget alarms after a force-stop) and
  /// tells it if today's goal is already done.
  Future<void> _syncReminder() async {
    await ref.read(reminderProvider.notifier).resync();
    final stats = FocusStats(
      ref.read(sessionLogProvider),
      goals: ref.read(goalHistoryProvider),
    );
    if (stats.todayMinutes >= stats.todayGoal) {
      await ref
          .read(reminderServiceProvider)
          .markGoalReached(dayKey(DateTime.now()));
    }
  }

  Future<void> _clearSession() async {
    final prefs = ref.read(sharedPrefsProvider);
    await prefs.remove(sessionEndKey);
    await prefs.remove(sessionStartKey);
    await prefs.remove(sessionStrictKey);
    await prefs.remove(sessionSubjectKey);
    await ref.read(blockingEngineProvider).stopSession();
  }

  /// Logs a session that ran to its end, including ones that finished while
  /// the app was closed, then shows the "session complete" moment.
  Future<void> _settleIfFinished() async {
    if (_settling) return;
    final end = _sessionEnd;
    if (end == null || DateTime.now().isBefore(end)) return;

    _settling = true;
    int? finishedMinutes;
    DateTime? finishedStart;
    try {
      final start = _sessionStart;
      final subject =
          ref.read(sharedPrefsProvider).getString(sessionSubjectKey);
      await _clearSession();
      if (start != null) {
        final minutes = end.difference(start).inMinutes;
        await ref.read(sessionLogProvider.notifier).add(
              SessionRecord(
                start: start,
                minutes: minutes,
                completed: true,
                subject: subject,
              ),
            );
        finishedMinutes = minutes;
        finishedStart = start;
      }
    } finally {
      _settling = false;
      if (mounted) setState(() {});
    }

    final minutes = finishedMinutes;
    final started = finishedStart;
    if (minutes != null && started != null && minutes > 0 && mounted) {
      await _celebrate(minutes, started: started, ended: end);
    }
  }

  Future<void> _celebrate(
    int minutes, {
    required DateTime started,
    required DateTime ended,
  }) async {
    HapticFeedback.mediumImpact();
    PomodoroRound? round;
    if (ref.read(pomodoroEnabledProvider)) {
      round = await ref
          .read(pomodoroTrackerProvider)
          .completeRound(sessionStart: started, sessionEnd: ended);
    }
    final stats = FocusStats(
      ref.read(sessionLogProvider),
      goals: ref.read(goalHistoryProvider),
    );
    final all = computeAchievements(stats);
    final fresh = newlyUnlocked(all, ref.read(seenAchievementsProvider));
    await ref
        .read(seenAchievementsProvider.notifier)
        .markSeen(all.where((a) => a.unlocked).map((a) => a.id));
    if (!mounted) return;

    final choice = await showSessionComplete(
      context,
      minutes: minutes,
      streak: stats.currentStreak,
      todayMinutes: stats.todayMinutes,
      goal: stats.todayGoal,
      badges: fresh,
      round: round,
      levelUp: levelReachedBy(
        totalAfter: stats.totalMinutes,
        sessionMinutes: minutes,
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case CompleteChoice.again:
        await _start();
      case CompleteChoice.breakTime:
        context.push('/break?m=${round?.breakMinutes ?? shortBreakMinutes}');
      case CompleteChoice.done:
        break;
    }
  }

  Future<void> _pick(int minutes) async {
    setState(() => _pickedMinutes = minutes);
    await ref.read(sharedPrefsProvider).setInt(_lengthKey, minutes);
  }

  Future<void> _pickCustom() async {
    final minutes = await pickCustomLength(context, _pickedMinutes);
    if (minutes != null) await _pick(minutes);
  }

  Future<void> _turnOnBlocking() async {
    final agreed = await confirmAccessibilityDisclosure(context);
    if (agreed) {
      await ref.read(blockingEngineProvider).openPermissionSettings();
    }
  }

  /// Start, unless nothing would be blocked. In that case, ask first, so a
  /// session never silently does nothing.
  /// Setup asks Home to run the short test session. The usual start checks
  /// still run, so a missing permission is dealt with the usual way.
  /// True while the setup test session is running and not yet dismissed.
  bool _firstTestVisible() {
    final prefs = ref.read(sharedPrefsProvider);
    final testStart = prefs.getInt(firstTestStartKey);
    if (testStart == null || (prefs.getBool(firstTestDoneKey) ?? false)) {
      return false;
    }
    // Only for a session that began after the test was asked for.
    final sessionStart = prefs.getInt(sessionStartKey) ?? 0;
    return sessionStart >= testStart;
  }

  Future<void> _runFirstTestIfAsked() async {
    if (!ref.read(pendingFirstTestProvider)) return;
    ref.read(pendingFirstTestProvider.notifier).state = false;
    final end = _sessionEnd;
    if (end != null && end.isAfter(DateTime.now())) return;
    final prefs = ref.read(sharedPrefsProvider);
    await prefs.setInt(
      firstTestStartKey,
      DateTime.now().millisecondsSinceEpoch,
    );
    await prefs.setBool(firstTestDoneKey, false);
    if (!mounted) return;
    await _start(minutes: firstTestMinutes);
  }

  Future<void> _start({int? minutes}) async {
    final engine = ref.read(blockingEngineProvider);
    final granted = await engine.isPermissionGranted();
    if (mounted) setState(() => _permissionGranted = granted);

    final chosen = installedCount(
      ref.read(installedAppsProvider).valueOrNull,
      ref.read(blockedAppsProvider),
    );
    final connected = granted ? await engine.isServiceConnected() : true;
    final check = evaluateStart(
      permissionGranted: granted,
      chosenInstalledApps: chosen,
      serviceConnected: connected,
    );

    if (check != StartCheck.ready) {
      if (!mounted) return;
      final choice = await askBeforeStart(context, check);
      if (choice == StartChoice.cancel) return;
      if (choice == StartChoice.fix) {
        if (!mounted) return;
        if (check == StartCheck.needsPermission) {
          await _turnOnBlocking();
        } else if (check == StartCheck.serviceStopped) {
          await engine.openPermissionSettings();
        } else {
          context.push('/apps');
        }
        return;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.timerOnlySnack)),
        );
      }
    }
    await _beginSession(willBlock: check == StartCheck.ready, minutes: minutes);
  }

  Future<void> _beginSession({required bool willBlock, int? minutes}) async {
    final engine = ref.read(blockingEngineProvider);
    final prefs = ref.read(sharedPrefsProvider);
    final duration = Duration(minutes: minutes ?? _pickedMinutes);
    final now = DateTime.now();

    await engine.setBlockedApps(ref.read(blockedAppsProvider));
    // Tell the block screen where the streak stands, so it can say so.
    try {
      final snap = streakSnapshot(
        FocusStats(
          ref.read(sessionLogProvider),
          goals: ref.read(goalHistoryProvider),
        ),
      );
      await engine.setStreak(
        days: snap.days,
        goalDone: snap.goalDone,
        minutesToGoal: snap.minutesToGoal,
      );
    } catch (_) {
      // The block screen just will not mention the streak.
    }
    final subject = cleanSubject(_subject);
    try {
      await engine.setSessionSubject(subject ?? '');
    } catch (_) {
      // The block screen just will not mention the subject.
    }
    if (subject == null) {
      await prefs.remove(sessionSubjectKey);
    } else {
      await prefs.setString(sessionSubjectKey, subject);
    }
    await engine.startSession(duration);
    await prefs.setInt(sessionStartKey, now.millisecondsSinceEpoch);
    await prefs.setInt(sessionEndKey, now.add(duration).millisecondsSinceEpoch);
    await prefs.setBool(sessionStrictKey, ref.read(strictModeProvider));
    if (!mounted) return;
    setState(() {});
    if (willBlock) {
      // Blocking reacts when an app opens, so one that is already on screen
      // needs to be left and reopened first.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.sessionStartedSnack)),
      );
      await _maybeShowSessionTip();
    }
  }

  Future<void> _pickSubject() async {
    final picked = await askSubject(
      context,
      suggestions:
          suggestedSubjectsOf(context.l10n, ref.read(userModeProvider)),
      current: _subject,
    );
    if (picked == null || !mounted) return;
    final subject = cleanSubject(picked);
    final prefs = ref.read(sharedPrefsProvider);
    if (subject == null) {
      await prefs.remove(lastSubjectKey);
    } else {
      await prefs.setString(lastSubjectKey, subject);
    }
    if (mounted) setState(() => _subject = subject);
  }

  Future<void> _end() async {
    final start = _sessionStart;
    final subject = ref.read(sharedPrefsProvider).getString(sessionSubjectKey);
    await _clearSession();
    if (start != null) {
      final minutes = DateTime.now().difference(start).inMinutes;
      await ref.read(sessionLogProvider.notifier).add(
            SessionRecord(
              start: start,
              minutes: minutes,
              completed: false,
              subject: subject,
            ),
          );
    }
    if (mounted) setState(() {});
  }

  /// For interruptions: add a few minutes to the running session. Not offered
  /// in strict mode, where the point is to stay with the plan you made.
  Future<void> _extend(int minutes) async {
    final start = _sessionStart;
    final end = _sessionEnd;
    if (start == null || end == null || !end.isAfter(DateTime.now())) return;

    final newEnd = end.add(Duration(minutes: minutes));
    if (newEnd.difference(start) > const Duration(minutes: _maxSessionMinutes)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.sessionMaxSnack)),
      );
      return;
    }
    final extended = await ref
        .read(blockingEngineProvider)
        .extendSession(Duration(minutes: minutes));
    if (!extended) return;
    await ref
        .read(sharedPrefsProvider)
        .setInt(sessionEndKey, newEnd.millisecondsSinceEpoch);
    if (mounted) setState(() {});
  }

  Future<void> _setStrict(bool value) async {
    final prefs = ref.read(sharedPrefsProvider);
    if (value && !(prefs.getBool(_strictExplainedKey) ?? false)) {
      final l10n = context.l10n;
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(l10n.strictDialogTitle),
          content: Text(l10n.strictDialogBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.strictDialogTurnOn),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      await prefs.setBool(_strictExplainedKey, true);
    }
    await ref.read(strictModeProvider.notifier).set(value);
  }

  Future<void> _requestEnd() async {
    final confirmed = await confirmEndSession(context);
    if (confirmed) await _end();
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(userModeProvider);
    final stats = FocusStats(
      ref.watch(sessionLogProvider),
      goals: ref.watch(goalHistoryProvider),
    );
    final blockedCount = installedCount(
      ref.watch(installedAppsProvider).valueOrNull,
      ref.watch(blockedAppsProvider),
    );

    // Quiet the reminder for the rest of the day once the goal is reached.
    ref.listen<List<SessionRecord>>(sessionLogProvider, (_, next) {
      final latest = FocusStats(next, goals: ref.read(goalHistoryProvider));
      if (latest.todayMinutes >= latest.todayGoal) {
        ref.read(reminderServiceProvider).markGoalReached(dayKey(DateTime.now()));
      }
    });
    // Setup can ask for the test session while Home is already built.
    ref.listen<bool>(pendingFirstTestProvider, (_, asked) {
      if (asked) _runFirstTestIfAsked();
    });
    // New mode means new reminder wording.
    ref.listen<UserMode?>(userModeProvider, (_, __) {
      ref.read(reminderProvider.notifier).resync();
      ref.read(windDownProvider.notifier).resync();
    });

    final end = _sessionEnd;
    final start = _sessionStart;
    final active = end != null && end.isAfter(DateTime.now());
    final strictOn = ref.watch(strictModeProvider);
    final strictActive = active &&
        (ref.read(sharedPrefsProvider).getBool(sessionStrictKey) ?? false);
    final lockedUntil = strictActive ? end : null;
    final l10n = context.l10n;

    final batteryDone = ref.watch(batteryGuideDoneProvider);
    final reviewVisible = ref.watch(reviewCardVisibleProvider);
    final pauseSuggestionVisible = ref.watch(pauseSuggestionVisibleProvider);
    // Only one alert at a time, the most urgent first: blocking problems, then
    // the rating card (easy to dismiss), then the battery guide.
    final Widget? alert;
    // Shown whether or not a session is running: after an app update some
    // phones switch the blocking service off without saying so, and study
    // hours and mindful pause would then fail silently too.
    if (_permissionGranted && !_serviceRunning) {
      alert = BlockingStoppedCard(
        onFix: () => ref.read(blockingEngineProvider).openPermissionSettings(),
      );
    } else if (!_permissionGranted) {
      alert = _PermissionNotice(onTap: _turnOnBlocking);
    } else if (active && _firstTestVisible()) {
      alert = FirstTestCard(onDone: () => setState(() {}));
    } else if (!active && reviewVisible) {
      // Before the battery guide: that card stays until the guide is finished,
      // which many people never do, and it would hide this one for good.
      alert = const ReviewCard();
    } else if (!batteryDone) {
      alert = const BatteryGuideCard();
    } else if (!active && pauseSuggestionVisible) {
      alert = const PauseSuggestionCard();
    } else {
      alert = null;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appName),
        actions: [
          const DemoMenu(),
          IconButton(
            tooltip: l10n.tooltipYourFocus,
            icon: const Icon(Icons.bar_chart),
            onPressed: () => context.push('/stats'),
          ),
          IconButton(
            tooltip: l10n.tooltipSettings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TodayCard(
            stats: stats,
            exam: mode == UserMode.student ? ref.watch(examProvider) : null,
            onTap: () => context.push('/stats'),
          ),
          const SizedBox(height: 12),
          if (alert != null) ...[
            alert,
            const SizedBox(height: 12),
          ],
          SessionRing(
            start: start,
            end: end,
            idle: Duration(minutes: _pickedMinutes),
            onFinished: _settleIfFinished,
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              for (final m in sessionPresets)
                ChoiceChip(
                  label: Text(l10n.minutesShort(m)),
                  selected: _pickedMinutes == m,
                  onSelected: active ? null : (_) => _pick(m),
                ),
              ChoiceChip(
                label: Text(isPresetLength(_pickedMinutes)
                    ? l10n.durationCustom
                    : l10n.minutesShort(_pickedMinutes)),
                selected: !isPresetLength(_pickedMinutes),
                onSelected: active ? null : (_) => _pickCustom(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // The apps, the subject and strict mode, all next to the Start button.
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              ActionChip(
                avatar: Icon(
                  blockedCount == 0 ? Icons.add : Icons.block,
                  size: 18,
                ),
                label: Text(
                  blockedCount == 0
                      ? l10n.chipChooseApps
                      : l10n.chipBlocking(blockedCount),
                ),
                onPressed: active ? null : () => context.push('/apps'),
              ),
              ActionChip(
                avatar: const Icon(Icons.label_outline, size: 18),
                label: Text(_subject ?? l10n.chipAddSubject),
                onPressed: active ? null : _pickSubject,
              ),
              FilterChip(
                avatar: const Icon(Icons.lock_outline, size: 18),
                label: Text(l10n.chipStrict),
                selected: active ? strictActive : strictOn,
                onSelected: active ? null : _setStrict,
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: active ? (strictActive ? null : _requestEnd) : _start,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                lockedUntil != null
                    ? l10n.sessionLockedUntil(
                        TimeOfDay.fromDateTime(lockedUntil).format(context))
                    : active
                        ? l10n.sessionEnd
                        : l10n.sessionStart,
              ),
            ),
          ),
          if (strictActive) ...[
            const SizedBox(height: 8),
            Text(
              l10n.strictOnNote,
              textAlign: TextAlign.center,
            ),
          ],
          if (active && !strictActive) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => _extend(5),
                  child: Text(l10n.minutesPlus(5)),
                ),
                TextButton(
                  onPressed: () => _extend(10),
                  child: Text(l10n.minutesPlus(10)),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          PlanCard(mode: mode),
        ],
      ),
    );
  }
}

class _PermissionNotice extends StatelessWidget {
  const _PermissionNotice({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: stillTeal),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.permissionTitle,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(context.l10n.permissionBody),
          const SizedBox(height: 12),
          OutlinedButton(
              onPressed: onTap, child: Text(context.l10n.permissionTurnOn)),
        ],
      ),
    );
  }
}
