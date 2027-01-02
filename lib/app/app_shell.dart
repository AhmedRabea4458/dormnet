import 'package:flutter/material.dart';

import '../core/theme/netscope_tokens.dart';
import '../features/networks/data/repositories/networks_repository.dart';
import '../features/sessions/data/repositories/sessions_repository.dart';
import '../l10n/generated/app_localizations.dart';
import 'pages/dashboard_page.dart';
import 'pages/history_page.dart';
import 'pages/settings_page.dart';

class AppShell extends StatefulWidget {
  final NetworksRepository? networksRepository;
  final SessionsRepository? sessionsRepository;

  const AppShell({
    super.key,
    this.networksRepository,
    this.sessionsRepository,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentIndex != 0) {
          setState(() {
            _currentIndex = 0;
          });
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: [
            DashboardPage(
              networksRepository: widget.networksRepository,
              sessionsRepository: widget.sessionsRepository,
              isActive: _currentIndex == 0,
            ),
            HistoryPage(
              networksRepository: widget.networksRepository,
              sessionsRepository: widget.sessionsRepository,
              isActive: _currentIndex == 1,
            ),
            SettingsPage(
              onOnboardingReplay: () {
                if (mounted) {
                  setState(() {
                    _currentIndex = 0;
                  });
                }
              },
            ),
          ],
        ),
        bottomNavigationBar: _NetScopeBottomNavBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _selectTab,
        ),
      ),
    );
  }
}

class _NetScopeBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  const _NetScopeBottomNavBar({
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        border: Border(
          top: BorderSide(
            color: colorScheme.outlineVariant,
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: NetScopeTokens.spaceSm,
            vertical: NetScopeTokens.spaceXs,
          ),
          child: Row(
            children: [
              Expanded(
                child: _NetScopeNavItem(
                  label: l10n.navDashboard,
                  icon: Icons.dashboard_outlined,
                  selectedIcon: Icons.dashboard_rounded,
                  selected: selectedIndex == 0,
                  onTap: () => onDestinationSelected(0),
                ),
              ),
              Expanded(
                child: _NetScopeNavItem(
                  label: l10n.navHistory,
                  icon: Icons.history_outlined,
                  selectedIcon: Icons.history_rounded,
                  selected: selectedIndex == 1,
                  onTap: () => onDestinationSelected(1),
                ),
              ),
              Expanded(
                child: _NetScopeNavItem(
                  label: l10n.navSettings,
                  icon: Icons.settings_outlined,
                  selectedIcon: Icons.settings_rounded,
                  selected: selectedIndex == 2,
                  onTap: () => onDestinationSelected(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NetScopeNavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  const _NetScopeNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final foreground =
        selected ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: NetScopeTokens.pillBorderRadius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: NetScopeTokens.minTouchTarget),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(
                horizontal: NetScopeTokens.spaceMd,
                vertical: NetScopeTokens.spaceXs,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? colorScheme.primaryContainer
                    : Colors.transparent,
                borderRadius: NetScopeTokens.pillBorderRadius,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(selected ? selectedIcon : icon, color: foreground, size: 22),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: foreground,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
