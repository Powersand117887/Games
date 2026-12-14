import 'package:material_ui/material_ui.dart';

import 'pages/odds_page.dart';
import 'pages/pity_page.dart';
import 'pages/primos_page.dart';
import 'pages/savings_page.dart';
import 'pages/settings_page.dart';
import 'widgets/common.dart';
import 'widgets/starfield.dart';

/// The five tabs over the night-sky background.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Save right away when the app goes to the background.
    _lifecycle = AppLifecycleListener(
      onHide: () => AppScope.read(context).save(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _go(int tab) {
    if (tab == _tab) return;
    buzz(context, Buzz.tick);
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final pages = [
      PityPage(onOpenOdds: () => _go(2)),
      const PrimosPage(),
      const OddsPage(),
      const SavingsPage(),
      const SettingsPage(),
    ];
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Starfield(animate: effectsOn(context), amoled: state.amoled),
          ),
          SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: IndexedStack(
                  index: _tab,
                  children: [
                    for (var i = 0; i < pages.length; i++)
                      TickerMode(enabled: i == _tab, child: pages[i]),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _go,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.donut_large_outlined),
            selectedIcon: Icon(Icons.donut_large),
            label: 'Pity',
          ),
          NavigationDestination(
            icon: Icon(Icons.diamond_outlined),
            selectedIcon: Icon(Icons.diamond),
            label: 'Primos',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Odds',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings),
            label: 'Savings',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
