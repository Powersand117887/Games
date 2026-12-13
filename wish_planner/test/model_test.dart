import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wish_planner/model/budget.dart';
import 'package:wish_planner/model/gacha.dart';
import 'package:wish_planner/model/income.dart';

/// Independent Monte Carlo of the same rules, used to cross-check the exact
/// dynamic programme. Returns the chance of the goal within [budget] pulls.
double simulate(
  BannerKind kind,
  BannerProgress start,
  int copies,
  int budget, {
  int trials = 40000,
  int seed = 7,
}) {
  final rules = BannerRules.of(kind);
  final rng = math.Random(seed);
  var successes = 0;
  for (var t = 0; t < trials; t++) {
    var p = start;
    var got = 0;
    var pity = p.pity;
    for (var n = 0; n < budget && got < copies; n++) {
      pity++;
      if (rng.nextDouble() < rules.rateAt(pity)) {
        final options = possibleOutcomes(kind, p);
        late FiveStarOutcome outcome;
        if (options.length == 1) {
          outcome = options.single;
        } else if (kind == BannerKind.character) {
          outcome = rng.nextBool() ? options[0] : options[1];
        } else {
          outcome = rng.nextDouble() < 0.375 ? options[0] : options[1];
        }
        p = afterFiveStar(kind, p, outcome);
        pity = 0;
        if (outcome.gotTarget) got++;
      }
    }
    if (got >= copies) successes++;
  }
  return successes / trials;
}

