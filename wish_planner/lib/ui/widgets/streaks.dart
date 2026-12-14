import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'common.dart';

enum Rarity { three, four, five }

/// Paints shooting stars over the whole app when pulls are logged.
class StreakLayer extends StatefulWidget {
  const StreakLayer({super.key, required this.child});

  final Widget child;

  /// Fires a shooting star, if a [StreakLayer] is above [context].
  static void fire(BuildContext context, Rarity rarity) =>
      context.findAncestorStateOfType<_StreakLayerState>()?.fire(rarity);

  @override
  State<StreakLayer> createState() => _StreakLayerState();
}

class _Streak {
  _Streak(this.rarity, this.start, math.Random r)
    : from = Offset(-0.1 + r.nextDouble() * 0.5, -0.05 + r.nextDouble() * 0.15),
      angle = 0.55 + r.nextDouble() * 0.35;

  final Rarity rarity;
  final Duration start;
  final Offset from;
  final double angle;

  Duration get length => rarity == Rarity.five
      ? const Duration(milliseconds: 1500)
      : const Duration(milliseconds: 900);
}

class _StreakLayerState extends State<StreakLayer>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _streaks = <_Streak>[];
  final _now = ValueNotifier<Duration>(Duration.zero);
  final _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      _now.value = elapsed;
      _streaks.removeWhere((s) => elapsed - s.start > s.length);
      if (_streaks.isEmpty) _ticker.stop();
    });
  }

  void fire(Rarity rarity) {
    if (!_ticker.isActive) {
      _now.value = Duration.zero;
      _ticker.start();
    }
    _streaks.add(_Streak(rarity, _now.value, _rng));
  }

  @override
  void dispose() {
    _ticker.dispose();
    _now.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(painter: _StreakPainter(_streaks, _now)),
        ),
      ),
    ],
  );
}

class _StreakPainter extends CustomPainter {
  _StreakPainter(this.streaks, this.now) : super(repaint: now);

  final List<_Streak> streaks;
  final ValueNotifier<Duration> now;

  static Color colorOf(Rarity r) => switch (r) {
    Rarity.three => Palette.threeStar,
    Rarity.four => Palette.fourStar,
    Rarity.five => Palette.goldBright,
  };

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in streaks) {
      final t = ((now.value - s.start).inMicroseconds / s.length.inMicroseconds)
          .clamp(0.0, 1.0);
      final color = colorOf(s.rarity);
      final five = s.rarity == Rarity.five;
      final travel = five ? 0.7 : 1.0;
      final move = Curves.easeOutCubic.transform((t / travel).clamp(0.0, 1.0));
      final dir = Offset(math.cos(s.angle), math.sin(s.angle));
      final span = size.longestSide * (five ? 0.75 : 0.95);
      final start = Offset(s.from.dx * size.width, s.from.dy * size.height);
      final head = start + dir * (span * move);
      final tailLength = span * (five ? 0.35 : 0.28) * (1 - move * 0.6);
      final tail = head - dir * tailLength;
      final fade = five
          ? (t < 0.85 ? 1.0 : 1 - (t - 0.85) / 0.15)
          : (1 - t).clamp(0.0, 1.0);

      final shader = LinearGradient(
        colors: [
          color.withValues(alpha: 0),
          color.withValues(alpha: fade),
        ],
      ).createShader(Rect.fromPoints(tail, head));
      canvas.drawLine(
        tail,
        head,
        Paint()
          ..shader = shader
          ..strokeWidth = five ? 4 : 2.5
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        head,
        five ? 7 : 4.5,
        Paint()
          ..color = color.withValues(alpha: 0.5 * fade)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(
        head,
        five ? 3 : 2,
        Paint()..color = Colors.white.withValues(alpha: fade),
      );

      if (five && t > 0.55) {
        // The streak lands and bursts into a golden flash.
        final b = ((t - 0.55) / 0.45).clamp(0.0, 1.0);
        final burst = Curves.easeOutQuart.transform(b);
        final center = start + dir * span;
        canvas.drawCircle(
          center,
          30 + 140 * burst,
          Paint()
            ..color = Palette.goldBright.withValues(alpha: 0.35 * (1 - b))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30),
        );
        final rays = Paint()
          ..color = Palette.goldPale.withValues(alpha: 0.9 * (1 - b));
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4 + 0.2;
          final p =
              center + Offset(math.cos(a), math.sin(a)) * (20 + 90 * burst);
          canvas.drawPath(sparklePath(p, 6 * (1 - b) + 2), rays);
        }
        canvas.drawPath(
          sparklePath(center, 26 * (1 - b) + 6),
          Paint()..color = Colors.white.withValues(alpha: 1 - b),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_StreakPainter old) => true;
}
