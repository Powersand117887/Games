import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../model/gacha.dart';
import 'theme.dart';
import 'widgets/common.dart';
import 'widgets/streaks.dart';

Future<T?> _sheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
          child: builder(context),
        ),
      ),
    );

/// Asks for a whole number. Returns null if cancelled.
Future<int?> editNumber(
  BuildContext context, {
  required String title,
  required int value,
  String? hint,
  List<int> quickAdds = const [],
  int max = 9999999,
}) => _sheet<int>(
  context,
  (context) => _NumberEditor(
    title: title,
    value: value,
    hint: hint,
    quickAdds: quickAdds,
    max: max,
  ),
);

class _NumberEditor extends StatefulWidget {
  const _NumberEditor({
    required this.title,
    required this.value,
    required this.hint,
    required this.quickAdds,
    required this.max,
  });

  final String title;
  final int value;
  final String? hint;
  final List<int> quickAdds;
  final int max;

  @override
  State<_NumberEditor> createState() => _NumberEditorState();
}

class _NumberEditorState extends State<_NumberEditor> {
  late final _controller = TextEditingController(text: '${widget.value}')
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: '${widget.value}'.length,
    );

  int get _current =>
      (int.tryParse(_controller.text) ?? 0).clamp(0, widget.max);

  void _add(int n) {
    final v = (_current + n).clamp(0, widget.max);
    _controller.text = '$v';
    _controller.selection = TextSelection.collapsed(offset: '$v'.length);
    buzz(context, Buzz.tick);
    setState(() {});
  }

  void _done() => Navigator.pop(context, _current);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(widget.title, style: display(22)),
      if (widget.hint != null) ...[
        const SizedBox(height: 6),
        Text(widget.hint!, style: const TextStyle(color: Palette.muted)),
      ],
      const SizedBox(height: 18),
      TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _done(),
        style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
        textAlign: TextAlign.center,
      ),
      if (widget.quickAdds.isNotEmpty) ...[
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final n in widget.quickAdds)
              ActionChip(
                label: Text(n > 0 ? '+${fmt(n)}' : '−${fmt(-n)}'),
                onPressed: () => _add(n),
              ),
          ],
        ),
      ],
      const SizedBox(height: 20),
      FilledButton(
        onPressed: _done,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: const Text('Save'),
      ),
    ],
  );
}

/// Asks for a line of text. Returns null if cancelled.
Future<String?> editText(
  BuildContext context, {
  required String title,
  required String value,
  String? hint,
}) => _sheet<String>(
  context,
  (context) => _TextEditor(title: title, value: value, hint: hint),
);

class _TextEditor extends StatefulWidget {
  const _TextEditor({required this.title, required this.value, this.hint});

  final String title;
  final String value;
  final String? hint;

  @override
  State<_TextEditor> createState() => _TextEditorState();
}

class _TextEditorState extends State<_TextEditor> {
  late final _controller = TextEditingController(text: widget.value);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(widget.title, style: display(22)),
      const SizedBox(height: 18),
      TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(hintText: widget.hint),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () => Navigator.pop(context, _controller.text),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: const Text('Save'),
      ),
    ],
  );
}

/// Edits pity, the 50/50 state and Capturing Radiance (or the fate point)
/// for [kind]. Changes apply as they are made.
Future<void> editProgress(BuildContext context, BannerKind kind) =>
    _sheet<void>(context, (context) => _ProgressEditor(kind: kind));

class _ProgressEditor extends StatelessWidget {
  const _ProgressEditor({required this.kind});

