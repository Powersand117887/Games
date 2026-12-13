import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The night-sky background: a gradient with slowly twinkling stars.
///
/// Redraws about 20 times a second while [animate] is on, and not at all
/// while it is off.
class Starfield extends StatefulWidget {
  const Starfield({super.key, required this.animate, required this.amoled});

  final bool animate;
  final bool amoled;

  @override
  State<Starfield> createState() => _StarfieldState();
}

class _Star {
  _Star(math.Random r)
    : x = r.nextDouble(),
      y = r.nextDouble(),
      radius = 0.35 + math.pow(r.nextDouble(), 3) * 1.4,
      phase = r.nextDouble() * math.pi * 2,
      speed = 0.4 + r.nextDouble() * 1.2,
      tint = r.nextDouble();

  final double x, y, radius, phase, speed, tint;
}

class _StarfieldState extends State<Starfield>
    with SingleTickerProviderStateMixin {
  late final List<_Star> _stars;
  late final Ticker _ticker;
  final _time = ValueNotifier<double>(0);
  int _frame = 0;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(20261213);
    _stars = List.generate(150, (_) => _Star(rng));
    _ticker = createTicker((elapsed) {
      // Every third frame is plenty for a twinkle.
      if (++_frame % 3 == 0) {
        _time.value = elapsed.inMilliseconds / 1000;
      }
    });
    if (widget.animate) _ticker.start();
  }

  @override
  void didUpdateWidget(Starfield old) {
    super.didUpdateWidget(old);
    if (widget.animate && !_ticker.isActive) _ticker.start();
    if (!widget.animate && _ticker.isActive) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _SkyPainter(_stars, _time, widget.amoled),
      child: const SizedBox.expand(),
    ),
  );
}

class _SkyPainter extends CustomPainter {
  _SkyPainter(this.stars, this.time, this.amoled) : super(repaint: time);

  final List<_Star> stars;
  final ValueNotifier<double> time;
  final bool amoled;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (amoled) {
      canvas.drawRect(rect, Paint()..color = Colors.black);
    } else {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.nightMid, Palette.night, Color(0xFF070A1A)],
            stops: [0, 0.55, 1],
          ).createShader(rect),
      );
      // Soft glow near the top, like a moon behind clouds.
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0.6, -1.05),
            radius: 1.1,
            colors: [
              Palette.nightTop.withValues(alpha: 0.9),
              Palette.nightTop.withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
    }

    final t = time.value;
    final paint = Paint();
    final drift = t * 0.004;
    for (final s in stars) {
      final twinkle = 0.55 + 0.45 * math.sin(t * s.speed + s.phase);
      final alpha = (amoled ? 0.5 : 0.85) * twinkle * (0.35 + s.radius / 2);
      final dx = ((s.x + drift * s.speed) % 1) * size.width;
      final dy = s.y * size.height;
      final color = s.tint > 0.85
          ? Palette.goldPale
          : s.tint > 0.7
          ? const Color(0xFFCFD8FF)
          : Colors.white;
      paint.color = color.withValues(alpha: alpha.clamp(0, 1));
      canvas.drawCircle(Offset(dx, dy), s.radius, paint);
      if (s.radius > 1.45) {
        // A few bright stars get a faint cross flare.
        paint.color = color.withValues(alpha: alpha * 0.35);
        paint.strokeWidth = 0.6;
        final f = s.radius * 3.2 * twinkle;
        canvas.drawLine(Offset(dx - f, dy), Offset(dx + f, dy), paint);
        canvas.drawLine(Offset(dx, dy - f), Offset(dx, dy + f), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.amoled != amoled || old.stars != stars;
}
