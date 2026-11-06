import 'dart:async';

import 'package:flutter/material.dart';
import 'package:installed_apps/app_info.dart';
import 'package:installed_apps/installed_apps.dart';

import '../services/storage_service.dart';
import '../services/blocker_service.dart';
import '../widgets/app_icon_image.dart';

class AppProvider extends ChangeNotifier {
  final StorageService storage;
  AppProvider(this.storage) {
    applyPendingAppChangesIfDue();
    _prefetchApps();
  }

  // ── Global Caches ──
  List<AppInfo> _installedAppsCache = [];
  bool _appsLoaded = false;
  final Map<String, AppInfo> _appInfoMap = {};

  List<AppInfo> get installedAppsCache => _installedAppsCache;
  bool get appsLoaded => _appsLoaded;
  AppInfo? getAppInfo(String pkg) => _appInfoMap[pkg];

  Future<void> _prefetchApps() async {
    try {
      final apps = await InstalledApps.getInstalledApps(
        excludeSystemApps: false,
        excludeNonLaunchableApps: true,
        withIcon: true,
      );
      apps.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      _installedAppsCache = apps;
      AppIconCache.instance.putAll(apps);
      _appInfoMap.clear();
      final nameMap = <String, String>{};
      for (final a in apps) {
        _appInfoMap[a.packageName] = a;
        if (a.name.trim().isNotEmpty) {
          nameMap[a.packageName] = a.name;
        }
      }
      unawaited(storage.saveCachedAppNames(nameMap));
      _appsLoaded = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to prefetch apps: $e');
    }
  }

  Future<List<AppInfo>> getApps() async {
    if (_appsLoaded) return _installedAppsCache;
    await _prefetchApps();
    return _installedAppsCache;
  }

  // ── User Info ──
  String get userName => storage.userName ?? '';
  String get goal => storage.goal;
  List<String> get blockedAppPackages => storage.blockedApps;
  int get hoursPerDay => storage.hoursPerDay;
  int get dailyAppBudgetMinutes => storage.dailyAppBudgetMinutes;
  int get frictionBreathMinutes => storage.frictionBreathMinutes;
  int get streakDays => storage.streakDays;

  // ── Focus Session State ──
  bool get isFocusActive => storage.isFocusActive;
  bool get hasSeenFocusExplainer => storage.hasSeenFocusExplainer;

  Future<void> setHasSeenFocusExplainer(bool value) async {
    await storage.setHasSeenFocusExplainer(value);
    notifyListeners();
  }

  Future<void> setFocusSessionEndTime(int? epochMs) async {
    await storage.setFocusSessionEndTime(epochMs);
    await BlockerService.updateFocusState(
      isFocusActive:
          epochMs != null && DateTime.now().millisecondsSinceEpoch < epochMs,
      focusEndTimeMs: epochMs ?? 0,
    );
    notifyListeners();
  }

  // ── Tomorrow Effect (Pending Midnight App Changes) ──
  Map<String, Map<String, dynamic>> get pendingAppChanges =>
      storage.getPendingAppChanges();

  Map<String, dynamic>? getPendingChangeForApp(String packageName) =>
      storage.getPendingChangeForApp(packageName);

  Future<void> schedulePendingUnblock(String packageName) async {
    await storage.setPendingAppChange(packageName, {
      'action': 'unblock',
      'effectiveTimestamp': StorageService.getNextMidnightTimestamp(),
    });
    notifyListeners();
  }

  Future<void> schedulePendingLimitIncrease(
    String packageName,
    int newMinutes,
  ) async {
    await storage.setPendingAppChange(packageName, {
      'action': 'increase_limit',
      'newLimitMinutes': newMinutes,
      'effectiveTimestamp': StorageService.getNextMidnightTimestamp(),
    });
    notifyListeners();
  }

  Future<void> cancelPendingChange(String packageName) async {
    await storage.removePendingAppChange(packageName);
    notifyListeners();
  }

  Future<void> applyPendingAppChangesIfDue() async {
    final changed = await storage.applyPendingAppChangesIfDue();
    if (changed) {
      await BlockerService.startMonitoring(this);
      notifyListeners();
    }
  }

  Future<void> setDailyAppBudgetMinutes(int m) async {
    await storage.setDailyAppBudgetMinutes(m);
    await BlockerService.startMonitoring(this);
    notifyListeners();
  }

  int getLimitForApp(String packageName) {
    final direct = storage.getLimitForApp(packageName);
    if (direct != storage.dailyAppBudgetMinutes) return direct;

    if (BlockerService.isTikTokPackage(packageName)) {
      for (final v in BlockerService.tikTokVariants) {
        final vLimit = storage.getAppLimits()[v];
        if (vLimit != null) return vLimit;
      }
    }
    return direct;
  }

  Map<String, int> get appLimits => storage.getAppLimits();

  Future<void> setAppLimit(String packageName, int minutes) async {
    await storage.removePendingAppChange(packageName);
    await storage.setAppLimit(packageName, minutes);

    // Alias TikTok variants so whatever package is installed receives the limit
    if (BlockerService.isTikTokPackage(packageName)) {
      for (final v in BlockerService.tikTokVariants) {
        await storage.setAppLimit(v, minutes);
      }
    }

    await BlockerService.startMonitoring(this);
    notifyListeners();
  }

  Future<void> setFrictionBreathMinutes(int m) async {
    await storage.setFrictionBreathMinutes(m);
    await BlockerService.startMonitoring(this);
    notifyListeners();
  }

  Future<void> setBlockedApps(List<String> apps) async {
    await storage.setBlockedApps(apps);
    await BlockerService.startMonitoring(this);
    notifyListeners();
  }

  Future<void> toggleAppBlocked(String packageName) async {
    final List<String> current = List.from(blockedAppPackages);
    final isTikTok = BlockerService.isTikTokPackage(packageName);

    if (current.contains(packageName)) {
      current.remove(packageName);
      if (isTikTok) {
        current.removeWhere((p) => BlockerService.isTikTokPackage(p));
      }
    } else {
      if (isTikTok) {
        // Prevent duplicate TikTok variants in list
        current.removeWhere((p) => BlockerService.isTikTokPackage(p));
      }
      current.add(packageName);
      await storage.removePendingAppChange(packageName);
    }
    await storage.setBlockedApps(current);
    await BlockerService.startMonitoring(this);
    notifyListeners();
  }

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
    await BlockerService.startMonitoring(this);
    notifyListeners();
  }

  // ── Reset ──
  Future<void> resetAll() async {
    await storage.resetAll();
    notifyListeners();
  }
}
