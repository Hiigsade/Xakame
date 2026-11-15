import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      await _verifyPermissions();
      if (mounted) {
        _checkNotificationPermissionPrompt();
      }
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

  Future<void> _checkNotificationPermissionPrompt() async {
    try {
      final status = await Permission.notification.status;
      if (status.isGranted) return;

      final prefs = await SharedPreferences.getInstance();
      final hasPrompted =
          prefs.getBool('has_prompted_notification_permission') ?? false;
      if (hasPrompted) return;

      // Small delay so the user sees the Home screen first
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;

      await prefs.setBool('has_prompted_notification_permission', true);

      if (!mounted) return;
      await showDialog(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => const _NotificationPermissionDialog(),
      );
    } catch (e) {
      debugPrint('[HomeScreen] Notification permission check error: $e');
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

class _NotificationPermissionDialog extends StatelessWidget {
  const _NotificationPermissionDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: XakameTheme.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: XakameTheme.amber.withValues(alpha: 0.35),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: XakameTheme.amber.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                border: Border.all(
                  color: XakameTheme.amber.withValues(alpha: 0.3),
                ),
              ),
              child: const Icon(
                Icons.notifications_active_rounded,
                color: XakameTheme.amber,
                size: 32,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Oggolow Wargelinta 🔔',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const Text(
              'Si Xakame kuugu soo diro digniinaha marka xadkaagu buuxsamo, dhiirrigelinta maalinlaha ah, iyo xaaladda foojignaanta, fadlan oggolow wargelinta.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white70,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () {
                      AppSoundService.playClick();
                      Navigator.pop(context);
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Hadda Maya',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      AppSoundService.playSelection();
                      Navigator.pop(context);
                      await Permission.notification.request();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: XakameTheme.amber,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Oggolow',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
