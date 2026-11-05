import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:usage_stats/usage_stats.dart';
import '../services/blocker_service.dart';
import 'time_utils.dart';

class DayUsageSummary {
  final DateTime date;
  final num totalTimeMs;
  final bool isToday;
  final Map<String, num> appTimes;

  DayUsageSummary({
    required this.date,
    required this.totalTimeMs,
    required this.isToday,
    this.appTimes = const {},
  });

  double get totalHours => totalTimeMs / (1000 * 60 * 60);
  double get totalMinutes => totalTimeMs / (1000 * 60);
}

class ParsedUsageEvent {
  final String packageName;
  final int eventType;
  final int timeStampMs;

  ParsedUsageEvent({
    required this.packageName,
    required this.eventType,
    required this.timeStampMs,
  });
}

class ScreenTimeHelper {
  /// Determines if a package should be ignored.
  /// To match Digital Wellbeing 100%, all foreground activities (including launchers,
  /// system components, and utilities) are included unless the package name is empty.
  static bool isSystemNoise(String pkg) {
    if (pkg.trim().isEmpty) return true;
    return false;
  }

  /// Pure, non-overlapping foreground session timeline reconstruction.
  /// Strictly clamps usage to [startMs, endMs].
  /// Guaranteed zero leakage across date boundaries.
  static Map<String, num> reconstructUsageFromEvents(
    List<ParsedUsageEvent> rawEvents,
    int startMs,
    int endMs, {
    int? currentTimestampMs,
  }) {
    final Map<String, num> usageMap = {};
    if (endMs <= startMs || rawEvents.isEmpty) return usageMap;

    // Filter noise and sort chronologically
    final events =
        rawEvents.where((e) => !isSystemNoise(e.packageName)).toList()
          ..sort((a, b) => a.timeStampMs.compareTo(b.timeStampMs));

    String? activePackage;
    String? lastForegroundPackage;
    int? sessionStartTime;
    bool isScreenOn = true;

    void closeActiveSession(int atTimestamp) {
      final start = sessionStartTime;
      final pkg = activePackage;
      if (pkg != null && start != null && isScreenOn) {
        final clampedStart = max(start, startMs);
        final clampedEnd = min(atTimestamp, endMs);
        if (clampedEnd > clampedStart) {
          final dur = clampedEnd - clampedStart;
          usageMap[pkg] = (usageMap[pkg] ?? 0) + dur;
        }
      }
      sessionStartTime = null;
    }

    for (final ev in events) {
      final pkg = ev.packageName;
      final type = ev.eventType;
      final time = ev.timeStampMs;

      switch (type) {
        case 1: // ACTIVITY_RESUMED / MOVE_TO_FOREGROUND
          closeActiveSession(time);
          activePackage = pkg;
          lastForegroundPackage = pkg;
          sessionStartTime = time;
          isScreenOn = true;
          break;

        case 2: // ACTIVITY_PAUSED / MOVE_TO_BACKGROUND
          if (activePackage == pkg) {
            closeActiveSession(time);
            activePackage = null;
            // Retain lastForegroundPackage so screen-off or quick unlock preserves session
          }
          break;

        // NOTE: We do NOT kill sessions on event 23 (ACTIVITY_STOPPED) or 24 (ACTIVITY_DESTROYED)
        // because multi-activity apps emit stop events for sub-screens while the app is still active!

        case 15: // SCREEN_INTERACTIVE (Screen turned on)
        case 18: // KEYGUARD_HIDDEN (Device unlocked)
          isScreenOn = true;
          if (sessionStartTime == null && lastForegroundPackage != null) {
            activePackage = lastForegroundPackage;
            sessionStartTime = time;
          }
          break;

        case 16: // SCREEN_NON_INTERACTIVE (Screen turned off)
        case 17: // KEYGUARD_SHOWN (Device locked)
          closeActiveSession(time);
          isScreenOn = false;
          activePackage = null;
          // Retain lastForegroundPackage so unlocking seamlessly resumes counting
          break;

        case 26: // DEVICE_SHUTDOWN
          closeActiveSession(time);
          isScreenOn = false;
          activePackage = null;
          lastForegroundPackage = null;
          break;

        case 27: // DEVICE_STARTUP
          isScreenOn = true;
          activePackage = null;
          lastForegroundPackage = null;
          sessionStartTime = null;
          break;
      }
    }

    // Trailing open session active at cutoff
    if (activePackage != null && sessionStartTime != null && isScreenOn) {
      final nowMs = currentTimestampMs ?? TimeUtils.now.millisecondsSinceEpoch;
      final cutoffMs = min(nowMs, endMs);
      final clampedStart = max(sessionStartTime!, startMs);
      if (cutoffMs > clampedStart) {
        final dur = cutoffMs - clampedStart;
        usageMap[activePackage] = (usageMap[activePackage] ?? 0) + dur;
      }
    }

    return usageMap;
  }

