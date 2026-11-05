import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../services/blocker_service.dart';
import '../services/sound_service.dart';
import '../theme/xakame_theme.dart';
import 'home_tab.dart';
import 'insights_screen.dart';
import 'focus_screen.dart';
import 'settings_screen.dart';

/// Main shell with 4-tab bottom navigation.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = context.read<AppProvider>();
      await provider.applyPendingAppChangesIfDue();
      BlockerService.initialize();
      BlockerService.startMonitoring(provider);
      _verifyPermissions();
    });
  }

  Future<void> _verifyPermissions() async {
    final hasPermissions = await BlockerService.hasAllPermissions();
    if (!hasPermissions && mounted) {
      BlockerService.checkAndRequestPermissions(context);
    }
  }

  void navigateToTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeTab(
        onNavigateToInsights: () => navigateToTab(1),
        onNavigateToFocus: () => navigateToTab(2),
      ),
      const InsightsScreen(),
      const FocusScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: XakameTheme.darkGradient),
        child: SafeArea(child: screens[_currentIndex]),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: XakameTheme.surface,
          border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: 0.07)),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) {
            AppSoundService.playSelection();
            setState(() => _currentIndex = i);
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: XakameTheme.amber,
          unselectedItemColor: Colors.white30,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              activeIcon: Icon(Icons.home_rounded, size: 26),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_rounded),
              activeIcon: Icon(Icons.bar_chart_rounded, size: 26),
              label: 'Xogta',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.shield_rounded),
              activeIcon: Icon(Icons.shield_rounded, size: 26),
              label: 'Foojignaan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings_rounded),
              activeIcon: Icon(Icons.settings_rounded, size: 26),
              label: 'Setting',
            ),
          ],
        ),
      ),
    );
  }
}
