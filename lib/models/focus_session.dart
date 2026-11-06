/// Represents a completed Pomodoro focus session.
class FocusSession {
  final DateTime startTime;
  final int durationMinutes;
  final String goal;
  final bool completed;

  FocusSession({
    required this.startTime,
    required this.durationMinutes,
    required this.goal,
    required this.completed,
  });

  Map<String, dynamic> toJson() => {
    'startTime': startTime.toIso8601String(),
    'durationMinutes': durationMinutes,
    'goal': goal,
    'completed': completed,
  };

  Map<String, dynamic> toMap() => toJson();

  factory FocusSession.fromJson(Map<String, dynamic> json) => FocusSession(
    startTime: DateTime.parse(json['startTime'] as String),
    durationMinutes: json['durationMinutes'] as int,
    goal: json['goal'] as String,
    completed: json['completed'] as bool,
  );

  factory FocusSession.fromMap(Map<String, dynamic> map) =>
      FocusSession.fromJson(map);
}
