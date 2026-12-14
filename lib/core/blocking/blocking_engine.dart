import '../block_diagnostics.dart';
import '../focus_choices.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class InstalledApp {
  const InstalledApp({
    required this.package,
    required this.label,
    this.category = -1,
  });
  final String package;
  final String label;

  /// Android's ApplicationInfo.category, or -1 when unknown.
  final int category;
}

/// Platform-neutral blocking API. The UI only talks to this interface;
/// Android implements it now, Windows can implement it later.
abstract class BlockingEngine {
  Future<bool> isPermissionGranted();
  Future<void> openPermissionSettings();
  Future<List<InstalledApp>> installedApps();
  Future<void> setBlockedApps(Set<String> packages);
  Future<void> startSession(Duration duration);
  Future<void> stopSession();
  Future<void> setWindDown({
    required bool enabled,
    required Set<int> days,
    required int startMinute,
    required int endMinute,
    required Set<String> packages,
    bool study = false,
  });
  Future<void> setMindfulPause({
    required bool enabled,
    required int seconds,
    required int graceMinutes,
    required Set<String> packages,
  });
  Future<Map<String, int>> getPauseSummary();
  Future<Uint8List?> getAppIcon(String package, int size);

  /// Adds time to the running session. False if none is running.
  Future<bool> extendSession(Duration extra);

  /// The short note shown on the pause and block screens.
  Future<void> setReason(String reason);

  /// What the running session is for. Shown on the block screen. Pass an
  /// empty string for none.
  Future<void> setSessionSubject(String subject);

  /// Sends the exam to the block screens so they can count down to it. With no
  /// arguments it clears the exam.
  Future<void> setExam({String? name, int? year, int? month, int? day});

  /// Days in the last two weeks on which the person chose focus.
  Future<List<FocusChoice>> focusChosenHistory();

  /// Sends the streak to the block screens. Done when a session starts.
  Future<void> setStreak({
    required int days,
    required bool goalDone,
    required int minutesToGoal,
  });

  /// When the blocking service last handled a window change, or 0 if never.
  Future<int> lastActiveMillis();

  /// Whether Android is actually running the blocking service right now. The
  /// permission can show as on while the phone has stopped the service.
  Future<bool> isServiceConnected();

  /// "start_focus" if a shortcut or the Quick Settings tile just opened the app
  /// to start a session. Returns it once, then null.
  Future<String?> consumeLaunchAction();

  /// The last app the service saw and the last time it tried to block one.
  Future<BlockDiagnostics> blockDiagnostics();

  /// Why Android last stopped the app, newest first. Empty before Android 11.
  Future<List<ProcessExit>> recentExits();
}

class AndroidBlockingEngine implements BlockingEngine {
  static const _channel = MethodChannel('app.stillscreen.focus/blocking');

  @override
  Future<bool> isPermissionGranted() async {
    return (await _channel.invokeMethod<bool>('isAccessibilityEnabled')) ?? false;
  }

  @override
  Future<void> openPermissionSettings() async {
    await _channel.invokeMethod<void>('openAccessibilitySettings');
  }

  @override
  Future<List<InstalledApp>> installedApps() async {
    final raw = await _channel.invokeListMethod<Map>('getInstalledApps') ?? [];
    return raw
        .map((m) => InstalledApp(
              package: m['package'] as String,
              label: m['label'] as String,
              category: (m['category'] as num?)?.toInt() ?? -1,
            ))
        .toList();
  }

  @override
  Future<void> setBlockedApps(Set<String> packages) async {
    await _channel.invokeMethod<void>('setBlockedApps', packages.toList());
  }

  @override
  Future<void> startSession(Duration duration) async {
    await _channel.invokeMethod<void>('startSession', duration.inMilliseconds);
  }

  @override
  Future<void> stopSession() async {
    await _channel.invokeMethod<void>('stopSession');
  }

  @override
  Future<void> setWindDown({
    required bool enabled,
    required Set<int> days,
    required int startMinute,
    required int endMinute,
    required Set<String> packages,
    bool study = false,
  }) async {
    await _channel.invokeMethod<void>('setWindDown', {
      'enabled': enabled,
      'days': days.toList(),
      'startMinute': startMinute,
      'endMinute': endMinute,
      'packages': packages.toList(),
      'study': study,
    });
  }

  @override
  Future<void> setMindfulPause({
    required bool enabled,
    required int seconds,
    required int graceMinutes,
    required Set<String> packages,
  }) async {
    await _channel.invokeMethod<void>('setMindfulPause', {
      'enabled': enabled,
      'seconds': seconds,
      'graceMinutes': graceMinutes,
      'packages': packages.toList(),
    });
  }

  @override
  Future<Map<String, int>> getPauseSummary() async {
    return await _channel.invokeMapMethod<String, int>('getPauseSummary') ?? {};
  }

  @override
  Future<Uint8List?> getAppIcon(String package, int size) {
    return _channel
        .invokeMethod<Uint8List>('getAppIcon', {'package': package, 'size': size});
  }

