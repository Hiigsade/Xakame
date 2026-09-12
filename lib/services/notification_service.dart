import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Local notification service for focus reminders and session completion.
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

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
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
  }

  Future<void> showSessionComplete({
    required int sessionMinutes,
    required int todayTotal,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'xakame_focus',
        'Xakame Focus',
        channelDescription: 'Focus session notifications',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.show(
      id: 0,
      title: 'Hambalyo! 🎉',
      body:
          'Waxaad dhamaysay $sessionMinutes daqiiqo! '
          'Maanta guud ahaan: $todayTotal daqiiqo.',
      notificationDetails: details,
    );
  }

  Future<void> showFocusReminder() async {
    if (kIsWeb) return;
    if (!_initialized) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'xakame_reminder',
        'Xakame Reminders',
        channelDescription: 'Focus reminders',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.show(
      id: 1,
      title: 'Xakame: Waqtiga Foojignaanta ⏰',
      body:
          'Waqtigaagii foojignaanta ayaa la gaaray. Fur Xakame oo bilow hawshaada!',
      notificationDetails: details,
    );
  }
}
