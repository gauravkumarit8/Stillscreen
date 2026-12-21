import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'prefs.dart';

class BatteryGuideDoneNotifier extends Notifier<bool> {
  static const _key = 'battery_guide_done';

  @override
  bool build() => ref.read(sharedPrefsProvider).getBool(_key) ?? false;

  Future<void> markDone() async {
    state = true;
    await ref.read(sharedPrefsProvider).setBool(_key, true);
  }
}

final batteryGuideDoneProvider =
    NotifierProvider<BatteryGuideDoneNotifier, bool>(BatteryGuideDoneNotifier.new);

bool _matches(String manufacturer, List<String> names) {
  final m = manufacturer.toLowerCase();
  return names.any((n) => m.contains(n));
}

/// Brands that usually have a separate "autostart" or "startup" screen.
bool hasAutostartScreen(String manufacturer) => _matches(manufacturer, [
      'xiaomi', 'redmi', 'poco', 'oppo', 'realme', 'oneplus',
      'vivo', 'iqoo', 'huawei', 'honor',
    ]);

/// Short steps per brand. Menu names differ by phone model and Android
/// version, so the screen tells users to expect small differences.
List<String> stepsFor(String manufacturer) {
  if (_matches(manufacturer, ['xiaomi', 'redmi', 'poco'])) {
    return [
      'Turn on Autostart for Stillscreen.',
      'In battery settings for Stillscreen, choose No restrictions.',
      'In Other permissions for Stillscreen, allow "Display pop-up windows while running in the background".',
      'Open recent apps, long-press the Stillscreen card, and tap the lock icon. Never swipe Stillscreen away: that stops blocking.',
      'After you install an update, switch Stillscreen off and on again in Accessibility settings.',
    ];
  }
  if (_matches(manufacturer, ['oppo', 'realme', 'oneplus'])) {
    return [
      'Allow Stillscreen to start automatically (Auto-launch or Startup manager).',
      'In battery settings for Stillscreen, allow background activity and turn off battery optimization.',
      'Open recent apps and lock Stillscreen.',
    ];
  }
  if (_matches(manufacturer, ['vivo', 'iqoo'])) {
    return [
      'Turn on Autostart for Stillscreen.',
      'Allow high background power use for Stillscreen.',
      'Open recent apps and lock Stillscreen.',
    ];
  }
  if (_matches(manufacturer, ['samsung'])) {
    return [
      'Open Settings, then Battery, then Background usage limits.',
      'Make sure Stillscreen is not in Sleeping apps or Deep sleeping apps, and add it to Never sleeping apps.',
      'Set Stillscreen battery usage to Unrestricted.',
    ];
  }
  // Transsion brands: very common on low-end phones in India, Africa and the
  // Middle East, and they stop background apps aggressively.
  if (_matches(manufacturer, ['tecno', 'infinix', 'itel', 'transsion'])) {
    return [
      'Turn off Power saving mode (Settings, then Battery), or set it to Standard.',
      'In app settings for Stillscreen, open Battery and allow background activity (or choose Unrestricted).',
      'In Phone Master or XManager, open Auto start management and turn on Stillscreen.',
      'In Settings, Apps, Special access, Background activity permissions, allow Stillscreen.',
      'Open recent apps and lock Stillscreen. Never swipe it away: that stops blocking.',
    ];
  }
  if (_matches(manufacturer, ['huawei', 'honor'])) {
    return [
      'Open App launch, find Stillscreen, and switch it to Manage manually.',
      'Turn on Auto-launch, Secondary launch, and Run in background.',
    ];
  }
  return [
    'Set Stillscreen battery usage to Unrestricted (or Do not optimize).',
    'If your phone has a lock option in recent apps, lock Stillscreen there.',
  ];
}

/// Xiaomi phones block screens that open from the background unless this
/// permission is allowed, which stops the block screen from appearing.
bool needsPopupPermission(String manufacturer) =>
    _matches(manufacturer, ['xiaomi', 'redmi', 'poco']);
