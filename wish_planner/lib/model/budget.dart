/// Primogems per Intertwined Fate.
const int primosPerPull = 160;

/// Masterless Starglitter per Intertwined Fate in the shop.
const int starglitterPerFate = 5;

/// Intertwined Fates the starglitter shop sells each month.
const int shopFatesPerMonth = 5;

/// Wish currency a player has.
class Wallet {
  const Wallet({this.primos = 0, this.fates = 0, this.starglitter = 0});

  final int primos;
  final int fates;
  final int starglitter;

  Wallet copyWith({int? primos, int? fates, int? starglitter}) => Wallet(
    primos: primos ?? this.primos,
    fates: fates ?? this.fates,
    starglitter: starglitter ?? this.starglitter,
  );
}

/// How starglitter turns back into pulls.
class RefundRules {
  const RefundRules({
    this.starglitterPer4Star = 2,
    this.shopFatesLeft = shopFatesPerMonth,
  });

  /// Starglitter each 4★ gives back: 0 for new 4★s, 2 for most duplicates,
  /// 5 for 4★ characters already at C6.
  final int starglitterPer4Star;

  /// Intertwined Fates still for sale in the starglitter shop.
  final int shopFatesLeft;

  RefundRules copyWith({int? starglitterPer4Star, int? shopFatesLeft}) =>
      RefundRules(
        starglitterPer4Star: starglitterPer4Star ?? this.starglitterPer4Star,
        shopFatesLeft: shopFatesLeft ?? this.shopFatesLeft,
      );
}

/// How many pulls [wallet] pays for.
///
/// Spends fates, then primogems, then starglitter (limited by what the shop
/// has left). Refunds are counted conservatively: only the 4★ that pity
/// guarantees every 10 pulls, never a lucky early one, and no 5★ refunds.
int affordablePulls(Wallet wallet, RefundRules rules, {int limit = 200000}) {
  var fates = wallet.fates + wallet.primos ~/ primosPerPull;
  var starglitter = wallet.starglitter;
  var shop = rules.shopFatesLeft;
  var pulls = 0;
  var sinceFourStar = 0;

  // Without refunds or shop fates there is nothing to simulate.
  if (shop <= 0 || (rules.starglitterPer4Star <= 0 && starglitter < 5)) {
    return fates.clamp(0, limit);
  }

  while (pulls < limit) {
    if (fates == 0) {
      if (shop > 0 && starglitter >= starglitterPerFate) {
        starglitter -= starglitterPerFate;
        shop--;
        fates++;
      } else {
        break;
      }
    }
    fates--;
    pulls++;
    sinceFourStar++;
    if (sinceFourStar == 10) {
      sinceFourStar = 0;
      starglitter += rules.starglitterPer4Star;
    }
  }
  return pulls;
}

/// Extra primogems needed on top of [wallet] to afford [pulls] pulls.
int primosNeededFor(int pulls, Wallet wallet, RefundRules rules) {
  if (pulls <= 0) return 0;
  if (affordablePulls(wallet, rules, limit: pulls) >= pulls) return 0;
  var lo = 1, hi = pulls * primosPerPull;
  while (lo < hi) {
    final mid = (lo + hi) >> 1;
    final w = wallet.copyWith(primos: wallet.primos + mid);
    if (affordablePulls(w, rules, limit: pulls) >= pulls) {
      hi = mid;
    } else {
      lo = mid + 1;
    }
  }
  return lo;
}
