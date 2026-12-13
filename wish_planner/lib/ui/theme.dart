import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';

/// Fixed colours of the night-sky look.
abstract final class Palette {
  static const night = Color(0xFF0A0E24);
  static const nightMid = Color(0xFF141A45);
  static const nightTop = Color(0xFF241E5E);
  static const gold = Color(0xFFF2C66B);
  static const goldBright = Color(0xFFFFE08A);
  static const goldPale = Color(0xFFFFF3CC);
  static const fourStar = Color(0xFFB98AF5);
  static const threeStar = Color(0xFF7FB7FF);
  static const text = Color(0xFFEDEBF7);
  static const muted = Color(0xFFA7A4C6);
  static const good = Color(0xFF7BE0A6);
  static const warn = Color(0xFFFF8F7A);

  static Color accent(ElementAccent e) => switch (e) {
    ElementAccent.anemo => const Color(0xFF5FD4B8),
    ElementAccent.geo => const Color(0xFFF0B232),
    ElementAccent.electro => const Color(0xFFB58CFF),
    ElementAccent.dendro => const Color(0xFF9BD24A),
    ElementAccent.hydro => const Color(0xFF4FB8F5),
    ElementAccent.pyro => const Color(0xFFFF7A45),
    ElementAccent.cryo => const Color(0xFF9FE3F2),
  };

  static String accentName(ElementAccent e) =>
      e.name[0].toUpperCase() + e.name.substring(1);
}

/// App-specific colours, reachable with `context.planner`.
@immutable
class PlannerColors extends ThemeExtension<PlannerColors> {
  const PlannerColors({
    required this.accent,
    required this.card,
    required this.cardBorder,
    required this.amoled,
  });

  final Color accent;
  final Color card;
  final Color cardBorder;
  final bool amoled;

  @override
  PlannerColors copyWith({
    Color? accent,
    Color? card,
    Color? cardBorder,
    bool? amoled,
  }) => PlannerColors(
    accent: accent ?? this.accent,
    card: card ?? this.card,
    cardBorder: cardBorder ?? this.cardBorder,
    amoled: amoled ?? this.amoled,
  );

  @override
  PlannerColors lerp(PlannerColors? other, double t) {
    if (other == null) return this;
    return PlannerColors(
      accent: Color.lerp(accent, other.accent, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      amoled: t < 0.5 ? amoled : other.amoled,
    );
  }
}

extension PlannerTheme on BuildContext {
  PlannerColors get planner => Theme.of(this).extension<PlannerColors>()!;
  Color get accent => planner.accent;
}

/// Heading style in the display font.
TextStyle display(double size, {Color color = Palette.text}) => TextStyle(
  fontFamily: 'Cinzel',
  fontWeight: FontWeight.w700,
  fontSize: size,
  color: color,
  letterSpacing: 0.4,
  height: 1.15,
);

ThemeData buildTheme(ElementAccent element, {required bool amoled}) {
  final accent = Palette.accent(element);
  final surface = amoled ? Colors.black : Palette.night;
  final sheet = amoled ? const Color(0xFF0D0D12) : const Color(0xFF151A3E);
  final scheme = ColorScheme.dark(
    primary: accent,
    onPrimary: Palette.night,
    secondary: Palette.gold,
    onSecondary: Palette.night,
    surface: surface,
    onSurface: Palette.text,
    onSurfaceVariant: Palette.muted,
    surfaceContainerHighest: sheet,
    outline: Colors.white24,
    outlineVariant: Colors.white12,
    error: Palette.warn,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    fontFamily: 'Nunito',
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: surface,
  );
  final text = base.textTheme.apply(
    bodyColor: Palette.text,
    displayColor: Palette.text,
  );
  return base.copyWith(
    textTheme: text.copyWith(
      titleLarge: display(22),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    extensions: [
      PlannerColors(
        accent: accent,
        card: amoled ? const Color(0xFF0C0C11) : const Color(0x14FFFFFF),
        cardBorder: amoled ? const Color(0x1FFFFFFF) : const Color(0x1FFFFFFF),
        amoled: amoled,
      ),
    ],
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: amoled ? Colors.black : const Color(0xE60B1030),
      indicatorColor: accent.withValues(alpha: 0.22),
      surfaceTintColor: Colors.transparent,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: 'Nunito',
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w600,
          color: s.contains(WidgetState.selected) ? accent : Palette.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? accent : Palette.muted,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: sheet,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: Colors.white24,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: sheet,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF262C5C),
      contentTextStyle: const TextStyle(
        fontFamily: 'Nunito',
        color: Palette.text,
        fontWeight: FontWeight.w600,
      ),
      actionTextColor: accent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.06),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: accent, width: 1.5),
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: accent,
      thumbColor: accent,
      inactiveTrackColor: Colors.white12,
      overlayColor: accent.withValues(alpha: 0.15),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.night : Palette.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? accent : Colors.white12,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? accent.withValues(alpha: 0.22)
              : Colors.transparent,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? accent : Palette.muted,
        ),
        side: WidgetStateProperty.all(const BorderSide(color: Colors.white24)),
        textStyle: WidgetStateProperty.all(
          const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800),
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: Palette.night,
        textStyle: const TextStyle(
          fontFamily: 'Nunito',
          fontWeight: FontWeight.w800,
          fontSize: 15,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Palette.text,
        side: const BorderSide(color: Colors.white24),
        textStyle: const TextStyle(
          fontFamily: 'Nunito',
          fontWeight: FontWeight.w800,
          fontSize: 15,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    dividerTheme: const DividerThemeData(color: Colors.white12, space: 1),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white.withValues(alpha: 0.05),
      selectedColor: accent.withValues(alpha: 0.25),
      side: const BorderSide(color: Colors.white24),
      labelStyle: const TextStyle(
        fontFamily: 'Nunito',
        fontWeight: FontWeight.w800,
        color: Palette.text,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
