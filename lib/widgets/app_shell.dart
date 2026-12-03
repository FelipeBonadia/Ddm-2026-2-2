import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n_ext.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import 'account_dialog.dart';
import 'help_dialog.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final Set<String> _showingHelpFor = {};

  @override
  void initState() {
    super.initState();
    _scheduleFirstLoginHelp();
  }

  void _scheduleFirstLoginHelp() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_showFirstLoginHelp());
    });
  }

  Future<void> _showFirstLoginHelp() async {
    final user = ref.read(currentUserProvider);
    if (user == null || !_showingHelpFor.add(user.uid)) return;

    final prefs = ref.read(sharedPreferencesProvider);
    final key = 'readflow_first_login_help_seen_${user.uid}';
    try {
      if (prefs.getBool(key) == true) return;
      await showHelpDialog(context);
      if (mounted) await prefs.setBool(key, true);
    } finally {
      _showingHelpFor.remove(user.uid);
    }
  }

  int get _index {
    if (widget.location.startsWith('/library')) return 1;
    if (widget.location.startsWith('/reading')) return 2;
    if (widget.location.startsWith('/stats')) return 3;
    if (widget.location.startsWith('/notes')) return 4;
    return 0;
  }

  void _go(BuildContext context, int index) {
    const destinations = ['/home', '/library', '/reading', '/stats', '/notes'];
    final soundEnabled = ref.read(soundEnabledProvider);
    ref.read(appSoundServiceProvider).playNavigation(enabled: soundEnabled);
    context.go(destinations[index]);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<User?>(currentUserProvider, (previous, next) {
      if (previous?.uid != next?.uid && next != null) {
        _scheduleFirstLoginHelp();
      }
    });
    final l = context.l10n;
    final isAuthenticated = ref.watch(isAuthenticatedProvider);
    final soundEnabled = ref.watch(soundEnabledProvider);
    final sound = ref.read(appSoundServiceProvider);
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 920;
    final expandedRail = width >= 1200;
    final destinations = [
      (icon: Icons.home_outlined, selected: Icons.home_rounded, label: l.navHome),
      (
        icon: Icons.menu_book_outlined,
        selected: Icons.menu_book_rounded,
        label: l.navLibrary,
      ),
      (
        icon: Icons.auto_stories_outlined,
        selected: Icons.auto_stories_rounded,
        label: l.navReading,
      ),
      (
        icon: Icons.insights_outlined,
        selected: Icons.insights_rounded,
        label: l.navStats,
      ),
      (
        icon: Icons.notes_outlined,
        selected: Icons.notes_rounded,
        label: l.notesTitle,
      ),
    ];

    final mainContent = Column(
      children: [
        if (!isAuthenticated) const _PreviewModeBanner(),
        Expanded(child: widget.child),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: wide ? 28 : null,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.menu_book_rounded,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                l.appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontFamily: 'serif',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (!isAuthenticated) ...[
            if (width < 460)
              IconButton.filledTonal(
                tooltip: l.signIn,
                onPressed: () {
                  sound.playPrimaryAction(enabled: soundEnabled);
                  context.go('/login');
                },
                icon: const Icon(Icons.login_rounded, size: 20),
              )
            else
              FilledButton.tonalIcon(
                onPressed: () {
                  sound.playPrimaryAction(enabled: soundEnabled);
                  context.go('/login');
                },
                icon: const Icon(Icons.login_rounded, size: 18),
                label: Text(l.signIn),
              ),
            const SizedBox(width: 4),
          ],
          const HelpButton(),
          const SizedBox(width: 4),
          PopupMenuButton<String>(
            tooltip: l.settings,
            icon: const Icon(Icons.more_horiz),
            onSelected: (value) {
              if (value == 'settings') {
                sound.playSelection(enabled: soundEnabled);
                context.push('/settings');
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'settings', child: Text(l.settings)),
            ],
          ),
          const AccountButton(),
          const SizedBox(width: 8),
        ],
      ),
      body: wide
          ? Row(
              children: [
                if (expandedRail)
                  _ExpandedSidebar(
                    selectedIndex: _index,
                    destinations: destinations,
                    onDestinationSelected: (index) => _go(context, index),
                  )
                else
                  NavigationRail(
                    selectedIndex: _index,
                    onDestinationSelected: (index) => _go(context, index),
                    labelType: NavigationRailLabelType.all,
                    destinations: [
                      for (final destination in destinations)
                        NavigationRailDestination(
                          icon: Icon(destination.icon),
                          selectedIcon: Icon(destination.selected),
                          label: Text(destination.label),
                        ),
                    ],
                    trailing: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: IconButton(
                        tooltip: l.help,
                        onPressed: () {
                          sound.playHelp(enabled: soundEnabled);
                          showHelpDialog(context);
                        },
                        icon: const Icon(Icons.help_outline_rounded),
                      ),
                    ),
                  ),
                const VerticalDivider(width: 1),
                Expanded(child: mainContent),
              ],
            )
          : mainContent,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (index) => _go(context, index),
              destinations: [
                for (final destination in destinations)
                  NavigationDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(destination.selected),
                    label: destination.label,
                  ),
              ],
            ),
      floatingActionButton: isAuthenticated && _index == 1
          ? FloatingActionButton.extended(
              onPressed: () {
                sound.playPrimaryAction(enabled: soundEnabled);
                context.push('/book/new');
              },
              icon: const Icon(Icons.add),
              label: Text(l.addBook),
            )
          : null,
    );
  }
}

