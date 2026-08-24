import 'package:flutter/material.dart';

import '../theme.dart';
import 'dashboard_screen.dart';
import 'documents_screen.dart';
import 'profile_screen.dart';
import 'tenders_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  static const _pages = <Widget>[
    DashboardScreen(),
    TendersScreen(),
    DocumentsScreen(),
    _BidsPlaceholder(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        backgroundColor: Colors.white,
        indicatorColor: TenderColors.blue.withValues(alpha: .10),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.search), label: 'Tenders'),
          NavigationDestination(icon: Icon(Icons.folder_outlined), selectedIcon: Icon(Icons.folder), label: 'Documents'),
          NavigationDestination(icon: Icon(Icons.assignment_outlined), selectedIcon: Icon(Icons.assignment), label: 'My Bids'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class _BidsPlaceholder extends StatelessWidget {
  const _BidsPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('My Bids', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            SizedBox(height: 12),
            Text('Eligible tender থেকে তৈরি Bid Workspace ও step-by-step bid sequence এখানে থাকবে.'),
          ],
        ),
      ),
    );
  }
}
