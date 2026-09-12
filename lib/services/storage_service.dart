import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/focus_session.dart';

/// Centralized persistence service using SharedPreferences.
class StorageService {
  static const _keyUserName = 'userName';
  static const _keyBlockedApps = 'blockedApps';
  static const _keyGoal = 'userGoal';
  static const _keyPomodoroDuration = 'pomodoroDuration';
  static const _keySessions = 'focusSessions';
  static const _keyOnboardingComplete = 'onboardingComplete';
  static const _keyDailyGoalMinutes = 'dailyGoalMinutes';
  static const _keyNotificationsEnabled = 'notificationsEnabled';
  static const _keyStrictModeEnabled = 'strictModeEnabled';
  static const _keyHoursPerDay = 'hoursPerDay';

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ── User Name ──
  String? get userName => _prefs.getString(_keyUserName);
  Future<void> setUserName(String name) => _prefs.setString(_keyUserName, name);

  // ── Onboarding ──
  bool get onboardingComplete =>
      _prefs.getBool(_keyOnboardingComplete) ?? false;
  Future<void> setOnboardingComplete(bool v) =>
      _prefs.setBool(_keyOnboardingComplete, v);

  // ── Goal ──
  String get goal => _prefs.getString(_keyGoal) ?? '';
  Future<void> setGoal(String g) => _prefs.setString(_keyGoal, g);

  // ── Hours Per Day ──
  int get hoursPerDay => _prefs.getInt(_keyHoursPerDay) ?? 5;
  Future<void> setHoursPerDay(int h) => _prefs.setInt(_keyHoursPerDay, h);

  // ── Blocked Apps ──
  List<String> get blockedApps =>
      _prefs.getStringList(_keyBlockedApps) ?? ['TikTok', 'Instagram'];
  Future<void> setBlockedApps(List<String> apps) =>
      _prefs.setStringList(_keyBlockedApps, apps);

  // ── Pomodoro Duration (min) ──
  int get pomodoroDuration => _prefs.getInt(_keyPomodoroDuration) ?? 25;
  Future<void> setPomodoroDuration(int m) =>
      _prefs.setInt(_keyPomodoroDuration, m);

  // ── Daily Goal Minutes ──
  int get dailyGoalMinutes => _prefs.getInt(_keyDailyGoalMinutes) ?? 120;
  Future<void> setDailyGoalMinutes(int m) =>
      _prefs.setInt(_keyDailyGoalMinutes, m);

  // ── Notifications ──
  bool get notificationsEnabled =>
      _prefs.getBool(_keyNotificationsEnabled) ?? true;
  Future<void> setNotificationsEnabled(bool v) =>
      _prefs.setBool(_keyNotificationsEnabled, v);

  // ── Strict Mode ──
  bool get strictModeEnabled => _prefs.getBool(_keyStrictModeEnabled) ?? true;
  Future<void> setStrictModeEnabled(bool v) =>
      _prefs.setBool(_keyStrictModeEnabled, v);

  // ── Focus Sessions ──
  List<FocusSession> getSessions() {
    final raw = _prefs.getStringList(_keySessions) ?? [];
    return raw
        .map(
          (s) => FocusSession.fromJson(jsonDecode(s) as Map<String, dynamic>),
        )
        .toList();
  }

  Future<void> addSession(FocusSession session) async {
    final raw = _prefs.getStringList(_keySessions) ?? [];
    raw.add(jsonEncode(session.toJson()));
    await _prefs.setStringList(_keySessions, raw);
  }

  Future<void> clearSessions() async {
    await _prefs.remove(_keySessions);
  }

  // ── Reset Everything ──
  Future<void> resetAll() async {
    await _prefs.clear();
  }
}
