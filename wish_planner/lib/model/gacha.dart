import 'dart:math' as math;
import 'dart:typed_data';

/// Which event wish the numbers are for.
enum BannerKind { character, weapon }

/// Pity rules for one banner type.
///
/// Hard pity and base rates are published in-game. The soft pity ramp is the
/// community model fitted to millions of recorded pulls; the game does not
/// publish it, so the app labels it as an estimate.
class BannerRules {
  const BannerRules._({
    required this.kind,
    required this.hardPity,
    required this.softPityStart,
    required this.baseRate,
    required this.maxCopies,
  });

  final BannerKind kind;

  /// The pull (counted since the last 5★) that is always a 5★.
  final int hardPity;

  /// The first pull whose 5★ rate is boosted.
  final int softPityStart;

  /// 5★ rate before soft pity.
  final double baseRate;

  /// Copies worth planning for: C0–C6 for characters, R1–R5 for weapons.
  final int maxCopies;

  static const character = BannerRules._(
    kind: BannerKind.character,
    hardPity: 90,
    softPityStart: 74,
    baseRate: 0.006,
    maxCopies: 7,
  );

  static const weapon = BannerRules._(
    kind: BannerKind.weapon,
    hardPity: 80,
    softPityStart: 63,
    baseRate: 0.007,
    maxCopies: 5,
  );

  static BannerRules of(BannerKind kind) =>
      kind == BannerKind.character ? character : weapon;

  /// Chance that pull number [pull] (1 = first pull after a 5★) is a 5★.
  double rateAt(int pull) {
    if (pull >= hardPity) return 1;
    if (pull < softPityStart) return baseRate;
    switch (kind) {
      case BannerKind.character:
        // +6% per pull from pull 74.
        return math.min(1, baseRate + 0.06 * (pull - 73));
      case BannerKind.weapon:
        // +7% per pull from 63 to 73, then +3.5% per pull.
        if (pull <= 73) return math.min(1, baseRate + 0.07 * (pull - 62));
        return math.min(1, baseRate + 0.07 * 11 + 0.035 * (pull - 73));
    }
  }

  /// Label for "N copies": C0–C6 or R1–R5.
  String copiesLabel(int copies) =>
      kind == BannerKind.character ? 'C${copies - 1}' : 'R$copies';
}

/// Where a player stands on one banner.
class BannerProgress {
  const BannerProgress({
    this.pity = 0,
    this.guaranteed = false,
    this.radiance = 0,
    this.fatePoint = 0,
  });

  /// Pulls made since the last 5★.
  final int pity;

  /// Character banner: the last 50/50 was lost, so the next 5★ is featured.
  final bool guaranteed;

  /// Character banner: Capturing Radiance counter, 0–3 (community model).
  final int radiance;

  /// Weapon banner: Epitomized Path fate points, 0 or 1.
  final int fatePoint;

  BannerProgress copyWith({
    int? pity,
    bool? guaranteed,
    int? radiance,
    int? fatePoint,
  }) => BannerProgress(
    pity: pity ?? this.pity,
    guaranteed: guaranteed ?? this.guaranteed,
    radiance: radiance ?? this.radiance,
    fatePoint: fatePoint ?? this.fatePoint,
  );

  /// The same progress with every field clamped into its legal range.
  BannerProgress clampedFor(BannerRules rules) => BannerProgress(
    pity: pity.clamp(0, rules.hardPity - 1),
    guaranteed: guaranteed,
    radiance: radiance.clamp(0, 3),
    fatePoint: fatePoint.clamp(0, 1),
  );

  /// Whether the next 5★ on this banner is certain to be the one you want.
  bool targetGuaranteed(BannerKind kind) => kind == BannerKind.character
      ? guaranteed || radiance >= 3
      : fatePoint >= 1;

  @override
  bool operator ==(Object other) =>
      other is BannerProgress &&
      other.pity == pity &&
      other.guaranteed == guaranteed &&
      other.radiance == radiance &&
      other.fatePoint == fatePoint;

  @override
  int get hashCode => Object.hash(pity, guaranteed, radiance, fatePoint);
}

/// How a 5★ turned out, as the player reports it.
enum FiveStarOutcome {
  /// Character: won the 50/50 normally.
  wonFiftyFifty,

  /// Character: won through Capturing Radiance (counter was at 3).
  radiance,

  /// Character: featured because the previous 50/50 was lost.
  guarantee,

  /// Character: lost the 50/50 to a standard 5★.
  lostFiftyFifty,

  /// Weapon: got the charted weapon.
  charted,

  /// Weapon: got a different 5★ (gains a fate point).
  notCharted,
}

