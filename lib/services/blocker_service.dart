import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:usage_stats/usage_stats.dart';
import '../providers/app_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class BlockerService {
  static Timer? _blockerTimer;
  static BuildContext? _context;
  static const platform = MethodChannel('com.casood.blocker');

  static void initialize(BuildContext context) {
    _context = context;
    // Request permissions
    UsageStats.checkUsagePermission().then((isGranted) {
      if (isGranted == false) {
        UsageStats.grantUsagePermission();
      }
    });

    // Request overlay permission (to bring app to front from background)
    Permission.systemAlertWindow.request();
  }

  static void startMonitoring(AppProvider provider) {
    if (_blockerTimer != null && _blockerTimer!.isActive) return;

    _blockerTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      if (!provider.isFocusing) {
        timer.cancel();
        return;
      }

      final activePackages = provider.blockedAppPackages;
      if (activePackages.isEmpty) return;

      try {
        DateTime endDate = DateTime.now();
        DateTime startDate = endDate.subtract(const Duration(seconds: 5));

        List<EventUsageInfo> events = await UsageStats.queryEvents(
          startDate,
          endDate,
        );

        if (events.isNotEmpty) {
          // EventType 1 means ACTIVITY_RESUMED (moved to foreground)
          final foregroundEvents = events
              .where((e) => e.eventType == '1')
              .toList();

          if (foregroundEvents.isNotEmpty) {
            foregroundEvents.sort(
              (a, b) => b.timeStamp!.compareTo(a.timeStamp!),
            );
            final currentForegroundPackage = foregroundEvents.first.packageName;

            if (currentForegroundPackage != null &&
                activePackages.contains(currentForegroundPackage)) {
              _triggerIntercept();
            }
          }
        }
      } catch (e) {
        debugPrint('Error monitoring usage stats: $e');
      }
    });
  }

  static void stopMonitoring() {
    _blockerTimer?.cancel();
  }

  static Future<void> _triggerIntercept() async {
    try {
      await platform.invokeMethod('bringToFront');
    } catch (e) {
      debugPrint('Failed to bring to front: $e');
    }

    if (_context != null) {
      // Show strict mode warning using Navigator overlay
      Navigator.of(_context!).pushNamed('/intercept');
    }
  }
}
