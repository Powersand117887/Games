import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_info.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'math_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final accent = context.accent;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Text('Settings', style: display(28)),
        const SectionLabel('Look'),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Element colour',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 4),
              const Text(
                'Match it to whoever you are saving for.',
                style: TextStyle(color: Palette.muted),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 12,
                children: [
                  for (final e in ElementAccent.values)
                    _AccentDot(
                      element: e,
                      selected: state.accent == e,
                      onTap: () {
                        buzz(context, Buzz.tick);
                        state.edit(() => state.accent = e);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              SwitchListTile(
                value: state.effects,
                onChanged: (v) => state.edit(() => state.effects = v),
                secondary: const Icon(Icons.auto_awesome_outlined),
                title: const Text(
                  'Effects',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  MediaQuery.disableAnimationsOf(context)
                      ? 'Off while your phone asks for reduced motion'
                      : 'Twinkling stars, shooting stars, glow',
                ),
              ),
              SwitchListTile(
                value: state.amoled,
                onChanged: (v) => state.edit(() => state.amoled = v),
                secondary: const Icon(Icons.contrast),
                title: const Text(
                  'Pure black',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: const Text('Saves battery on OLED screens'),
              ),
              SwitchListTile(
                value: state.haptics,
                onChanged: (v) => state.edit(() => state.haptics = v),
                secondary: const Icon(Icons.vibration),
                title: const Text(
                  'Haptics',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: const Text('A buzz for soft pity and 5★s'),
              ),
            ],
          ),
        ),
        const SectionLabel('Planning'),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Starglitter from each 4★',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 4),
              const Text(
                'New 4★s give none, most duplicates give 2, characters '
                'already at C6 give 5. Only the 4★ guaranteed every 10 '
                'pulls is counted, so estimates stay on the safe side.',
                style: TextStyle(color: Palette.muted),
              ),
              const SizedBox(height: 12),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('0')),
                  ButtonSegment(value: 2, label: Text('2')),
                  ButtonSegment(value: 5, label: Text('5')),
                ],
                selected: {state.starglitterPer4Star},
                showSelectedIcon: false,
                onSelectionChanged: (s) =>
                    state.edit(() => state.starglitterPer4Star = s.first),
              ),
              const SizedBox(height: 18),
              const Text(
                'Shop fates left this month',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 4),
              const Text(
                'The starglitter shop sells 5 Intertwined Fates a month. '
                'Resets to 5 here on the 1st.',
                style: TextStyle(color: Palette.muted),
              ),
              const SizedBox(height: 12),
              SegmentedButton<int>(
                segments: [
                  for (var i = 0; i <= 5; i++)
                    ButtonSegment(value: i, label: Text('$i')),
                ],
                selected: {state.shopFatesLeft},
                showSelectedIcon: false,
                onSelectionChanged: (s) => state.setShopFatesLeft(s.first),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: SwitchListTile(
            value: state.deductOnLog,
            onChanged: (v) => state.edit(() => state.deductOnLog = v),
            secondary: const Icon(Icons.receipt_long_outlined),
            title: const Text(
              'Spend wishes when logging',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: const Text(
              '+1 and +10 take fates first, then 160 primogems each.',
            ),
          ),
        ),
        const SectionLabel('Your data'),
        GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.copy_all_outlined),
                title: const Text(
                  'Copy backup',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: const Text(
                  'Copies everything as text. Paste it into a note or '
                  'message to yourself.',
                ),
                onTap: () async {
                  await Clipboard.setData(
                    ClipboardData(text: state.exportBackup()),
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Backup copied.')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.content_paste_go_outlined),
                title: const Text(
                  'Restore backup',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: const Text('Copy a backup first, then tap here.'),
                onTap: () => _restore(context),
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_forever_outlined,
                  color: Palette.warn,
                ),
                title: const Text(
                  'Delete everything',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Palette.warn,
                  ),
                ),
                subtitle: const Text('Wipes all data and pictures.'),
                onTap: () => _reset(context),
              ),
            ],
          ),
        ),
        const SectionLabel('About'),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.wifi_off_rounded, color: accent),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Private by design',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'This app has no internet permission, so it cannot send '
                'anything anywhere. No ads, no accounts, no tracking, no '
                'purchases. Your numbers stay on this phone, and Android '
                'cloud backup is off too: use Copy backup to move them.',
                style: TextStyle(color: Palette.muted, height: 1.35),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.functions),
                title: const Text(
                  'How the math works',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const MathPage()),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text(
                  'Licenses',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Wish Planner',
                  applicationVersion: appVersion,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Text(
            'Wish Planner $appVersion\n'
            'Free and open source, public domain (Unlicense).\n'
            'A fan-made tool, not affiliated with or endorsed by HoYoverse.\n'
            'Genshin Impact is a trademark of its owner.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Palette.muted,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _restore(BuildContext context) async {
    final state = AppScope.read(context);
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
    if (!context.mounted) return;
    if (text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nothing copied yet. Copy a backup first.'),
        ),
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore this backup?'),
        content: const Text(
          'It replaces your current numbers, settings and 5★ log. '
          'Pictures stay as they are.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      state.importBackup(text);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Backup restored.'),
          action: SnackBarAction(label: 'Undo', onPressed: state.undo),
        ),
      );
    } on FormatException catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _reset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete everything?'),
        content: const Text(
          'All numbers, settings, pictures and your 5★ log will be gone. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Palette.warn),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await AppScope.read(context).resetAll();
    }
  }
}

class _AccentDot extends StatelessWidget {
  const _AccentDot({
    required this.element,
    required this.selected,
    required this.onTap,
  });

  final ElementAccent element;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Palette.accent(element);
    return SizedBox(
      width: 64,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  border: Border.all(
                    color: selected ? Colors.white : Colors.transparent,
                    width: 3,
                  ),
                  boxShadow: [
                    if (selected)
                      BoxShadow(
                        color: color.withValues(alpha: 0.6),
                        blurRadius: 14,
                      ),
                  ],
                ),
                child: selected
                    ? const Icon(Icons.check, color: Palette.night, size: 20)
                    : null,
              ),
              const SizedBox(height: 6),
              Text(
                Palette.accentName(element),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: selected ? color : Palette.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
