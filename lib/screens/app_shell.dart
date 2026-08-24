import 'package:flutter/material.dart';

import '../theme.dart';
import 'dashboard_screen.dart';
import 'documents_screen.dart';
import 'my_bids_screen.dart';
import 'profile_screen.dart';
import 'tenders_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  int _documentsRefreshToken = 0;

  void _openTab(int index) {
    setState(() {
      _index = index;
      if (index == 2) {
        _documentsRefreshToken++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardScreen(onOpenTab: _openTab),
      const TendersScreen(),
      DocumentsScreen(refreshToken: _documentsRefreshToken),
      const MyBidsScreen(),
      ProfileScreen(onOpenTab: _openTab),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _openTab,
        backgroundColor: Colors.white,
        indicatorColor: TenderColors.blue.withValues(alpha: .10),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Tenders',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Documents',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'My Bids',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