extension FiveStarOutcomeInfo on FiveStarOutcome {
  bool get gotTarget =>
      this != FiveStarOutcome.lostFiftyFifty &&
      this != FiveStarOutcome.notCharted;

  String get label => switch (this) {
    FiveStarOutcome.wonFiftyFifty => 'Won the 50/50',
    FiveStarOutcome.radiance => 'Capturing Radiance',
    FiveStarOutcome.guarantee => 'Guaranteed',
    FiveStarOutcome.lostFiftyFifty => 'Lost the 50/50',
    FiveStarOutcome.charted => 'Charted weapon',
    FiveStarOutcome.notCharted => 'Other 5★ weapon',
  };
}

/// What the next 5★ on a banner can turn out as, given current progress.
List<FiveStarOutcome> possibleOutcomes(BannerKind kind, BannerProgress p) {
  if (kind == BannerKind.weapon) {
    return p.fatePoint >= 1
        ? const [FiveStarOutcome.charted]
        : const [FiveStarOutcome.charted, FiveStarOutcome.notCharted];
  }
  if (p.guaranteed) return const [FiveStarOutcome.guarantee];
  if (p.radiance >= 3) return const [FiveStarOutcome.radiance];
  return const [FiveStarOutcome.wonFiftyFifty, FiveStarOutcome.lostFiftyFifty];
}

/// Progress after a 5★ with [outcome], with [pullsAfter] pulls already made
/// after it (for a 5★ in the middle of a 10-pull).
BannerProgress afterFiveStar(
  BannerKind kind,
  BannerProgress p,
  FiveStarOutcome outcome, {
  int pullsAfter = 0,
}) {
  final pity = math.max(0, pullsAfter);
  switch (outcome) {
    case FiveStarOutcome.wonFiftyFifty:
      return p.copyWith(
        pity: pity,
        guaranteed: false,
        radiance: math.max(0, p.radiance - 1),
      );
    case FiveStarOutcome.radiance:
      return p.copyWith(pity: pity, guaranteed: false, radiance: 1);
    case FiveStarOutcome.guarantee:
      return p.copyWith(pity: pity, guaranteed: false);
    case FiveStarOutcome.lostFiftyFifty:
      return p.copyWith(
        pity: pity,
        guaranteed: true,
        radiance: math.min(3, p.radiance + 1),
      );
    case FiveStarOutcome.charted:
      return p.copyWith(pity: pity, fatePoint: 0);
    case FiveStarOutcome.notCharted:
      return p.copyWith(pity: pity, fatePoint: 1);
  }
}

/// The most pulls that could possibly be needed for [copies] copies of the
/// featured 5★ (every 5★ at hard pity, every coin flip lost).
int worstCasePulls(BannerKind kind, BannerProgress start, int copies) {
  final rules = BannerRules.of(kind);
  var p = start.clampedFor(rules);
  var pulls = 0;
  var left = copies;
  var first = true;
  while (left > 0) {
    pulls += rules.hardPity - (first ? p.pity : 0);
    first = false;
    final outcomes = possibleOutcomes(kind, p);
    // The worst case takes the losing outcome whenever there is one.
    final worst = outcomes.last;
    p = afterFiveStar(kind, p, worst);
    if (worst.gotTarget) left--;
  }
  return pulls;
}

/// The chance of having [copies] copies of the featured 5★ after each number
/// of further pulls, computed exactly over every pity state (no sampling).
class OddsCurve {
  OddsCurve._(this.cdf);

  /// cdf[n] is the chance of reaching the goal within n more pulls.
  /// The last entry is the worst case, where the chance is exactly 1.
  final Float64List cdf;

  int get worstCase => cdf.length - 1;

  double chanceWithin(int pulls) {
    if (pulls <= 0) return cdf[0];
    if (pulls >= cdf.length) return 1;
    return cdf[pulls];
  }

