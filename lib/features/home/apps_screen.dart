import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_packs.dart';
import '../../core/blocking/blocking_engine.dart';
import '../../core/essential_apps.dart';
import '../../core/installed_apps.dart';
import '../../core/models.dart';
import '../../core/pause.dart';
import '../../core/prefs.dart';
import '../../core/winddown.dart';
import 'app_icon.dart';

/// Which list of apps the picker edits.
enum AppListKind { focus, windDown, pause }

String _titleFor(AppListKind kind, {bool student = false}) => switch (kind) {
      AppListKind.focus => 'Apps to block',
      AppListKind.windDown =>
        student ? 'Apps to block in study hours' : 'Work apps to pause',
      AppListKind.pause => 'Apps to pause',
    };

List<AppPack> _packsFor(AppListKind kind, {bool student = false}) =>
    switch (kind) {
      AppListKind.focus => focusPacks,
      AppListKind.windDown => student ? focusPacks : windDownPacks,
      AppListKind.pause => pausePacks,
    };

ProviderListenable<Set<String>> _sourceFor(AppListKind kind) => switch (kind) {
      AppListKind.focus => blockedAppsProvider,
      AppListKind.windDown => windDownAppsProvider,
      AppListKind.pause => pauseAppsProvider,
    };

Future<void> _toggle(WidgetRef ref, AppListKind kind, String package) {
  switch (kind) {
    case AppListKind.focus:
      return ref.read(blockedAppsProvider.notifier).toggle(package);
    case AppListKind.windDown:
      return ref.read(windDownAppsProvider.notifier).toggle(package);
    case AppListKind.pause:
      return ref.read(pauseAppsProvider.notifier).toggle(package);
  }
}

Future<void> _setMany(
  WidgetRef ref,
  AppListKind kind,
  Iterable<String> packages,
  bool selected,
) {
  switch (kind) {
    case AppListKind.focus:
      return ref
          .read(blockedAppsProvider.notifier)
          .setMany(packages, selected: selected);
    case AppListKind.windDown:
      return ref
          .read(windDownAppsProvider.notifier)
          .setMany(packages, selected: selected);
    case AppListKind.pause:
      return ref
          .read(pauseAppsProvider.notifier)
          .setMany(packages, selected: selected);
  }
}

/// Picker for installed apps, with search, select all and one-tap packs.
class AppsScreen extends ConsumerStatefulWidget {
  const AppsScreen({super.key, this.kind = AppListKind.focus});

  final AppListKind kind;