  /// Calculates exact foreground screen time per package between [startDate] and [endDate].
  ///
  /// Reconstructs exact, non-overlapping foreground sessions from Android UsageEvents
  /// (Event 1=Resume, 2=Pause/Stop, 16=ScreenOff, 18=Locked).
  /// This completely eliminates the multi-bucket aggregation bug that produced inflated numbers.
  static Future<Map<String, num>> getForegroundTimes({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final start = startDate ?? TimeUtils.startOfToday;
    final end = endDate ?? TimeUtils.now;
    final startMs = start.millisecondsSinceEpoch;
    final endMs = end.millisecondsSinceEpoch;

    try {
      bool? isGranted = await UsageStats.checkUsagePermission();
      if (isGranted == false) {
        debugPrint('[ScreenTimeHelper] Usage permission not granted.');
        return {};
      }

      Map<String, num> usageMap = {};

      // 1. Primary: Reconstruct exact, non-overlapping foreground sessions from UsageEvents
      try {
        // Look back 6 hours before start to capture any app running across the 12:00 AM midnight boundary
        final lookbackStart = start.subtract(const Duration(hours: 6));
        final List<EventUsageInfo> events = await UsageStats.queryEvents(
          lookbackStart,
          end,
        );

        if (events.isNotEmpty) {
          final parsedEvents = <ParsedUsageEvent>[];
          for (final ev in events) {
            final pkg = ev.packageName;
            final typeStr = ev.eventType;
            final timeStr = ev.timeStamp;

            if (pkg == null || typeStr == null || timeStr == null) continue;
            if (isSystemNoise(pkg)) continue;

            final type = int.tryParse(typeStr);
            final time = int.tryParse(timeStr);
            if (type == null || time == null) continue;

            parsedEvents.add(
              ParsedUsageEvent(
                packageName: pkg,
                eventType: type,
                timeStampMs: time,
              ),
            );
          }

          usageMap = reconstructUsageFromEvents(
            parsedEvents,
            startMs,
            endMs,
            currentTimestampMs: TimeUtils.now.millisecondsSinceEpoch,
          );
        }
      } catch (e) {
        debugPrint('[ScreenTimeHelper] queryEvents error: $e');
      }

      // 2. Authoritative Fallback: If queryEvents returned nothing via plugin,
      // call native getExactDeviceUsageStats which runs UsageCalculator directly on Android OS
      if (usageMap.isEmpty) {
        try {
          final nativeStats = await BlockerService.getExactDeviceUsageStats(
            start: start,
            end: end,
          );
          if (nativeStats.isNotEmpty) {
            final maxAllowedMs = endMs - startMs;
            for (final entry in nativeStats.entries) {
              final pkg = entry.key;
              if (isSystemNoise(pkg)) continue;
              final timeMs = entry.value;
              if (timeMs > 0) {
                usageMap[pkg] = min(timeMs, maxAllowedMs);
              }
            }
          }
        } catch (e) {
          debugPrint(
            '[ScreenTimeHelper] native getExactDeviceUsageStats fallback error: $e',
          );
        }
      }

      // DEBUG LOGGING
      num dayTotalMs = 0;
      for (final entry in usageMap.entries) {
        final pkg = entry.key;
        final rawMs = entry.value;
        dayTotalMs += rawMs;
        final minStr = TimeUtils.msToMinutes(rawMs).toStringAsFixed(1);
        final hrStr = TimeUtils.msToHours(rawMs).toStringAsFixed(2);
        debugPrint(
          '[ScreenTimeHelper] queryStart: $startMs ($start) | queryEnd: $endMs ($end) | pkg: $pkg | rawMs: $rawMs | min: $minStr | hr: $hrStr',
        );
      }
      final totalHrStr = TimeUtils.msToHours(dayTotalMs).toStringAsFixed(2);
      debugPrint(
        '[ScreenTimeHelper] final daily total: $dayTotalMs ms ($totalHrStr hr) for range $start -> $end',
      );

      return usageMap;
    } catch (e) {
      debugPrint('[ScreenTimeHelper] error: $e');
      return {};
    }
  }

  /// Calculates total screen time for each of the last [days] days.
  /// Ordered chronologically from (days - 1) days ago up to today.
  static Future<List<DayUsageSummary>> getWeeklyDailyBreakdown({
    int days = 7,
  }) async {
    final List<DayUsageSummary> results = [];
    final now = TimeUtils.now;
    final todayMidnight = DateTime(now.year, now.month, now.day, 0, 0, 0, 0);

    for (int i = days - 1; i >= 0; i--) {
      // Strictly 12:00 AM (00:00:00.000) of that day
      final start = DateTime(
        todayMidnight.year,
        todayMidnight.month,
        todayMidnight.day - i,
        0,
        0,
        0,
        0,
      );
      final end = (i == 0)
          ? now
          : DateTime(start.year, start.month, start.day, 23, 59, 59, 999);

      final appTimes = await getForegroundTimes(startDate: start, endDate: end);
      num dayTotalMs = 0;
      for (final ms in appTimes.values) {
        dayTotalMs += ms;
      }

      results.add(
        DayUsageSummary(
          date: start,
          totalTimeMs: dayTotalMs,
          isToday: (i == 0),
          appTimes: appTimes,
        ),
      );
    }

    num weeklyTotalMs = 0;
    for (final day in results) {
      weeklyTotalMs += day.totalTimeMs;
    }
    final weeklyHrStr = TimeUtils.msToHours(weeklyTotalMs).toStringAsFixed(2);
    debugPrint(
      '[ScreenTimeHelper] final weekly total: $weeklyTotalMs ms ($weeklyHrStr hr) across $days days',
    );

    return results;
  }

  /// Deterministically aggregates weekly app times from the daily breakdowns.
  /// Ensures Weekly App Sum == Sum of Daily Breakdown Bars == Weekly Total.
  static Map<String, num> aggregateWeeklyAppTimes(
    List<DayUsageSummary> breakdown,
  ) {
    final Map<String, num> weeklyMap = {};
    for (final day in breakdown) {
      for (final entry in day.appTimes.entries) {
        final pkg = entry.key;
        final ms = entry.value;
        weeklyMap[pkg] = (weeklyMap[pkg] ?? 0) + ms;
      }
    }
    return weeklyMap;
  }
}
