import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/focus_session.dart';
import '../utils/time_utils.dart';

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
  int get hoursPerDay => _prefs.getInt(_keyHoursPerDay) ?? 2;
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

  // ── Daily App Budget Minutes (Hard Budget) ──
  static const _keyDailyAppBudgetMinutes = 'dailyAppBudgetMinutes';
  int get dailyAppBudgetMinutes =>
      _prefs.getInt(_keyDailyAppBudgetMinutes) ?? 45;
  Future<void> setDailyAppBudgetMinutes(int m) =>
      _prefs.setInt(_keyDailyAppBudgetMinutes, m);

  // ── Per-App Individual Limits (Package -> Minutes) ──
  static const _keyIndividualAppLimits = 'individualAppLimits';

  Map<String, int> getAppLimits() {
    final raw = _prefs.getString(_keyIndividualAppLimits);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  int getLimitForApp(String packageName) {
    final limits = getAppLimits();
    return limits[packageName] ?? dailyAppBudgetMinutes;
  }

  Future<void> setAppLimit(String packageName, int minutes) async {
    final current = getAppLimits();
    current[packageName] = minutes;
    await _prefs.setString(_keyIndividualAppLimits, jsonEncode(current));
  }

  // ── Emergency Pass / Quick Access (Max 2 Unlocks per Day) ──
  static const _keyEmergencyPassCount = 'emergencyPassCount';
  static const _keyEmergencyPassDate = 'emergencyPassDate';

  int getTodayEmergencyPassCount() {
    final today = TimeUtils.todayLocalDateKey;
    final savedDate = _prefs.getString(_keyEmergencyPassDate);
    if (savedDate != today) {
      return 0;
    }
    return _prefs.getInt(_keyEmergencyPassCount) ?? 0;
  }

  bool canUnlockEmergencyPass() {
    return getTodayEmergencyPassCount() < 2;
  }

  Future<void> incrementTodayEmergencyPassCount() async {
    final today = TimeUtils.todayLocalDateKey;
    final current = getTodayEmergencyPassCount();
    await _prefs.setString(_keyEmergencyPassDate, today);
    await _prefs.setInt(_keyEmergencyPassCount, current + 1);
  }

  // ── Friction Breath Interval (Minutes) ──
  static const _keyFrictionBreathMinutes = 'frictionBreathMinutes';
  int get frictionBreathMinutes =>
      _prefs.getInt(_keyFrictionBreathMinutes) ?? 10;
  Future<void> setFrictionBreathMinutes(int m) =>
      _prefs.setInt(_keyFrictionBreathMinutes, m);

  // ── Streak Days ──
  static const _keyStreakDays = 'streakDays';
  int get streakDays => _prefs.getInt(_keyStreakDays) ?? 1;
  Future<void> setStreakDays(int days) => _prefs.setInt(_keyStreakDays, days);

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

  int get todayFocusMinutes {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    return getSessions()
        .where((s) => s.completed && s.startTime.isAfter(todayStart))
        .fold(0, (sum, s) => sum + s.durationMinutes);
  }

  // ── Focus Session State ──
  static const _keyFocusSessionEndTime = 'focusSessionEndTime';

  int? get focusSessionEndTime => _prefs.getInt(_keyFocusSessionEndTime);

  Future<void> setFocusSessionEndTime(int? epochMs) async {
    if (epochMs == null) {
      await _prefs.remove(_keyFocusSessionEndTime);
    } else {
      await _prefs.setInt(_keyFocusSessionEndTime, epochMs);
    }
  }

  bool get isFocusActive {
    final end = focusSessionEndTime;
    if (end == null) return false;
    return DateTime.now().millisecondsSinceEpoch < end;
  }

  // ── Tomorrow Effect (Pending Midnight App Changes) ──
  static const _keyPendingAppChanges = 'pending_app_changes';

  static int getNextMidnightTimestamp([DateTime? fromTime]) {
    final now = fromTime ?? DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    return nextMidnight.millisecondsSinceEpoch;
  }

  Map<String, Map<String, dynamic>> getPendingAppChanges() {
    final raw = _prefs.getString(_keyPendingAppChanges);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)),
      );
    } catch (_) {
      return {};
    }
  }

  Map<String, dynamic>? getPendingChangeForApp(String packageName) {
    return getPendingAppChanges()[packageName];
  }

  Future<void> setPendingAppChange(
    String packageName,
    Map<String, dynamic> change,
  ) async {
    final map = getPendingAppChanges();
    map[packageName] = change;
    await _prefs.setString(_keyPendingAppChanges, jsonEncode(map));
  }

  Future<void> removePendingAppChange(String packageName) async {
    final map = getPendingAppChanges();
    if (map.containsKey(packageName)) {
      map.remove(packageName);
      await _prefs.setString(_keyPendingAppChanges, jsonEncode(map));
    }
  }

  Future<void> clearPendingAppChanges() async {
    await _prefs.remove(_keyPendingAppChanges);
  }

  Future<bool> applyPendingAppChangesIfDue([DateTime? currentTime]) async {
    final pending = getPendingAppChanges();
    if (pending.isEmpty) return false;

    final now = (currentTime ?? DateTime.now()).millisecondsSinceEpoch;
    bool hasChanged = false;
    final List<String> currentBlocked = List.from(blockedApps);
    final Map<String, int> currentLimits = getAppLimits();
    final List<String> resolvedPackages = [];

    for (final entry in pending.entries) {
      final pkg = entry.key;
      final change = entry.value;
      final effectiveTimestamp =
          (change['effectiveTimestamp'] as num?)?.toInt() ?? 0;

      if (now >= effectiveTimestamp) {
        final action = change['action'] as String?;
        if (action == 'unblock') {
          currentBlocked.remove(pkg);
          hasChanged = true;
        } else if (action == 'increase_limit') {
          final newLimit = (change['newLimitMinutes'] as num?)?.toInt();
          if (newLimit != null) {
            currentLimits[pkg] = newLimit;
            hasChanged = true;
          }
        }
        resolvedPackages.add(pkg);
      }
    }

    if (resolvedPackages.isNotEmpty) {
      for (final pkg in resolvedPackages) {
        pending.remove(pkg);
      }
      await _prefs.setString(_keyPendingAppChanges, jsonEncode(pending));
    }

    if (hasChanged) {
      await _prefs.setStringList(_keyBlockedApps, currentBlocked);
      await _prefs.setString(
        _keyIndividualAppLimits,
        jsonEncode(currentLimits),
      );
    }

    return hasChanged;
  }

  // ── First-Time Focus Explainer ──
  static const _keyHasSeenFocusExplainer = 'has_seen_focus_explainer';
  bool get hasSeenFocusExplainer =>
      _prefs.getBool(_keyHasSeenFocusExplainer) ?? false;
  Future<void> setHasSeenFocusExplainer(bool value) =>
      _prefs.setBool(_keyHasSeenFocusExplainer, value);

  // ── Today's Usage Cache (Instant Home Screen Render) ──
  static const _keyCachedUsageDate = 'cached_usage_date';
  static const _keyCachedTotalUsageMs = 'cached_total_usage_ms';
  static const _keyCachedAppUsageJson = 'cached_app_usage_json';

  Map<String, num>? getCachedTodayAppUsage() {
    final today = TimeUtils.todayLocalDateKey;
    final savedDate = _prefs.getString(_keyCachedUsageDate);
    if (savedDate != today) return null;
    final raw = _prefs.getString(_keyCachedAppUsageJson);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v as num));
    } catch (_) {
      return null;
    }
  }

  num getCachedTodayTotalUsageMs() {
    final today = TimeUtils.todayLocalDateKey;
    final savedDate = _prefs.getString(_keyCachedUsageDate);
    if (savedDate != today) return 0;
    return _prefs.getInt(_keyCachedTotalUsageMs) ?? 0;
  }

  Future<void> saveTodayUsageCache(
    num totalMs,
    Map<String, num> appTimes,
  ) async {
    final today = TimeUtils.todayLocalDateKey;
    await _prefs.setString(_keyCachedUsageDate, today);
    await _prefs.setInt(_keyCachedTotalUsageMs, totalMs.toInt());
    final compactMap = <String, num>{};
    appTimes.forEach((k, v) {
      if (v >= 1000) compactMap[k] = v;
    });
    await _prefs.setString(_keyCachedAppUsageJson, jsonEncode(compactMap));
  }

  // ── Reset Everything ──
  Future<void> resetAll() async {
    await _prefs.clear();
  }
}
