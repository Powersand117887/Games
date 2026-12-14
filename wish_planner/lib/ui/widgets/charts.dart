import 'dart:math' as math;

import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../model/gacha.dart';
import '../../model/income.dart';
import '../theme.dart';
import 'common.dart';

const _labelStyle = TextStyle(
  fontFamily: 'Nunito',
  fontSize: 11,
  fontWeight: FontWeight.w700,
  color: Palette.muted,
);

TextPainter _text(String s, TextStyle style) => TextPainter(
  text: TextSpan(text: s, style: style),
  textDirection: TextDirection.ltr,
)..layout();

/// A step size of 1, 2 or 5 × 10ⁿ giving about [count] steps over [range].
double _niceStep(double range, int count) {
  if (range <= 0) return 1;
  final raw = range / count;
  final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final n = raw / mag;
  final nice = n < 1.5
      ? 1
      : n < 3
      ? 2
      : n < 7
      ? 5
      : 10;
  return nice * mag;
}

void _dashedLine(
  Canvas canvas,
  Offset a,
  Offset b,
  Paint paint, {
  double dash = 5,
  double gap = 4,
}) {
  final total = (b - a).distance;
  if (total == 0) return;
  final dir = (b - a) / total;
  var d = 0.0;
  while (d < total) {
    final e = math.min(d + dash, total);
    canvas.drawLine(a + dir * d, a + dir * e, paint);
    d = e + gap;
  }
}

void _bubble(
  Canvas canvas,
  Offset anchor,
  String text,
  Color color,
  Size size,
) {
  final tp = _text(
    text,
    const TextStyle(
      fontFamily: 'Nunito',
      fontSize: 12,
      fontWeight: FontWeight.w800,
      color: Palette.night,
    ),
  );
  const padX = 8.0, padY = 4.0;
  final w = tp.width + padX * 2, h = tp.height + padY * 2;
  var left = anchor.dx - w / 2;
  left = left.clamp(0.0, size.width - w);
  var top = anchor.dy - h - 10;
  if (top < 0) top = anchor.dy + 10;
  final rect = RRect.fromRectAndRadius(
    Rect.fromLTWH(left, top, w, h),
    const Radius.circular(9),
  );
  canvas.drawRRect(rect, Paint()..color = color);
  tp.paint(canvas, Offset(left + padX, top + padY));
}

/// Chance of reaching the goal against the number of further pulls.
/// Drag across it to read off any point.
class OddsChart extends StatefulWidget {
  const OddsChart({
    super.key,
    required this.curve,
    required this.budget,
    this.onScrub,
  });

  final OddsCurve curve;

  /// Pulls the wallet pays for now.
  final int budget;
  final ValueChanged<int?>? onScrub;

  @override
  State<OddsChart> createState() => _OddsChartState();
}

class _OddsChartState extends State<OddsChart> {
  int? _scrub;

  int get _xMax {
    final c = widget.curve;
    final settled = c.pullsForChance(0.999);
    final want = math.max(settled, math.min(widget.budget, c.worstCase));
    return math.max(10, math.min(c.worstCase, (want * 1.08).ceil()));
  }

  void _update(Offset local, Size size) {
    final plot = _OddsPainter.plotRect(size);
    final x = ((local.dx - plot.left) / plot.width).clamp(0.0, 1.0);
    final n = (x * _xMax).round();
    if (n != _scrub) {
      setState(() => _scrub = n);
      widget.onScrub?.call(n);
      buzz(context, Buzz.tick);
    }
  }

  void _end() {
    setState(() => _scrub = null);
    widget.onScrub?.call(null);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = Size(box.maxWidth, 220);
      return GestureDetector(
        onHorizontalDragStart: (d) => _update(d.localPosition, size),
        onHorizontalDragUpdate: (d) => _update(d.localPosition, size),
        onHorizontalDragEnd: (_) => _end(),
        onTapDown: (d) => _update(d.localPosition, size),
        onTapUp: (_) => _end(),
        child: CustomPaint(
          size: size,
          painter: _OddsPainter(
            curve: widget.curve,
            budget: widget.budget,
            xMax: _xMax,
            scrub: _scrub,
            accent: context.accent,
          ),
        ),
      );
    },
  );
}

