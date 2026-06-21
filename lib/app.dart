import 'package:flutter/material.dart';

import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/home/screens/home_screen.dart';
import 'features/inbox/screens/inbox_screen.dart';
import 'features/settings/screens/settings_screen.dart';
import 'features/vault/screens/vault_screen.dart';
import 'features/workspaces/screens/workspaces_screen.dart';
import 'features/onboarding/screens/welcome_screen.dart';

/// Root application widget.
class LexlonnnApp extends StatelessWidget {
  final bool showOnboarding;
  
  const LexlonnnApp({super.key, this.showOnboarding = false});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lexlonnn',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: showOnboarding ? const WelcomeScreen() : const AppShell(),
    );
  }
}

/// Main scaffold with bottom navigation.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  final _screens = const [
    HomeScreen(),
    InboxScreen(),
    WorkspacesScreen(),
    VaultScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.divider, width: 0.5),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.inbox_rounded),
              activeIcon: Icon(Icons.inbox_rounded),
              label: 'Inbox',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.workspaces_rounded),
              activeIcon: Icon(Icons.workspaces_rounded),
              label: 'Workspaces',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.shield_rounded),
              activeIcon: Icon(Icons.shield_rounded),
              label: 'Vault',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings_rounded),
              activeIcon: Icon(Icons.settings_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