  @override
  ConsumerState<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends ConsumerState<AppsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final apps = ref.watch(installedAppsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_titleFor(
          widget.kind,
          student: ref.watch(userModeProvider) == UserMode.student,
        )),
        actions: [
          IconButton(
            tooltip: 'Refresh app list',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(installedAppsProvider),
          ),
        ],
      ),
      body: apps.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('Could not load your apps. Tap refresh to try again.'),
          ),
        ),
        data: _buildList,
      ),
    );
  }

  Widget _buildList(List<InstalledApp> all) {
    final selected = ref.watch(_sourceFor(widget.kind));
    final query = _query.trim().toLowerCase();
    final student = ref.watch(userModeProvider) == UserMode.student;
    // Study hours block distractions just like a focus session does, so they
    // get the same suggestions and the same payment-app safety net.
    final isFocus = widget.kind == AppListKind.focus ||
        (widget.kind == AppListKind.windDown && student);

    final visible = query.isEmpty
        ? all
        : all.where((a) => a.label.toLowerCase().contains(query)).toList();
    // In the block list, payments, banking and authenticator apps are never
    // ticked in bulk, so nobody gets locked out of money or accounts.
    final selectable =
        isFocus ? visible.where((a) => !isEssentialApp(a)).toList() : visible;
    final selectablePackages = selectable.map((a) => a.package).toList();
    final selectedVisible = selectablePackages.where(selected.contains).length;
    final allSelected =
        selectable.isNotEmpty && selectedVisible == selectable.length;

    // Only show packs that have at least one installed app.
    final packs = <(AppPack, List<String>)>[
      for (final pack in _packsFor(widget.kind, student: student))
        (
          pack,
          all
              .where((a) => pack.matches(a) && !(isFocus && isEssentialApp(a)))
              .map((a) => a.package)
              .toList()
        ),
    ].where((entry) => entry.$2.isNotEmpty).toList();

    // With no search, the block list starts with the usual distractions.
    final suggested = (isFocus && query.isEmpty)
        ? all
            .where((a) =>
                !isEssentialApp(a) &&
                focusPacks.any((pack) => pack.matches(a)))
            .toList()
        : <InstalledApp>[];
    final suggestedPackages = suggested.map((a) => a.package).toSet();
    final rows = <Object>[
      if (suggested.isNotEmpty) ...[
        'Suggested distractions',
        ...suggested,
        'All other apps',
        ...visible.where((a) => !suggestedPackages.contains(a.package)),
      ] else
        ...visible,
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Search apps',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        if (packs.isNotEmpty)
          SizedBox(
            // Chips grow with the font size, so the bar does too.
            height: MediaQuery.textScalerOf(context).scale(40) + 12,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: packs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final (pack, packages) = packs[i];
                final packSelected = packages.every(selected.contains);
                return FilterChip(
                  avatar: Icon(pack.icon, size: 18),
                  label: Text('${pack.name} (${packages.length})'),
                  selected: packSelected,
                  onSelected: (_) =>
                      _setMany(ref, widget.kind, packages, !packSelected),
                );
              },
            ),
          ),
        CheckboxListTile(
          tristate: true,
          value: allSelected ? true : (selectedVisible == 0 ? false : null),
          onChanged: selectable.isEmpty
              ? null
              : (_) {
                  _setMany(ref, widget.kind, selectablePackages, !allSelected);
                  final skipped = visible.length - selectable.length;
                  if (isFocus && !allSelected && skipped > 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Skipped $skipped payment, banking or authenticator '
                          '${skipped == 1 ? 'app' : 'apps'}. Tick them '
                          'yourself if you want them blocked.',
                        ),
                      ),
                    );
                  }
                },
          title: Text(query.isEmpty
              ? 'Select all'
              : 'Select all matching "${_query.trim()}"'),
          subtitle: Text('$selectedVisible of ${selectable.length} selected'),
        ),
        const Divider(height: 1),
        Expanded(
          child: visible.isEmpty
              ? const Center(child: Text('No apps match your search.'))
              : ListView.builder(
                  itemCount: rows.length,
                  itemBuilder: (_, i) {
                    final row = rows[i];
                    if (row is String) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                        child: Text(
                          row,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      );
                    }
                    final app = row as InstalledApp;
                    return _AppTile(
                      key: ValueKey(app.package),
                      app: app,
                      kind: widget.kind,
                      warnEssential: isFocus,
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// Watches only its own selection state, so ticking one app rebuilds one row
/// instead of the whole list.
class _AppTile extends ConsumerWidget {
  const _AppTile({
    super.key,
    required this.app,
    required this.kind,
    required this.warnEssential,
  });

  final InstalledApp app;
  final AppListKind kind;
  final bool warnEssential;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSelected =
        ref.watch(_sourceFor(kind).select((s) => s.contains(app.package)));

    return CheckboxListTile(
      secondary: AppIcon(package: app.package),
      title: Text(app.label),
      value: isSelected,
      onChanged: (_) async {
        if (warnEssential && !isSelected && isEssentialApp(app)) {
          final proceed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              scrollable: true,
              title: Text('Block ${app.label}?'),
              content: const Text(
                'This looks like a payment, banking or authenticator app. '
                'You might need it for a payment or a login code while '
                'blocking is on.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Keep it available'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Block anyway'),
                ),
              ],
            ),
          );
          if (proceed != true) return;
        }
        await _toggle(ref, kind, app.package);
      },
    );
  }
}