class _OddsPainter extends CustomPainter {
  _OddsPainter({
    required this.curve,
    required this.budget,
    required this.xMax,
    required this.scrub,
    required this.accent,
  });

  final OddsCurve curve;
  final int budget;
  final int xMax;
  final int? scrub;
  final Color accent;

  static Rect plotRect(Size s) =>
      Rect.fromLTRB(38, 12, s.width - 10, s.height - 24);

  @override
  void paint(Canvas canvas, Size size) {
    final plot = plotRect(size);
    Offset at(int n) => Offset(
      plot.left + plot.width * n / xMax,
      plot.bottom - plot.height * curve.chanceWithin(n),
    );

    // Grid and y labels.
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    for (final p in [0.0, 0.25, 0.5, 0.75, 1.0]) {
      final y = plot.bottom - plot.height * p;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      final tp = _text('${(p * 100).round()}%', _labelStyle);
      tp.paint(canvas, Offset(plot.left - tp.width - 6, y - tp.height / 2));
    }
    // X labels.
    final step = _niceStep(xMax.toDouble(), 4);
    for (var v = 0.0; v <= xMax + 0.01; v += step) {
      final x = plot.left + plot.width * v / xMax;
      final tp = _text(fmt(v), _labelStyle);
      tp.paint(canvas, Offset(x - tp.width / 2, plot.bottom + 6));
    }

    // Curve, solid up to the budget and faint beyond.
    final full = Path()..moveTo(at(0).dx, at(0).dy);
    for (var n = 1; n <= xMax; n++) {
      final p = at(n);
      full.lineTo(p.dx, p.dy);
    }
    final b = math.min(budget, xMax);
    if (b > 0) {
      final area = Path()..moveTo(plot.left, plot.bottom);
      for (var n = 0; n <= b; n++) {
        final p = at(n);
        area.lineTo(p.dx, p.dy);
      }
      area
        ..lineTo(at(b).dx, plot.bottom)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              accent.withValues(alpha: 0.38),
              accent.withValues(alpha: 0.02),
            ],
          ).createShader(plot),
      );
    }
    canvas.drawPath(
      full,
      Paint()
        ..color = accent.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    if (b > 0) {
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(0, 0, at(b).dx + 1.5, size.height));
      canvas.drawPath(
        full,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.restore();
    }

    // "You are here".
    final you = at(b);
    _dashedLine(
      canvas,
      Offset(you.dx, plot.top),
      Offset(you.dx, plot.bottom),
      Paint()
        ..color = accent.withValues(alpha: 0.7)
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(you, 6, Paint()..color = accent);
    canvas.drawCircle(you, 2.5, Paint()..color = Colors.white);

    if (scrub == null) {
      _bubble(
        canvas,
        you,
        budget > xMax ? 'Covered' : 'You: ${pct(curve.chanceWithin(budget))}',
        accent,
        size,
      );
    } else {
      final s = scrub!;
      final p = at(s);
      canvas.drawLine(
        Offset(p.dx, plot.top),
        Offset(p.dx, plot.bottom),
        Paint()
          ..color = Palette.goldPale.withValues(alpha: 0.7)
          ..strokeWidth = 1.5,
      );
      canvas.drawCircle(p, 6, Paint()..color = Palette.goldBright);
      _bubble(
        canvas,
        p,
        '${fmt(s)} pulls: ${pct(curve.chanceWithin(s))}',
        Palette.goldBright,
        size,
      );
    }
  }

  @override
  bool shouldRepaint(_OddsPainter old) =>
      old.curve != curve ||
      old.budget != budget ||
      old.xMax != xMax ||
      old.scrub != scrub ||
      old.accent != accent;
}

/// A primogem total the savings chart should mark.
class SavingsGoal {
  const SavingsGoal(this.label, this.primos, this.color);
  final String label;
  final int primos;
  final Color color;
}

/// Primogems piling up day by day, with goal lines and where they are crossed.
class SavingsChart extends StatelessWidget {
  const SavingsChart({
    super.key,
    required this.projection,
    required this.goals,
  });

