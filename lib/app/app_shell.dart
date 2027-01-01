import 'package:flutter/material.dart';

import '../features/networks/data/repositories/networks_repository.dart';
import '../features/sessions/data/repositories/sessions_repository.dart';
import 'pages/dashboard_page.dart';
import 'pages/history_page.dart';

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
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history_rounded),
              label: 'History',
            ),
          ],
        ),
      ),
    );
  }
}
