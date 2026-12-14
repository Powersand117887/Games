import 'income.dart';

/// One day in the primogem diary.
class DayEntry {
  DayEntry({
    required this.date,
    required this.opening,
    required this.closing,
    this.earned = 0,
  });

  /// The calendar day, at midnight local time.
  final DateTime date;

  /// Primogems at the start of the day: what the player had the day before.
  int opening;

  /// Primogems at the end of the day, or now for today.
  int closing;

  /// Primogems the player logged as earned that day.
  int earned;

  /// How the total moved over the day, earnings and spending together.
  int get change => closing - opening;

  /// Primogems that went out that day: pulls, or a total set lower by hand.
  int get spent => (opening + earned - closing).clamp(0, 1 << 31);

  Map<String, Object?> toJson() => {
    'date': date.toIso8601String().substring(0, 10),
    'open': opening,
    'close': closing,
    'earned': earned,
  };

  static DayEntry? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final date = DateTime.tryParse('${raw['date']}');
    if (date == null) return null;
    int n(Object? v) => v is num ? v.round().clamp(0, 1 << 31) : 0;
    return DayEntry(
      date: dateOnly(date),
      opening: n(raw['open']),
      closing: n(raw['close']),
      earned: n(raw['earned']),
    );
  }
}

/// Totals over the last few days of the diary.
class DiaryStats {
  const DiaryStats({
    required this.days,
    required this.earned,
    required this.bestDay,
    required this.streak,
  });

  /// How many days the window covers.
  final int days;

  /// Primogems earned in the window.
  final int earned;

  /// The most earned on one day in the window.
  final int bestDay;

  /// Days in a row, ending today or yesterday, with something earned.
  final int streak;

  double get perDay => days == 0 ? 0 : earned / days;

  static DiaryStats of(List<DayEntry> diary, DateTime today, {int days = 7}) {
    final from = DateTime(today.year, today.month, today.day - (days - 1));
    var earned = 0, best = 0;
    final byDay = <DateTime, int>{};
    for (final e in diary) {
      byDay[e.date] = e.earned;
      if (!e.date.isBefore(from) && !e.date.isAfter(today)) {
        earned += e.earned;
        if (e.earned > best) best = e.earned;
      }
    }
    var streak = 0;
    var day = today;
    // Today does not break the streak before the player logs it.
    if ((byDay[day] ?? 0) == 0) {
      day = DateTime(day.year, day.month, day.day - 1);
    }
    while ((byDay[day] ?? 0) > 0) {
      streak++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return DiaryStats(
      days: days,
      earned: earned,
      bestDay: best,
      streak: streak,
    );
  }
}
