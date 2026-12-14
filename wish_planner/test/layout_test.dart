import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wish_planner/app.dart';
import 'package:wish_planner/model/gacha.dart';
import 'package:wish_planner/state/app_state.dart';
import 'package:wish_planner/state/storage.dart';

/// Walks every page on a small phone, at normal and large text, with extreme
/// numbers, so any layout overflow fails the build.
void main() {
  for (final scale in [1.0, 1.3]) {
    for (final banner in BannerKind.values) {
      testWidgets('small phone, text x$scale, ${banner.name}', (tester) async {
        tester.view.physicalSize = const Size(720, 1520);
        tester.view.devicePixelRatio = 2.0;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final s = AppState(MemoryStorage());
        await s.load();
        s.edit(() => s.effects = false);
        s.setWallet(primos: 1234567, fates: 999, starglitter: 9999);
        s.setBanner(banner);
        s.setTargetName(banner, 'A Rather Long Character Name Here');
        s.setProgress(
          banner,
          const BannerProgress(pity: 75, guaranteed: true, radiance: 2),
        );
        s.setGoal(banner, BannerRules.of(banner).maxCopies);
        s.edit(() => s.otherPrimos = 99999);
        s.logEarnings(999999);
        s.setWallet(primos: 1);
        s.history.add(
          FiveStarEntry(
            when: DateTime(2026, 1, 1),
            banner: banner,
            pity: 88,
            outcome: FiveStarOutcome.lostFiftyFifty,
          ),
        );
        await tester.pumpWidget(WishPlannerApp(state: s));
        await tester.pump();
        for (final tab in ['Primos', 'Odds', 'Savings', 'Settings', 'Pity']) {
          // Scroll through the whole page to lay out every card.
          for (var i = 0; i < 8; i++) {
            await tester.drag(
              find.byType(Scrollable).hitTestable().first,
              const Offset(0, -400),
            );
            await tester.pump();
          }
          await tester.tap(find.text(tab).last);
          await tester.pump();
        }
        await tester.pump(const Duration(seconds: 5));
      });
    }
  }
}
