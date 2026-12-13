import 'dart:math' as math;

/// Primogems from the four daily commissions plus the daily bonus.
const int commissionPrimosPerDay = 60;

/// Primogems Blessing of the Welkin Moon gives each day.
const int welkinPrimosPerDay = 90;

/// The longest projection the planner draws.
const int maxProjectionDays = 730;

/// Where future primogems come from.
class IncomePlan {
  const IncomePlan({
    this.commissions = true,
    this.welkinDays = 0,
    this.abyssPerCycle = 800,
    this.theaterPerCycle = 800,
    this.otherPrimos = 0,
  });

  /// Doing daily commissions every day.
  final bool commissions;

  /// Days of Welkin Moon left (counting from tomorrow).
  final int welkinDays;

  /// Spiral Abyss primogems per reset (resets on the 16th).
  final int abyssPerCycle;

  /// Imaginarium Theater primogems per reset (resets on the 1st).
  final int theaterPerCycle;

  /// Everything else expected before the target date: events, codes,
  /// maintenance compensation, the battle pass. Spread evenly over the days.
  final int otherPrimos;

  IncomePlan copyWith({
    bool? commissions,
    int? welkinDays,
    int? abyssPerCycle,
    int? theaterPerCycle,
    int? otherPrimos,
  }) => IncomePlan(
    commissions: commissions ?? this.commissions,
    welkinDays: welkinDays ?? this.welkinDays,
    abyssPerCycle: abyssPerCycle ?? this.abyssPerCycle,
    theaterPerCycle: theaterPerCycle ?? this.theaterPerCycle,
    otherPrimos: otherPrimos ?? this.otherPrimos,
  );
}

/// Primogems day by day from today until a target date.
class Projection {
  const Projection({
    required this.start,
    required this.cumulative,
    required this.monthResets,
  });

  /// The day the projection starts (today, date only).
  final DateTime start;

  /// cumulative[i] is the total primogems at the end of day i (0 = today).
  final List<int> cumulative;

  /// How many 1st-of-the-month resets fall inside the projection. Each one
  /// restocks the starglitter shop.
  final int monthResets;

  int get days => cumulative.length - 1;
  int get finalPrimos => cumulative.last;
  DateTime dayAt(int i) => DateTime(start.year, start.month, start.day + i);
}

/// Strips the time from [d].
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Whole days from [from] to [to], ignoring time of day and DST shifts.
int daysBetween(DateTime from, DateTime to) {
  final a = DateTime.utc(from.year, from.month, from.day);
  final b = DateTime.utc(to.year, to.month, to.day);
  return b.difference(a).inDays;
}

/// Projects primogems from [today] to [target], starting from [startPrimos].
///
/// Today's income is assumed to be counted in [startPrimos] already; every
/// later day adds its income up to and including the target day.
Projection project({
  required DateTime today,
  required DateTime target,
  required int startPrimos,
  required IncomePlan plan,
}) {
  final start = dateOnly(today);
  final days = daysBetween(start, target).clamp(0, maxProjectionDays);
  final cumulative = List<int>.filled(days + 1, startPrimos);
  var total = startPrimos;
  var monthResets = 0;
  var otherSoFar = 0;
  for (var i = 1; i <= days; i++) {
    final day = DateTime(start.year, start.month, start.day + i);
    var income = 0;
    if (plan.commissions) income += commissionPrimosPerDay;
    if (i <= plan.welkinDays) income += welkinPrimosPerDay;
    if (day.day == 16) income += math.max(0, plan.abyssPerCycle);
    if (day.day == 1) {
      income += math.max(0, plan.theaterPerCycle);
      monthResets++;
    }
    final otherTarget = (math.max(0, plan.otherPrimos) * i / days).round();
    income += otherTarget - otherSoFar;
    otherSoFar = otherTarget;
    total += income;
    cumulative[i] = total;
  }
  return Projection(
    start: start,
    cumulative: cumulative,
    monthResets: monthResets,
  );
}