  final BannerKind kind;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final rules = BannerRules.of(kind);
    final p = state.dataFor(kind).progress;
    final accent = context.accent;
    void set(BannerProgress next) {
      buzz(context, Buzz.tick);
      state.setProgress(kind, next);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          kind == BannerKind.character ? 'Character banner' : 'Weapon banner',
          style: display(22),
        ),
        const SizedBox(height: 4),
        const Text(
          'Pulls since your last 5★. Find it in the game under Wish › '
          'History, or count back to your last gold.',
          style: TextStyle(color: Palette.muted),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            IconButton.filledTonal(
              onPressed: p.pity > 0
                  ? () => set(p.copyWith(pity: p.pity - 1))
                  : null,
              icon: const Icon(Icons.remove),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    '${p.pity}',
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    'pity, of ${rules.hardPity}',
                    style: const TextStyle(color: Palette.muted),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              onPressed: p.pity < rules.hardPity - 1
                  ? () => set(p.copyWith(pity: p.pity + 1))
                  : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        Slider(
          value: p.pity.toDouble(),
          min: 0,
          max: (rules.hardPity - 1).toDouble(),
          divisions: rules.hardPity - 1,
          label: '${p.pity}',
          onChanged: (v) => set(p.copyWith(pity: v.round())),
        ),
        const SizedBox(height: 8),
        if (kind == BannerKind.character) ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: p.guaranteed,
            onChanged: (v) => set(p.copyWith(guaranteed: v)),
            title: const Text(
              'Guaranteed',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: const Text(
              'Your last 5★ here was not the featured one, so the next is.',
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Capturing Radiance',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 4),
          const Text(
            'Lost 50/50s count up and won ones count down. At 3 the next '
            '50/50 is won for you. The game hides this counter, so set it '
            'from your recent history; if unsure, leave it at 0.',
            style: TextStyle(color: Palette.muted),
          ),
          const SizedBox(height: 10),
          SegmentedButton<int>(
            segments: [
              for (var i = 0; i <= 3; i++)
                ButtonSegment(value: i, label: Text('$i')),
            ],
            selected: {p.radiance},
            showSelectedIcon: false,
            onSelectionChanged: (s) => set(p.copyWith(radiance: s.first)),
          ),
        ] else ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: p.fatePoint >= 1,
            onChanged: (v) => set(p.copyWith(fatePoint: v ? 1 : 0)),
            title: const Text(
              'Fate point filled',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: const Text(
              'Epitomized Path: your last 5★ was not the charted weapon, '
              'so the next one is. Points reset when the banner ends.',
            ),
          ),
        ],
        const SizedBox(height: 18),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: accent,
          ),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

/// Logs a 5★ on the active banner: asks how it went, then celebrates.
Future<void> logFiveStar(BuildContext context) async {
  final state = AppScope.read(context);
  final kind = state.banner;
  final outcome = await _sheet<(FiveStarOutcome, int)>(
    context,
    (context) => _FiveStarSheet(kind: kind),
  );
  if (outcome == null || !context.mounted) return;
  state.logFiveStar(outcome.$1, pullsAfter: outcome.$2);
  if (effectsOn(context)) StreakLayer.fire(context, Rarity.five);
  buzz(context, Buzz.heavy);
  Future.delayed(const Duration(milliseconds: 180), () {
    if (context.mounted) buzz(context, Buzz.heavy);
  });
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          outcome.$1.gotTarget
              ? 'Congrats! ${outcome.$1.label}.'
              : '${outcome.$1.label}. The next one is yours.',
        ),
        action: SnackBarAction(label: 'Undo', onPressed: state.undo),
      ),
    );
}

class _FiveStarSheet extends StatefulWidget {
  const _FiveStarSheet({required this.kind});

  final BannerKind kind;

  @override
  State<_FiveStarSheet> createState() => _FiveStarSheetState();
}

class _FiveStarSheetState extends State<_FiveStarSheet> {
  FiveStarOutcome? _outcome;
  int _after = 0;

