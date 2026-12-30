import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:usage_stats/usage_stats.dart';
import '../providers/app_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../screens/intercept_overlay.dart';
import '../screens/friction_breath_overlay.dart';
import '../main.dart';

class BlockerService {
  static const platform = MethodChannel('com.casood.blocker');
  static bool isShowingIntercept = false;

  static void initialize() {
    platform.setMethodCallHandler((call) async {
      final currentContext = globalNavigatorKey.currentContext;
      if (currentContext == null) return;

      if (call.method == 'dismissOverlay') {
        isShowingIntercept = false;
        unawaited(setOverlayVisible(false));
        return;
      }

      if (call.method == 'showIntercept' || call.method == 'showHardLock') {
        final args = call.arguments as Map?;
        final packageName = (args?['package'] as String?) ?? '';
        final isSettingsBlocked =
            (args?['isSettingsBlocked'] as bool?) ?? false;
        final isUninstallBlocked =
            (args?['isUninstallBlocked'] as bool?) ?? false;

        // CRITICAL: Under NO circumstances should Xakame block itself!
        if (packageName == 'com.example.casood' ||
            (packageName.isEmpty &&
                !isSettingsBlocked &&
                !isUninstallBlocked)) {
          isShowingIntercept = false;
          unawaited(setOverlayVisible(false));
          return;
        }

        if (isShowingIntercept) return;

        final todayUsageMs = (args?['todayUsageMs'] as num?) ?? 0;

        isShowingIntercept = true;
        unawaited(setOverlayVisible(true));
        try {
          await showGeneralDialog(
            context: currentContext,
            pageBuilder: (context, a1, a2) => InterceptOverlay(
              packageName: packageName,
              todayUsageMs: todayUsageMs,
              isSettingsBlocked:
                  isSettingsBlocked || packageName.contains('settings'),
              isUninstallBlocked:
                  isUninstallBlocked ||
                  packageName.contains('packageinstaller'),
            ),
            barrierDismissible: false,
            barrierColor: Colors.black.withValues(alpha: 0.95),
            transitionDuration: const Duration(milliseconds: 300),
          );
        } finally {
          isShowingIntercept = false;
          unawaited(setOverlayVisible(false));
        }
      } else if (call.method == 'showFrictionBreath') {
        if (isShowingIntercept) return;

        final args = call.arguments as Map?;
        final packageName = (args?['package'] as String?) ?? '';

        isShowingIntercept = true;
        unawaited(setOverlayVisible(true));
        try {
          await showGeneralDialog(
            context: currentContext,
            pageBuilder: (context, a1, a2) =>
                FrictionBreathOverlay(packageName: packageName),
            barrierDismissible: false,
            barrierColor: Colors.black.withValues(alpha: 0.95),
            transitionDuration: const Duration(milliseconds: 300),
          );
        } finally {
          isShowingIntercept = false;
          unawaited(setOverlayVisible(false));
        }
      }
    });
  }

  static Future<void> setOverlayVisible(bool visible) async {
    try {
      await platform.invokeMethod('setOverlayVisible', {'visible': visible});
    } catch (e) {
      debugPrint('Failed to set overlay visible: ');
    }
  }

  static Future<void> allowSettingsTemporarily([int seconds = 60]) async {
    try {
      await platform.invokeMethod('allowSettingsTemporarily', {
        'seconds': seconds,
      });
    } catch (e) {
      debugPrint('Failed to set temporary settings bypass: $e');
    }
  }

  static Future<void> updateFocusState({
    required bool isFocusActive,
    int? focusEndTimeMs,
  }) async {
    try {
      await platform.invokeMethod('updateFocusState', {
        'isFocusActive': isFocusActive,
        'focusEndTimeMs': focusEndTimeMs ?? 0,
      });
    } catch (e) {
      debugPrint('Failed to update focus state in native: $e');
    }
  }

  static Future<void> grantEmergencyPass(
    String packageName,
    int minutes,
  ) async {
    try {
      await platform.invokeMethod('grantEmergencyPass', {
        'package': packageName,
        'minutes': minutes,
      });
    } catch (e) {
      debugPrint('Failed to grant emergency pass: $e');
    }
  }

