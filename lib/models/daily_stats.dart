/// Represents daily focus statistics.
class DailyStats {
  final DateTime date;
  final int totalFocusMinutes;
  final int sessionsCompleted;
  final int sessionsAbandoned;
  final int streak;

  DailyStats({
    required this.date,
    required this.totalFocusMinutes,
    required this.sessionsCompleted,
    required this.sessionsAbandoned,
    required this.streak,
  });

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'totalFocusMinutes': totalFocusMinutes,
    'sessionsCompleted': sessionsCompleted,
    'sessionsAbandoned': sessionsAbandoned,
    'streak': streak,
  };

  factory DailyStats.fromJson(Map<String, dynamic> json) => DailyStats(
    date: DateTime.parse(json['date'] as String),
    totalFocusMinutes: json['totalFocusMinutes'] as int,
    sessionsCompleted: json['sessionsCompleted'] as int,
    sessionsAbandoned: json['sessionsAbandoned'] as int,
    streak: json['streak'] as int,
  );
}