class _ExpandedSidebar extends StatelessWidget {
  const _ExpandedSidebar({
    required this.selectedIndex,
    required this.destinations,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final List<({IconData icon, IconData selected, String label})> destinations;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final guideItems = [
      (
        icon: Icons.home_outlined,
        title: l.navHome,
        desc: l.guideHomeDesc,
        onTap: () => onDestinationSelected(0),
      ),
      (
        icon: Icons.menu_book_outlined,
        title: l.navLibrary,
        desc: l.guideLibraryDesc,
        onTap: () => onDestinationSelected(1),
      ),
      (
        icon: Icons.auto_stories_outlined,
        title: l.navReading,
        desc: l.guideReadingDesc,
        onTap: () => onDestinationSelected(2),
      ),
      (
        icon: Icons.insights_outlined,
        title: l.navStats,
        desc: l.guideStatsDesc,
        onTap: () => onDestinationSelected(3),
      ),
    ];

    return SizedBox(
      width: 268,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Column(
              children: [
                for (var i = 0; i < destinations.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Material(
                      color: i == selectedIndex
                          ? scheme.secondaryContainer
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(28),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(28),
                        onTap: () => onDestinationSelected(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                i == selectedIndex
                                    ? destinations[i].selected
                                    : destinations[i].icon,
                                color: i == selectedIndex
                                    ? scheme.onSecondaryContainer
                                    : scheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  destinations[i].label,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: i == selectedIndex
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: i == selectedIndex
                                        ? scheme.onSecondaryContainer
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l.appGuideTitle,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l.appGuideIntro,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final item in guideItems)
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: item.onTap,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                item.icon,
                                size: 16,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.desc,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            fontSize: 11.5,
                                            color: scheme.onSurfaceVariant,
                                            height: 1.3,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewModeBanner extends ConsumerWidget {
  const _PreviewModeBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final compact = MediaQuery.sizeOf(context).width < 760;

    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.visibility_outlined, size: 15, color: scheme.primary),
          const SizedBox(width: 6),
          Text(
            l.previewModeBadge,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ),
          ),
        ],
      ),
    );

    final message = Text(
      l.previewModeBanner,
      style: theme.textTheme.bodySmall?.copyWith(
        color: scheme.onSecondaryContainer,
      ),
    );

    final action = FilledButton.icon(
      style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
      onPressed: () {
        final soundEnabled = ref.read(soundEnabledProvider);
        ref
            .read(appSoundServiceProvider)
            .playPrimaryAction(enabled: soundEnabled);
        context.go('/login');
      },
      icon: const Icon(Icons.login_rounded, size: 16),
      label: Text(l.signInOrCreate),
    );

    return Material(
      color: scheme.secondaryContainer.withValues(alpha: 0.72),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 14 : 28,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: scheme.outlineVariant),
          ),
        ),
        child: compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [badge, action],
                  ),
                  const SizedBox(height: 6),
                  message,
                ],
              )
            : Row(
                children: [
                  badge,
                  const SizedBox(width: 12),
                  Expanded(child: message),
                  const SizedBox(width: 12),
                  action,
                ],
              ),
      ),
    );
  }
}
