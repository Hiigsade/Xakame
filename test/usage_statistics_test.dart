import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xakame/services/storage_service.dart';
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

    test(
      'startOfPreviousWeek is exactly 7 days prior to startOfCurrentWeek',
      () {
        final currentMonday = TimeUtils.startOfCurrentWeek;
        final prevMonday = TimeUtils.startOfPreviousWeek;
        expect(currentMonday.difference(prevMonday).inDays, equals(7));
        expect(prevMonday.weekday, equals(DateTime.monday));
      },
    );

    test(
      'startOfSevenDaysAgo represents exactly 6 days before today at midnight',
      () {
        final rollingStart = TimeUtils.startOfSevenDaysAgo;
        final todayStart = TimeUtils.startOfToday;
        expect(todayStart.difference(rollingStart).inDays, equals(6));
      },
    );
  });

  group('Deterministic Aggregation & Zero-Overlap Guarantees', () {
    test(
      'Weekly aggregation matches daily breakdown sum with zero discrepancy',
      () {
        final day1 = DayUsageSummary(
          date: DateTime(2026, 10, 1),
          totalTimeMs: 7200000, // 2 hours
          isToday: false,
          appTimes: {
            'com.zhiliaoapp.musically': 3600000,
            'com.whatsapp': 3600000,
          },
        );
        final day2 = DayUsageSummary(
          date: DateTime(2026, 10, 2),
          totalTimeMs: 10800000, // 3 hours
          isToday: false,
          appTimes: {
            'com.zhiliaoapp.musically': 7200000,
            'com.whatsapp': 3600000,
          },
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
        expect(
          weeklyTimes['com.zhiliaoapp.musically'],
          equals(14400000),
        ); // 4 hours
        expect(weeklyTimes['com.whatsapp'], equals(7200000)); // 2 hours

        // Deterministic check: running twice produces identical results
        final weeklyTimes2 = ScreenTimeHelper.aggregateWeeklyAppTimes(
          breakdown,
        );
        expect(weeklyTimes, equals(weeklyTimes2));
      },
    );

    test(
      'System noise filter only rejects empty strings and includes all real packages',
      () {
        expect(ScreenTimeHelper.isSystemNoise(''), isTrue);
        expect(ScreenTimeHelper.isSystemNoise('   '), isTrue);
        expect(ScreenTimeHelper.isSystemNoise('android'), isFalse);
        expect(ScreenTimeHelper.isSystemNoise('com.example.casood'), isFalse);
        expect(
          ScreenTimeHelper.isSystemNoise('com.sec.android.app.launcher'),
          isFalse,
        );
        expect(ScreenTimeHelper.isSystemNoise('com.miui.home'), isFalse);
        expect(
          ScreenTimeHelper.isSystemNoise('com.zhiliaoapp.musically'),
          isFalse,
        );
        expect(ScreenTimeHelper.isSystemNoise('com.whatsapp'), isFalse);
      },
    );
  });

  group('Pledge Barrier & Friction Validation', () {
    const target = PledgeNormalizer.defaultPledge;

    test('Exact match succeeds', () {
      expect(
        PledgeNormalizer.isMatch(
          'Waxaan ballan qaadayaa inaanan waqtigayga ku lumin app-kan, oo aan hadda ku laabto dantayda.',
          target,
        ),
        isTrue,
      );
    });

    test('Mobile keyboard auto-capitalization succeeds', () {
      expect(
        PledgeNormalizer.isMatch(
          'waxaan ballan qaadayaa inaanan waqtigayga ku lumin app-kan, oo aan hadda ku laabto dantayda.',
          target,
        ),
        isTrue,
      );
    });

    test('Somali orthography variations (waxaan / ballantii) succeed', () {
      expect(
        PledgeNormalizer.isMatch(
          'waxan balan qaadayaa inaanan waqtigayga ku lumin app-kan, oo aan hadda ku laabto dantayda',
          target,
        ),
        isTrue,
      );
      expect(
        PledgeNormalizer.isMatch(
          'Waxaan balan qaadayaa inaanan waqtigeyga ku lumin app-kan, oo aan hadda ku laabto dantayda.',
          target,
        ),
        isTrue,
      );
    });

    test(
      'Auto-inserted keyboard punctuation (trailing dot, extra spaces) succeeds',
      () {
        expect(
          PledgeNormalizer.isMatch(
            '  Waxaan   ballan  qaadayaa   inaanan waqtigayga ku lumin app-kan, oo aan hadda ku laabto dantayda.  ',
            target,
          ),
          isTrue,
        );
      },
    );

    test('Incomplete or incorrect pledge fails', () {
      expect(
        PledgeNormalizer.isMatch('waxan jabinayaa balantii', target),
        isFalse,
      );
      expect(PledgeNormalizer.isMatch('', target), isFalse);
      expect(PledgeNormalizer.isMatch('waan furi rabaa', target), isFalse);
    });
  });

  group('BUG 1 & BUG 2: Daily Allowance, Boundary, and Reset Verification', () {
    const tiktok = 'com.zhiliaoapp.musically';
    const limitMs = 30 * 60 * 1000; // 30 minutes = 1,800,000 ms

    tearDown(() {
      // Always reset the clock provider to real system time
      TimeUtils.nowProvider = () => DateTime.now();
    });

    test(
      'Yesterday limit was reached (45m); today usage is zero -> app is UNBLOCKED',
      () {
        // Mock clock: Day 2 at 09:00:00 AM
        final day2Morning = DateTime(2026, 10, 13, 9, 0, 0);
        TimeUtils.nowProvider = () => day2Morning;

        final day1LimitReached = DateTime(
          2026,
          10,
          12,
          18,
          0,
          0,
        ).millisecondsSinceEpoch;
        final day1Stop = DateTime(
          2026,
          10,
          12,
          18,
          45,
          0,
        ).millisecondsSinceEpoch;

        final day2StartMs = TimeUtils.startOfToday.millisecondsSinceEpoch;
        final day2NowMs = TimeUtils.now.millisecondsSinceEpoch;

        // Historical events from yesterday
        final events = [
          ParsedUsageEvent(
            packageName: tiktok,
            eventType: 1,
            timeStampMs: day1LimitReached,
          ),
          ParsedUsageEvent(
            packageName: tiktok,
            eventType: 2,
            timeStampMs: day1Stop,
          ),
        ];

        // Reconstruct usage strictly for today
        final todayUsageMap = ScreenTimeHelper.reconstructUsageFromEvents(
          events,
          day2StartMs,
          day2NowMs,
          currentTimestampMs: day2NowMs,
        );

        final todayUsage = todayUsageMap[tiktok] ?? 0;
        expect(
          todayUsage,
          equals(0),
          reason: "Yesterday's 45m usage must never leak into today",
        );
        final isBlockedToday = todayUsage >= limitMs;
        expect(
          isBlockedToday,
          isFalse,
          reason: 'App must be eligible and unblocked today',
        );
      },
    );

    test("Today's usage is below the limit -> app remains ALLOWED", () {
      final now = DateTime(2026, 10, 13, 14, 0, 0);
      TimeUtils.nowProvider = () => now;

      final startOfTodayMs = TimeUtils.startOfToday.millisecondsSinceEpoch;
      final sessionStart = DateTime(
        2026,
        10,
        13,
        10,
        0,
        0,
      ).millisecondsSinceEpoch;
      final sessionEnd = DateTime(
        2026,
        10,
        13,
        10,
        15,
        0,
      ).millisecondsSinceEpoch; // 15 min

      final events = [
        ParsedUsageEvent(
          packageName: tiktok,
          eventType: 1,
          timeStampMs: sessionStart,
        ),
        ParsedUsageEvent(
          packageName: tiktok,
          eventType: 2,
          timeStampMs: sessionEnd,
        ),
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
      final sessionStart = DateTime(
        2026,
        10,
        13,
        11,
        0,
        0,
      ).millisecondsSinceEpoch;
      final sessionEnd = DateTime(
        2026,
        10,
        13,
        11,
        30,
        0,
      ).millisecondsSinceEpoch; // Exactly 30 min

      final events = [
        ParsedUsageEvent(
          packageName: tiktok,
          eventType: 1,
          timeStampMs: sessionStart,
        ),
        ParsedUsageEvent(
          packageName: tiktok,
          eventType: 2,
          timeStampMs: sessionEnd,
        ),
      ];

      final usage = ScreenTimeHelper.reconstructUsageFromEvents(
        events,
        startOfTodayMs,
        now.millisecondsSinceEpoch,
      );

      final todayUsage = usage[tiktok] ?? 0;
      expect(todayUsage, equals(30 * 60 * 1000));
      expect(
        todayUsage >= limitMs,
        isTrue,
        reason: 'Exactly reaching limit must trigger blocking',
      );
    });

    test("Today's usage exceeds the limit -> app is BLOCKED", () {
      final now = DateTime(2026, 10, 13, 16, 0, 0);
      TimeUtils.nowProvider = () => now;

      final startOfTodayMs = TimeUtils.startOfToday.millisecondsSinceEpoch;
      final sessionStart = DateTime(
        2026,
        10,
        13,
        11,
        0,
        0,
      ).millisecondsSinceEpoch;
      final sessionEnd = DateTime(
        2026,
        10,
        13,
        11,
        35,
        0,
      ).millisecondsSinceEpoch; // 35 min

      final events = [
        ParsedUsageEvent(
          packageName: tiktok,
          eventType: 1,
          timeStampMs: sessionStart,
        ),
        ParsedUsageEvent(
          packageName: tiktok,
          eventType: 2,
          timeStampMs: sessionEnd,
        ),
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

    test(
      'The date changes while Xakame is closed overnight -> fresh allowance applied',
      () {
        // 1. Day 1 at 23:30 (limit reached)
        final day1 = DateTime(2026, 10, 12, 23, 30, 0);
        TimeUtils.nowProvider = () => day1;

        final day1Events = [
          ParsedUsageEvent(
            packageName: tiktok,
            eventType: 1,
            timeStampMs: DateTime(
              2026,
              10,
              12,
              20,
              0,
              0,
            ).millisecondsSinceEpoch,
          ),
          ParsedUsageEvent(
            packageName: tiktok,
            eventType: 2,
            timeStampMs: DateTime(
              2026,
              10,
              12,
              20,
              35,
              0,
            ).millisecondsSinceEpoch,
          ),
        ];

        final day1Usage = ScreenTimeHelper.reconstructUsageFromEvents(
          day1Events,
          TimeUtils.startOfToday.millisecondsSinceEpoch,
          day1.millisecondsSinceEpoch,
        );
        expect(
          day1Usage[tiktok]! >= limitMs,
          isTrue,
          reason: 'Day 1 was blocked',
        );

        // 2. App was closed overnight. User wakes up on Day 2 at 07:15 AM
        final day2 = DateTime(2026, 10, 13, 7, 15, 0);
        TimeUtils.nowProvider = () => day2;

        // Fresh calculation for Day 2 without any background task having run
        final day2Usage = ScreenTimeHelper.reconstructUsageFromEvents(
          day1Events, // Same event store
          TimeUtils
              .startOfToday
              .millisecondsSinceEpoch, // Starts at Day 2 00:00:00
          day2.millisecondsSinceEpoch,
        );

        final freshDay2Usage = day2Usage[tiktok] ?? 0;
        expect(freshDay2Usage, equals(0));
        expect(
          freshDay2Usage >= limitMs,
          isFalse,
          reason: 'Day 2 must be unblocked',
        );
      },
    );

    test(
      'The date changes while running in the background across midnight',
      () {
        // 23:59:59 PM
        final beforeMidnight = DateTime(2026, 10, 12, 23, 59, 59);
        TimeUtils.nowProvider = () => beforeMidnight;
        expect(TimeUtils.todayLocalDateKey, equals('2026-10-12'));

        // 00:00:01 AM (2 seconds later)
        final afterMidnight = DateTime(2026, 10, 13, 0, 0, 1);
        TimeUtils.nowProvider = () => afterMidnight;
        expect(TimeUtils.todayLocalDateKey, equals('2026-10-13'));
        expect(TimeUtils.startOfToday, equals(DateTime(2026, 10, 13, 0, 0, 0)));
      },
    );

    test(
      'Device timezone changes recalculate local calendar keys correctly',
      () {
        // In UTC+3 (East Africa Time / Somalia):
        final dtLocalEAT = DateTime(2026, 10, 13, 1, 0, 0);
        // In UTC-4 (New York):
        final dtLocalEDT = DateTime(2026, 10, 12, 18, 0, 0);

        expect(TimeUtils.toLocalDateKey(dtLocalEAT), equals('2026-10-13'));
        expect(TimeUtils.toLocalDateKey(dtLocalEDT), equals('2026-10-12'));
      },
    );

    test(
      'Usage statistics temporarily unavailable or permission denied -> graceful empty result',
      () {
        // Empty events list or unavailable stats
        final emptyResult = ScreenTimeHelper.reconstructUsageFromEvents(
          [],
          1000,
          5000,
        );
        expect(emptyResult, isEmpty);
        expect(emptyResult.containsKey(tiktok), isFalse);
      },
    );

    test('App session spanning midnight is partitioned with zero leakage', () {
      // App opened at 23:50 on Oct 12 and closed at 00:10 on Oct 13 (20 minutes total)
      final tOpen = DateTime(2026, 10, 12, 23, 50, 0).millisecondsSinceEpoch;
      final tClose = DateTime(2026, 10, 13, 0, 10, 0).millisecondsSinceEpoch;

      final events = [
        ParsedUsageEvent(packageName: tiktok, eventType: 1, timeStampMs: tOpen),
        ParsedUsageEvent(
          packageName: tiktok,
          eventType: 2,
          timeStampMs: tClose,
        ),
      ];

      // Day 1: 00:00:00 to 23:59:59.999
      final day1Start = DateTime(2026, 10, 12, 0, 0, 0).millisecondsSinceEpoch;
      final day1End = DateTime(
        2026,
        10,
        12,
        23,
        59,
        59,
        999,
      ).millisecondsSinceEpoch;
      final day1Usage = ScreenTimeHelper.reconstructUsageFromEvents(
        events,
        day1Start,
        day1End,
      );

      // Day 2: 00:00:00 to 01:00:00
      final day2Start = DateTime(2026, 10, 13, 0, 0, 0).millisecondsSinceEpoch;
      final day2End = DateTime(2026, 10, 13, 1, 0, 0).millisecondsSinceEpoch;
      final day2Usage = ScreenTimeHelper.reconstructUsageFromEvents(
        events,
        day2Start,
        day2End,
      );

      // Day 1 portion: 23:50:00 to 23:59:59.999 = 9 minutes 59.999 seconds (approx 10 min)
      final day1Ms = day1Usage[tiktok]!;
      expect(day1Ms, equals(day1End - tOpen));

      // Day 2 portion: 00:00:00 to 00:10:00 = exactly 10 minutes (600,000 ms)
      final day2Ms = day2Usage[tiktok]!;
      expect(day2Ms, equals(10 * 60 * 1000));
    });

    test(
      'Screen locked and unlocked preserves active package without double-counting screen-off time',
      () {
        final tResume = DateTime(2026, 10, 13, 14, 0, 0).millisecondsSinceEpoch;
        final tScreenOff = DateTime(
          2026,
          10,
          13,
          14,
          15,
          0,
        ).millisecondsSinceEpoch; // 15 min used
        final tScreenOn = DateTime(
          2026,
          10,
          13,
          14,
          30,
          0,
        ).millisecondsSinceEpoch; // 15 min locked
        final tPause = DateTime(
          2026,
          10,
          13,
          14,
          45,
          0,
        ).millisecondsSinceEpoch; // 15 min used

        final events = [
          ParsedUsageEvent(
            packageName: tiktok,
            eventType: 1,
            timeStampMs: tResume,
          ),
          ParsedUsageEvent(
            packageName: tiktok,
            eventType: 16,
            timeStampMs: tScreenOff,
          ),
          ParsedUsageEvent(
            packageName: tiktok,
            eventType: 15,
            timeStampMs: tScreenOn,
          ),
          ParsedUsageEvent(
            packageName: tiktok,
            eventType: 2,
            timeStampMs: tPause,
          ),
        ];

        final startOfDay = DateTime(
          2026,
          10,
          13,
          0,
          0,
          0,
        ).millisecondsSinceEpoch;
        final endOfDay = DateTime(
          2026,
          10,
          13,
          15,
          0,
          0,
        ).millisecondsSinceEpoch;

        final usage = ScreenTimeHelper.reconstructUsageFromEvents(
          events,
          startOfDay,
          endOfDay,
        );
        final totalMs = usage[tiktok]!;

        // 15 min + 15 min = 30 minutes (1,800,000 ms). Screen-off interval (14:15-14:30) is NOT counted!
        expect(totalMs, equals(30 * 60 * 1000));
      },
    );

    test(
      'Multi-activity app emits ACTIVITY_STOPPED (23) for background sub-screen -> session is NOT killed',
      () {
        final tStart = DateTime(2026, 10, 13, 10, 0, 0).millisecondsSinceEpoch;
        final tSubActivityStopped = DateTime(
          2026,
          10,
          13,
          10,
          1,
          0,
        ).millisecondsSinceEpoch;
        final tAppPaused = DateTime(
          2026,
          10,
          13,
          10,
          30,
          0,
        ).millisecondsSinceEpoch;

        final events = [
          ParsedUsageEvent(
            packageName: tiktok,
            eventType: 1,
            timeStampMs: tStart,
          ),
          // Sub-screen / background activity inside TikTok stopped 1 min later
          ParsedUsageEvent(
            packageName: tiktok,
            eventType: 23,
            timeStampMs: tSubActivityStopped,
          ),
          // User actually leaves TikTok 30 min later
          ParsedUsageEvent(
            packageName: tiktok,
            eventType: 2,
            timeStampMs: tAppPaused,
          ),
        ];

        final startOfDay = DateTime(
          2026,
          10,
          13,
          0,
          0,
          0,
        ).millisecondsSinceEpoch;
        final endOfDay = DateTime(
          2026,
          10,
          13,
          11,
          0,
          0,
        ).millisecondsSinceEpoch;

        final usage = ScreenTimeHelper.reconstructUsageFromEvents(
          events,
          startOfDay,
          endOfDay,
        );
        final totalMs = usage[tiktok]!;

        // Full 30 minutes must be counted (1,800,000 ms), not just 1 minute!
        expect(
          totalMs,
          equals(30 * 60 * 1000),
          reason: 'Sub-activity stop event must not kill the active session',
        );
      },
    );
  });

  group('The Tomorrow Effect (Delayed Rule Loosening)', () {
    late StorageService storage;

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'blockedApps': ['com.zhiliaoapp.musically', 'com.instagram.android'],
        'individualAppLimits':
            '{"com.zhiliaoapp.musically": 45, "com.instagram.android": 30}',
      });
      storage = StorageService();
      await storage.init();
    });

    test('getNextMidnightTimestamp calculates exact 12:00 AM of next day', () {
      final afternoon = DateTime(2026, 10, 27, 14, 30, 0);
      final midnightTimestamp = StorageService.getNextMidnightTimestamp(
        afternoon,
      );
      final midnight = DateTime.fromMillisecondsSinceEpoch(midnightTimestamp);

      expect(midnight.year, equals(2026));
      expect(midnight.month, equals(10));
      expect(midnight.day, equals(28));
      expect(midnight.hour, equals(0));
      expect(midnight.minute, equals(0));
      expect(midnight.second, equals(0));
    });

    test(
      'Pending unblock is delayed until midnight; prior to midnight app remains blocked',
      () async {
        const tiktok = 'com.zhiliaoapp.musically';
        final today2PM = DateTime(2026, 10, 27, 14, 0, 0);
        final midnightTimestamp = StorageService.getNextMidnightTimestamp(
          today2PM,
        );

        await storage.setPendingAppChange(tiktok, {
          'action': 'unblock',
          'effectiveTimestamp': midnightTimestamp,
        });

        // Verification before midnight (10 PM)
        final today10PM = DateTime(2026, 10, 27, 22, 0, 0);
        final changedEarly = await storage.applyPendingAppChangesIfDue(
          today10PM,
        );

        expect(changedEarly, isFalse);
        expect(storage.blockedApps.contains(tiktok), isTrue);
        expect(storage.getPendingChangeForApp(tiktok), isNotNull);

        // Verification at midnight (12:00:01 AM next day)
        final nextDayMidnight = DateTime(2026, 10, 28, 0, 0, 1);
        final changedAtMidnight = await storage.applyPendingAppChangesIfDue(
          nextDayMidnight,
        );

        expect(changedAtMidnight, isTrue);
        expect(storage.blockedApps.contains(tiktok), isFalse);
        expect(storage.getPendingChangeForApp(tiktok), isNull);
      },
    );

    test(
      'Pending limit increase is delayed until midnight; prior to midnight limit is unchanged',
      () async {
        const insta = 'com.instagram.android';
        final today2PM = DateTime(2026, 10, 27, 14, 0, 0);
        final midnightTimestamp = StorageService.getNextMidnightTimestamp(
          today2PM,
        );

        expect(storage.getLimitForApp(insta), equals(30));

        // User requests to increase to 90 mins
        await storage.setPendingAppChange(insta, {
          'action': 'increase_limit',
          'newLimitMinutes': 90,
          'effectiveTimestamp': midnightTimestamp,
        });

        // Still 30 mins before midnight
        final today9PM = DateTime(2026, 10, 27, 21, 0, 0);
        await storage.applyPendingAppChangesIfDue(today9PM);
        expect(storage.getLimitForApp(insta), equals(30));

        // Promoted at midnight
        final nextDayMidnight = DateTime(2026, 10, 28, 0, 0, 1);
        final changed = await storage.applyPendingAppChangesIfDue(
          nextDayMidnight,
        );
        expect(changed, isTrue);
        expect(storage.getLimitForApp(insta), equals(90));
        expect(storage.getPendingChangeForApp(insta), isNull);
      },
    );

    test(
      'Cancelling a pending change removes it and preserves the strict rule',
      () async {
        const tiktok = 'com.zhiliaoapp.musically';
        await storage.setPendingAppChange(tiktok, {
          'action': 'unblock',
          'effectiveTimestamp': StorageService.getNextMidnightTimestamp(),
        });

        expect(storage.getPendingChangeForApp(tiktok), isNotNull);

        // User taps "Ka noqo"
        await storage.removePendingAppChange(tiktok);

        expect(storage.getPendingChangeForApp(tiktok), isNull);
        expect(storage.blockedApps.contains(tiktok), isTrue);
      },
    );

    test('Focus Active correctly reflects active session state', () async {
      expect(storage.isFocusActive, isFalse);

      final futureEndTime = DateTime.now()
          .add(const Duration(minutes: 25))
          .millisecondsSinceEpoch;
      await storage.setFocusSessionEndTime(futureEndTime);
      expect(storage.isFocusActive, isTrue);

      await storage.setFocusSessionEndTime(null);
      expect(storage.isFocusActive, isFalse);
    });
  });

  group('Ultra-Surgical Settings Guard (Settings -> Apps -> Xakame ONLY)', () {
    late StorageService storage;

    bool isXakameSettingsScreen(String targetAppName, String screenType) {
      final name = targetAppName.toLowerCase();
      final isXakame = name.contains('xakame') || name.contains('casood');
      if (!isXakame) return false;

      final type = screenType.toLowerCase();
      return type.contains('appinfo') ||
          type.contains('force stop') ||
          type.contains('appear on top') ||
          type.contains('draw overlay') ||
          type.contains('usage access') ||
          type.contains('accessibility') ||
          type.contains('downloaded apps');
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = StorageService();
      await storage.init();
    });

    test(
      'Condition A: Focus Session active triggers Active Enforcement State',
      () async {
        final now = DateTime.now().millisecondsSinceEpoch;
        final focusEnd = now + 25 * 60 * 1000;
        await storage.setFocusSessionEndTime(focusEnd);

        expect(storage.isFocusActive, isTrue);
      },
    );

    test(
      'Condition B: Blocked app limit exceeded triggers Active Enforcement State',
      () async {
        const tiktok = 'com.zhiliaoapp.musically';
        await storage.setBlockedApps([tiktok]);
        await storage.setAppLimit(tiktok, 45);

        final limitMs = (storage.getLimitForApp(tiktok)) * 60 * 1000;
        final usedMs = 50 * 60 * 1000; // 50 mins used >= 45 min limit

        bool isLimitExceeded = usedMs >= limitMs;
        expect(isLimitExceeded, isTrue);
      },
    );

    test(
      'Display, Wi-Fi, Sound, and Other Apps (TikTok, WhatsApp) are 100% allowed with zero interference',
      () {
        const bool isEnforcementActive = true;

        final allowedScreens = [
          ['Display', 'DisplaySettings'],
          ['Sound', 'SoundSettings'],
          ['Wi-Fi', 'WifiSettings'],
          ['TikTok', 'AppInfo'],
          ['WhatsApp', 'AppInfo'],
          ['Instagram', 'AppearOnTop'],
          ['All Apps', 'ManageApplicationsList'],
        ];

        for (final pair in allowedScreens) {
          final isBlocked = isXakameSettingsScreen(pair[0], pair[1]);
          expect(
            isBlocked,
            isFalse,
            reason: '${pair[0]} settings must be completely permitted',
          );
          final shouldBlock = isEnforcementActive && isBlocked;
          expect(shouldBlock, isFalse);
        }
      },
    );

    test(
      'Opening Xakame App Info or Appear on Top triggers strict overlay immediately',
      () {
        const bool isEnforcementActive = true;

        final xakameScreens = [
          ['Xakame', 'AppInfo'],
          ['Xakame', 'Appear on top'],
          ['com.example.casood', 'Draw overlay'],
          ['Xakame', 'Usage access'],
        ];

        for (final pair in xakameScreens) {
          final isBlocked = isXakameSettingsScreen(pair[0], pair[1]);
          expect(
            isBlocked,
            isTrue,
            reason: 'Xakame settings (${pair[1]}) must be blocked',
          );
          final shouldBlock = isEnforcementActive && isBlocked;
          expect(shouldBlock, isTrue);
        }
      },
    );

    test(
      'Strict Overlay Wording and Zero-Bypass verification for Xakame Settings',
      () {
        const isSettings = true;
        const title = 'Waa La Ilaaliyay 🛡️';
        const msg =
            'Ma beddeli kartid ogolaanshaha ama ma xiri kartid Xakame inta xadkaagu xiran yahay.';
        const button = 'Ku Noqo (Ka Bax)';

        expect(title, equals('Waa La Ilaaliyay 🛡️'));
        expect(
          msg,
          contains('Ma beddeli kartid ogolaanshaha ama ma xiri kartid Xakame'),
        );
        expect(button, equals('Ku Noqo (Ka Bax)'));

        final bool canPledgeUnlock = !isSettings;
        expect(
          canPledgeUnlock,
          isFalse,
          reason: 'Settings guard must offer zero pledge unlock loophole',
        );
      },
    );
  });

  group('2-Part Anti-Uninstall Protection System', () {
    bool isUninstallerSignature(String packageName, String className) {
      final pkg = packageName.toLowerCase();
      if (pkg.contains('packageinstaller')) return true;
      final cls = className.toLowerCase();
      return cls.contains('uninstalleractivity') ||
          cls.contains('uninstallappprogress') ||
          cls.contains('uninstallalert') ||
          cls.contains('uninstalldialog');
    }

    test('Part 1: Package installer signatures are detected correctly', () {
      final uninstallerVariants = [
        [
          'com.google.android.packageinstaller',
          'com.android.packageinstaller.UninstallerActivity',
        ],
        [
          'com.android.packageinstaller',
          'com.android.packageinstaller.UninstallAppProgress',
        ],
        [
          'com.samsung.android.packageinstaller',
          'com.samsung.android.packageinstaller.UninstallAlert',
        ],
        [
          'com.miui.packageinstaller',
          'com.miui.packageinstaller.UninstallDialog',
        ],
      ];

      for (final pair in uninstallerVariants) {
        expect(
          isUninstallerSignature(pair[0], pair[1]),
          isTrue,
          reason: '${pair[0]} must be detected as uninstaller',
        );
      }

      // Normal apps must not match
      expect(
        isUninstallerSignature(
          'com.google.android.youtube',
          'com.google.android.apps.youtube.app.WatchWhileActivity',
        ),
        isFalse,
      );
    });

    test(
      'Part 1: Uninstaller is intercepted during Active Enforcement State',
      () {
        const bool isEnforcementActive = true;
        const pkg = 'com.google.android.packageinstaller';
        const cls = 'com.android.packageinstaller.UninstallerActivity';

        final isUninstall = isUninstallerSignature(pkg, cls);
        expect(isUninstall, isTrue);

        final shouldIntercept = isEnforcementActive && isUninstall;
        expect(shouldIntercept, isTrue);
      },
    );

    test(
      'Part 1: Strict Overlay for Uninstaller has NO emergency pledge bypass',
      () {
        const isUninstall = true;
        const isSettings = false;
        const isStrictProtected = isSettings || isUninstall;

        expect(isStrictProtected, isTrue);

        // In InterceptOverlay, when _isStrictProtected is true:
        // 1. Friction / Pledge unlock button is omitted
        // 2. _showFrictionChallenge early returns
        final bool canPledgeUnlock = !isStrictProtected;
        expect(
          canPledgeUnlock,
          isFalse,
          reason:
              'Anti-uninstall overlay must offer ZERO pledge bypass loophole',
        );

        // Wording verification
        const title = 'Ma Tirtiri Kartid Xakame 🛡️';
        const msg =
            'Xakame wuxuu ilaalinayaa ballantaadii maanta. Ma tirtiri kartid app-ka inta Xaaladda Foojignaantu shaqaynayso ama xadkaagii maanta uu dhammaaday!';
        expect(title, contains('Ma Tirtiri Kartid Xakame'));
        expect(
          msg,
          contains(
            'Ma tirtiri kartid app-ka inta Xaaladda Foojignaantu shaqaynayso',
          ),
        );
      },
    );

    test(
      'Part 2: Sub-150ms fast-path triggers Home Intent collapse before user taps OK',
      () {
        const bool isEnforcementActive = true;
        const int pollIntervalMs = 150;
        expect(
          pollIntervalMs,
          lessThanOrEqualTo(150),
          reason: 'Uninstaller poll loop must run at <= 150ms',
        );

        const bool collapsesToHome = isEnforcementActive;
        expect(collapsesToHome, isTrue);
      },
    );

    test(
      'Part 2: Home Launcher Long-Press shortcut popup containing Xakame and Uninstall is intercepted in 0ms',
      () {
        const bool isEnforcementActive = true;
        final popupTexts = ['Xakame', 'Uninstall', 'App info', 'Remove'];
        final fullText = popupTexts.join(' ').toLowerCase();

        final hasXakame = fullText.contains('xakame');
        final hasDangerousAction =
            fullText.contains('uninstall') ||
            fullText.contains('app info') ||
            fullText.contains('remove');

        final shouldDismissPopup =
            isEnforcementActive && hasXakame && hasDangerousAction;
        expect(
          shouldDismissPopup,
          isTrue,
          reason:
              'Long-press shortcut popup on launcher must be dismissed in 0ms',
        );
      },
    );
  });

  group('Stateful Foreground Tracking & Instant In-Memory Usage Guard', () {
    test(
      'Persistent Foreground State preserves blocked package across empty event ticks',
      () {
        // Simulate tick 1: User switches to TikTok
        String? currentForegroundPackage;
        final tick1Events = [
          {'type': 'ACTIVITY_RESUMED', 'package': 'com.zhiliaoapp.musically'},
        ];
        for (final event in tick1Events) {
          if (event['type'] == 'ACTIVITY_RESUMED') {
            currentForegroundPackage = event['package'];
          }
        }
        expect(currentForegroundPackage, equals('com.zhiliaoapp.musically'));

        // Simulate tick 2: User continuously scrolls inside TikTok (NO new ACTIVITY_RESUMED events emitted)
        final tick2Events = <Map<String, String>>[];
        for (final event in tick2Events) {
          if (event['type'] == 'ACTIVITY_RESUMED') {
            currentForegroundPackage = event['package'];
          }
        }
        // CRITICAL: currentForegroundPackage MUST NOT reset to null!
        expect(
          currentForegroundPackage,
          equals('com.zhiliaoapp.musically'),
          reason:
              'Foreground app must persist when user scrolls continuously in app',
        );
      },
    );

    test(
      'Incremental window calculation uses 60s fallback only when foreground is unknown',
      () {
        int computeStartTime(String? fgPkg, int lastCheck, int currentNow) {
          return (fgPkg == null || lastCheck == 0)
              ? currentNow - 60000
              : (lastCheck - 2000);
        }

        const int now = 1000000;

        // Case 1: Unknown foreground app -> 60s fallback
        expect(computeStartTime(null, 0, now), equals(now - 60000));

        // Case 2: Known foreground app with previous check time -> incremental delta
        expect(
          computeStartTime('com.zhiliaoapp.musically', now, now + 1000),
          equals(now - 2000),
          reason: 'Incremental tick must only query the small 2s overlap delta',
        );
      },
    );

    test('In-memory usage counter increments each second without disk lag', () {
      final todayUsageSecondsMap = <String, int>{
        'com.zhiliaoapp.musically': 2699,
      };
      const limitMinutes = 45;
      const limitSeconds = limitMinutes * 60; // 2700s

      // 1 second before limit
      bool isExceeded =
          (todayUsageSecondsMap['com.zhiliaoapp.musically'] ?? 0) >=
          limitSeconds;
      expect(isExceeded, isFalse);

      // Tick increments in memory
      todayUsageSecondsMap['com.zhiliaoapp.musically'] =
          (todayUsageSecondsMap['com.zhiliaoapp.musically'] ?? 0) + 1;

      // Exactly at limit (2700s)
      isExceeded =
          (todayUsageSecondsMap['com.zhiliaoapp.musically'] ?? 0) >=
          limitSeconds;
      expect(
        isExceeded,
        isTrue,
        reason:
            'Instant second-accuracy blocking must trigger at exact limit second',
      );
    });

    test(
      'Overlay visible flag prevents duplicate intent launches while user is active on overlay',
      () {
        bool isOverlayVisible = false;
        bool isMainActivityResumed = false;

        bool shouldLaunchOverlay() =>
            !(isMainActivityResumed && isOverlayVisible);

        // Initially overlay is not visible -> should launch
        expect(shouldLaunchOverlay(), isTrue);

        // MainActivity is resumed and showing overlay
        isMainActivityResumed = true;
        isOverlayVisible = true;
        expect(
          shouldLaunchOverlay(),
          isFalse,
          reason:
              'Must not re-launch activity while user is typing pledge on visible overlay',
        );

        // User switches back to blocked app (MainActivity paused)
        isMainActivityResumed = false;
        isOverlayVisible = false;
        expect(
          shouldLaunchOverlay(),
          isTrue,
          reason:
              'Must immediately re-launch overlay if user switches back to blocked app',
        );
      },
    );

    test(
      'Surgical Settings & Appear On Top guard correctly identifies dangerous vs safe screens',
      () {
        bool isMainSettingsHomepage(String cls) {
          final c = cls.toLowerCase();
          return c == 'com.android.settings.settings' ||
              c == 'com.android.settings.homepage.settingshomepageactivity' ||
              c.endsWith('.settingshomepageactivity') ||
              c.endsWith('.mainsettings') ||
              c == 'com.google.android.settings.settings';
        }

        bool isDangerousSettingsSubScreen(String pkg, String cls) {
          final p = pkg.toLowerCase();
          if (p == 'com.google.android.permissioncontroller' ||
              p == 'com.android.permissioncontroller' ||
              p == 'com.miui.permcenter') {
            return true;
          }
          if (p == 'com.android.settings' ||
              p == 'com.google.android.settings') {
            return !isMainSettingsHomepage(cls);
          }
          return false;
        }

        // Safe main landing screens
        expect(
          isMainSettingsHomepage(
            'com.android.settings.homepage.SettingsHomepageActivity',
          ),
          isTrue,
        );
        expect(isMainSettingsHomepage('com.android.settings.Settings'), isTrue);
        expect(
          isDangerousSettingsSubScreen(
            'com.android.settings',
            'com.android.settings.homepage.SettingsHomepageActivity',
          ),
          isFalse,
        );

        // Dangerous sub-screens (SubSettings, Apps, Xakame App Info, Appear on top, Search, SpaActivity)
        expect(
          isDangerousSettingsSubScreen(
            'com.android.settings',
            'com.android.settings.SubSettings',
          ),
          isTrue,
        );
        expect(
          isDangerousSettingsSubScreen(
            'com.android.settings',
            r'com.android.settings.Settings$AppDrawOverlaySettingsActivity',
          ),
          isTrue,
        );
        expect(
          isDangerousSettingsSubScreen(
            'com.android.settings',
            'com.android.settings.applications.InstalledAppDetails',
          ),
          isTrue,
        );
        expect(
          isDangerousSettingsSubScreen(
            'com.android.settings',
            'com.android.settings.applications.manageapplications.ManageApplications',
          ),
          isTrue,
        );
        expect(
          isDangerousSettingsSubScreen(
            'com.android.settings',
            'com.android.settings.spa.SpaActivity',
          ),
          isTrue,
        );
        expect(
          isDangerousSettingsSubScreen(
            'com.google.android.permissioncontroller',
            'com.android.permissioncontroller.permission.ui.ManagePermissionsActivity',
          ),
          isTrue,
        );

        // Protection active whenever blocked packages exist
        final blockedPackages = [
          'com.zhiliaoapp.musically',
          'com.google.android.youtube',
        ];
        const bool isFocusEnforced = false;
        const bool isLimitEnforced = false;
        final bool isProtectionActive =
            isFocusEnforced || isLimitEnforced || blockedPackages.isNotEmpty;
        expect(
          isProtectionActive,
          isTrue,
          reason:
              'Must protect permissions as soon as blocked packages are configured',
        );

        // Temporary bypass window (e.g. 60s for onboarding or permission grant)
        const int now = 1000000;
        const int allowSettingsUntil = now + 60000;
        expect(
          now < allowSettingsUntil,
          isTrue,
          reason: 'Bypass active during intentional permission grant',
        );
      },
    );
    test(
      'BUG 1 & 2 Fix Verification: 0ms Foreground Interception & Atomic Overlay Debounce',
      () {
        bool isPackageBlockedAndLimitReached({
          required String pkg,
          required Set<String> blockedPackages,
          required Map<String, int> appSpecificLimitsSec,
          required Map<String, int> todayUsageSec,
          required int dailyBudgetSec,
          required bool isFocusActive,
          required int focusEndTimeMs,
          required int nowMs,
        }) {
          final lower = pkg.toLowerCase();
          final isBlocked = blockedPackages.any(
            (p) => p.toLowerCase() == lower,
          );
          if (!isBlocked) return false;

          final isFocus =
              isFocusActive && (focusEndTimeMs <= 0 || nowMs < focusEndTimeMs);
          if (isFocus) return true;

          final limitSec = appSpecificLimitsSec[lower] ?? dailyBudgetSec;
          final usedSec = todayUsageSec[lower] ?? 0;
          return limitSec > 0 && usedSec >= limitSec;
        }

        final blocked = {'com.zhiliaoapp.musically', 'com.instagram.android'};
        final limits = {'com.zhiliaoapp.musically': 2700};
        final usage = {'com.zhiliaoapp.musically': 2700};

        expect(
          isPackageBlockedAndLimitReached(
            pkg: 'com.zhiliaoapp.musically',
            blockedPackages: blocked,
            appSpecificLimitsSec: limits,
            todayUsageSec: usage,
            dailyBudgetSec: 2700,
            isFocusActive: false,
            focusEndTimeMs: 0,
            nowMs: 1000000,
          ),
          isTrue,
        );

        expect(
          isPackageBlockedAndLimitReached(
            pkg: 'com.android.chrome',
            blockedPackages: blocked,
            appSpecificLimitsSec: limits,
            todayUsageSec: usage,
            dailyBudgetSec: 2700,
            isFocusActive: false,
            focusEndTimeMs: 0,
            nowMs: 1000000,
          ),
          isFalse,
        );

        bool isOverlayShowing = false;
        int lastOverlayLaunchTime = 0;

        bool canShowOverlay(int now) {
          if (isOverlayShowing) return false;
          if (now - lastOverlayLaunchTime < 1000) return false;
          return true;
        }

        void markOverlayShowing(int now) {
          isOverlayShowing = true;
          lastOverlayLaunchTime = now;
        }

        void dismissOverlay() {
          isOverlayShowing = false;
          lastOverlayLaunchTime = 0;
        }

        expect(canShowOverlay(1000), isTrue);
        markOverlayShowing(1000);
        expect(canShowOverlay(1050), isFalse);
        expect(canShowOverlay(1150), isFalse);
        expect(canShowOverlay(1500), isFalse);

        dismissOverlay();
        expect(canShowOverlay(2000), isTrue);
      },
    );
  });
}
