import 'package:flutter_test/flutter_test.dart';
import 'package:wish_planner/model/diary.dart';
import 'package:wish_planner/state/app_state.dart';
import 'package:wish_planner/state/storage.dart';

void main() {
  test('earnings show the day before, the change and the new total', () async {
    var clock = DateTime(2026, 12, 13, 9);
    final s = AppState(MemoryStorage(), clock: () => clock);
    await s.load();
    s.setWallet(primos: 1000);
    // Day one: the first total is both the opening and the closing.
    expect(s.primosDayBefore, 0);

    clock = DateTime(2026, 12, 14, 10);
    expect(s.primosDayBefore, 1000);
    expect(s.earnedToday, 0);

    s.logEarnings(60);
    s.logEarnings(90);
    expect(s.primos, 1150);
    expect(s.earnedToday, 150);
    expect(s.primosDayBefore, 1000);
    expect(s.todayEntry!.change, 150);

    // Spending on pulls shows up as spent, not as less earned.
    s.logPulls(1);
    expect(s.primos, 990);
    expect(s.todayEntry!.earned, 150);
    expect(s.todayEntry!.spent, 160);

    clock = DateTime(2026, 12, 15, 8);
    expect(s.primosDayBefore, 990);
    expect(s.diary.map((d) => d.date.day), [13, 14]);
  });

  test('undo takes back an earning', () async {
    final s = AppState(MemoryStorage(), clock: () => DateTime(2026, 12, 14));
    await s.load();
    s.setWallet(primos: 500);
    s.logEarnings(60);
    expect(s.primos, 560);
    s.undo();
    expect(s.primos, 500);
    expect(s.earnedToday, 0);
    s.logEarnings(0);
    expect(s.primos, 500);
  });

  test('the diary survives save, load and backup', () async {
    final storage = MemoryStorage();
    var clock = DateTime(2026, 12, 13);
    final a = AppState(storage, clock: () => clock);
    await a.load();
    a.setWallet(primos: 200);
    clock = DateTime(2026, 12, 14);
    a.logEarnings(150);
    await a.save();

    final b = AppState(storage, clock: () => clock);
    await b.load();
    expect(b.diary.length, 2);
    expect(b.earnedToday, 150);
    expect(b.primosDayBefore, 200);

    final c = AppState(MemoryStorage(), clock: () => clock);
    await c.load();
    c.importBackup(b.exportBackup());
    expect(c.diary.last.closing, 350);
    expect(c.earnedToday, 150);
  });

  test('stats total the week and count the streak', () {
    final today = DateTime(2026, 12, 14);
    DayEntry day(int d, int earned) => DayEntry(
      date: DateTime(2026, 12, d),
      opening: 0,
      closing: earned,
      earned: earned,
    );
    final diary = [
      day(1, 1000),
      day(10, 60),
      day(11, 150),
      day(12, 90),
      day(13, 60),
    ];
    final stats = DiaryStats.of(diary, today);
    expect(stats.earned, 360);
    expect(stats.bestDay, 150);
    expect(stats.streak, 4); // Today is not logged yet, so it starts yesterday.
    expect(stats.perDay, closeTo(360 / 7, 1e-9));
    expect(DiaryStats.of([...diary, day(14, 60)], today).streak, 5);
    expect(DiaryStats.of(const [], today).streak, 0);
  });

  test('bad diary rows are skipped', () async {
    final s = AppState(
      MemoryStorage(
        '{"wallet":{"primos":5},"diary":[3,{"date":"nope"},'
        '{"date":"2026-12-01","open":1,"close":5,"earned":4}]}',
      ),
      clock: () => DateTime(2026, 12, 14),
    );
    await s.load();
    expect(s.diary.length, 1);
    expect(s.diary.single.earned, 4);
  });
}
