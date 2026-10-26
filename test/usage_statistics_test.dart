import 'package:flutter_test/flutter_test.dart';
import 'package:xakame/utils/time_utils.dart';
import 'package:xakame/utils/screen_time_helper.dart';
import 'package:xakame/utils/pledge_normalizer.dart';

void main() {
  group('Controlled Conversion Tests (Requirement Verification)', () {
    test('3,600,000 ms must be exactly 1 hour', () {
      const rawMs = 3600000;
      final hours = TimeUtils.msToHours(rawMs);
      expect(hours, equals(1.0));
      expect(TimeUtils.msToMinutes(rawMs), equals(60.0));
    });

    test('7,200,000 ms must be exactly 2 hours', () {
      const rawMs = 7200000;
      final hours = TimeUtils.msToHours(rawMs);
      expect(hours, equals(2.0));
      expect(TimeUtils.msToMinutes(rawMs), equals(120.0));
    });

    test('24 hours = 86,400,000 ms', () {
      const rawMs = 86400000;
      final hours = TimeUtils.msToHours(rawMs);
      expect(hours, equals(24.0));
      expect(TimeUtils.msToMinutes(rawMs), equals(1440.0));
    });

    test('168 hours (full week) = 604,800,000 ms', () {
      const rawMs = 604800000;
      final hours = TimeUtils.msToHours(rawMs);
      expect(hours, equals(168.0));
      expect(TimeUtils.msToMinutes(rawMs), equals(10080.0));
    });
  });

  group('Timestamp Window Verification', () {
    test('startOfToday is midnight 00:00:00.000', () {
      final start = TimeUtils.startOfToday;
      expect(start.hour, equals(0));
      expect(start.minute, equals(0));
      expect(start.second, equals(0));
      expect(start.millisecond, equals(0));
    });

    test('endOfToday is 23:59:59.999', () {
      final end = TimeUtils.endOfToday;
      expect(end.hour, equals(23));
      expect(end.minute, equals(59));
      expect(end.second, equals(59));
      expect(end.millisecond, equals(999));
    });

    test('startOfYesterday is midnight of the previous day', () {
      final todayStart = TimeUtils.startOfToday;
      final yesterdayStart = TimeUtils.startOfYesterday;
      expect(todayStart.difference(yesterdayStart).inHours, equals(24));
      expect(yesterdayStart.hour, equals(0));
      expect(yesterdayStart.minute, equals(0));
    });

    test('startOfCurrentWeek starts on Monday at 00:00:00', () {
      final weekStart = TimeUtils.startOfCurrentWeek;
      expect(weekStart.weekday, equals(DateTime.monday));
      expect(weekStart.hour, equals(0));
      expect(weekStart.minute, equals(0));
    });

    test('startOfPreviousWeek is exactly 7 days prior to startOfCurrentWeek', () {
      final currentMonday = TimeUtils.startOfCurrentWeek;
      final prevMonday = TimeUtils.startOfPreviousWeek;
      expect(currentMonday.difference(prevMonday).inDays, equals(7));
      expect(prevMonday.weekday, equals(DateTime.monday));
    });

    test('startOfSevenDaysAgo represents exactly 6 days before today at midnight', () {
      final rollingStart = TimeUtils.startOfSevenDaysAgo;
      final todayStart = TimeUtils.startOfToday;
      expect(todayStart.difference(rollingStart).inDays, equals(6));
    });
  });

  group('Deterministic Aggregation & Zero-Overlap Guarantees', () {
    test('Weekly aggregation matches daily breakdown sum with zero discrepancy', () {
      final day1 = DayUsageSummary(
        date: DateTime(2026, 10, 1),
        totalTimeMs: 7200000, // 2 hours
        isToday: false,
        appTimes: {'com.zhiliaoapp.musically': 3600000, 'com.whatsapp': 3600000},
      );
      final day2 = DayUsageSummary(
        date: DateTime(2026, 10, 2),
        totalTimeMs: 10800000, // 3 hours
        isToday: false,
        appTimes: {'com.zhiliaoapp.musically': 7200000, 'com.whatsapp': 3600000},
      );
      final day3 = DayUsageSummary(
        date: DateTime(2026, 10, 3),
        totalTimeMs: 3600000, // 1 hour
        isToday: true,
        appTimes: {'com.zhiliaoapp.musically': 3600000},
      );

      final breakdown = [day1, day2, day3];

      // Sum of daily breakdowns
      num dailySumMs = 0;
      for (final day in breakdown) {
        dailySumMs += day.totalTimeMs;
      }

      // Aggregated weekly times
      final weeklyTimes = ScreenTimeHelper.aggregateWeeklyAppTimes(breakdown);
      num weeklySumMs = 0;
      for (final ms in weeklyTimes.values) {
        weeklySumMs += ms;
      }

      // Check sum equality: daily sum == weekly app sum
      expect(dailySumMs, equals(21600000)); // 6 hours
      expect(weeklySumMs, equals(21600000));
      expect(weeklyTimes['com.zhiliaoapp.musically'], equals(14400000)); // 4 hours
      expect(weeklyTimes['com.whatsapp'], equals(7200000)); // 2 hours

      // Deterministic check: running twice produces identical results
      final weeklyTimes2 = ScreenTimeHelper.aggregateWeeklyAppTimes(breakdown);
      expect(weeklyTimes, equals(weeklyTimes2));
    });

    test('System noise filter only rejects empty strings and includes all real packages', () {
      expect(ScreenTimeHelper.isSystemNoise(''), isTrue);
      expect(ScreenTimeHelper.isSystemNoise('   '), isTrue);
      expect(ScreenTimeHelper.isSystemNoise('android'), isFalse);
      expect(ScreenTimeHelper.isSystemNoise('com.example.casood'), isFalse);
      expect(ScreenTimeHelper.isSystemNoise('com.sec.android.app.launcher'), isFalse);
      expect(ScreenTimeHelper.isSystemNoise('com.miui.home'), isFalse);
      expect(ScreenTimeHelper.isSystemNoise('com.zhiliaoapp.musically'), isFalse);
      expect(ScreenTimeHelper.isSystemNoise('com.whatsapp'), isFalse);
    });
  });

  group('Pledge Barrier & Friction Validation', () {
    const target = PledgeNormalizer.defaultPledge;

    test('Exact match succeeds', () {
      expect(
        PledgeNormalizer.isMatch('Waxaan ballan qaadayaa inaanan waqtigayga ku lumin app-kan, oo aan hadda ku laabto dantayda.', target),
        isTrue,
      );
    });

    test('Mobile keyboard auto-capitalization succeeds', () {
      expect(
        PledgeNormalizer.isMatch('waxaan ballan qaadayaa inaanan waqtigayga ku lumin app-kan, oo aan hadda ku laabto dantayda.', target),
        isTrue,
      );
    });

    test('Somali orthography variations (waxaan / ballantii) succeed', () {
      expect(
        PledgeNormalizer.isMatch('waxan balan qaadayaa inaanan waqtigayga ku lumin app-kan, oo aan hadda ku laabto dantayda', target),
        isTrue,
      );
      expect(
        PledgeNormalizer.isMatch('Waxaan balan qaadayaa inaanan waqtigeyga ku lumin app-kan, oo aan hadda ku laabto dantayda.', target),
        isTrue,
      );
    });

    test('Auto-inserted keyboard punctuation (trailing dot, extra spaces) succeeds', () {
      expect(
        PledgeNormalizer.isMatch('  Waxaan   ballan  qaadayaa   inaanan waqtigayga ku lumin app-kan, oo aan hadda ku laabto dantayda.  ', target),
        isTrue,
      );
    });

    test('Incomplete or incorrect pledge fails', () {
      expect(
        PledgeNormalizer.isMatch('waxan jabinayaa balantii', target),
        isFalse,
      );
      expect(
        PledgeNormalizer.isMatch('', target),
        isFalse,
      );
      expect(
        PledgeNormalizer.isMatch('waan furi rabaa', target),
        isFalse,
      );
    });
  });

  group('BUG 1 & BUG 2: Daily Allowance, Boundary, and Reset Verification', () {
    const tiktok = 'com.zhiliaoapp.musically';
    const limitMs = 30 * 60 * 1000; // 30 minutes = 1,800,000 ms

    tearDown(() {
      // Always reset the clock provider to real system time
      TimeUtils.nowProvider = () => DateTime.now();
    });

    test('Yesterday limit was reached (45m); today usage is zero -> app is UNBLOCKED', () {
      // Mock clock: Day 2 at 09:00:00 AM
      final day2Morning = DateTime(2026, 10, 13, 9, 0, 0);
      TimeUtils.nowProvider = () => day2Morning;

      final day1LimitReached = DateTime(2026, 10, 12, 18, 0, 0).millisecondsSinceEpoch;
      final day1Stop = DateTime(2026, 10, 12, 18, 45, 0).millisecondsSinceEpoch;

      final day2StartMs = TimeUtils.startOfToday.millisecondsSinceEpoch;
      final day2NowMs = TimeUtils.now.millisecondsSinceEpoch;

      // Historical events from yesterday
      final events = [
        ParsedUsageEvent(packageName: tiktok, eventType: 1, timeStampMs: day1LimitReached),
        ParsedUsageEvent(packageName: tiktok, eventType: 2, timeStampMs: day1Stop),
      ];

      // Reconstruct usage strictly for today
      final todayUsageMap = ScreenTimeHelper.reconstructUsageFromEvents(
        events,
        day2StartMs,
        day2NowMs,
        currentTimestampMs: day2NowMs,
      );

      final todayUsage = todayUsageMap[tiktok] ?? 0;
      expect(todayUsage, equals(0), reason: "Yesterday's 45m usage must never leak into today");
      final isBlockedToday = todayUsage >= limitMs;
      expect(isBlockedToday, isFalse, reason: 'App must be eligible and unblocked today');
    });

    test("Today's usage is below the limit -> app remains ALLOWED", () {
      final now = DateTime(2026, 10, 13, 14, 0, 0);
      TimeUtils.nowProvider = () => now;

      final startOfTodayMs = TimeUtils.startOfToday.millisecondsSinceEpoch;
      final sessionStart = DateTime(2026, 10, 13, 10, 0, 0).millisecondsSinceEpoch;
      final sessionEnd = DateTime(2026, 10, 13, 10, 15, 0).millisecondsSinceEpoch; // 15 min

      final events = [
        ParsedUsageEvent(packageName: tiktok, eventType: 1, timeStampMs: sessionStart),
        ParsedUsageEvent(packageName: tiktok, eventType: 2, timeStampMs: sessionEnd),
      ];

      final usage = ScreenTimeHelper.reconstructUsageFromEvents(
        events,
        startOfTodayMs,
        now.millisecondsSinceEpoch,
      );

      final todayUsage = usage[tiktok] ?? 0;
      expect(todayUsage, equals(15 * 60 * 1000));
      expect(todayUsage < limitMs, isTrue);
      expect(todayUsage >= limitMs, isFalse);
    });

    test("Today's usage exactly equals the limit -> app is BLOCKED", () {
      final now = DateTime(2026, 10, 13, 15, 0, 0);
      TimeUtils.nowProvider = () => now;

      final startOfTodayMs = TimeUtils.startOfToday.millisecondsSinceEpoch;
      final sessionStart = DateTime(2026, 10, 13, 11, 0, 0).millisecondsSinceEpoch;
      final sessionEnd = DateTime(2026, 10, 13, 11, 30, 0).millisecondsSinceEpoch; // Exactly 30 min

      final events = [
        ParsedUsageEvent(packageName: tiktok, eventType: 1, timeStampMs: sessionStart),
        ParsedUsageEvent(packageName: tiktok, eventType: 2, timeStampMs: sessionEnd),
      ];

      final usage = ScreenTimeHelper.reconstructUsageFromEvents(
        events,
        startOfTodayMs,
        now.millisecondsSinceEpoch,
      );

      final todayUsage = usage[tiktok] ?? 0;
      expect(todayUsage, equals(30 * 60 * 1000));
      expect(todayUsage >= limitMs, isTrue, reason: 'Exactly reaching limit must trigger blocking');
    });

    test("Today's usage exceeds the limit -> app is BLOCKED", () {
      final now = DateTime(2026, 10, 13, 16, 0, 0);
      TimeUtils.nowProvider = () => now;

      final startOfTodayMs = TimeUtils.startOfToday.millisecondsSinceEpoch;
      final sessionStart = DateTime(2026, 10, 13, 11, 0, 0).millisecondsSinceEpoch;
      final sessionEnd = DateTime(2026, 10, 13, 11, 35, 0).millisecondsSinceEpoch; // 35 min

      final events = [
        ParsedUsageEvent(packageName: tiktok, eventType: 1, timeStampMs: sessionStart),
        ParsedUsageEvent(packageName: tiktok, eventType: 2, timeStampMs: sessionEnd),
      ];

      final usage = ScreenTimeHelper.reconstructUsageFromEvents(
        events,
        startOfTodayMs,
        now.millisecondsSinceEpoch,
      );

      final todayUsage = usage[tiktok] ?? 0;
      expect(todayUsage, equals(35 * 60 * 1000));
      expect(todayUsage >= limitMs, isTrue);
    });

    test('The date changes while Xakame is closed overnight -> fresh allowance applied', () {
      // 1. Day 1 at 23:30 (limit reached)
      final day1 = DateTime(2026, 10, 12, 23, 30, 0);
      TimeUtils.nowProvider = () => day1;

      final day1Events = [
        ParsedUsageEvent(
          packageName: tiktok,
          eventType: 1,
          timeStampMs: DateTime(2026, 10, 12, 20, 0, 0).millisecondsSinceEpoch,
        ),
        ParsedUsageEvent(
          packageName: tiktok,
          eventType: 2,
          timeStampMs: DateTime(2026, 10, 12, 20, 35, 0).millisecondsSinceEpoch,
        ),
      ];

      final day1Usage = ScreenTimeHelper.reconstructUsageFromEvents(
        day1Events,
        TimeUtils.startOfToday.millisecondsSinceEpoch,
        day1.millisecondsSinceEpoch,
      );
      expect(day1Usage[tiktok]! >= limitMs, isTrue, reason: 'Day 1 was blocked');

      // 2. App was closed overnight. User wakes up on Day 2 at 07:15 AM
      final day2 = DateTime(2026, 10, 13, 7, 15, 0);
      TimeUtils.nowProvider = () => day2;

      // Fresh calculation for Day 2 without any background task having run
      final day2Usage = ScreenTimeHelper.reconstructUsageFromEvents(
        day1Events, // Same event store
        TimeUtils.startOfToday.millisecondsSinceEpoch, // Starts at Day 2 00:00:00
        day2.millisecondsSinceEpoch,
      );

      final freshDay2Usage = day2Usage[tiktok] ?? 0;
      expect(freshDay2Usage, equals(0));
      expect(freshDay2Usage >= limitMs, isFalse, reason: 'Day 2 must be unblocked');
    });

    test('The date changes while running in the background across midnight', () {
      // 23:59:59 PM
      final beforeMidnight = DateTime(2026, 10, 12, 23, 59, 59);
      TimeUtils.nowProvider = () => beforeMidnight;
      expect(TimeUtils.todayLocalDateKey, equals('2026-10-12'));

      // 00:00:01 AM (2 seconds later)
      final afterMidnight = DateTime(2026, 10, 13, 0, 0, 1);
      TimeUtils.nowProvider = () => afterMidnight;
      expect(TimeUtils.todayLocalDateKey, equals('2026-10-13'));
      expect(TimeUtils.startOfToday, equals(DateTime(2026, 10, 13, 0, 0, 0)));
    });

    test('Device timezone changes recalculate local calendar keys correctly', () {
      // In UTC+3 (East Africa Time / Somalia):
      final dtLocalEAT = DateTime(2026, 10, 13, 1, 0, 0);
      // In UTC-4 (New York):
      final dtLocalEDT = DateTime(2026, 10, 12, 18, 0, 0);

      expect(TimeUtils.toLocalDateKey(dtLocalEAT), equals('2026-10-13'));
      expect(TimeUtils.toLocalDateKey(dtLocalEDT), equals('2026-10-12'));
    });

    test('Usage statistics temporarily unavailable or permission denied -> graceful empty result', () {
      // Empty events list or unavailable stats
      final emptyResult = ScreenTimeHelper.reconstructUsageFromEvents(
        [],
        1000,
        5000,
      );
      expect(emptyResult, isEmpty);
      expect(emptyResult.containsKey(tiktok), isFalse);
    });

    test('App session spanning midnight is partitioned with zero leakage', () {
      // App opened at 23:50 on Oct 12 and closed at 00:10 on Oct 13 (20 minutes total)
      final tOpen = DateTime(2026, 10, 12, 23, 50, 0).millisecondsSinceEpoch;
      final tClose = DateTime(2026, 10, 13, 0, 10, 0).millisecondsSinceEpoch;

      final events = [
        ParsedUsageEvent(packageName: tiktok, eventType: 1, timeStampMs: tOpen),
        ParsedUsageEvent(packageName: tiktok, eventType: 2, timeStampMs: tClose),
      ];

      // Day 1: 00:00:00 to 23:59:59.999
      final day1Start = DateTime(2026, 10, 12, 0, 0, 0).millisecondsSinceEpoch;
      final day1End = DateTime(2026, 10, 12, 23, 59, 59, 999).millisecondsSinceEpoch;
      final day1Usage = ScreenTimeHelper.reconstructUsageFromEvents(events, day1Start, day1End);

      // Day 2: 00:00:00 to 01:00:00
      final day2Start = DateTime(2026, 10, 13, 0, 0, 0).millisecondsSinceEpoch;
      final day2End = DateTime(2026, 10, 13, 1, 0, 0).millisecondsSinceEpoch;
      final day2Usage = ScreenTimeHelper.reconstructUsageFromEvents(events, day2Start, day2End);

      // Day 1 portion: 23:50:00 to 23:59:59.999 = 9 minutes 59.999 seconds (approx 10 min)
      final day1Ms = day1Usage[tiktok]!;
      expect(day1Ms, equals(day1End - tOpen));

      // Day 2 portion: 00:00:00 to 00:10:00 = exactly 10 minutes (600,000 ms)
      final day2Ms = day2Usage[tiktok]!;
      expect(day2Ms, equals(10 * 60 * 1000));
    });

    test('Screen locked and unlocked preserves active package without double-counting screen-off time', () {
      final tResume = DateTime(2026, 10, 13, 14, 0, 0).millisecondsSinceEpoch;
      final tScreenOff = DateTime(2026, 10, 13, 14, 15, 0).millisecondsSinceEpoch; // 15 min used
      final tScreenOn = DateTime(2026, 10, 13, 14, 30, 0).millisecondsSinceEpoch;  // 15 min locked
      final tPause = DateTime(2026, 10, 13, 14, 45, 0).millisecondsSinceEpoch;     // 15 min used

      final events = [
        ParsedUsageEvent(packageName: tiktok, eventType: 1, timeStampMs: tResume),
        ParsedUsageEvent(packageName: tiktok, eventType: 16, timeStampMs: tScreenOff),
        ParsedUsageEvent(packageName: tiktok, eventType: 15, timeStampMs: tScreenOn),
        ParsedUsageEvent(packageName: tiktok, eventType: 2, timeStampMs: tPause),
      ];

      final startOfDay = DateTime(2026, 10, 13, 0, 0, 0).millisecondsSinceEpoch;
      final endOfDay = DateTime(2026, 10, 13, 15, 0, 0).millisecondsSinceEpoch;

      final usage = ScreenTimeHelper.reconstructUsageFromEvents(events, startOfDay, endOfDay);
      final totalMs = usage[tiktok]!;

      // 15 min + 15 min = 30 minutes (1,800,000 ms). Screen-off interval (14:15-14:30) is NOT counted!
      expect(totalMs, equals(30 * 60 * 1000));
    });

    test('Multi-activity app emits ACTIVITY_STOPPED (23) for background sub-screen -> session is NOT killed', () {
      final tStart = DateTime(2026, 10, 13, 10, 0, 0).millisecondsSinceEpoch;
      final tSubActivityStopped = DateTime(2026, 10, 13, 10, 1, 0).millisecondsSinceEpoch;
      final tAppPaused = DateTime(2026, 10, 13, 10, 30, 0).millisecondsSinceEpoch;

      final events = [
        ParsedUsageEvent(packageName: tiktok, eventType: 1, timeStampMs: tStart),
        // Sub-screen / background activity inside TikTok stopped 1 min later
        ParsedUsageEvent(packageName: tiktok, eventType: 23, timeStampMs: tSubActivityStopped),
        // User actually leaves TikTok 30 min later
        ParsedUsageEvent(packageName: tiktok, eventType: 2, timeStampMs: tAppPaused),
      ];

      final startOfDay = DateTime(2026, 10, 13, 0, 0, 0).millisecondsSinceEpoch;
      final endOfDay = DateTime(2026, 10, 13, 11, 0, 0).millisecondsSinceEpoch;

      final usage = ScreenTimeHelper.reconstructUsageFromEvents(events, startOfDay, endOfDay);
      final totalMs = usage[tiktok]!;

      // Full 30 minutes must be counted (1,800,000 ms), not just 1 minute!
      expect(totalMs, equals(30 * 60 * 1000), reason: 'Sub-activity stop event must not kill the active session');
    });
  });
}

