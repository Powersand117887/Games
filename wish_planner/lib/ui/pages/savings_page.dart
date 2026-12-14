import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../model/budget.dart';
import '../../model/gacha.dart';
import '../../model/income.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import 'pity_page.dart';

class SavingsPage extends StatelessWidget {
  const SavingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final kind = state.banner;
    final rules = state.rules;
    final data = state.current;
    final p = data.progress;
    final projection = state.projection;
    final (walletThen, refundsThen) = state.atTarget(projection);
    final pullsThen = affordablePulls(walletThen, refundsThen);
    final chanceThen = state.odds(kind).chanceWithin(pullsThen);
    final dates = DateFormat('EEE, MMM d');
    final target = state.targetDate;
    final days = daysBetween(state.today, target);
    final accent = context.accent;

    // Total primogems needed for each milestone, with fates and starglitter
    // counted as they will be on the target date.
    int totalFor(int pulls) =>
        state.primos + primosNeededFor(pulls, state.wallet, refundsThen);
    final goals = [
      SavingsGoal(
        'Soft pity',
        totalFor((rules.softPityStart - p.pity).clamp(0, rules.hardPity)),
        Palette.gold,
      ),
      SavingsGoal(
        'Hard pity',
        totalFor(rules.hardPity - p.pity),
        Palette.goldBright,
      ),
      SavingsGoal(
        kind == BannerKind.character
            ? 'Featured, worst case'
            : 'Charted, worst case',
        totalFor(worstCasePulls(kind, p, 1)),
        accent,
      ),
    ];

    Future<void> pickDate() async {
      final picked = await showDatePicker(
        context: context,
        initialDate: target.isBefore(state.today) ? state.today : target,
        firstDate: state.today,
        lastDate: state.today.add(const Duration(days: maxProjectionDays)),
        helpText: 'Save until',
      );
      if (picked != null) state.setTargetDate(picked);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Text('Savings', style: display(28)),
        const SizedBox(height: 4),
        const Text(
          'What you will have by the next banner, and what it gets you.',
          style: TextStyle(color: Palette.muted),
        ),
        const SizedBox(height: 14),
        GlassCard(
          onTap: pickDate,
          child: Row(
            children: [
              Icon(Icons.event, color: accent),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SAVING UNTIL',
                      style: TextStyle(
                        color: Palette.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.6,
                      ),
                    ),
                    Text(dates.format(target), style: display(20)),
                    Text(
                      days <= 0
                          ? 'That date has passed. Tap to pick a new one.'
                          : 'in $days ${days == 1 ? 'day' : 'days'}',
                      style: const TextStyle(color: Palette.muted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.edit_calendar_outlined, color: Palette.muted),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            for (final (label, d) in const [
              ('1 week', 7),
              ('3 weeks', 21),
              ('1 version', 42),
              ('2 versions', 84),
            ])
              ActionChip(
                label: Text(label),
                onPressed: () {
                  buzz(context, Buzz.tick);
                  state.setTargetDate(state.today.add(Duration(days: d)));
                },
              ),
          ],
        ),
        const SizedBox(height: 14),
        GlassCard(
          glow: chanceThen >= 0.5 ? accent : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'By ${DateFormat('MMM d').format(target)} you should have',
                style: const TextStyle(
                  color: Palette.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    AnimatedCount(
                      projection.finalPrimos,
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        color: CurrencyColors.primo,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'primogems',
                      style: TextStyle(color: Palette.muted, fontSize: 16),
                    ),
                  ],
                ),
              ),
              Text(
                '+${fmt(projection.finalPrimos - state.primos)} from today. '
                'With your fates and starglitter: ${fmt(pullsThen)} pulls.',
                style: const TextStyle(color: Palette.muted),
              ),
              const SizedBox(height: 14),
              SavingsChart(projection: projection, goals: goals),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.casino_outlined, color: accent, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'Chance of your goal by then: '),
                          TextSpan(
                            text: pct(chanceThen),
                            style: TextStyle(
                              color: accent,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          TextSpan(
                            text: ' (${rules.copiesLabel(data.goalCopies)})',
                          ),
                        ],
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SectionLabel('Income'),
        GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              SwitchListTile(
                value: state.commissions,
                onChanged: (v) => state.edit(() => state.commissions = v),
                secondary: const Icon(Icons.checklist_rtl),
                title: const Text(
                  'Daily commissions',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: const Text('60 a day'),
              ),
              _IncomeRow(
                icon: Icons.nightlight_outlined,
                title: 'Welkin Moon',
                subtitle: '90 a day while it lasts',
                value: '${state.welkinDaysLeft} days',
                onTap: () async {
                  final v = await editNumber(
                    context,
                    title: 'Welkin days left',
                    value: state.welkinDaysLeft,
                    hint:
                        'Shown on the Welkin icon in game. It counts '
                        'down here by itself.',
                    quickAdds: const [30, -30],
                    max: 9999,
                  );
                  if (v != null) state.setWelkinDays(v);
                },
              ),
              _IncomeRow(
                icon: Icons.layers_outlined,
                title: 'Spiral Abyss',
                subtitle: 'Each reset on the 16th',
                value: fmt(state.abyssPerCycle),
                onTap: () async {
                  final v = await editNumber(
                    context,
                    title: 'Spiral Abyss primogems',
                    value: state.abyssPerCycle,
                    hint:
                        'Per monthly reset, for the stars you usually '
                        'clear. 800 is the full amount.',
                    max: 5000,
                  );
                  if (v != null) state.edit(() => state.abyssPerCycle = v);
                },
              ),
              _IncomeRow(
                icon: Icons.theater_comedy_outlined,
                title: 'Imaginarium Theater',
                subtitle: 'Each reset on the 1st',
                value: fmt(state.theaterPerCycle),
                onTap: () async {
                  final v = await editNumber(
                    context,
                    title: 'Imaginarium Theater primogems',
                    value: state.theaterPerCycle,
                    hint:
                        'Per monthly reset, for the acts you usually '
                        'clear.',
                    max: 5000,
                  );
                  if (v != null) state.edit(() => state.theaterPerCycle = v);
                },
              ),
              _IncomeRow(
                icon: Icons.celebration_outlined,
                title: 'Everything else',
                subtitle: 'Events, codes, compensation, pass',
                value: fmt(state.otherPrimos),
                onTap: () async {
                  final v = await editNumber(
                    context,
                    title: 'Other primogems by then',
                    value: state.otherPrimos,
                    hint:
                        'Your total guess until the target date. A version '
                        '(6 weeks) often brings 1,500–3,000 from events, '
                        'about 300 from livestream codes and 600 '
                        'maintenance compensation.',
                    quickAdds: const [300, 600, 1000, -300],
                    max: 99999,
                  );
                  if (v != null) state.edit(() => state.otherPrimos = v);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          "Assumes today's commissions are already in your total. The "
          'starglitter shop restocks 5 fates on the 1st of each month.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Palette.muted, fontSize: 12),
        ),
      ],
    );
  }
}

class _IncomeRow extends StatelessWidget {
  const _IncomeRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    leading: Icon(icon),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
    subtitle: Text(subtitle),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: context.accent,
            fontSize: 16,
          ),
        ),
        const SizedBox(width: 4),
        const Icon(Icons.chevron_right, color: Palette.muted),
      ],
    ),
  );
}
