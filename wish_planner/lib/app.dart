import 'package:material_ui/material_ui.dart';

import 'state/app_state.dart';
import 'ui/home_shell.dart';
import 'ui/theme.dart';
import 'ui/widgets/common.dart';
import 'ui/widgets/streaks.dart';

class WishPlannerApp extends StatelessWidget {
  const WishPlannerApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) =>
      AppScope(state: state, child: const _ThemedApp());
}

/// Rebuilds the MaterialApp only when the look changes, not on every edit.
class _ThemedApp extends StatefulWidget {
  const _ThemedApp();

  @override
  State<_ThemedApp> createState() => _ThemedAppState();
}

class _ThemedAppState extends State<_ThemedApp> {
  late AppState _state;
  late ThemeData _theme;
  (ElementAccent, bool)? _look;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _state = AppScope.read(context);
    _state.removeListener(_onChange);
    _state.addListener(_onChange);
    _onChange();
  }

  void _onChange() {
    final look = (_state.accent, _state.amoled);
    if (look == _look) return;
    final first = _look == null;
    _look = look;
    _theme = buildTheme(look.$1, amoled: look.$2);
    if (!first) setState(() {});
  }

  @override
  void dispose() {
    _state.removeListener(_onChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Wish Planner',
    debugShowCheckedModeBanner: false,
    theme: _theme,
    darkTheme: _theme,
    themeMode: ThemeMode.dark,
    builder: (context, child) => StreakLayer(child: child!),
    home: const HomeShell(),
  );
}
