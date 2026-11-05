class TimeUtils {
  /// Injectable clock provider for testing time shifts and midnight transitions deterministically.
  static DateTime Function() nowProvider = () => DateTime.now();

  /// Returns the current time according to the active [nowProvider].
  static DateTime get now => nowProvider();

  /// Formats a DateTime into an ISO local calendar date key (yyyy-MM-dd).
  /// Never uses UTC so that local days (midnight to midnight) remain strictly consistent.
  static String toLocalDateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Current day local date key (yyyy-MM-dd).
  static String get todayLocalDateKey => toLocalDateKey(now);

  /// Parses an ISO local calendar date key (yyyy-MM-dd) into a local DateTime at 00:00:00.000.
  static DateTime fromLocalDateKey(String key) {
    final parts = key.split('-');
    if (parts.length == 3) {
      final y = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final d = int.tryParse(parts[2]);
      if (y != null && m != null && d != null) {
        return DateTime(y, m, d, 0, 0, 0, 0);
      }
    }
    return startOfToday;
  }

  /// Returns the start of the specified day (00:00:00.000 local time).
  static DateTime startOfDay(DateTime dt) {
    return DateTime(dt.year, dt.month, dt.day, 0, 0, 0, 0);
  }

  /// Returns the end of the specified day (23:59:59.999 local time).
  static DateTime endOfDay(DateTime dt) {
    return DateTime(dt.year, dt.month, dt.day, 23, 59, 59, 999);
  }

  /// Returns the start of today (midnight 00:00:00.000 local time).
  static DateTime get startOfToday {
    final n = now;
    return DateTime(n.year, n.month, n.day, 0, 0, 0);
  }

  /// Returns the end of today (23:59:59.999 local time).
  static DateTime get endOfToday {
    final n = now;
    return DateTime(n.year, n.month, n.day, 23, 59, 59, 999);
  }

  /// Returns the start of yesterday (00:00:00.000 local time).
  static DateTime get startOfYesterday {
    final n = now;
    final y = n.subtract(const Duration(days: 1));
    return DateTime(y.year, y.month, y.day, 0, 0, 0);
  }

  /// Returns the end of yesterday (23:59:59.999 local time).
  static DateTime get endOfYesterday {
    final n = now;
    final y = n.subtract(const Duration(days: 1));
    return DateTime(y.year, y.month, y.day, 23, 59, 59, 999);
  }

  /// Returns the start of the current calendar week (Monday 00:00:00.000).
  static DateTime get startOfCurrentWeek {
    final n = now;
    final monday = n.subtract(Duration(days: n.weekday - 1));
    return DateTime(monday.year, monday.month, monday.day, 0, 0, 0);
  }

  /// Returns the end of the current calendar week (Sunday 23:59:59.999).
  static DateTime get endOfCurrentWeek {
    final n = now;
    final monday = n.subtract(Duration(days: n.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    return DateTime(sunday.year, sunday.month, sunday.day, 23, 59, 59, 999);
  }

  /// Returns the start of the previous calendar week (Previous Monday 00:00:00.000).
  static DateTime get startOfPreviousWeek {
    final n = now;
    final monday = n.subtract(Duration(days: n.weekday - 1));
    final prevMonday = monday.subtract(const Duration(days: 7));
    return DateTime(prevMonday.year, prevMonday.month, prevMonday.day, 0, 0, 0);
  }

  /// Returns the end of the previous calendar week (Previous Sunday 23:59:59.999).
  static DateTime get endOfPreviousWeek {
    final n = now;
    final monday = n.subtract(Duration(days: n.weekday - 1));
    final prevSunday = monday.subtract(const Duration(days: 1));
    return DateTime(
      prevSunday.year,
      prevSunday.month,
      prevSunday.day,
      23,
      59,
      59,
      999,
    );
  }

  /// Returns the start of 6 days ago (start of 7-day rolling window: 6 days ago + today).
  static DateTime get startOfSevenDaysAgo {
    final n = now;
    final sevenDaysAgo = n.subtract(const Duration(days: 6));
    return DateTime(
      sevenDaysAgo.year,
      sevenDaysAgo.month,
      sevenDaysAgo.day,
      0,
      0,
      0,
    );
  }

  /// Exact deterministic conversions:
  /// Raw duration in milliseconds -> minutes
  static double msToMinutes(num ms) => ms / (1000 * 60);

  /// Raw duration in milliseconds -> hours (converted only once)
  static double msToHours(num ms) => ms / (1000 * 60 * 60);

  /// Somali weekday short name (2 letters)
  static String somaliWeekdayShort(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Is';
      case DateTime.tuesday:
        return 'Ta';
      case DateTime.wednesday:
        return 'Ar';
      case DateTime.thursday:
        return 'Kh';
      case DateTime.friday:
        return 'Ji';
      case DateTime.saturday:
        return 'Sa';
      case DateTime.sunday:
        return 'Ax';
      default:
        return '';
    }
  }

  /// Somali weekday full name
  static String somaliWeekdayFull(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Isnin';
      case DateTime.tuesday:
        return 'Talaado';
      case DateTime.wednesday:
        return 'Arbaco';
      case DateTime.thursday:
        return 'Khamiis';
      case DateTime.friday:
        return 'Jimce';
      case DateTime.saturday:
        return 'Sabti';
      case DateTime.sunday:
        return 'Axad';
      default:
        return '';
    }
  }
}
