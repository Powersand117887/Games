import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wish_planner/model/gacha.dart';
import 'package:wish_planner/state/app_state.dart';
import 'package:wish_planner/state/storage.dart';

void main() {
  final now = DateTime(2026, 12, 13, 12);
  AppState fresh([MemoryStorage? s]) =>
      AppState(s ?? MemoryStorage(), clock: () => now);

  test('save and load round-trip', () async {
    final storage = MemoryStorage();
    final a = fresh(storage);
    await a.load();
    a.setWallet(primos: 12345, fates: 7, starglitter: 33);
    a.setProgress(
      BannerKind.character,
      const BannerProgress(pity: 55, guaranteed: true, radiance: 2),
    );
    a.setProgress(
      BannerKind.weapon,
      const BannerProgress(pity: 12, fatePoint: 1),
    );
    a.setGoal(BannerKind.character, 3);
    a.setTargetName(BannerKind.character, '  Someone  ');
    a.edit(() => a.accent = ElementAccent.pyro);
    a.setWelkinDays(20);
    await a.save();

    final b = fresh(storage);
    await b.load();
    expect(b.primos, 12345);
    expect(b.fates, 7);
    expect(b.starglitter, 33);
    expect(b.dataFor(BannerKind.character).progress.pity, 55);
    expect(b.dataFor(BannerKind.character).progress.guaranteed, isTrue);
    expect(b.dataFor(BannerKind.character).progress.radiance, 2);
    expect(b.dataFor(BannerKind.weapon).progress.fatePoint, 1);
    expect(b.dataFor(BannerKind.character).goalCopies, 3);
    expect(b.dataFor(BannerKind.character).target, 'Someone');
    expect(b.accent, ElementAccent.pyro);
    expect(b.welkinDaysLeft, 20);
  });

  test('logging pulls spends fates then primogems and can be undone', () async {
    final s = fresh();
    await s.load();
    s.setWallet(primos: 1000, fates: 4);
    final r = s.logPulls(10);
    expect(s.current.progress.pity, 10);
    expect(s.fates, 0);
    expect(s.primos, 1000 - 6 * 160);
    expect(r.shortBy, 0);
    s.undo();
    expect(s.current.progress.pity, 0);
    expect(s.fates, 4);
    expect(s.primos, 1000);
  });

  test('entering soft pity is reported once', () async {
    final s = fresh();
    await s.load();
    s.setProgress(BannerKind.character, const BannerProgress(pity: 70));
    expect(s.logPulls(1).enteredSoftPity, isFalse);
    expect(s.logPulls(1).enteredSoftPity, isFalse);
    expect(s.logPulls(1).enteredSoftPity, isTrue); // pity 73: next is #74
    expect(s.logPulls(1).enteredSoftPity, isFalse);
  });

  test('pity never passes hard pity minus one', () async {
    final s = fresh();
    await s.load();
    s.setProgress(BannerKind.character, const BannerProgress(pity: 85));
    final r = s.logPulls(10);
    expect(s.current.progress.pity, 89);
    expect(r.reachedHardPity, isTrue);
  });

  test('logging a lost 50/50 records history and sets the guarantee', () async {
    final s = fresh();
    await s.load();
    s.setProgress(BannerKind.character, const BannerProgress(pity: 80));
    s.logFiveStar(FiveStarOutcome.lostFiftyFifty, pullsAfter: 4);
    expect(s.history.single.pity, 76);
    expect(s.current.progress.pity, 4);
    expect(s.current.progress.guaranteed, isTrue);
    expect(s.current.progress.radiance, 1);
  });

  test('backup export and import', () async {
    final s = fresh();
    await s.load();
    s.setWallet(primos: 4242);
    final backup = s.exportBackup();
    expect(jsonDecode(backup)['app'], 'wish_planner');

    final t = fresh();
    await t.load();
    t.importBackup(backup);
    expect(t.primos, 4242);
    expect(() => t.importBackup('hello'), throwsFormatException);
    expect(() => t.importBackup('{"app":"other"}'), throwsFormatException);
  });

  test('shop restocks in a new month', () async {
    var clock = DateTime(2026, 12, 20);
    final s = AppState(MemoryStorage(), clock: () => clock);
    await s.load();
    s.setShopFatesLeft(1);
    expect(s.shopFatesLeft, 1);
    clock = DateTime(2027, 1, 2);
    expect(s.shopFatesLeft, 5);
  });

  test('welkin counts down by itself', () async {
    var clock = DateTime(2026, 12, 1);
    final s = AppState(MemoryStorage(), clock: () => clock);
    await s.load();
    s.setWelkinDays(30);
    clock = DateTime(2026, 12, 11);
    expect(s.welkinDaysLeft, 20);
    clock = DateTime(2027, 2, 1);
    expect(s.welkinDaysLeft, 0);
  });

  test('garbage data falls back to defaults', () async {
    final s = fresh(MemoryStorage('{"wallet": "nope", "banners": 3}'));
    await s.load();
    expect(s.primos, 0);
    expect(s.current.progress.pity, 0);
    final t = fresh(MemoryStorage('not json at all'));
    await t.load();
    expect(t.loaded, isTrue);
  });
}
