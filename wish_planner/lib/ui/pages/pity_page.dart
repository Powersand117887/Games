import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../model/budget.dart';
import '../../model/gacha.dart';
import '../../state/app_state.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/pity_gauge.dart';
import '../widgets/streaks.dart';

/// Colours for the three wish currencies.
abstract final class CurrencyColors {
  static const primo = Color(0xFF8FD3FF);
  static const fate = Color(0xFFF5A3D3);
  static const starglitter = Color(0xFFC9A5FF);
}

class PityPage extends StatelessWidget {
  const PityPage({super.key, required this.onOpenOdds});

  final VoidCallback onOpenOdds;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final kind = state.banner;
    final rules = state.rules;
    final data = state.current;
    final p = data.progress;
    final pulls = state.pullsNow;
    final inSoft = p.pity + 1 >= rules.softPityStart;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        const _Header(),
        const SizedBox(height: 14),
        const BannerSwitch(),
        const SizedBox(height: 14),
        GlassCard(
          glow: inSoft ? Palette.gold : null,
          onTap: () => editProgress(context, kind),
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
          child: Column(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: PityGauge(pity: p.pity, rules: rules, reach: pulls),
              ),
              const SizedBox(height: 6),
              _StatusTags(kind: kind, progress: p),
              const SizedBox(height: 6),
              Text(
                'Tap to set pity${kind == BannerKind.character ? ', 50/50 and Radiance' : ' and fate point'}',
                style: const TextStyle(color: Palette.muted, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const _LogButtons(),
        const SectionLabel('Your wishes'),
        const _WalletCard(),
        const SectionLabel('Milestones'),
        _Milestones(kind: kind, progress: p),
        const SectionLabel('Your odds'),
        _ChanceCard(onTap: onOpenOdds),
        const _History(),
      ],
    );
  }
}

