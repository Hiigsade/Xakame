import 'package:flutter/material.dart';
import '../theme/xakame_theme.dart';

enum LevelTier { baadidoon, dadaale, xakameeye, halyey }

class UserLevel {
  final LevelTier tier;
  final String title;
  final String subtitle;
  final String badge;
  final Color color;
  final double maxDailyHours;
  final int minStreakDays;

  const UserLevel({
    required this.tier,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.color,
    required this.maxDailyHours,
    required this.minStreakDays,
  });

  static const List<UserLevel> allLevels = [
    UserLevel(
      tier: LevelTier.baadidoon,
      title: 'Baadi-doon',
      subtitle: 'Bilowga dariiqa xorriyadda waqtiga',
      badge: '🥉',
      color: Color(0xFFCD7F32),
      maxDailyHours: 12.0,
      minStreakDays: 0,
    ),
    UserLevel(
      tier: LevelTier.dadaale,
      title: 'Dadaale',
      subtitle: 'Isticmaalka oo ka hooseeya 5 saacadood',
      badge: '🥈',
      color: Color(0xFFC0C0C0),
      maxDailyHours: 5.0,
      minStreakDays: 3,
    ),
    UserLevel(
      tier: LevelTier.xakameeye,
      title: 'Xakameeye',
      subtitle: 'Isticmaalka oo ka hooseeya 3.5 saacadood',
      badge: '🥇',
      color: XakameTheme.amber,
      maxDailyHours: 3.5,
      minStreakDays: 7,
    ),
    UserLevel(
      tier: LevelTier.halyey,
      title: 'Halyey / Gob',
      subtitle: 'Sayidka waqtigiisa (< 2 saacadood maalintii)',
      badge: '👑',
      color: Colors.greenAccent,
      maxDailyHours: 2.0,
      minStreakDays: 14,
    ),
  ];

  static UserLevel calculateLevel({
    required double averageDailyHours,
    required int streakDays,
  }) {
    if (averageDailyHours <= 2.0 && streakDays >= 14) {
      return allLevels[3]; // Halyey
    } else if (averageDailyHours <= 3.5 && streakDays >= 7) {
      return allLevels[2]; // Xakameeye
    } else if (averageDailyHours <= 5.0 && streakDays >= 3) {
      return allLevels[1]; // Dadaale
    } else {
      return allLevels[0]; // Baadi-doon
    }
  }

  UserLevel? get nextLevel {
    final idx = allLevels.indexOf(this);
    if (idx < allLevels.length - 1) {
      return allLevels[idx + 1];
    }
    return null;
  }

  double calculateProgress({
    required double averageDailyHours,
    required int streakDays,
  }) {
    final next = nextLevel;
    if (next == null) return 1.0; // Max level

    double hourProgress = 0.0;
    if (averageDailyHours <= next.maxDailyHours) {
      hourProgress = 1.0;
    } else if (averageDailyHours >= maxDailyHours) {
      hourProgress = 0.0;
    } else {
      hourProgress =
          (maxDailyHours - averageDailyHours) /
          (maxDailyHours - next.maxDailyHours);
    }

    double streakProgress = 0.0;
    if (next.minStreakDays == 0) {
      streakProgress = 1.0;
    } else {
      streakProgress = (streakDays / next.minStreakDays).clamp(0.0, 1.0);
    }

    return ((hourProgress * 0.6) + (streakProgress * 0.4)).clamp(0.05, 1.0);
  }
}
