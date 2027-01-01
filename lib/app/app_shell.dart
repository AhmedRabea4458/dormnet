import 'package:flutter/material.dart';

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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
            ),
            HistoryPage(
              networksRepository: widget.networksRepository,
              sessionsRepository: widget.sessionsRepository,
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
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.dashboard_outlined),
              selectedIcon: const Icon(Icons.dashboard_rounded),
              label: l10n.navDashboard,
            ),
            NavigationDestination(
              icon: const Icon(Icons.history_outlined),
              selectedIcon: const Icon(Icons.history_rounded),
              label: l10n.navHistory,
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings_rounded),
              label: l10n.navSettings,
            ),
          ],
        ),
      ),
    );
  }
}