  final Projection projection;
  final List<SavingsGoal> goals;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 230,
    width: double.infinity,
    child: CustomPaint(
      painter: _SavingsPainter(projection, goals, context.accent),
    ),
  );
}

class _SavingsPainter extends CustomPainter {
  _SavingsPainter(this.p, this.goals, this.accent);

  final Projection p;
  final List<SavingsGoal> goals;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(46, 14, size.width - 12, size.height - 24);
    final days = math.max(1, p.days);
    final top = [
      p.finalPrimos,
      for (final g in goals) g.primos,
    ].reduce(math.max).toDouble();
    final yMax = math.max(1600.0, top * 1.12);
    Offset at(int day, num v) => Offset(
      plot.left + plot.width * day / days,
      plot.bottom - plot.height * (v / yMax).clamp(0.0, 1.0),
    );

    // Grid and labels.
    final step = _niceStep(yMax, 4);
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    for (var v = 0.0; v <= yMax; v += step) {
      final y = at(0, v).dy;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      final label = v >= 1000
          ? '${(v / 1000).toStringAsFixed(v % 1000 == 0 ? 0 : 1)}k'
          : fmt(v);
      final tp = _text(label, _labelStyle);
      tp.paint(canvas, Offset(plot.left - tp.width - 6, y - tp.height / 2));
    }
    final dates = DateFormat('MMM d');
    final first = _text('Today', _labelStyle);
    first.paint(canvas, Offset(plot.left, plot.bottom + 6));
    if (p.days > 0) {
      final last = _text(dates.format(p.dayAt(p.days)), _labelStyle);
      last.paint(canvas, Offset(plot.right - last.width, plot.bottom + 6));
    }

    // Area and line.
    final line = Path()
      ..moveTo(at(0, p.cumulative[0]).dx, at(0, p.cumulative[0]).dy);
    for (var i = 1; i <= p.days; i++) {
      final prev = at(i - 1, p.cumulative[i - 1]);
      final cur = at(i, p.cumulative[i]);
      line
        ..lineTo(cur.dx, prev.dy)
        ..lineTo(cur.dx, cur.dy);
    }
    if (p.days == 0) line.lineTo(plot.right, at(0, p.cumulative[0]).dy);
    final area = Path.from(line)
      ..lineTo(plot.right, plot.bottom)
      ..lineTo(plot.left, plot.bottom)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: 0.35),
            accent.withValues(alpha: 0.02),
          ],
        ).createShader(plot),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Goal lines and where they are crossed. Labels that would overlap
    // (goals at about the same total) are placed side by side.
    final placed = <Rect>[];
    for (final g in goals) {
      final y = at(0, g.primos).dy;
      _dashedLine(
        canvas,
        Offset(plot.left, y),
        Offset(plot.right, y),
        Paint()
          ..color = g.color.withValues(alpha: 0.8)
          ..strokeWidth = 1.5,
      );
      final tp = _text(
        g.label,
        _labelStyle.copyWith(color: g.color, fontWeight: FontWeight.w800),
      );
      var label = Rect.fromLTWH(
        plot.left + 4,
        y - tp.height - 2,
        tp.width,
        tp.height,
      );
      for (final r in placed) {
        if (r.inflate(2).overlaps(label)) {
          label = label.translate(r.right + 10 - label.left, 0);
        }
      }
      if (label.right > plot.right) {
        label = Rect.fromLTWH(
          plot.right - tp.width,
          y + 2,
          tp.width,
          tp.height,
        );
      }
      placed.add(label);
      tp.paint(canvas, label.topLeft);
      final day = p.cumulative.indexWhere((v) => v >= g.primos);
      if (day >= 0) {
        final dot = at(day, g.primos);
        canvas.drawCircle(
          dot,
          9,
          Paint()
            ..color = g.color.withValues(alpha: 0.4)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
        canvas.drawCircle(dot, 4.5, Paint()..color = g.color);
      }
    }
  }

  @override
  bool shouldRepaint(_SavingsPainter old) => true;
}