  static Future<void> resetFrictionBreath() async {
    try {
      await platform.invokeMethod('resetFrictionBreath');
    } catch (e) {
      debugPrint('Failed to reset friction breath: $e');
    }
  }

  static Future<void> goToHome() async {
    try {
      await platform.invokeMethod('goToHome');
    } catch (e) {
      debugPrint('Failed to go to home: $e');
      SystemNavigator.pop();
    }
  }

  static Future<void> sendToBack([String? packageName]) async {
    try {
      await platform.invokeMethod('sendToBack', {
        if (packageName != null && packageName.isNotEmpty)
          'package': packageName,
      });
    } catch (e) {
      debugPrint('Failed to send to back: $e');
    }
  }

  static Future<bool> isIgnoringBatteryOptimizations() async {
    try {
      final res = await platform.invokeMethod<bool>(
        'isIgnoringBatteryOptimizations',
      );
      return res ?? false;
    } catch (e) {
      debugPrint('Failed to check battery optimization: $e');
      return false;
    }
  }

  static Future<void> requestIgnoreBatteryOptimizations() async {
    try {
      await allowSettingsTemporarily(60);
      await platform.invokeMethod('requestIgnoreBatteryOptimizations');
    } catch (e) {
      debugPrint('Failed to request ignore battery optimizations: $e');
    }
  }

  static Future<void> openAutoStartSettings() async {
    try {
      await allowSettingsTemporarily(60);
      await platform.invokeMethod('openAutoStartSettings');
    } catch (e) {
      debugPrint('Failed to open auto start settings: $e');
    }
  }

  static Future<Map<String, num>> getExactDeviceUsageStats({
    required DateTime start,
    required DateTime end,
  }) async {
    try {
      final res = await platform
          .invokeMapMethod<String, dynamic>('getExactDeviceUsageStats', {
            'startTime': start.millisecondsSinceEpoch,
            'endTime': end.millisecondsSinceEpoch,
          });
      if (res != null) {
        final Map<String, num> parsed = {};
        for (final entry in res.entries) {
          final val = entry.value;
          if (val is num) {
            parsed[entry.key] = val;
          } else if (val is String) {
            parsed[entry.key] = num.tryParse(val) ?? 0;
          }
        }
        return parsed;
      }
    } catch (e) {
      debugPrint('[BlockerService] getExactDeviceUsageStats error: $e');
    }
    return {};
  }

