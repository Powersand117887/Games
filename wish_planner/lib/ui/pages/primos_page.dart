import 'dart:math' as math;

import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../model/budget.dart';
import '../../model/diary.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'pity_page.dart';

/// The primogem diary: today's total, what changed since yesterday, and
/// every day before.
class PrimosPage extends StatelessWidget {
  const PrimosPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final stats = state.diaryStats();
    final days = state.diary.reversed.toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Text('Primogems', style: display(28)),
        const SizedBox(height: 4),
        const Text(
          'Log what you earn each day and watch your stash grow.',
          style: TextStyle(color: Palette.muted),
        ),
        const SizedBox(height: 14),
        const _TodayCard(),
        const SizedBox(height: 10),
        Row(
          children: [
            _Stat(
              label: 'Last 7 days',
              value: '+${fmt(stats.earned)}',
              color: CurrencyColors.primo,
            ),
            const SizedBox(width: 10),
            _Stat(
              label: 'Per day',
              value: fmt(stats.perDay.round()),
              color: Palette.text,
            ),
            const SizedBox(width: 10),
            _Stat(
              label: 'Streak',
              value: stats.streak == 1 ? '1 day' : '${stats.streak} days',
              color: Palette.gold,
            ),
          ],
        ),
        const SectionLabel('Last 14 days'),
        GlassCard(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 10),
          child: SizedBox(
            height: 150,
            child: EarningsBars(diary: state.diary, today: state.today),
          ),
        ),
        SectionLabel(
          'Diary',
          trailing: days.isEmpty
              ? null
              : Text(
                  '${days.length} ${days.length == 1 ? 'day' : 'days'}',
                  style: const TextStyle(color: Palette.muted, fontSize: 12),
                ),
        ),
        if (days.isEmpty)
          const GlassCard(
            child: Text(
              'Nothing yet. Add what you earned today and each day shows '
              'up here with its total and how it changed.',
              style: TextStyle(color: Palette.muted),
            ),
          )
        else
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (var i = 0; i < days.length && i < 60; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, indent: 16, endIndent: 16),
                  _DayRow(entry: days[i], today: state.today),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final accent = context.accent;
    final before = state.primosDayBefore;
    final change = state.primos - before;
    final earned = state.earnedToday;
    final pulls = state.primos ~/ primosPerPull;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'TOTAL TODAY',
            style: TextStyle(
              color: Palette.muted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(
                Icons.diamond_outlined,
                color: CurrencyColors.primo,
                size: 30,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AnimatedCount(
                    state.primos,
                    style: const TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Text(
            pulls == 1
                ? '1 pull in primogems'
                : '${fmt(pulls)} pulls in primogems',
            style: const TextStyle(color: Palette.muted),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _Figure(label: 'Day before', value: fmt(before)),
              _Figure(
                label: 'Change',
                value: change == 0
                    ? '0'
                    : change > 0
                    ? '+${fmt(change)}'
                    : '−${fmt(-change)}',
                color: change > 0
                    ? Palette.good
                    : change < 0
                    ? Palette.warn
                    : null,
              ),
              _Figure(
                label: 'Earned today',
                value: '+${fmt(earned)}',
                color: earned > 0 ? CurrencyColors.primo : null,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: FilledButton.icon(
                  onPressed: () => logEarnings(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Add today'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: OutlinedButton(
                  onPressed: () async {
                    final v = await editNumber(
                      context,
                      title: 'Primogems you have',
                      value: state.primos,
                      hint:
                          'Set your exact total, for example after spending '
                          'some. This does not count as earned.',
                    );
                    if (v != null) state.setWallet(primos: v);
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    side: BorderSide(color: accent.withValues(alpha: 0.6)),
                  ),
                  child: const Text('Set total'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Palette.muted, fontSize: 12)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Palette.muted, fontSize: 12),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.entry, required this.today});

  final DayEntry entry;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final ago = today.difference(entry.date).inHours / 24;
    final name = ago.round() == 0
        ? 'Today'
        : ago.round() == 1
        ? 'Yesterday'
        : DateFormat('EEE, MMM d').format(entry.date);
    final change = entry.change;
    final details = [
      if (entry.earned > 0) '+${fmt(entry.earned)} earned',
      if (entry.spent > 0) '−${fmt(entry.spent)} spent',
      'from ${fmt(entry.opening)}',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  details,
                  style: const TextStyle(color: Palette.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                fmt(entry.closing),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              Text(
                change == 0
                    ? '±0'
                    : change > 0
                    ? '+${fmt(change)}'
                    : '−${fmt(-change)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: change > 0
                      ? Palette.good
                      : change < 0
                      ? Palette.warn
                      : Palette.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bars for primogems earned on each of the last 14 days.
class EarningsBars extends StatelessWidget {
  const EarningsBars({super.key, required this.diary, required this.today});

  final List<DayEntry> diary;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final byDay = {for (final d in diary) d.date: d.earned};
    final days = [
      for (var i = 13; i >= 0; i--)
        DateTime(today.year, today.month, today.day - i),
    ];
    final values = [for (final d in days) byDay[d] ?? 0];
    return CustomPaint(
      painter: _BarsPainter(
        values: values,
        labels: [for (final d in days) DateFormat('d').format(d)],
        accent: context.accent,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.values,
    required this.labels,
    required this.accent,
  });

  final List<int> values;
  final List<String> labels;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    const labelH = 18.0, valueH = 16.0;
    final top = math.max(1, values.reduce(math.max));
    final slot = size.width / values.length;
    final barW = math.min(18.0, slot * 0.62);
    final chartH = size.height - labelH - valueH;
    final base = Paint()..color = Palette.muted.withValues(alpha: 0.12);
    for (var i = 0; i < values.length; i++) {
      final x = slot * i + slot / 2;
      final isToday = i == values.length - 1;
      final h = values[i] == 0 ? 3.0 : math.max(4.0, chartH * values[i] / top);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x - barW / 2, valueH + chartH - h, barW, h),
        const Radius.circular(5),
      );
      if (values[i] == 0) {
        canvas.drawRRect(rect, base);
      } else {
        final color = isToday ? accent : CurrencyColors.primo;
        canvas.drawRRect(
          rect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color, color.withValues(alpha: 0.35)],
            ).createShader(rect.outerRect),
        );
      }
      if (values[i] == top && values[i] > 0) {
        _text(
          canvas,
          fmt(values[i]),
          Offset(x, valueH + chartH - h - 14),
          Palette.text,
          10,
        );
      }
      _text(
        canvas,
        labels[i],
        Offset(x, size.height - labelH + 4),
        isToday ? accent : Palette.muted,
        10,
      );
    }
  }

  void _text(Canvas canvas, String s, Offset center, Color color, double sz) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: color,
          fontSize: sz,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy));
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.accent != accent ||
      old.values.join(',') != values.join(',') ||
      old.labels.join(',') != labels.join(',');
}
