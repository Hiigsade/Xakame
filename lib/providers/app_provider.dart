import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/focus_session.dart';
import '../services/notification_service.dart';
import '../services/proverb_service.dart';
import '../services/storage_service.dart';

class AppProvider extends ChangeNotifier {
  final StorageService storage;
  AppProvider(this.storage);

  // ── Timer State ──
  Timer? _focusTimer;
  int _remainingSeconds = 0;
  bool _isFocusing = false;
  DateTime? _sessionStartTime;

  bool get isFocusing => _isFocusing;
  int get remainingSeconds => _remainingSeconds;
  int get pomodoroDuration => storage.pomodoroDuration;

  String get formattedTime {
    int m = (_remainingSeconds / 60).floor();
    int s = _remainingSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  double get timerProgress {
    final total = storage.pomodoroDuration * 60;
    if (total == 0) return 0;
    return _remainingSeconds / total;
  }

  // ── Proverb State ──
  String _currentProverb = '';
  String get currentProverb => _currentProverb;

  void refreshProverb() {
    _currentProverb = ProverbService.randomProverb();
    notifyListeners();
  }

  // ── User Info ──
  String get userName => storage.userName ?? '';
  String get goal => storage.goal;
  List<String> get blockedAppPackages => storage.blockedApps;
  int get hoursPerDay => storage.hoursPerDay;
  bool get onboardingComplete => storage.onboardingComplete;

  // ── Settings ──
  int get dailyGoalMinutes => storage.dailyGoalMinutes;
  bool get notificationsEnabled => storage.notificationsEnabled;
  bool get strictModeEnabled => storage.strictModeEnabled;

  Future<void> setPomodoroDuration(int minutes) async {
    await storage.setPomodoroDuration(minutes);
    if (!_isFocusing) {
      _remainingSeconds = minutes * 60;
    }
    notifyListeners();
  }

  Future<void> setDailyGoalMinutes(int minutes) async {
    await storage.setDailyGoalMinutes(minutes);
    notifyListeners();
  }

  Future<void> setNotificationsEnabled(bool v) async {
    await storage.setNotificationsEnabled(v);
    notifyListeners();
  }

  Future<void> setStrictModeEnabled(bool v) async {
    await storage.setStrictModeEnabled(v);
    notifyListeners();
  }

  Future<void> setBlockedApps(List<String> apps) async {
    await storage.setBlockedApps(apps);
    notifyListeners();
  }

  Future<void> toggleAppBlocked(String packageName) async {
    final List<String> current = List.from(blockedAppPackages);
    if (current.contains(packageName)) {
      current.remove(packageName);
    } else {
      current.add(packageName);
    }
    await storage.setBlockedApps(current);
    notifyListeners();
  }

  // ── Timer Control ──
  void initTimer() {
    _remainingSeconds = storage.pomodoroDuration * 60;
    _currentProverb = ProverbService.randomProverb();
  }

  void toggleTimer() {
    if (_isFocusing) {
      _pauseTimer();
    } else {
      _startTimer();
    }
  }

  void _startTimer() {
    if (_remainingSeconds == 0) {
      _remainingSeconds = storage.pomodoroDuration * 60;
    }
    _sessionStartTime ??= DateTime.now();
    _isFocusing = true;
    notifyListeners();

    _focusTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        _remainingSeconds--;
        notifyListeners();
      } else {
        _completeSession();
      }
    });
  }

  void _pauseTimer() {
    _focusTimer?.cancel();
    _isFocusing = false;
    notifyListeners();
  }

  void resetTimer() {
    _focusTimer?.cancel();
    _isFocusing = false;
    if (_sessionStartTime != null) {
      // Save abandoned session
      final elapsed = storage.pomodoroDuration * 60 - _remainingSeconds;
      if (elapsed > 60) {
        // Only save if > 1 min
        _saveSession(completed: false, durationSeconds: elapsed);
      }
    }
    _sessionStartTime = null;
    _remainingSeconds = storage.pomodoroDuration * 60;
    notifyListeners();
  }

  Future<void> _completeSession() async {
    _focusTimer?.cancel();
    _isFocusing = false;
    final duration = storage.pomodoroDuration;
    await _saveSession(completed: true, durationSeconds: duration * 60);
    _sessionStartTime = null;
    _currentProverb = ProverbService.randomProverb();
    _remainingSeconds = storage.pomodoroDuration * 60;

    // Haptic feedback
    HapticFeedback.vibrate();

    // Notification
    if (storage.notificationsEnabled) {
      final todayMin = todayFocusMinutes;
      NotificationService().showSessionComplete(
        sessionMinutes: duration,
        todayTotal: todayMin,
      );
    }

    notifyListeners();
  }

  Future<void> _saveSession({
    required bool completed,
    required int durationSeconds,
  }) async {
    final session = FocusSession(
      startTime: _sessionStartTime ?? DateTime.now(),
      durationMinutes: (durationSeconds / 60).round(),
      goal: storage.goal,
      completed: completed,
    );
    await storage.addSession(session);
  }

  // ── Statistics ──
  List<FocusSession> get allSessions => storage.getSessions();

  int get todayFocusMinutes {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return allSessions
        .where((s) => s.completed && s.startTime.isAfter(today))
        .fold(0, (sum, s) => sum + s.durationMinutes);
  }

  int get todaySessionsCompleted {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return allSessions
        .where((s) => s.completed && s.startTime.isAfter(today))
        .length;
  }

  double get dailyGoalProgress {
    if (storage.dailyGoalMinutes == 0) return 0;
    return (todayFocusMinutes / storage.dailyGoalMinutes).clamp(0.0, 1.0);
  }

  int get currentStreak {
    final now = DateTime.now();
    int streak = 0;

    for (int i = 0; i < 365; i++) {
      final day = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: i));
      final dayEnd = day.add(const Duration(days: 1));
      final hasSessions = allSessions.any(
        (s) =>
            s.completed &&
            s.startTime.isAfter(day) &&
            s.startTime.isBefore(dayEnd),
      );

      if (i == 0 && !hasSessions) continue; // today doesn't break streak
      if (!hasSessions) break;
      streak++;
    }
    return streak;
  }

  /// Get focus minutes for the last N days.
  List<int> weeklyMinutes({int days = 7}) {
    final now = DateTime.now();
    final result = <int>[];

    for (int i = days - 1; i >= 0; i--) {
      final day = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: i));
      final dayEnd = day.add(const Duration(days: 1));
      final mins = allSessions
          .where(
            (s) =>
                s.completed &&
                s.startTime.isAfter(day) &&
                s.startTime.isBefore(dayEnd),
          )
          .fold(0, (sum, s) => sum + s.durationMinutes);
      result.add(mins);
    }
    return result;
  }

  int get totalFocusMinutes => allSessions
      .where((s) => s.completed)
      .fold(0, (sum, s) => sum + s.durationMinutes);

  int get totalSessionsCompleted =>
      allSessions.where((s) => s.completed).length;

  // ── Onboarding ──
  Future<void> completeOnboarding({
    required String name,
    required String goal,
    required int hoursPerDay,
    required List<String> blockedApps,
  }) async {
    await storage.setUserName(name);
    await storage.setGoal(goal);
    await storage.setHoursPerDay(hoursPerDay);
    await storage.setBlockedApps(blockedApps);
    await storage.setOnboardingComplete(true);
    notifyListeners();
  }

  // ── Reset ──
  Future<void> resetAll() async {
    _focusTimer?.cancel();
    _isFocusing = false;
    _remainingSeconds = 0;
    _sessionStartTime = null;
    await storage.resetAll();
    notifyListeners();
  }

  @override
  void dispose() {
    _focusTimer?.cancel();
    super.dispose();
  }
}
