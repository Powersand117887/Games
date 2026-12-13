import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../model/gacha.dart';
import '../theme.dart';
import 'common.dart';

/// The big pity ring: fills from 0 to hard pity, turns gold in soft pity, and
/// shows how far the current wallet reaches with an outer arc.
class PityGauge extends StatefulWidget {
  const PityGauge({
    super.key,
    required this.pity,
    required this.rules,
    required this.reach,
  });

  final int pity;
  final BannerRules rules;

  /// Pulls the wallet pays for.
  final int reach;

  @override
  State<PityGauge> createState() => _PityGaugeState();
}

class _PityGaugeState extends State<PityGauge> with TickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  bool get _inSoft => widget.pity + 1 >= widget.rules.softPityStart;

  (bool, bool)? _pulseMode;

  /// Starts or stops the soft-pity pulse after the frame, never mid-build.
  void _schedulePulse(bool animate) {
    final mode = (_inSoft, animate);
    if (mode == _pulseMode) return;
    _pulseMode = mode;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncPulse(animate);
    });
  }

  void _syncPulse(bool animate) {
    if (_inSoft && animate) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
      _pulse.value = _inSoft ? 1 : 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animate = effectsOn(context);
    _schedulePulse(animate);
    final accent = context.accent;
    final rules = widget.rules;
    final toSoft = rules.softPityStart - widget.pity;
    final status = widget.pity + 1 >= rules.hardPity
        ? 'Next pull is a guaranteed 5★'
        : _inSoft
        ? 'Soft pity: every pull is boosted'
        : 'Soft pity in $toSoft ${toSoft == 1 ? 'pull' : 'pulls'}';

    return AspectRatio(
      aspectRatio: 1,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: widget.pity.toDouble()),
        duration: animate ? const Duration(milliseconds: 700) : Duration.zero,
        curve: Curves.easeOutCubic,
        builder: (context, pity, _) => TweenAnimationBuilder<double>(
          tween: Tween(end: widget.reach.toDouble()),
          duration: animate ? const Duration(milliseconds: 700) : Duration.zero,
          curve: Curves.easeOutCubic,
          builder: (context, reach, _) => AnimatedBuilder(
            animation: _pulse,
            builder: (context, _) => CustomPaint(
              painter: _GaugePainter(
                pity: pity,
                reach: reach,
                rules: rules,
                accent: accent,
                pulse: _pulse.value,
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(48),
                  child: FittedBox(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'PITY',
                          style: TextStyle(
                            color: Palette.muted,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 3,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          '${pity.round()}',
                          style: TextStyle(
                            fontSize: 76,
                            height: 1.05,
                            fontWeight: FontWeight.w800,
                            color: Color.lerp(
                              Palette.text,
                              Palette.goldBright,
                              _inSoft ? 0.6 + 0.4 * _pulse.value : 0,
                            ),
                          ),
                        ),
                        Text(
                          'of ${rules.hardPity}',
                          style: const TextStyle(
                            color: Palette.muted,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          status,
                          style: TextStyle(
                            color: _inSoft ? Palette.gold : accent,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({
    required this.pity,
    required this.reach,
    required this.rules,
    required this.accent,
    required this.pulse,
  });

  final double pity;
  final double reach;
  final BannerRules rules;
  final Color accent;
  final double pulse;

  static const _start = 120 * math.pi / 180;
  static const _sweep = 300 * math.pi / 180;

  double _angle(double v) => _start + _sweep * (v / rules.hardPity);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 26;
    final ring = Rect.fromCircle(center: c, radius: r);
    const width = 15.0;
    final h = rules.hardPity.toDouble();
    final soft = rules.softPityStart - 1.0;
    final inSoft = pity + 1 >= rules.softPityStart;

    // Track.
    canvas.drawArc(
      ring,
      _start,
      _sweep,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.07)
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
    // Soft pity zone.
    canvas.drawArc(
      ring,
      _angle(soft),
      _angle(h) - _angle(soft),
      false,
      Paint()
        ..color = Palette.gold.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.butt,
    );

    // Ticks every 10 pulls, with labels at soft and hard pity.
    final tick = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 1.5;
    for (var v = 0; v <= rules.hardPity; v += 10) {
      final a = _angle(v.toDouble());
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        c + d * (r - width / 2 - 9),
        c + d * (r - width / 2 - 4),
        tick,
      );
    }
    _label(
      canvas,
      c,
      r - width / 2 - 20,
      soft + 1,
      '${rules.softPityStart}',
      Palette.gold.withValues(alpha: 0.85),
    );
    _label(
      canvas,
      c,
      r - width / 2 - 20,
      h,
      '${rules.hardPity}',
      Palette.muted,
    );

    // How far the wallet reaches: an outer arc from current pity.
    final reachEnd = math.min(pity + reach, h);
    if (reach > 0 && reachEnd > pity) {
      final outer = Rect.fromCircle(center: c, radius: r + width / 2 + 9);
      canvas.drawArc(
        outer,
        _angle(pity),
        _angle(reachEnd) - _angle(pity),
        false,
        Paint()
          ..color = accent.withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
      final a = _angle(reachEnd);
      final end = c + Offset(math.cos(a), math.sin(a)) * (r + width / 2 + 9);
      canvas.drawCircle(end, 4.5, Paint()..color = accent);
    }

    // Progress.
    if (pity > 0) {
      // The gradient spans the full circle so the rounded cap just before
      // the start (in the gap at the bottom) gets the start colour.
      const f = _sweep / (2 * math.pi);
      final shader = SweepGradient(
        colors: [
          accent.withValues(alpha: 0.75),
          accent,
          Palette.goldBright,
          Palette.gold,
          Palette.gold,
          accent.withValues(alpha: 0.75),
        ],
        stops: [0, f * soft / h, f * (soft + 3) / h, f, f + (1 - f) / 2, 1],
        transform: const GradientRotation(_start),
      ).createShader(ring);
      if (inSoft) {
        canvas.drawArc(
          ring,
          _start,
          _angle(pity) - _start,
          false,
          Paint()
            ..color = Palette.gold.withValues(alpha: 0.25 + 0.35 * pulse)
            ..style = PaintingStyle.stroke
            ..strokeWidth = width + 10
            ..strokeCap = StrokeCap.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
        );
      }
      canvas.drawArc(
        ring,
        _start,
        _angle(pity) - _start,
        false,
        Paint()
          ..shader = shader
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    // Head.
    final a = _angle(pity);
    final head = c + Offset(math.cos(a), math.sin(a)) * r;
    final headColor = inSoft ? Palette.goldBright : accent;
    canvas.drawCircle(
      head,
      13,
      Paint()
        ..color = headColor.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawCircle(head, 6.5, Paint()..color = Colors.white);
  }

  void _label(
    Canvas canvas,
    Offset c,
    double radius,
    double v,
    String text,
    Color color,
  ) {
    final a = _angle(v);
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final p = c + Offset(math.cos(a), math.sin(a)) * radius;
    tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.pity != pity ||
      old.reach != reach ||
      old.accent != accent ||
      old.pulse != pulse ||
      old.rules != rules;
}
