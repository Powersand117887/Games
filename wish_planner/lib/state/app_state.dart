import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../model/budget.dart';
import '../model/diary.dart';
import '../model/gacha.dart';
import '../model/income.dart';
import 'storage.dart';

/// Accent colours, one per element.
enum ElementAccent { anemo, geo, electro, dendro, hydro, pyro, cryo }

/// Per-banner settings and progress.
class BannerData {
  BannerData({
    this.progress = const BannerProgress(),
    this.goalCopies = 1,
    this.target = '',
    this.portrait,
  });

  BannerProgress progress;

  /// How many copies of the featured 5★ the player wants.
  int goalCopies;

  /// Name of what the player is saving for, free text.
  String target;

  /// Path of a picture the player chose, stored in app storage.
  String? portrait;

  Map<String, Object?> toJson() => {
    'pity': progress.pity,
    'guaranteed': progress.guaranteed,
    'radiance': progress.radiance,
    'fatePoint': progress.fatePoint,
    'goal': goalCopies,
    'target': target,
    if (portrait != null) 'portrait': portrait,
  };

  static BannerData fromJson(Object? raw, BannerKind kind) {
    final j = raw is Map ? raw : const {};
    final rules = BannerRules.of(kind);
    return BannerData(
      progress: BannerProgress(
        pity: _int(j['pity'], 0),
        guaranteed: j['guaranteed'] == true,
        radiance: _int(j['radiance'], 0),
        fatePoint: _int(j['fatePoint'], 0),
      ).clampedFor(rules),
      goalCopies: _int(j['goal'], 1).clamp(1, rules.maxCopies),
      target: j['target'] is String ? j['target'] as String : '',
      portrait: j['portrait'] is String ? j['portrait'] as String : null,
    );
  }
}

/// One logged 5★.
class FiveStarEntry {
  const FiveStarEntry({
    required this.when,
    required this.banner,
    required this.pity,
    required this.outcome,
  });

  final DateTime when;
  final BannerKind banner;

  /// The pull the 5★ landed on, or 0 if unknown.
  final int pity;
  final FiveStarOutcome outcome;

  Map<String, Object?> toJson() => {
    't': when.toIso8601String(),
    'b': banner.name,
    'pity': pity,
    'o': outcome.name,
  };

  static FiveStarEntry? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final when = DateTime.tryParse('${raw['t']}');
    final banner = _enum(BannerKind.values, raw['b']);
    final outcome = _enum(FiveStarOutcome.values, raw['o']);
    if (when == null || banner == null || outcome == null) return null;
    return FiveStarEntry(
      when: when,
      banner: banner,
      pity: _int(raw['pity'], 0),
      outcome: outcome,
    );
  }
}

/// What happened when pulls were logged, for feedback in the UI.
class PullLogResult {
  const PullLogResult({
    required this.enteredSoftPity,
    required this.reachedHardPity,
    required this.shortBy,
  });

  /// The next pull is now boosted, and was not before.
  final bool enteredSoftPity;

  /// Pity is at its cap: the next pull is a guaranteed 5★.
  final bool reachedHardPity;

  /// Pulls that could not be paid from the wallet.
  final int shortBy;
}

