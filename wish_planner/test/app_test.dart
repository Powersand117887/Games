import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wish_planner/app.dart';
import 'package:wish_planner/state/app_state.dart';
import 'package:wish_planner/state/storage.dart';

Future<AppState> pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  final state = AppState(MemoryStorage());
  await state.load();
  state.edit(() => state.effects = false);
  await tester.pumpWidget(WishPlannerApp(state: state));
  await tester.pump();
  return state;
}

void main() {
  testWidgets('pity page shows the gauge and logs pulls', (tester) async {
    final state = await pumpApp(tester);
    expect(find.text('PITY'), findsOneWidget);
    expect(find.text('Soft pity in 74 pulls'), findsOneWidget);

    await tester.tap(find.text('+10 pulls'));
    await tester.pump();
    expect(state.current.progress.pity, 10);
    expect(find.text('Soft pity in 64 pulls'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(state.current.progress.pity, 0);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('every tab renders', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Odds'));
    await tester.pump();
    expect(find.text('Your odds'), findsOneWidget);
    await tester.tap(find.text('Savings').last);
    await tester.pump();
    expect(find.text('SAVING UNTIL'), findsOneWidget);
    await tester.tap(find.text('Settings').last);
    await tester.pump();
    expect(find.text('Element colour'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('logging a 5★ through the sheet', (tester) async {
    final state = await pumpApp(tester);
    state.setProgress(state.banner, state.current.progress.copyWith(pity: 78));
    await tester.pump();
    await tester.tap(find.text('Got 5★'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lost the 50/50'));
    await tester.pump();
    await tester.tap(find.text('Log it'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(state.current.progress.guaranteed, isTrue);
    expect(state.current.progress.pity, 0);
    expect(state.history, hasLength(1));
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('switching banners and goals', (tester) async {
    final state = await pumpApp(tester);
    await tester.tap(find.text('Weapon'));
    await tester.pump();
    expect(find.text('of 80'), findsOneWidget);
    await tester.tap(find.text('Odds'));
    await tester.pump();
    await tester.tap(find.text('R3'));
    await tester.pump();
    expect(state.dataFor(state.banner).goalCopies, 3);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('adding today\'s primogems shows the new total', (tester) async {
    final state = await pumpApp(tester);
    state.setWallet(primos: 1000);
    await tester.tap(find.text('Primos'));
    await tester.pump();
    expect(find.text('TOTAL TODAY'), findsOneWidget);
    await tester.tap(find.text('Add today'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Commissions 60'));
    await tester.tap(find.text('Welkin 90'));
    await tester.pump();
    expect(find.text('1,150'), findsOneWidget); // The new total, previewed.
    await tester.tap(find.text('Add +150'));
    await tester.pumpAndSettle();
    expect(state.primos, 1150);
    expect(state.earnedToday, 150);
    expect(find.text('+150'), findsWidgets);
    await tester.pump(const Duration(seconds: 5));
  });
}