  @override
  Future<bool> extendSession(Duration extra) async =>
      (await _channel.invokeMethod<bool>('extendSession', extra.inMinutes)) ?? false;

  @override
  Future<void> setReason(String reason) async {
    await _channel.invokeMethod<void>('setReason', reason);
  }

  @override
  Future<void> setSessionSubject(String subject) async {
    await _channel.invokeMethod<void>('setSessionSubject', subject);
  }

  @override
  Future<List<FocusChoice>> focusChosenHistory() async {
    final raw = await _channel.invokeListMethod<Object?>('focusChosenHistory');
    return (raw ?? const <Object?>[])
        .whereType<Map<Object?, Object?>>()
        .map(FocusChoice.fromMap)
        .toList();
  }

  @override
  Future<void> setStreak({
    required int days,
    required bool goalDone,
    required int minutesToGoal,
  }) async {
    await _channel.invokeMethod<void>('setStreak', {
      'days': days,
      'goalDone': goalDone,
      'minutesToGoal': minutesToGoal,
    });
  }

  @override
  Future<void> setExam({String? name, int? year, int? month, int? day}) async {
    await _channel.invokeMethod<void>('setExam', {
      'name': name,
      'y': year,
      'm': month,
      'd': day,
    });
  }

  @override
  Future<int> lastActiveMillis() async =>
      ((await _channel.invokeMethod<num>('lastActive')) ?? 0).toInt();

  @override
  Future<bool> isServiceConnected() async =>
      (await _channel.invokeMethod<bool>('isServiceConnected')) ?? false;

  @override
  Future<String?> consumeLaunchAction() =>
      _channel.invokeMethod<String>('consumeLaunchAction');

  @override
  Future<BlockDiagnostics> blockDiagnostics() async {
    final raw = await _channel.invokeMapMethod<Object?, Object?>('blockDiagnostics');
    return raw == null ? const BlockDiagnostics() : BlockDiagnostics.fromMap(raw);
  }

  @override
  Future<List<ProcessExit>> recentExits() async {
    final raw = await _channel.invokeListMethod<Object?>('processExits');
    return (raw ?? const <Object?>[])
        .whereType<Map<Object?, Object?>>()
        .map(ProcessExit.fromMap)
        .toList();
  }
}

/// Used on web / desktop so the UI can be previewed without real blocking.
class PreviewBlockingEngine implements BlockingEngine {
  @override
  Future<bool> isPermissionGranted() async => true;

  @override
  Future<void> openPermissionSettings() async {}

  @override
  Future<List<InstalledApp>> installedApps() async => const [
        InstalledApp(package: 'com.instagram.android', label: 'Instagram'),
        InstalledApp(package: 'com.google.android.youtube', label: 'YouTube'),
        InstalledApp(package: 'com.zhiliaoapp.musically', label: 'TikTok'),
        InstalledApp(package: 'com.snapchat.android', label: 'Snapchat'),
        InstalledApp(package: 'com.netflix.mediaclient', label: 'Netflix'),
        InstalledApp(package: 'com.whatsapp', label: 'WhatsApp'),
        InstalledApp(package: 'com.Slack', label: 'Slack'),
        InstalledApp(package: 'com.example.arcade', label: 'Arcade Run', category: 0),
        InstalledApp(package: 'com.example.notes', label: 'Notes'),
      ];

  @override
  Future<void> setBlockedApps(Set<String> packages) async {}

  @override
  Future<void> startSession(Duration duration) async {}

  @override
  Future<void> stopSession() async {}

  @override
  Future<void> setWindDown({
    required bool enabled,
    required Set<int> days,
    required int startMinute,
    required int endMinute,
    required Set<String> packages,
    bool study = false,
  }) async {}

  @override
  Future<void> setMindfulPause({
    required bool enabled,
    required int seconds,
    required int graceMinutes,
    required Set<String> packages,
  }) async {}

  @override
  Future<Map<String, int>> getPauseSummary() async => const {};

  @override
  Future<Uint8List?> getAppIcon(String package, int size) async => null;

  @override
  Future<bool> extendSession(Duration extra) async => true;

  @override
  Future<void> setReason(String reason) async {}

  @override
  Future<void> setSessionSubject(String subject) async {}

  @override
  Future<List<FocusChoice>> focusChosenHistory() async => const [];

  @override
  Future<void> setStreak({
    required int days,
    required bool goalDone,
    required int minutesToGoal,
  }) async {}

  @override
  Future<void> setExam({String? name, int? year, int? month, int? day}) async {}

  @override
  Future<int> lastActiveMillis() async => DateTime.now().millisecondsSinceEpoch;

  @override
  Future<bool> isServiceConnected() async => true;

  @override
  Future<String?> consumeLaunchAction() async => null;

  @override
  Future<BlockDiagnostics> blockDiagnostics() async => const BlockDiagnostics();

  @override
  Future<List<ProcessExit>> recentExits() async => const [];
}

final blockingEngineProvider = Provider<BlockingEngine>((ref) {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return AndroidBlockingEngine();
  }
  return PreviewBlockingEngine();
});
