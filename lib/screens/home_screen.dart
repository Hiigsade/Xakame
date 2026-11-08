import 'dart:async';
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

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  bool _hasPermissions = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(BlockerService.setOverlayVisible(false));
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = context.read<AppProvider>();
      await provider.applyPendingAppChangesIfDue();
      BlockerService.initialize();
      BlockerService.startMonitoring(provider);
      _verifyPermissions();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(BlockerService.setOverlayVisible(false));
      _verifyPermissions();
    }
  }

  Future<void> _verifyPermissions() async {
    final hasPerms = await BlockerService.hasAllPermissions();
    if (mounted) {
      setState(() => _hasPermissions = hasPerms);
      if (!hasPerms) {
        BlockerService.checkAndRequestPermissions(context);
      }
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
        child: SafeArea(
          child: Column(
            children: [
              if (!_hasPermissions)
                GestureDetector(
                  onTap: () =>
                      BlockerService.checkAndRequestPermissions(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    decoration: BoxDecoration(
                      color: XakameTheme.red.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: XakameTheme.red.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: const [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: XakameTheme.red,
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Oggolaanshaha waa la damiyay — Taabo si aad dib ugu furto.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: Colors.white60,
                          size: 12,
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(child: screens[_currentIndex]),
            ],
          ),
        ),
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