  String _describe(FiveStarOutcome o) => switch (o) {
    FiveStarOutcome.wonFiftyFifty => 'Got the featured character',
    FiveStarOutcome.radiance => 'Featured, thanks to the counter at 3',
    FiveStarOutcome.guarantee => 'Featured, from the guarantee',
    FiveStarOutcome.lostFiftyFifty => 'Got a standard 5★ instead',
    FiveStarOutcome.charted => 'Got the weapon you charted',
    FiveStarOutcome.notCharted => 'Got the other weapon or a standard one',
  };

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = state.dataFor(widget.kind).progress;
    final options = possibleOutcomes(widget.kind, p);
    _outcome ??= options.length == 1 ? options.single : null;
    final landed = p.pity - _after;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Sparkle(size: 22, color: Palette.goldBright),
            const SizedBox(width: 10),
            Text(
              'A 5★ appeared!',
              style: display(22, color: Palette.goldBright),
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (final o in options) ...[
          _OutcomeTile(
            title: o.label,
            subtitle: _describe(o),
            good: o.gotTarget,
            selected: _outcome == o,
            onTap: () => setState(() => _outcome = o),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 6),
        const Text(
          'Pulls made after it',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        const SizedBox(height: 4),
        const Text(
          'If the 5★ came mid-way through a 10-pull you already logged, '
          'how many pulls came after it? Those count toward your new pity.',
          style: TextStyle(color: Palette.muted),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            IconButton.filledTonal(
              onPressed: _after > 0 ? () => setState(() => _after--) : null,
              icon: const Icon(Icons.remove),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    '$_after',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    landed > 0
                        ? 'It landed on pull $landed'
                        : 'Log your pulls first to record where it landed',
                    style: const TextStyle(color: Palette.muted),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              onPressed: _after < 9 ? () => setState(() => _after++) : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _outcome == null
              ? null
              : () => Navigator.pop(context, (_outcome!, _after)),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: Palette.gold,
          ),
          child: const Text('Log it'),
        ),
      ],
    );
  }
}

class _OutcomeTile extends StatelessWidget {
  const _OutcomeTile({
    required this.title,
    required this.subtitle,
    required this.good,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool good;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = good ? Palette.gold : Palette.threeStar;
    return Material(
      color: selected ? color.withValues(alpha: 0.16) : Colors.white10,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? color : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(
                good ? Icons.auto_awesome : Icons.sentiment_neutral,
                color: color,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: color,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(color: Palette.muted),
                    ),
                  ],
                ),
              ),
              if (selected) Icon(Icons.check_circle, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks how many primogems the player earned today and adds them.
Future<void> logEarnings(BuildContext context) async {
  final state = AppScope.read(context);
  final amount = await _sheet<int>(
    context,
    (context) => const _EarningsSheet(),
  );
  if (amount == null || amount <= 0 || !context.mounted) return;
  state.logEarnings(amount);
  buzz(context, Buzz.medium);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('+${fmt(amount)} today. New total ${fmt(state.primos)}.'),
        action: SnackBarAction(label: 'Undo', onPressed: state.undo),
      ),
    );
}

class _EarningsSheet extends StatefulWidget {
  const _EarningsSheet();

  @override
  State<_EarningsSheet> createState() => _EarningsSheetState();
}

class _EarningsSheetState extends State<_EarningsSheet> {
  final _controller = TextEditingController();

  int get _amount => (int.tryParse(_controller.text) ?? 0).clamp(0, 999999);

  void _add(int n) {
    final v = (_amount + n).clamp(0, 999999);
    _controller.text = '$v';
    _controller.selection = TextSelection.collapsed(offset: '$v'.length);
    buzz(context, Buzz.tick);
    setState(() {});
  }

  void _done() => Navigator.pop(context, _amount);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final already = state.earnedToday;
    final now = state.primos;
    final after = now + _amount;
    final accent = context.accent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Primogems earned today', style: display(22)),
        const SizedBox(height: 6),
        Text(
          already > 0
              ? 'You already logged +${fmt(already)} today. This adds to it.'
              : 'Commissions, events, chests: whatever you got today.',
          style: const TextStyle(color: Palette.muted),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _done(),
          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
          textAlign: TextAlign.center,
          decoration: const InputDecoration(hintText: '0', prefixText: '+ '),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final (label, n) in const [
              ('Commissions 60', 60),
              ('Welkin 90', 90),
              ('Both 150', 150),
              ('+20', 20),
              ('+40', 40),
              ('+400', 400),
              ('+800', 800),
            ])
              ActionChip(label: Text(label), onPressed: () => _add(n)),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accent.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              _PreviewNumber('Day before', state.primosDayBefore),
              _PreviewNumber('Now', now),
              _PreviewNumber('New total', after, color: accent),
            ],
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _amount > 0 ? _done : null,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: Text(_amount > 0 ? 'Add +${fmt(_amount)}' : 'Add'),
        ),
      ],
    );
  }
}

class _PreviewNumber extends StatelessWidget {
  const _PreviewNumber(this.label, this.value, {this.color});

  final String label;
  final int value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: Palette.muted,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            fmt(value),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    ),
  );
}