/// Character / Weapon switch shared by the Pity and Odds pages.
class BannerSwitch extends StatelessWidget {
  const BannerSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return SegmentedButton<BannerKind>(
      segments: const [
        ButtonSegment(
          value: BannerKind.character,
          label: Text('Character'),
          icon: Icon(Icons.person_outline),
        ),
        ButtonSegment(
          value: BannerKind.weapon,
          label: Text('Weapon'),
          icon: Icon(Icons.shield_outlined),
        ),
      ],
      selected: {state.banner},
      showSelectedIcon: false,
      onSelectionChanged: (s) {
        buzz(context, Buzz.tick);
        state.setBanner(s.first);
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  Future<void> _portrait(BuildContext context) async {
    final state = AppScope.read(context);
    final kind = state.banner;
    final has = state.current.portrait != null;
    final choice = has
        ? await showModalBottomSheet<String>(
            context: context,
            builder: (context) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.image_outlined),
                    title: const Text('Choose another picture'),
                    onTap: () => Navigator.pop(context, 'pick'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.delete_outline),
                    title: const Text('Remove picture'),
                    onTap: () => Navigator.pop(context, 'remove'),
                  ),
                ],
              ),
            ),
          )
        : 'pick';
    if (choice == 'remove') {
      await state.setPortrait(kind, null);
    } else if (choice == 'pick') {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 640,
        maxHeight: 640,
        imageQuality: 88,
      );
      if (file != null) await state.setPortrait(kind, file.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final data = state.current;
    final accent = context.accent;
    final weapon = state.banner == BannerKind.weapon;
    final portrait = data.portrait;
    return Row(
      children: [
        GestureDetector(
          onTap: kIsWeb ? null : () => _portrait(context),
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(colors: [accent, Palette.gold, accent]),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.35),
                  blurRadius: 16,
                ),
              ],
            ),
            padding: const EdgeInsets.all(2.5),
            child: ClipOval(
              child: Container(
                color: const Color(0xFF1A1F4D),
                child: portrait != null && !kIsWeb
                    ? Image.file(
                        File(portrait),
                        key: ValueKey(portrait),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            Icon(Icons.add_a_photo_outlined, color: accent),
                      )
                    : Icon(
                        weapon ? Icons.shield_outlined : Icons.person_outline,
                        color: accent,
                        size: 30,
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final name = await editText(
                context,
                title: weapon ? 'Which weapon?' : 'Who are you saving for?',
                value: data.target,
                hint: weapon ? 'Weapon name' : 'Character name',
              );
              if (name != null) state.setTargetName(state.banner, name);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SAVING FOR',
                    style: TextStyle(
                      color: Palette.muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    data.target.isEmpty
                        ? (weapon
                              ? 'Tap to name a weapon'
                              : 'Tap to name a character')
                        : data.target,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: display(
                      22,
                      color: data.target.isEmpty ? Palette.muted : Palette.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusTags extends StatelessWidget {
  const _StatusTags({required this.kind, required this.progress});

  final BannerKind kind;
  final BannerProgress progress;

  @override
  Widget build(BuildContext context) {
    final p = progress;
    final accent = context.accent;
    if (kind == BannerKind.weapon) {
      return Tag(
        label: p.fatePoint >= 1
            ? 'Fate point 1/1: guaranteed'
            : 'Fate point 0/1',
        color: p.fatePoint >= 1 ? Palette.gold : accent,
        icon: Icons.route_outlined,
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        Tag(
          label: p.guaranteed ? 'Guaranteed' : '50/50',
          color: p.guaranteed ? Palette.gold : accent,
          icon: p.guaranteed ? Icons.verified_outlined : Icons.balance,
        ),
        Material(
          color: Colors.white.withValues(alpha: 0.06),
          shape: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Radiance',
                  style: TextStyle(
                    color: Palette.muted,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 8),
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Sparkle(
                      size: 13,
                      color: i < p.radiance
                          ? Palette.goldBright
                          : Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LogButtons extends StatelessWidget {
  const _LogButtons();

  void _log(BuildContext context, int n) {
    final state = AppScope.read(context);
    final r = state.logPulls(n);
    if (effectsOn(context)) {
      StreakLayer.fire(context, n >= 10 ? Rarity.four : Rarity.three);
    }
    buzz(context, Buzz.light);
    String message;
    if (r.enteredSoftPity) {
      buzz(context, Buzz.heavy);
      message = 'Soft pity! Every pull from here is boosted.';
    } else if (r.reachedHardPity) {
      message = 'Your next pull is a guaranteed 5★.';
    } else if (r.shortBy > 0) {
      message =
          'Pity updated. Not enough fates or primogems to pay for '
          '${r.shortBy} of them.';
    } else {
      message = n == 1 ? 'Logged 1 pull.' : 'Logged $n pulls.';
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 3),
          action: SnackBarAction(label: 'Undo', onPressed: state.undo),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final deduct = state.deductOnLog;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.tonal(
                onPressed: () => _log(context, 1),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  foregroundColor: Palette.text,
                ),
                child: const Text('+1 pull'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.tonal(
                onPressed: () => _log(context, 10),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  foregroundColor: Palette.text,
                ),
                child: const Text('+10 pulls'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => logFiveStar(context),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  backgroundColor: Palette.gold,
                  foregroundColor: Palette.night,
                ),
                icon: const Sparkle(size: 16, color: Palette.night),
                label: const Text('Got 5★'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          deduct
              ? 'Logging pulls also spends fates first, then primogems.'
              : 'Logging pulls only changes pity (set in Settings).',
          style: const TextStyle(color: Palette.muted, fontSize: 12),
        ),
      ],
    );
  }
}

class _WalletCard extends StatelessWidget {
  const _WalletCard();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final pulls = state.pullsNow;
    final plain = state.fates + state.primos ~/ primosPerPull;
    final bonus = pulls - plain;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 16),
      child: Column(
        children: [
          Row(
            children: [
              _CurrencyTile(
                label: 'Primogems',
                value: state.primos,
                color: CurrencyColors.primo,
                icon: Icons.diamond_outlined,
                onTap: () async {
                  final v = await editNumber(
                    context,
                    title: 'Primogems',
                    value: state.primos,
                    hint: 'Include Genesis Crystals if you will convert them.',
                    quickAdds: const [60, 160, 300, 800, 1600, -160, -1600],
                  );
                  if (v != null) state.setWallet(primos: v);
                },
              ),
              _CurrencyTile(
                label: 'Fates',
                value: state.fates,
                color: CurrencyColors.fate,
                icon: Icons.blur_circular,
                onTap: () async {
                  final v = await editNumber(
                    context,
                    title: 'Intertwined Fates',
                    value: state.fates,
                    quickAdds: const [1, 5, 10, -1, -10],
                    max: 99999,
                  );
                  if (v != null) state.setWallet(fates: v);
                },
              ),
              _CurrencyTile(
                label: 'Starglitter',
                value: state.starglitter,
                color: CurrencyColors.starglitter,
                icon: Icons.auto_awesome_outlined,
                onTap: () async {
                  final v = await editNumber(
                    context,
                    title: 'Masterless Starglitter',
                    value: state.starglitter,
                    hint:
                        '5 buys one fate in the shop, up to '
                        '${state.shopFatesLeft} more this month.',
                    quickAdds: const [2, 5, 10, -5],
                    max: 99999,
                  );
                  if (v != null) state.setWallet(starglitter: v);
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                const Text(
                  'Worth ',
                  style: TextStyle(color: Palette.muted, fontSize: 16),
                ),
                AnimatedCount(
                  pulls,
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: context.accent,
                  ),
                ),
                Text(
                  pulls == 1 ? ' pull' : ' pulls',
                  style: const TextStyle(color: Palette.muted, fontSize: 16),
                ),
              ],
            ),
          ),
          if (bonus > 0)
            Text(
              'including $bonus from starglitter',
              style: const TextStyle(color: Palette.muted, fontSize: 12),
            ),
        ],
      ),
    );
  }
}

class _CurrencyTile extends StatelessWidget {
  const _CurrencyTile({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final int value;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.14),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 8),
            FittedBox(
              child: AnimatedCount(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: Palette.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Milestones extends StatelessWidget {
  const _Milestones({required this.kind, required this.progress});

  final BannerKind kind;
  final BannerProgress progress;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final rules = BannerRules.of(kind);
    final p = progress;
    final pulls = state.pullsNow;
    final soft = (rules.softPityStart - p.pity).clamp(0, rules.hardPity);
    final hard = rules.hardPity - p.pity;
    final worst = worstCasePulls(kind, p, 1);
    final target = state.current.target;
    final featured = target.isNotEmpty
        ? target
        : kind == BannerKind.character
        ? 'Featured 5★'
        : 'Charted weapon';

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          _MilestoneRow(
            icon: Icons.trending_up,
            color: Palette.gold,
            title: 'Soft pity (pull ${rules.softPityStart})',
            pullsNeeded: soft,
            already: p.pity + 1 >= rules.softPityStart,
            alreadyText: 'Your next pull is boosted',
            pulls: pulls,
          ),
          const Divider(),
          _MilestoneRow(
            icon: Icons.star_rounded,
            color: Palette.goldBright,
            title: 'Hard pity: a 5★ for sure',
            pullsNeeded: hard,
            pulls: pulls,
          ),
          const Divider(),
          _MilestoneRow(
            icon: Icons.workspace_premium_outlined,
            color: context.accent,
            title: '$featured, worst case',
            subtitle: p.targetGuaranteed(kind)
                ? 'Your next 5★ is guaranteed to be it'
                : kind == BannerKind.character
                ? 'Even if you lose the 50/50'
                : 'Even if the first 5★ is the wrong weapon',
            pullsNeeded: worst,
            pulls: pulls,
          ),
        ],
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.pullsNeeded,
    required this.pulls,
    this.subtitle,
    this.already = false,
    this.alreadyText = '',
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final int pullsNeeded;
  final int pulls;
  final bool already;
  final String alreadyText;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final short = state.primosFor(pullsNeeded);
    final covered = short == 0;
    final sub =
        subtitle ??
        (already
            ? alreadyText
            : '$pullsNeeded more ${pullsNeeded == 1 ? 'pull' : 'pulls'}');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                Text(
                  subtitle == null ? sub : '$sub · $pullsNeeded pulls',
                  style: const TextStyle(color: Palette.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (covered)
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle, color: Palette.good, size: 18),
                    SizedBox(width: 4),
                    Text(
                      'Covered',
                      style: TextStyle(
                        color: Palette.good,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                )
              else
                AnimatedCount(
                  short,
                  style: const TextStyle(
                    color: Palette.goldBright,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              Text(
                covered
                    ? (pulls - pullsNeeded > 0
                          ? '${fmt(pulls - pullsNeeded)} spare'
                          : 'exactly')
                    : 'primos short',
                style: const TextStyle(color: Palette.muted, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChanceCard extends StatelessWidget {
  const _ChanceCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final kind = state.banner;
    final data = state.current;
    final curve = state.odds(kind);
    final chance = curve.chanceWithin(state.pullsNow);
    final goal = state.rules.copiesLabel(data.goalCopies);
    final name = data.target.isEmpty ? 'the featured 5★' : data.target;
    final color = Color.lerp(
      Palette.warn,
      Palette.good,
      Curves.easeIn.transform(chance),
    )!;
    return GlassCard(
      onTap: onTap,
      child: Row(
        children: [
          SizedBox(
            width: 74,
            height: 74,
            child: Stack(
              fit: StackFit.expand,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(end: chance),
                  duration: effectsOn(context)
                      ? const Duration(milliseconds: 700)
                      : Duration.zero,
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => CircularProgressIndicator(
                    value: v,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    color: color,
                    backgroundColor: Colors.white10,
                  ),
                ),
                Center(
                  child: AnimatedPercent(
                    chance,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chance of $name ($goal) with what you have now',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Average cost: ${fmt(curve.expectedPulls)} pulls. '
                  'Tap for the full curve.',
                  style: const TextStyle(color: Palette.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Palette.muted),
        ],
      ),
    );
  }
}

class _History extends StatelessWidget {
  const _History();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final entries = state.history
        .where((e) => e.banner == state.banner)
        .toList();
    if (entries.isEmpty) return const SizedBox.shrink();
    final known = entries.where((e) => e.pity > 0).toList();
    final average = known.isEmpty
        ? null
        : known.map((e) => e.pity).reduce((a, b) => a + b) / known.length;
    final shown = entries.take(8).toList();
    final dates = DateFormat('MMM d');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          'Your 5★ log',
          trailing: average == null
              ? null
              : Text(
                  'average pity ${average.toStringAsFixed(1)}',
                  style: const TextStyle(color: Palette.muted, fontSize: 12),
                ),
        ),
        GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              for (final e in shown)
                ListTile(
                  onLongPress: () => _confirmDelete(context, e),
                  leading: CircleAvatar(
                    backgroundColor:
                        (e.outcome.gotTarget ? Palette.gold : Palette.threeStar)
                            .withValues(alpha: 0.18),
                    child: Text(
                      e.pity > 0 ? '${e.pity}' : '?',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: e.outcome.gotTarget
                            ? Palette.goldBright
                            : Palette.threeStar,
                      ),
                    ),
                  ),
                  title: Text(
                    e.outcome.label,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    e.pity > 0
                        ? '${dates.format(e.when)} · pull ${e.pity}'
                        : dates.format(e.when),
                    style: const TextStyle(color: Palette.muted),
                  ),
                ),
              if (entries.length > shown.length)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '+ ${entries.length - shown.length} older',
                    style: const TextStyle(color: Palette.muted, fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            'Long-press an entry to delete it.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Palette.muted, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context, FiveStarEntry e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this entry?'),
        content: const Text('Pity and resources are not changed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      AppScope.read(context).deleteHistoryEntry(e);
    }
  }
}
