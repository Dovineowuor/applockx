import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../layout/responsive_layout.dart';

/// Shell wrapper that provides persistent navigation — bottom nav bar on
/// mobile, navigation rail on tablet/desktop.
///
/// Used as the [ShellRoute] builder in GoRouter so the nav chrome is
/// preserved across route transitions.
class AdaptiveScaffold extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  final Widget child;

  const AdaptiveScaffold({
    super.key,
    required this.navigationShell,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final screenSize = ResponsiveLayout.screenSizeOf(context);

    if (screenSize == ScreenSize.desktop) {
      return _WideLayout(
        navigationShell: navigationShell,
        child: child,
      );
    }

    return _NarrowLayout(
      navigationShell: navigationShell,
      child: child,
    );
  }
}

/// Bottom navigation bar for mobile phones.
class _NarrowLayout extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  final Widget child;

  const _NarrowLayout({required this.navigationShell, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (i) => navigationShell.goBranch(
          i,
          initialLocation: i == navigationShell.currentIndex,
        ),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.lock_outline),
            selectedIcon: Icon(Icons.lock),
            label: 'App Lock',
          ),
          NavigationDestination(
            icon: Icon(Icons.security_outlined),
            selectedIcon: Icon(Icons.security),
            label: 'Security',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

/// Navigation rail for tablets and desktops.
class _WideLayout extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  final Widget child;

  const _WideLayout({required this.navigationShell, required this.child});

  static const _destinations = [
    _NavRailItem(
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
      label: 'Dashboard',
    ),
    _NavRailItem(
      icon: Icons.lock_outline,
      selectedIcon: Icons.lock,
      label: 'App Lock',
    ),
    _NavRailItem(
      icon: Icons.security_outlined,
      selectedIcon: Icons.security,
      label: 'Security',
    ),
    _NavRailItem(
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
      label: 'Settings',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        // Navigation Rail
        NavigationRail(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (i) => navigationShell.goBranch(
            i,
            initialLocation: i == navigationShell.currentIndex,
          ),
          labelType: NavigationRailLabelType.all,
          leading: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.tertiary,
                  ],
                ),
              ),
              child: const Icon(Icons.shield, color: Colors.white, size: 22),
            ),
          ),
          trailing: Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: IconButton(
                  icon: const Icon(Icons.lock_outline, size: 20),
                  tooltip: 'Lock now',
                  onPressed: () => context.go('/unlock'),
                ),
              ),
            ),
          ),
          destinations: _destinations
              .map(
                (d) => NavigationRailDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selectedIcon),
                  label: Text(d.label),
                ),
              )
              .toList(),
        ),

        // Vertical divider
        const VerticalDivider(width: 1, thickness: 1),

        // Main content
        Expanded(child: child),
      ],
    );
  }
}

class _NavRailItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const _NavRailItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}