  static Future<bool> isAccessibilityEnabled() async {
    try {
      final bool? res = await platform.invokeMethod('isAccessibilityEnabled');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openAccessibilitySettings() async {
    try {
      await platform.invokeMethod('openAccessibilitySettings');
    } catch (_) {}
  }

  static Future<bool> hasAllPermissions() async {
    bool usageGranted = await UsageStats.checkUsagePermission() ?? false;
    bool overlayGranted = await Permission.systemAlertWindow.isGranted;
    bool accessibilityGranted = await isAccessibilityEnabled();
    return usageGranted && overlayGranted && accessibilityGranted;
  }

  static Future<bool> checkAndRequestPermissions(BuildContext context) async {
    if (await hasAllPermissions()) return true;
    if (!context.mounted) return false;

    return await showModalBottomSheet<bool>(
          context: context,
          isDismissible: false,
          enableDrag: false,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (ctx) => const _PermissionGuideSheet(),
        ) ??
        false;
  }

  static const tikTokVariants = [
    'com.zhiliaoapp.musically',
    'com.ss.android.ugc.trill',
    'com.zhiliaoapp.musically.go',
  ];

  static bool isTikTokPackage(String? pkg) {
    if (pkg == null) return false;
    final lower = pkg.toLowerCase();
    return tikTokVariants.contains(lower) ||
        lower.contains('musically') ||
        lower.contains('trill') ||
        lower == 'tiktok';
  }

  static Future<Map<String, Map<String, dynamic>>> getAppsMetadata(
    List<String> packages,
  ) async {
    if (packages.isEmpty) return {};
    try {
      final res = await platform.invokeMapMethod<String, dynamic>(
        'getAppsMetadata',
        {'packages': packages},
      );
      if (res != null) {
        final result = <String, Map<String, dynamic>>{};
        res.forEach((k, v) {
          if (v is Map) {
            result[k] = Map<String, dynamic>.from(v);
          }
        });
        return result;
      }
    } catch (e) {
      debugPrint('[BlockerService] getAppsMetadata error: ');
    }
    return {};
  }

  static Future<void> startMonitoring(AppProvider provider) async {
    final activePackages = provider.blockedAppPackages;

    final expandedPackages = List<String>.from(activePackages);
    if (expandedPackages.any((p) => isTikTokPackage(p))) {
      for (final v in tikTokVariants) {
        if (!expandedPackages.contains(v)) {
          expandedPackages.add(v);
        }
      }
    }

    final limits = Map<String, int>.from(provider.appLimits);
    for (final p in activePackages) {
      if (isTikTokPackage(p) && limits.containsKey(p)) {
        final lim = limits[p]!;
        for (final v in tikTokVariants) {
          limits[v] = lim;
        }
      }
    }

    try {
      await platform.invokeMethod('startMonitoring', {
        'packages': expandedPackages,
        'budgetMinutes': provider.dailyAppBudgetMinutes,
        'frictionMinutes': provider.frictionBreathMinutes,
        'appLimits': limits,
        'isFocusActive': provider.isFocusActive,
        'focusEndTimeMs': provider.storage.focusSessionEndTime ?? 0,
      });
    } catch (e) {
      debugPrint('Failed to start native monitoring: ');
    }
  }

  static Future<void> stopMonitoring() async {
    try {
      await platform.invokeMethod('stopMonitoring');
    } catch (e) {
      debugPrint('Failed to stop native monitoring: $e');
    }
  }
}

class _PermissionGuideSheet extends StatefulWidget {
  const _PermissionGuideSheet();

  @override
  State<_PermissionGuideSheet> createState() => _PermissionGuideSheetState();
}

class _PermissionGuideSheetState extends State<_PermissionGuideSheet>
    with WidgetsBindingObserver {
  bool _usageGranted = false;
  bool _overlayGranted = false;
  bool _accessibilityGranted = false;
  bool _batteryGranted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkStatus();
    }
  }

