import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../design_system/tokens/spacing.dart';
import '../../features/profile/presentation/widgets/profile_badge.dart';
import '../../shared/models/workspace_type.dart';
import '../app_router.dart';

class _NavItem {
  const _NavItem({required this.icon, required this.label});
  final IconData icon;
  final String label;
}

const _playerNavItems = [
  _NavItem(icon: Symbols.home, label: 'Home'),
  _NavItem(icon: Symbols.timeline, label: 'Timeline'),
  _NavItem(icon: Symbols.bar_chart, label: 'History'),
  _NavItem(icon: Symbols.person, label: 'Profile'),
];

const _coachNavItems = [
  _NavItem(icon: Symbols.dashboard, label: 'Dashboard'),
  _NavItem(icon: Symbols.groups, label: 'Players'),
  _NavItem(icon: Symbols.event, label: 'Sessions'),
  _NavItem(icon: Symbols.person, label: 'Profile'),
];

/// The permanent application shell.
class AppShellScaffold extends StatelessWidget {
  const AppShellScaffold({super.key, required this.workspace, required this.navigationShell});

  final WorkspaceType workspace;
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = workspace == WorkspaceType.player ? _playerNavItems : _coachNavItems;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        centerTitle: false,
        titleSpacing: SpacingTokens.space12,
        title: ProfileBadge(workspace: workspace),
        actions: [
          IconButton(
            icon: ClipOval(
              child: Image.asset(
                'assets/branding/raz_orb_square.png',
                width: 24,
                height: 24,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Symbols.smart_toy,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            tooltip: 'Ask RAZ',
            onPressed: () => context.push(AppRoute.razPath(workspace)),
          ),
          IconButton(
            icon: Icon(Symbols.notifications, color: theme.colorScheme.onSurface),
            tooltip: 'Notifications',
            onPressed: () => context.push(AppRoute.notificationsPath(workspace)),
          ),
          const SizedBox(width: SpacingTokens.space8),
        ],
      ),
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: [
          for (final item in items)
            NavigationDestination(icon: Icon(item.icon), label: item.label),
        ],
      ),
    );
  }
}