/// Everything the app knows, saved on the device.
class AppState extends ChangeNotifier {
  AppState(this._storage, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Storage _storage;
  final DateTime Function() _clock;
  Timer? _saveTimer;
  bool _loaded = false;
  bool get loaded => _loaded;

  // Wallet.
  int primos = 0;
  int fates = 0;
  int starglitter = 0;

  // Refund rules.
  int starglitterPer4Star = 2;
  int _shopFatesLeft = shopFatesPerMonth;
  int _shopMonth = 0;

  // Banners.
  BannerKind banner = BannerKind.character;
  final Map<BannerKind, BannerData> banners = {
    BannerKind.character: BannerData(),
    BannerKind.weapon: BannerData(),
  };
  bool deductOnLog = true;
  final List<FiveStarEntry> history = [];

  // Primogem diary, oldest day first.
  final List<DayEntry> diary = [];
  int _lastPrimos = 0;

  // Savings.
  DateTime? _target;
  bool commissions = true;
  int _welkinDays = 0;
  DateTime? _welkinSetOn;
  int abyssPerCycle = 800;
  int theaterPerCycle = 800;
  int otherPrimos = 0;

  // Look and feel.
  ElementAccent accent = ElementAccent.hydro;
  bool amoled = false;
  bool effects = true;
  bool haptics = true;

  String? _undoSnapshot;
  String? undoLabel;

  DateTime get today => dateOnly(_clock());

  // ---------------------------------------------------------------------
  // Derived values.

  BannerData get current => banners[banner]!;
  BannerRules get rules => BannerRules.of(banner);
  BannerData dataFor(BannerKind kind) => banners[kind]!;

  Wallet get wallet =>
      Wallet(primos: primos, fates: fates, starglitter: starglitter);

  int _monthKey(DateTime d) => d.year * 12 + d.month;

  /// Shop fates left; the shop restocks on the 1st of each month.
  int get shopFatesLeft =>
      _shopMonth == _monthKey(today) ? _shopFatesLeft : shopFatesPerMonth;

  RefundRules get refunds => RefundRules(
    starglitterPer4Star: starglitterPer4Star,
    shopFatesLeft: shopFatesLeft,
  );

  /// Pulls the current wallet pays for.
  int get pullsNow => affordablePulls(wallet, refunds);

  /// Extra primogems needed now for [pulls] pulls.
  int primosFor(int pulls) => primosNeededFor(pulls, wallet, refunds);

  // Insertion-ordered, so the first key is the least recently used.
  final _oddsCache = <String, OddsCurve>{};

  /// Exact odds for [copies] copies on [kind] from its current progress.
  OddsCurve odds(BannerKind kind, [int? copies]) {
    final data = dataFor(kind);
    final n = copies ?? data.goalCopies;
    final p = data.progress;
    final key =
        '${kind.index}|${p.pity}|${p.guaranteed}|${p.radiance}|'
        '${p.fatePoint}|$n';
    final hit = _oddsCache.remove(key);
    if (hit != null) return _oddsCache[key] = hit;
    final curve = OddsCurve.compute(kind, p, n);
    _oddsCache[key] = curve;
    while (_oddsCache.length > 16) {
      _oddsCache.remove(_oddsCache.keys.first);
    }
    return curve;
  }

  DateTime get targetDate => _target ?? today.add(const Duration(days: 21));

  int get welkinDaysLeft {
    final since = _welkinSetOn == null ? 0 : daysBetween(_welkinSetOn!, today);
    return math.max(0, _welkinDays - math.max(0, since));
  }

  IncomePlan get incomePlan => IncomePlan(
    commissions: commissions,
    welkinDays: welkinDaysLeft,
    abyssPerCycle: abyssPerCycle,
    theaterPerCycle: theaterPerCycle,
    otherPrimos: otherPrimos,
  );

  Projection get projection => project(
    today: today,
    target: targetDate,
    startPrimos: primos,
    plan: incomePlan,
  );

  /// Wallet and refund rules as they will be on the target date.
  (Wallet, RefundRules) atTarget(Projection p) => (
    wallet.copyWith(primos: p.finalPrimos),
    refunds.copyWith(
      shopFatesLeft: shopFatesLeft + p.monthResets * shopFatesPerMonth,
    ),
  );

  // ---------------------------------------------------------------------
  // Edits. Each one notifies listeners and saves.

  void _changed() {
    if (primos != _lastPrimos) {
      _dayFor(_lastPrimos).closing = primos;
      _lastPrimos = primos;
    }
    notifyListeners();
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), save);
  }

  void edit(void Function() change) {
    change();
    // Undo only covers the last log or restore, not later edits.
    _undoSnapshot = null;
    undoLabel = null;
    _changed();
  }

  void setWallet({int? primos, int? fates, int? starglitter}) => edit(() {
    if (primos != null) this.primos = math.max(0, primos);
    if (fates != null) this.fates = math.max(0, fates);
    if (starglitter != null) this.starglitter = math.max(0, starglitter);
  });

  void setShopFatesLeft(int value) => edit(() {
    _shopFatesLeft = value.clamp(0, shopFatesPerMonth);
    _shopMonth = _monthKey(today);
  });

  void setBanner(BannerKind kind) => edit(() => banner = kind);

  void setProgress(BannerKind kind, BannerProgress progress) => edit(() {
    dataFor(kind).progress = progress.clampedFor(BannerRules.of(kind));
  });

  void setGoal(BannerKind kind, int copies) => edit(() {
    dataFor(kind).goalCopies = copies.clamp(1, BannerRules.of(kind).maxCopies);
  });

  void setTargetName(BannerKind kind, String name) => edit(() {
    dataFor(kind).target = name.trim();
  });

  void setTargetDate(DateTime date) => edit(() => _target = dateOnly(date));

  void setWelkinDays(int days) => edit(() {
    _welkinDays = days.clamp(0, 9999);
    _welkinSetOn = today;
  });

  Future<void> setPortrait(BannerKind kind, String? pickedPath) async {
    final data = dataFor(kind);
    final old = data.portrait;
    String? kept;
    if (pickedPath != null) {
      kept = await _storage.keepImage(pickedPath, 'portrait_${kind.name}');
      if (kept == null) return;
    }
    if (old != null) await _storage.deleteFile(old);
    edit(() => data.portrait = kept);
  }

  /// Logs [count] pulls on the active banner.
  PullLogResult logPulls(int count) {
    _snapshot(count == 1 ? 'Logged 1 pull' : 'Logged $count pulls');
    final data = current;
    final r = rules;
    final before = data.progress.pity;
    final after = math.min(before + count, r.hardPity - 1);
    var shortBy = 0;
    if (deductOnLog) {
      var need = count;
      final fromFates = math.min(fates, need);
      fates -= fromFates;
      need -= fromFates;
      final fromPrimos = math.min(primos ~/ primosPerPull, need);
      primos -= fromPrimos * primosPerPull;
      need -= fromPrimos;
      shortBy = need;
    }
    data.progress = data.progress.copyWith(pity: after);
    _changed();
    return PullLogResult(
      enteredSoftPity:
          before + 1 < r.softPityStart && after + 1 >= r.softPityStart,
      reachedHardPity: before + count >= r.hardPity - 1,
      shortBy: shortBy,
    );
  }

  /// Logs a 5★ on the active banner.
  void logFiveStar(FiveStarOutcome outcome, {int pullsAfter = 0}) {
    _snapshot('Logged a 5★');
    final data = current;
    final landedOn = data.progress.pity - pullsAfter;
    history.insert(
      0,
      FiveStarEntry(
        when: _clock(),
        banner: banner,
        pity: landedOn > 0 ? landedOn : 0,
        outcome: outcome,
      ),
    );
    if (history.length > 300) history.removeRange(300, history.length);
    data.progress = afterFiveStar(
      banner,
      data.progress,
      outcome,
      pullsAfter: pullsAfter,
    ).clampedFor(rules);
    _changed();
  }

  /// Today's diary entry, if anything changed today.
  DayEntry? get todayEntry =>
      diary.isNotEmpty && diary.last.date == today ? diary.last : null;

  /// Primogems at the end of the previous day.
  int get primosDayBefore => todayEntry?.opening ?? primos;

  /// Primogems logged as earned today.
  int get earnedToday => todayEntry?.earned ?? 0;

  DiaryStats diaryStats({int days = 7}) =>
      DiaryStats.of(diary, today, days: days);

  /// Today's entry, made if needed with [opening] as yesterday's total.
  DayEntry _dayFor(int opening) {
    final entry = todayEntry;
    if (entry != null) return entry;
    final made = DayEntry(date: today, opening: opening, closing: opening);
    diary.add(made);
    if (diary.length > 400) diary.removeRange(0, diary.length - 400);
    return made;
  }

  /// Adds primogems earned today to the wallet and the diary.
  void logEarnings(int amount) {
    if (amount <= 0) return;
    _snapshot('Added ${amount == 1 ? '1 primogem' : '$amount primogems'}');
    _dayFor(primos).earned += amount;
    primos = math.min(primos + amount, 99999999);
    _changed();
  }

  void deleteHistoryEntry(FiveStarEntry entry) =>
      edit(() => history.remove(entry));

  void _snapshot(String label) {
    _undoSnapshot = jsonEncode(toJson());
    undoLabel = label;
  }

  bool get canUndo => _undoSnapshot != null;

  void undo() {
    final snap = _undoSnapshot;
    if (snap == null) return;
    _undoSnapshot = null;
    undoLabel = null;
    _apply(jsonDecode(snap), portraitsFromData: true);
    _changed();
  }

  // ---------------------------------------------------------------------
  // Saving and loading.

  Future<void> load() async {
    final raw = await _storage.read();
    if (raw != null) {
      try {
        _apply(jsonDecode(raw), portraitsFromData: true);
      } catch (e) {
        debugPrint('Ignoring unreadable data: $e');
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> save() async {
    _saveTimer?.cancel();
    try {
      await _storage.write(jsonEncode(toJson()));
    } catch (e) {
      debugPrint('Could not save: $e');
    }
  }

  Map<String, Object?> toJson() => {
    'app': 'wish_planner',
    'schema': 1,
    'wallet': {'primos': primos, 'fates': fates, 'starglitter': starglitter},
    'refunds': {
      'per4Star': starglitterPer4Star,
      'shopLeft': _shopFatesLeft,
      'shopMonth': _shopMonth,
    },
    'banner': banner.name,
    'banners': {for (final e in banners.entries) e.key.name: e.value.toJson()},
    'deductOnLog': deductOnLog,
    'savings': {
      if (_target != null) 'target': _target!.toIso8601String(),
      'commissions': commissions,
      'welkinDays': _welkinDays,
      if (_welkinSetOn != null) 'welkinSetOn': _welkinSetOn!.toIso8601String(),
      'abyss': abyssPerCycle,
      'theater': theaterPerCycle,
      'other': otherPrimos,
    },
    'look': {
      'accent': accent.name,
      'amoled': amoled,
      'effects': effects,
      'haptics': haptics,
    },
    'history': [for (final h in history) h.toJson()],
    'diary': [for (final d in diary) d.toJson()],
  };

  void _apply(Object? raw, {required bool portraitsFromData}) {
    if (raw is! Map) throw const FormatException('Not a Wish Planner backup');
    final w = raw['wallet'] is Map ? raw['wallet'] as Map : const {};
    primos = math.max(0, _int(w['primos'], 0));
    fates = math.max(0, _int(w['fates'], 0));
    starglitter = math.max(0, _int(w['starglitter'], 0));

    final r = raw['refunds'] is Map ? raw['refunds'] as Map : const {};
    starglitterPer4Star = _int(r['per4Star'], 2).clamp(0, 5);
    _shopFatesLeft = _int(r['shopLeft'], shopFatesPerMonth).clamp(0, 5);
    _shopMonth = _int(r['shopMonth'], 0);

    banner = _enum(BannerKind.values, raw['banner']) ?? BannerKind.character;
    final b = raw['banners'] is Map ? raw['banners'] as Map : const {};
    for (final kind in BannerKind.values) {
      final oldPortrait = banners[kind]?.portrait;
      final data = BannerData.fromJson(b[kind.name], kind);
      if (!portraitsFromData) data.portrait = oldPortrait;
      banners[kind] = data;
    }
    deductOnLog = raw['deductOnLog'] != false;

    final s = raw['savings'] is Map ? raw['savings'] as Map : const {};
    _target = s['target'] == null ? null : DateTime.tryParse('${s['target']}');
    commissions = s['commissions'] != false;
    _welkinDays = _int(s['welkinDays'], 0).clamp(0, 9999);
    _welkinSetOn = s['welkinSetOn'] == null
        ? null
        : DateTime.tryParse('${s['welkinSetOn']}');
    abyssPerCycle = math.max(0, _int(s['abyss'], 800));
    theaterPerCycle = math.max(0, _int(s['theater'], 800));
    otherPrimos = math.max(0, _int(s['other'], 0));

    final l = raw['look'] is Map ? raw['look'] as Map : const {};
    accent = _enum(ElementAccent.values, l['accent']) ?? ElementAccent.hydro;
    amoled = l['amoled'] == true;
    effects = l['effects'] != false;
    haptics = l['haptics'] != false;

    history
      ..clear()
      ..addAll(
        (raw['history'] is List ? raw['history'] as List : const [])
            .map(FiveStarEntry.fromJson)
            .whereType<FiveStarEntry>(),
      );

    final days = <DateTime, DayEntry>{
      for (final d
          in (raw['diary'] is List ? raw['diary'] as List : const [])
              .map(DayEntry.fromJson)
              .whereType<DayEntry>())
        d.date: d,
    };
    diary
      ..clear()
      ..addAll(days.values.toList()..sort((a, b) => a.date.compareTo(b.date)));
    _lastPrimos = primos;
  }

  /// Backup text the player can keep anywhere. Pictures are not included.
  String exportBackup() {
    final data = toJson();
    final b = data['banners'] as Map;
    for (final v in b.values) {
      (v as Map).remove('portrait');
    }
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Restores a backup made by [exportBackup]. Throws [FormatException] if
  /// the text is not one.
  void importBackup(String text) {
    final Object? raw;
    try {
      raw = jsonDecode(text.trim());
    } catch (_) {
      throw const FormatException('That is not a Wish Planner backup.');
    }
    if (raw is! Map || raw['app'] != 'wish_planner') {
      throw const FormatException('That is not a Wish Planner backup.');
    }
    _snapshot('Restored backup');
    _apply(raw, portraitsFromData: false);
    _changed();
  }

  /// Deletes everything, pictures included.
  Future<void> resetAll() async {
    _saveTimer?.cancel();
    await _storage.clear();
    _apply(const <String, Object?>{}, portraitsFromData: true);
    _undoSnapshot = null;
    undoLabel = null;
    _target = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }
}

int _int(Object? v, int fallback) {
  if (v is int) return v;
  if (v is num) return v.round();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

T? _enum<T extends Enum>(List<T> values, Object? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return null;
}
