import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Comprehensive local notification service for Xakame.
/// Handles:
/// 1. Focus session completion & reminders
/// 2. Daily morning & evening scheduled motivation
/// 3. Usage limit warnings (80% & 100%)
/// 4. Streak & milestone celebrations
/// 5. Midnight allowance reset reminders
class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    // Skip initialization on web
    if (kIsWeb) {
      _initialized = true;
      return;
    }

    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings(
      'ic_stat_xakame',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(settings: initSettings);
    _initialized = true;

    // Schedule the daily morning and evening notifications
    await scheduleDailyMotivation();
  }

  static const _alertsDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'xakame_alerts',
      'Xakame Alerts & Reminders',
      channelDescription:
          'App limit warnings, milestones, and daily motivation',
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_xakame',
      largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      color: Color(0xFFF5B700),
    ),
    iOS: DarwinNotificationDetails(),
  );

  static const _focusDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'xakame_focus',
      'Xakame Focus',
      channelDescription: 'Focus session notifications',
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_xakame',
      largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      color: Color(0xFFF5B700),
    ),
    iOS: DarwinNotificationDetails(),
  );

  /// 1. Focus Session Complete
  Future<void> showSessionComplete({
    required int sessionMinutes,
    required int todayTotal,
  }) async {
    if (kIsWeb || !_initialized) return;

    await _plugin.show(
      id: 10,
      title: 'Hambalyo! 🎉',
      body:
          'Waxaad dhamaysay $sessionMinutes daqiiqo oo foojignaan ah! '
          'Maanta guud ahaan: $todayTotal daqiiqo.',
      notificationDetails: _focusDetails,
    );
  }

  /// 2. Focus Nudge / Reminder
  Future<void> showFocusReminder() async {
    if (kIsWeb || !_initialized) return;

    await _plugin.show(
      id: 11,
      title: 'Waqtiga Foojignaanta 🎯',
      body:
          'Maanta ma qaban wax hawl culus ah? Fur Xakame oo bilow 25 daqiiqo oo foojignaan ah hadda!',
      notificationDetails: _focusDetails,
    );
  }

  /// 3. Usage Limit Warning: 80% reached
  Future<void> showLimitWarning80({
    required String appName,
    required int remainingMinutes,
  }) async {
    if (kIsWeb || !_initialized) return;

    await _plugin.show(
      id: 20 + appName.hashCode % 100,
      title: 'Digniin: $appName ⏳',
      body:
          'Waxaa kuu haray kaliya $remainingMinutes daqiiqo oo aad isticmaasho $appName maanta. Ka faa\'iideyso!',
      notificationDetails: _alertsDetails,
    );
  }

  /// 4. Usage Limit Reached: 100%
  Future<void> showLimitReached({required String appName}) async {
    if (kIsWeb || !_initialized) return;

    await _plugin.show(
      id: 120 + appName.hashCode % 100,
      title: 'Xadkaagii Wuu Dhammaaday 🔒',
      body:
          '$appName maanta waa la xannibay maadaama aad xadkaagii maanta gaartay.',
      notificationDetails: _alertsDetails,
    );
  }

  /// 5. Streak & Milestones Celebrations (3, 7, 14, 30 days)
  Future<void> showStreakMilestone({required int days}) async {
    if (kIsWeb || !_initialized) return;

    await _plugin.show(
      id: 200,
      title: 'Hambalyo Joogtayn! 🔥',
      body:
          'MashaAllah! Waxaad gaartay $days maalmood oo xiriir ah adigoo ilaalinaya xadkaaga!',
      notificationDetails: _alertsDetails,
    );
  }

  /// 6. Midnight Reset Reminder
  Future<void> showMidnightReset() async {
    if (kIsWeb || !_initialized) return;

    await _plugin.show(
      id: 300,
      title: 'Maalin Cusub & Xad Cusub 🌄',
      body:
          'Maalin cusub baa bilaabatay! Xad cusub ayaa kuu furmay, si xikmad leh u isticmaal.',
      notificationDetails: _alertsDetails,
    );
  }

  /// 7. Daily Scheduled Motivation:
  /// Morning at 8:00 AM & Evening at 8:30 PM
  Future<void> scheduleDailyMotivation() async {
    if (kIsWeb || !_initialized) return;

    try {
      final now = tz.TZDateTime.now(tz.local);

      // Morning Notification: 8:00 AM
      var morningTime = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        8,
        0,
      );
      if (morningTime.isBefore(now)) {
        morningTime = morningTime.add(const Duration(days: 1));
      }

      await _plugin.zonedSchedule(
        id: 1001,
        title: 'Subax Wanaagsan! 🌅',
        body:
            'Qorshee maalintaada oo ha u oggolaan apps-ka inay waqtigaaga xadaan. Foojignow!',
        scheduledDate: morningTime,
        notificationDetails: _alertsDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );

      // Evening Reflection: 8:30 PM (20:30)
      var eveningTime = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        20,
        30,
      );
      if (eveningTime.isBefore(now)) {
        eveningTime = eveningTime.add(const Duration(days: 1));
      }

      await _plugin.zonedSchedule(
        id: 1002,
        title: 'Sidee Bay Maanta Ahayd? 📊',
        body:
            'Xisaabi waqtigaaga: Fur Xakame si aad u aragto saacadaha aad maanta badbaadisay.',
        scheduledDate: eveningTime,
        notificationDetails: _alertsDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('Failed to schedule daily notifications: $e');
    }
  }
}
