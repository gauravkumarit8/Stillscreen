import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/prefs.dart';
import '../features/achievements/achievements_screen.dart';
import '../features/battery/battery_guide_screen.dart';
import '../features/break/break_screen.dart';
import '../features/health/health_screen.dart';
import '../features/home/apps_screen.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/pause/pause_screen.dart';
import '../features/plan/plan_screen.dart';
import '../features/professional/winddown_screen.dart';
import '../features/reminder/reminder_screen.dart';
import '../features/settings/privacy_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/setup/setup_screen.dart';
import '../features/stats/stats_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // Read once: onboarding only decides the first screen.
  final hasMode = ref.read(userModeProvider) != null;
  return GoRouter(
    initialLocation: hasMode ? '/home' : '/onboarding',
    routes: [
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
      GoRoute(path: '/apps', builder: (_, __) => const AppsScreen()),
      GoRoute(
        path: '/winddown-apps',
        builder: (_, __) => const AppsScreen(kind: AppListKind.windDown),
      ),
      GoRoute(path: '/winddown', builder: (_, __) => const WindDownScreen()),
      GoRoute(path: '/plan', builder: (_, __) => const PlanScreen()),
      GoRoute(path: '/pause', builder: (_, __) => const PauseScreen()),
      GoRoute(
        path: '/pause-apps',
        builder: (_, __) => const AppsScreen(kind: AppListKind.pause),
      ),
      GoRoute(path: '/stats', builder: (_, __) => const StatsScreen()),
      GoRoute(path: '/battery', builder: (_, __) => const BatteryGuideScreen()),
      GoRoute(path: '/reminder', builder: (_, __) => const ReminderScreen()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
      GoRoute(path: '/setup', builder: (_, __) => const SetupScreen()),
      GoRoute(path: '/health', builder: (_, __) => const HealthScreen()),
      GoRoute(path: '/privacy', builder: (_, __) => const PrivacyScreen()),
      GoRoute(
        path: '/achievements',
        builder: (_, __) => const AchievementsScreen(),
      ),
      GoRoute(
        path: '/break',
        builder: (_, state) => BreakScreen(
          minutes: int.tryParse(state.uri.queryParameters['m'] ?? '') ?? 5,
        ),
      ),
    ],
  );
});
