import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/common.dart';

/// Plain-language explanation of every number in the app.
class MathPage extends StatelessWidget {
  const MathPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.planner.amoled ? Colors.black : Palette.night,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      title: Text('How the math works', style: display(20)),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: const [
        _Section(
          title: 'Pity',
          body:
              'On the character banner a 5★ has a 0.6% chance per pull. From '
              'pull 74 since your last 5★ (soft pity) the chance rises by '
              'about 6 points every pull, and pull 90 (hard pity) is always '
              'a 5★. On the weapon banner it starts at 0.7%, rises by about 7 '
              'points a pull from pull 63 and 3.5 from pull 74, and pull 80 '
              'is always a 5★.',
        ),
        _Section(
          title: 'What is official and what is not',
          body:
              'Base rates and hard pity are published in the game under '
              'Details on each banner. The soft pity ramp is not: it is the '
              'community model fitted to millions of recorded pulls. It '
              'matches real results closely (about 62 pulls per 5★ on '
              'average), but treat percentages as very good estimates.',
        ),
        _Section(
          title: '50/50 and Capturing Radiance',
          body:
              'Each 5★ on the character banner is the featured one half the '
              'time. Lose, and the next 5★ is guaranteed. Capturing Radiance '
              'is modelled the way the community understands it: losing a '
              '50/50 adds 1 to a hidden counter, winning one takes 1 away, '
              'and when the counter is at 3 the next 50/50 is won for you '
              '(the counter then drops to 1). Over time that wins about 55% '
              'of 50/50s. The game does not show the counter, so set it '
              'from your history, or leave it at 0 to stay cautious.',
        ),
        _Section(
          title: 'Weapon banner',
          body:
              'A 5★ there is one of the two featured weapons 75% of the time, '
              'and the one you charted half of that: 37.5%. If it is not '
              'yours you get a fate point, which makes the next 5★ your '
              'charted weapon. Fate points reset when the banner ends.',
        ),
        _Section(
          title: 'Exact odds, not guesses',
          body:
              'The odds are not random simulations. The app tracks the '
              'chance of every possible state (pity, guarantee, counter, '
              'copies so far) pull by pull, so the numbers are exact for '
              'the model and identical every time. The test suite checks '
              'them against a large random simulation.',
        ),
        _Section(
          title: 'Your budget',
          body:
              'Pulls are paid with fates first, then 160 primogems each, then '
              'starglitter (5 per fate, at most 5 fates a month from the '
              'shop). Starglitter you earn back is counted only from the 4★ '
              'that every 10 pulls guarantee, and 5★ refunds are ignored, so '
              'the planner never counts on luck you might not get.',
        ),
        _Section(
          title: 'Savings',
          body:
              'Daily commissions give 60 a day and the Welkin Moon 90. The '
              'Spiral Abyss pays on the 16th and Imaginarium Theater on the '
              '1st, in the amounts you set. Everything else you expect is '
              'spread evenly over the days. Change any of them to match how '
              'you play.',
        ),
        _Section(
          title: 'If the game changes',
          body:
              'Rates and rules can change in future versions. If the '
              'in-game details ever disagree with this page, the game is '
              'right, and the app will be updated.',
        ),
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: display(18, color: context.accent)),
          const SizedBox(height: 8),
          Text(body, style: const TextStyle(height: 1.45, color: Palette.text)),
        ],
      ),
    ),
  );
}