void main() {
  group('rates', () {
    test('character soft and hard pity', () {
      const r = BannerRules.character;
      expect(r.rateAt(1), 0.006);
      expect(r.rateAt(73), 0.006);
      expect(r.rateAt(74), closeTo(0.066, 1e-12));
      expect(r.rateAt(89), closeTo(0.966, 1e-12));
      expect(r.rateAt(90), 1);
    });

    test('weapon soft and hard pity', () {
      const r = BannerRules.weapon;
      expect(r.rateAt(62), 0.007);
      expect(r.rateAt(63), closeTo(0.077, 1e-12));
      expect(r.rateAt(73), closeTo(0.777, 1e-12));
      expect(r.rateAt(74), closeTo(0.812, 1e-12));
      expect(r.rateAt(80), 1);
    });
  });

  group('odds curve', () {
    test('average pulls per 5★ matches the community figure', () {
      // A guaranteed featured 5★ is just "any 5★".
      final curve = OddsCurve.compute(
        BannerKind.character,
        const BannerProgress(guaranteed: true),
        1,
      );
      expect(curve.expectedPulls, closeTo(62.3, 0.1));
      expect(curve.worstCase, 90);
      expect(curve.chanceWithin(89), lessThan(1));
      expect(curve.chanceWithin(90), 1);
    });

    test('featured 5★ from scratch without radiance help', () {
      final curve = OddsCurve.compute(
        BannerKind.character,
        const BannerProgress(),
        1,
      );
      expect(curve.worstCase, 180);
      // 1.5 five-stars on average.
      expect(curve.expectedPulls, closeTo(62.3 * 1.5, 0.3));
    });

    test('radiance counter at 3 means the next 5★ is featured', () {
      final curve = OddsCurve.compute(
        BannerKind.character,
        const BannerProgress(radiance: 3),
        1,
      );
      expect(curve.worstCase, 90);
      expect(curve.expectedPulls, closeTo(62.3, 0.1));
    });

    test('starting pity shortens the wait', () {
      final curve = OddsCurve.compute(
        BannerKind.character,
        const BannerProgress(pity: 80, guaranteed: true),
        1,
      );
      expect(curve.worstCase, 10);
      expect(curve.chanceWithin(10), 1);
      expect(curve.chanceWithin(1), closeTo(0.006 + 0.06 * 8, 1e-9));
    });

    test('curve is monotonic and ends at 1', () {
      for (final kind in BannerKind.values) {
        final max = BannerRules.of(kind).maxCopies;
        final curve = OddsCurve.compute(kind, const BannerProgress(), max);
        for (var n = 1; n < curve.cdf.length; n++) {
          expect(curve.cdf[n], greaterThanOrEqualTo(curve.cdf[n - 1]));
        }
        expect(curve.cdf.last, 1);
      }
    });

    test('pullsForChance inverts chanceWithin', () {
      final curve = OddsCurve.compute(
        BannerKind.character,
        const BannerProgress(pity: 20),
        2,
      );
      final n = curve.pullsForChance(0.5);
      expect(curve.chanceWithin(n), greaterThanOrEqualTo(0.5));
      expect(curve.chanceWithin(n - 1), lessThan(0.5));
    });

    final cases = <(BannerKind, BannerProgress, int, int)>[
      (BannerKind.character, const BannerProgress(), 1, 80),
      (BannerKind.character, const BannerProgress(pity: 40), 1, 60),
      (BannerKind.character, const BannerProgress(radiance: 2), 2, 200),
      (BannerKind.character, const BannerProgress(guaranteed: true), 3, 260),
      (BannerKind.weapon, const BannerProgress(), 1, 90),
      (BannerKind.weapon, const BannerProgress(pity: 30, fatePoint: 1), 1, 40),
      (BannerKind.weapon, const BannerProgress(), 2, 180),
    ];
    for (final (kind, start, copies, budget) in cases) {
      test('exact odds agree with simulation: ${kind.name} pity '
          '${start.pity} g=${start.guaranteed} c=${start.radiance} '
          'f=${start.fatePoint} x$copies in $budget', () {
        final exact = OddsCurve.compute(
          kind,
          start,
          copies,
        ).chanceWithin(budget);
        final sim = simulate(kind, start, copies, budget);
        expect(exact, closeTo(sim, 0.012));
      });
    }

    test('worst case for many copies', () {
      // Lose, guarantee, lose, guarantee, then radiance kicks in at 3.
      expect(
        worstCasePulls(BannerKind.character, const BannerProgress(), 7),
        lessThan(7 * 180),
      );
      expect(
        worstCasePulls(BannerKind.weapon, const BannerProgress(pity: 10), 1),
        150,
      );
    });
  });

  group('outcomes', () {
    test('losing the 50/50 sets the guarantee and raises radiance', () {
      final p = afterFiveStar(
        BannerKind.character,
        const BannerProgress(pity: 77, radiance: 1),
        FiveStarOutcome.lostFiftyFifty,
        pullsAfter: 3,
      );
      expect(p.pity, 3);
      expect(p.guaranteed, isTrue);
      expect(p.radiance, 2);
      expect(possibleOutcomes(BannerKind.character, p), [
        FiveStarOutcome.guarantee,
      ]);
    });

    test('radiance resets the counter to 1', () {
      final p = afterFiveStar(
        BannerKind.character,
        const BannerProgress(radiance: 3),
        FiveStarOutcome.radiance,
      );
      expect(p.radiance, 1);
      expect(p.guaranteed, isFalse);
    });

    test('weapon fate point', () {
      var p = afterFiveStar(
        BannerKind.weapon,
        const BannerProgress(),
        FiveStarOutcome.notCharted,
      );
      expect(p.fatePoint, 1);
      expect(possibleOutcomes(BannerKind.weapon, p), [FiveStarOutcome.charted]);
      p = afterFiveStar(BannerKind.weapon, p, FiveStarOutcome.charted);
      expect(p.fatePoint, 0);
    });
  });

  group('budget', () {
    const noRefunds = RefundRules(starglitterPer4Star: 0, shopFatesLeft: 0);

    test('primogems and fates', () {
      expect(
        affordablePulls(const Wallet(primos: 1600, fates: 3), noRefunds),
        13,
      );
      expect(affordablePulls(const Wallet(primos: 159), noRefunds), 0);
    });

    test('starglitter refunds are counted conservatively', () {
      const rules = RefundRules(starglitterPer4Star: 2, shopFatesLeft: 5);
      // 10 pulls give one guaranteed 4★ = 2 starglitter; with 3 saved that
      // makes 5, which buys one more fate.
      expect(
        affordablePulls(const Wallet(primos: 1600, starglitter: 3), rules),
        11,
      );
      expect(affordablePulls(const Wallet(primos: 1600), rules), 10);
    });

    test('shop limit caps starglitter fates', () {
      const rules = RefundRules(starglitterPer4Star: 0, shopFatesLeft: 2);
      expect(affordablePulls(const Wallet(starglitter: 100), rules), 2);
    });

    test('primogems needed', () {
      expect(primosNeededFor(10, const Wallet(primos: 1600), noRefunds), 0);
      expect(primosNeededFor(10, const Wallet(primos: 1500), noRefunds), 100);
      expect(primosNeededFor(10, const Wallet(fates: 4), noRefunds), 960);
      const rules = RefundRules(starglitterPer4Star: 5, shopFatesLeft: 5);
      // The 4★ at pull 10 refunds 5 starglitter, which buys pull 11.
      expect(primosNeededFor(11, const Wallet(), rules), 1600);
    });
  });

  group('income', () {
    test('dailies, welkin and monthly resets', () {
      final p = project(
        today: DateTime(2026, 12, 13, 18, 30),
        target: DateTime(2027, 1, 2),
        startPrimos: 1000,
        plan: const IncomePlan(
          welkinDays: 5,
          abyssPerCycle: 800,
          theaterPerCycle: 600,
        ),
      );
      expect(p.days, 20);
      // 20 days of commissions, 5 of welkin, abyss on Dec 16,
      // theater on Jan 1.
      expect(p.finalPrimos, 1000 + 20 * 60 + 5 * 90 + 800 + 600);
      expect(p.monthResets, 1);
      expect(p.cumulative.first, 1000);
    });

    test('other primogems are spread and add up exactly', () {
      final p = project(
        today: DateTime(2026, 3, 2),
        target: DateTime(2026, 3, 9),
        startPrimos: 0,
        plan: const IncomePlan(
          commissions: false,
          abyssPerCycle: 0,
          theaterPerCycle: 0,
          otherPrimos: 1000,
        ),
      );
      expect(p.finalPrimos, 1000);
      for (var i = 1; i < p.cumulative.length; i++) {
        expect(p.cumulative[i], greaterThanOrEqualTo(p.cumulative[i - 1]));
      }
    });

    test('target in the past projects nothing', () {
      final p = project(
        today: DateTime(2026, 5, 5),
        target: DateTime(2026, 5, 1),
        startPrimos: 42,
        plan: const IncomePlan(),
      );
      expect(p.days, 0);
      expect(p.finalPrimos, 42);
    });
  });
}
