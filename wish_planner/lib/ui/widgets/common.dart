import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';
import '../theme.dart';

/// Makes the [AppState] available to every widget below it.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  /// The app state; rebuilds the caller when it changes.
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// The app state without subscribing to changes (for callbacks).
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

final _whole = NumberFormat.decimalPattern('en_US');

/// 12,345
String fmt(num n) => _whole.format(n.round());

/// 63% / 99.4% / <0.1%
String pct(double p) {
  if (p >= 1) return '100%';
  if (p <= 0) return '0%';
  final v = p * 100;
  if (v < 0.1) return '<0.1%';
  if (v > 99.9) return '>99.9%';
  if (v < 10 || v > 99) return '${v.toStringAsFixed(1)}%';
  return '${v.round()}%';
}

/// Whether decorative motion should play.
bool effectsOn(BuildContext context) =>
    AppScope.of(context).effects && !MediaQuery.disableAnimationsOf(context);

enum Buzz { tick, light, medium, heavy }

/// Haptic feedback, if the player has it on.
void buzz(BuildContext context, Buzz kind) {
  if (!AppScope.read(context).haptics) return;
  switch (kind) {
    case Buzz.tick:
      HapticFeedback.selectionClick();
    case Buzz.light:
      HapticFeedback.lightImpact();
    case Buzz.medium:
      HapticFeedback.mediumImpact();
    case Buzz.heavy:
      HapticFeedback.heavyImpact();
  }
}

/// Frosted card used for every section.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.glow,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Optional coloured glow around the card.
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    final c = context.planner;
    final radius = BorderRadius.circular(24);
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        color: c.card,
        border: Border.all(
          color: glow?.withValues(alpha: 0.45) ?? c.cardBorder,
        ),
        boxShadow: [
          if (glow != null)
            BoxShadow(
              color: glow!.withValues(alpha: 0.18),
              blurRadius: 24,
              spreadRadius: 1,
            ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Small caps label above a section.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 18, 6, 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text.toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.6,
              color: Palette.muted,
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// A whole number that counts to its new value instead of snapping.
class AnimatedCount extends StatelessWidget {
  const AnimatedCount(
    this.value, {
    super.key,
    this.style,
    this.format = fmt,
    this.prefix = '',
    this.suffix = '',
  });

  final num value;
  final TextStyle? style;
  final String Function(num) format;
  final String prefix;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final animate = effectsOn(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.toDouble()),
      duration: animate ? const Duration(milliseconds: 650) : Duration.zero,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) =>
          Text('$prefix${format(v)}$suffix', style: style),
    );
  }
}

/// A percentage that animates between values.
class AnimatedPercent extends StatelessWidget {
  const AnimatedPercent(this.value, {super.key, this.style});

  final double value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final animate = effectsOn(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value),
      duration: animate ? const Duration(milliseconds: 650) : Duration.zero,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(pct(v), style: style),
    );
  }
}

/// Rounded tag such as "50/50" or "Guaranteed".
class Tag extends StatelessWidget {
  const Tag({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.onTap,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: color.withValues(alpha: 0.14),
    shape: StadiumBorder(side: BorderSide(color: color.withValues(alpha: 0.5))),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The four-point sparkle used across the app, drawn rather than typed so it
/// looks the same on every phone.
class Sparkle extends StatelessWidget {
  const Sparkle({super.key, this.size = 16, this.color = Palette.gold});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _SparklePainter(color));
}

class _SparklePainter extends CustomPainter {
  _SparklePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      sparklePath(size.center(Offset.zero), size.shortestSide / 2),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_SparklePainter old) => old.color != color;
}

/// Four-point star centred on [c] with outer radius [r].
Path sparklePath(Offset c, double r) {
  final k = r * 0.18;
  return Path()
    ..moveTo(c.dx, c.dy - r)
    ..quadraticBezierTo(c.dx + k, c.dy - k, c.dx + r, c.dy)
    ..quadraticBezierTo(c.dx + k, c.dy + k, c.dx, c.dy + r)
    ..quadraticBezierTo(c.dx - k, c.dy + k, c.dx - r, c.dy)
    ..quadraticBezierTo(c.dx - k, c.dy - k, c.dx, c.dy - r)
    ..close();
}
