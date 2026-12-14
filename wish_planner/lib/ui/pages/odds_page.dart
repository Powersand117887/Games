import 'package:material_ui/material_ui.dart';

import '../../model/gacha.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import 'math_page.dart';
import 'pity_page.dart';

class OddsPage extends StatefulWidget {
  const OddsPage({super.key});

  @override
  State<OddsPage> createState() => _OddsPageState();
}

class _OddsPageState extends State<OddsPage> {
  int? _scrub;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final kind = state.banner;
    final rules = state.rules;
    final data = state.current;
    final curve = state.odds(kind);
    final pulls = state.pullsNow;
    final showing = _scrub ?? pulls;
    final chance = curve.chanceWithin(showing);
    final accent = context.accent;
    final name = data.target.isEmpty
        ? (kind == BannerKind.character
              ? 'the featured character'
              : 'the charted weapon')
        : data.target;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Text('Your odds', style: display(28)),
        const SizedBox(height: 4),
        const Text(
          'Exact chances from your pity, worked out over every possible '
          'run of pulls.',
          style: TextStyle(color: Palette.muted),
        ),
        const SizedBox(height: 14),
        const BannerSwitch(),
        const SectionLabel('Goal'),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                kind == BannerKind.character
                    ? 'How many copies? C0 is the first, C6 is all seven.'
                    : 'How many copies? R1 is the first, R5 is all five.',
                style: const TextStyle(color: Palette.muted),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var n = 1; n <= rules.maxCopies; n++)
                    ChoiceChip(
                      label: Text(rules.copiesLabel(n)),
                      selected: data.goalCopies == n,
                      showCheckmark: false,
                      selectedColor: accent.withValues(alpha: 0.25),
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: data.goalCopies == n ? accent : Palette.text,
                      ),
                      onSelected: (_) {
                        buzz(context, Buzz.tick);
                        state.setGoal(kind, n);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassCard(
          glow: chance >= 0.5 ? accent : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _scrub == null
                    ? 'With your ${fmt(pulls)} ${pulls == 1 ? 'pull' : 'pulls'}'
                    : 'With ${fmt(showing)} ${showing == 1 ? 'pull' : 'pulls'}',
                style: const TextStyle(
                  color: Palette.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  AnimatedPercent(
                    chance,
                    style: TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.w800,
                      color: _scrub == null ? accent : Palette.goldBright,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'chance of $name ${rules.copiesLabel(data.goalCopies)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              OddsChart(
                curve: curve,
                budget: pulls,
                onScrub: (n) => setState(() => _scrub = n),
              ),
              const SizedBox(height: 4),
              const Center(
                child: Text(
                  'Drag across the chart to try other budgets.',
                  style: TextStyle(color: Palette.muted, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SectionLabel('What it takes'),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                label: 'On average',
                pulls: curve.expectedPulls.ceil(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(
                label: '50% chance',
                pulls: curve.pullsForChance(0.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                label: '90% chance',
                pulls: curve.pullsForChance(0.9),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(
                label: 'Worst case',
                pulls: curve.worstCase,
                highlight: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const MathPage()),
          ),
          icon: const Icon(Icons.functions),
          label: const Text('How the math works'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.pulls,
    this.highlight = false,
  });

  final String label;
  final int pulls;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final short = state.primosFor(pulls);
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: Palette.muted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                AnimatedCount(
                  pulls,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: highlight ? Palette.goldBright : Palette.text,
                  ),
                ),
                const Text(' pulls', style: TextStyle(color: Palette.muted)),
              ],
            ),
          ),
          const SizedBox(height: 2),
          short == 0
              ? const Text(
                  'Covered',
                  style: TextStyle(
                    color: Palette.good,
                    fontWeight: FontWeight.w800,
                  ),
                )
              : Text(
                  '${fmt(short)} primos short',
                  style: const TextStyle(
                    color: Palette.goldBright,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
        ],
      ),
    );
  }
}