  /// The fewest pulls that give at least [chance] of reaching the goal.
  int pullsForChance(double chance) {
    if (chance <= 0) return 0;
    var lo = 0, hi = cdf.length - 1;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (cdf[mid] >= chance - 1e-12) {
        hi = mid;
      } else {
        lo = mid + 1;
      }
    }
    return lo;
  }

  /// Average number of pulls needed.
  double get expectedPulls {
    var sum = 0.0;
    for (var n = 0; n < cdf.length - 1; n++) {
      sum += 1 - cdf[n];
    }
    return sum;
  }

  /// Computes the curve for [copies] copies on [kind] from [start].
  factory OddsCurve.compute(BannerKind kind, BannerProgress start, int copies) {
    final rules = BannerRules.of(kind);
    final s = start.clampedFor(rules);
    copies = copies.clamp(1, rules.maxCopies);
    final worst = worstCasePulls(kind, s, copies);
    final cdf = Float64List(worst + 1);

    final h = rules.hardPity;
    final rates = Float64List(h + 1);
    for (var pull = 1; pull <= h; pull++) {
      rates[pull] = rules.rateAt(pull);
    }

    if (kind == BannerKind.character) {
      _characterDp(s, copies, h, rates, cdf);
    } else {
      _weaponDp(s, copies, h, rates, cdf);
    }
    // Every path ends by the worst case; pin it against rounding drift.
    cdf[worst] = 1;
    for (var n = 1; n <= worst; n++) {
      if (cdf[n] < cdf[n - 1]) cdf[n] = cdf[n - 1];
      if (cdf[n] > 1) cdf[n] = 1;
    }
    return OddsCurve._(cdf);
  }

  // State: copies obtained k, radiance counter c (0–3), guaranteed g, pity p.
  static void _characterDp(
    BannerProgress s,
    int copies,
    int h,
    Float64List rates,
    Float64List cdf,
  ) {
    int idx(int k, int c, int g, int p) => ((k * 4 + c) * 2 + g) * h + p;
    final size = copies * 4 * 2 * h;
    var cur = Float64List(size);
    var next = Float64List(size);
    cur[idx(0, s.radiance, s.guaranteed ? 1 : 0, s.pity)] = 1;
    var done = 0.0;

    for (var n = 1; n < cdf.length; n++) {
      next.fillRange(0, size, 0);
      var finished = 0.0;
      var alive = 0.0;
      for (var k = 0; k < copies; k++) {
        for (var c = 0; c < 4; c++) {
          for (var g = 0; g < 2; g++) {
            final base = idx(k, c, g, 0);
            for (var p = 0; p < h; p++) {
              final m = cur[base + p];
              if (m == 0) continue;
              alive += m;
              final q = rates[p + 1];
              if (q < 1) next[base + p + 1] += m * (1 - q);
              final hit = m * q;

              void featured(double mass, int newC) {
                if (k + 1 >= copies) {
                  finished += mass;
                } else {
                  next[idx(k + 1, newC, 0, 0)] += mass;
                }
              }

              if (g == 1) {
                featured(hit, c);
              } else if (c >= 3) {
                featured(hit, 1);
              } else {
                featured(hit * 0.5, c > 0 ? c - 1 : 0);
                next[idx(k, c + 1, 1, 0)] += hit * 0.5;
              }
            }
          }
        }
      }
      done += finished;
      cdf[n] = done;
      final t = cur;
      cur = next;
      next = t;
      if (alive - finished < 1e-15) {
        for (var r = n + 1; r < cdf.length; r++) {
          cdf[r] = 1;
        }
        break;
      }
    }
  }

  // State: copies obtained k, fate point f (0–1), pity p.
  static void _weaponDp(
    BannerProgress s,
    int copies,
    int h,
    Float64List rates,
    Float64List cdf,
  ) {
    int idx(int k, int f, int p) => (k * 2 + f) * h + p;
    final size = copies * 2 * h;
    var cur = Float64List(size);
    var next = Float64List(size);
    cur[idx(0, s.fatePoint, s.pity)] = 1;
    var done = 0.0;
    // 75% the 5★ is one of the two featured weapons, then 50% it is yours.
    const chartedChance = 0.375;

    for (var n = 1; n < cdf.length; n++) {
      next.fillRange(0, size, 0);
      var finished = 0.0;
      var alive = 0.0;
      for (var k = 0; k < copies; k++) {
        for (var f = 0; f < 2; f++) {
          final base = idx(k, f, 0);
          for (var p = 0; p < h; p++) {
            final m = cur[base + p];
            if (m == 0) continue;
            alive += m;
            final q = rates[p + 1];
            if (q < 1) next[base + p + 1] += m * (1 - q);
            final hit = m * q;
            final win = f == 1 ? hit : hit * chartedChance;
            if (k + 1 >= copies) {
              finished += win;
            } else {
              next[idx(k + 1, 0, 0)] += win;
            }
            if (f == 0) next[idx(k, 1, 0)] += hit - win;
          }
        }
      }
      done += finished;
      cdf[n] = done;
      final t = cur;
      cur = next;
      next = t;
      if (alive - finished < 1e-15) {
        for (var r = n + 1; r < cdf.length; r++) {
          cdf[r] = 1;
        }
        break;
      }
    }
  }
}