  Future<void> _checkStatus() async {
    bool usage = await UsageStats.checkUsagePermission() ?? false;
    bool overlay = await Permission.systemAlertWindow.isGranted;
    bool accessibility = await BlockerService.isAccessibilityEnabled();
    bool battery = await BlockerService.isIgnoringBatteryOptimizations();
    if (mounted) {
      setState(() {
        _usageGranted = usage;
        _overlayGranted = overlay;
        _accessibilityGranted = accessibility;
        _batteryGranted = battery;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    bool canProceed = _usageGranted && _overlayGranted;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E24),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Oggolaanshaha Xakame',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              const Text(
                'Si uu barnaamijyada xanniban kuugu qabto, fadlan labadan oggolaansho bixi:',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white60,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              _buildPermissionTile(
                title: '1. Ogaanshaha App-yada (Usage Access)',
                subtitle: 'Si uu u garto marka aad furto app la xannibay.',
                icon: Icons.pie_chart_outline_rounded,
                isGranted: _usageGranted,
                onTap: () async {
                  await BlockerService.allowSettingsTemporarily(60);
                  await UsageStats.grantUsagePermission();
                  _checkStatus();
                },
              ),
              const SizedBox(height: 12),
              _buildPermissionTile(
                title: '2. Ka Muuqashada Shaashadda (Display Over Apps)',
                subtitle: 'Si uu fariinta xannibaadda hortooda ugu keeno.',
                icon: Icons.layers_outlined,
                isGranted: _overlayGranted,
                onTap: () async {
                  await BlockerService.allowSettingsTemporarily(60);
                  await Permission.systemAlertWindow.request();
                  _checkStatus();
                },
              ),
              const SizedBox(height: 12),
              _buildPermissionTile(
                title: '3. Adeegga Gaarka ah (Accessibility Service)',
                subtitle:
                    'Guji Installed apps (ama Downloaded apps) -> Xakame -> shid switch-ka.',
                icon: Icons.accessibility_new_rounded,
                isGranted: _accessibilityGranted,
                onTap: () async {
                  final accepted = await _showAccessibilityDisclosureDialog(
                    context,
                  );
                  if (accepted == true) {
                    await BlockerService.openAccessibilitySettings();
                    _checkStatus();
                  }
                },
              ),
              const SizedBox(height: 12),
              _buildPermissionTile(
                title: '4. Shaqada Joogtada Ah (Batariga Bilaa Xadka Ah)',
                subtitle:
                    'Si aysan Tecno, Infinix, ama Samsung gadaal uga damin barnaamijka.',
                icon: Icons.battery_charging_full_rounded,
                isGranted: _batteryGranted,
                onTap: () async {
                  await BlockerService.requestIgnoreBatteryOptimizations();
                  _checkStatus();
                },
              ),
              const SizedBox(height: 16),
              // Guide for Android 13+ "Restricted Setting" error
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(
                          Icons.info_outline_rounded,
                          color: Color(0xFFF59E0B),
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Android ma kuu diiday oggolaanshaha?',
                            style: TextStyle(
                              color: Color(0xFFF59E0B),
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Haddii Android 13/14+ uu yiraahdo "Restricted setting" ama diido switch-ka:\n'
                      '1. Riix badhanka "Fur Xogta App-ka" ee hoose\n'
                      '2. Guji 3-da dhibcood (⋮) ee koonaha kore ee midigta\n'
                      '3. Dooro "Allow restricted settings"\n'
                      '4. Geli PIN-kaaga, kadib ku soo noqo halkan oo daar oggolaanshaha.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(
                          Icons.settings_suggest_rounded,
                          size: 18,
                        ),
                        label: const Text(
                          'Fur Settings-ka App-ka (App Info)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: () async {
                          await BlockerService.allowSettingsTemporarily(60);
                          await openAppSettings();
                          _checkStatus();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFF59E0B),
                          side: const BorderSide(color: Color(0xFFF59E0B)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.flash_on_rounded, size: 18),
                        label: const Text(
                          'Fur Auto-Start (Tecno / Xiaomi / Samsung)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: () async {
                          await BlockerService.openAutoStartSettings();
                          _checkStatus();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white70,
                          side: const BorderSide(color: Colors.white24),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: canProceed
                    ? () => Navigator.pop(context, true)
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF59E0B),
                  disabledBackgroundColor: Colors.white12,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  canProceed ? 'Dhamaystir & Bilow' : 'Fadlan labada oggolow',
                  style: TextStyle(
                    color: canProceed ? Colors.black : Colors.white38,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool?> _showAccessibilityDisclosureDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            Navigator.of(ctx).pop(false);
          }
        },
        child: AlertDialog(
          backgroundColor: const Color(0xFF1E1E24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
            ),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
          title: Row(
            children: const [
              Icon(
                Icons.accessibility_new_rounded,
                color: Color(0xFFF59E0B),
                size: 26,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Accessibility Service Disclosure',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Xakame uses the Android AccessibilityService API to detect when you open an app that has reached its daily time limit or is blocked during Focus Mode, so it can display the blocking screen.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Xakame does NOT collect, read, store, or share any personal or sensitive data, messages, passwords, or keystrokes. All checks run 100% locally on your device.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: const Text(
                    'Af-Soomaali:\nXakame wuxuu isticmaalaa Accessibility Service si uu u ogaado marka la furo barnaamij xadkiisu dhammaaday ama ku jira Focus Mode, si uu shaashadda xannibaadda u keeno. Xakame MA qaado, MA akhriyo, MANA kaydiyo xogtaada gaarka ah ama fariimahaaga. Wax kasta waxay ku shaqeeyaan gudaha taleefankaaga.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11.5,
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Tap "Accept" to open Android Accessibility Settings, or "Decline" to cancel.',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: const BorderSide(color: Colors.white24),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Decline / Diid',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Accept / Oggolow',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 12.5,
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

  Widget _buildPermissionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isGranted,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isGranted
              ? Colors.green.withValues(alpha: 0.4)
              : Colors.white12,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: isGranted ? Colors.green : const Color(0xFFF59E0B),
            size: 26,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isGranted)
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.green,
              size: 24,
            )
          else
            OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFF59E0B),
                side: const BorderSide(color: Color(0xFFF59E0B)),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Ogolow', style: TextStyle(fontSize: 12)),
            ),
        ],
      ),
    );
  }
}
