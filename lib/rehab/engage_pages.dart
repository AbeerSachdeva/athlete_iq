import 'package:flutter/material.dart';

import 'achievements.dart';
import 'challenges.dart';
import 'store.dart';
import 'theme.dart';

void openBadges(BuildContext context) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BadgesPage()));
void openChallenges(BuildContext context) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ChallengesPage()));

// ------------------------------------------------------------ weekly goal

/// Ring showing training days this week against the goal, plus the streak.
class GoalCard extends StatelessWidget {
  final VoidCallback? onTap;
  const GoalCard({super.key, this.onTap});
  @override
  Widget build(BuildContext context) {
    final s = RehabScope.of(context);
    final days = s.activeDaysThisWeek, goal = s.weeklyGoal;
    final met = days >= goal;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: (days / goal).clamp(0, 1).toDouble(),
                        strokeWidth: 7,
                        color: met ? kLime : kBlue,
                        backgroundColor: kLine,
                      ),
                    ),
                    Text('$days/$goal', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(met ? 'Weekly goal reached' : 'Weekly goal', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 2),
                    Text(
                      met ? 'You trained $days days this week. Nice work.' : '$days of $goal training days this week',
                      style: const TextStyle(color: kMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  const Icon(Icons.local_fire_department, color: kWarn),
                  Text('${s.streak}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  const Text('streak', style: TextStyle(color: kMuted, fontSize: 10)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- badges

class BadgesPage extends StatelessWidget {
  const BadgesPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = RehabScope.of(context);
    final earned = s.badgesEarned.keys.toSet();
    return Scaffold(
      appBar: AppBar(title: const Text('Badges')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Text('${earned.length} of ${achievements.length} earned', style: const TextStyle(color: kMuted)),
              const SizedBox(height: 12),
              AchievementGrid(earned: earned),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown when one or more badges were just unlocked.
Future<void> showNewBadges(BuildContext context, List<String> ids) {
  final list = [for (final id in ids) ?achievementById(id)];
  if (list.isEmpty) return Future.value();
  return showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: kCard,
      title: Text(list.length == 1 ? 'Badge unlocked' : '${list.length} badges unlocked'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final a in list)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(a.icon, color: a.color, size: 34),
              title: Text(a.name, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(a.how),
            ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Nice!')),
      ],
    ),
  );
}

// ------------------------------------------------------------- challenges

class ChallengesPage extends StatelessWidget {
  const ChallengesPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = RehabScope.of(context);
    final now = DateTime.now();
    final daysLeft = 7 - now.weekday + 1;
    return Scaffold(
      appBar: AppBar(title: const Text('Challenges')),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Text('Resets Monday · $daysLeft ${daysLeft == 1 ? 'day' : 'days'} left this week', style: const TextStyle(color: kMuted)),
                const SizedBox(height: 12),
                for (final d in challengeDefs) ...[
                  _ChallengeCard(def: d, store: s, now: now),
                  const SizedBox(height: 12),
                ],
                const Text(
                  'Other names on the boards are sample athletes so there is someone to compare with. Real rankings need a shared database.',
                  style: TextStyle(color: kMuted, fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  final ChallengeDef def;
  final RehabStore store;
  final DateTime now;
  const _ChallengeCard({required this.def, required this.store, required this.now});
  @override
  Widget build(BuildContext context) {
    final joined = store.joinedChallenges.contains(def.id);
    final value = store.challengeValue(def);
    final done = value >= def.target;
    final board = joined ? leaderboard(def, store.name, value, now) : const <LeaderEntry>[];
    final rank = board.indexWhere((e) => e.you) + 1;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(def.icon, color: done ? kLime : kBlue),
                const SizedBox(width: 10),
                Expanded(child: Text(def.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                if (done) const Icon(Icons.emoji_events, color: kWarn),
              ],
            ),
            const SizedBox(height: 4),
            Text(def.blurb, style: const TextStyle(color: kMuted, fontSize: 13)),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (value / def.target).clamp(0, 1).toDouble(),
                minHeight: 8,
                color: done ? kLime : kBlue,
                backgroundColor: kLine,
              ),
            ),
            const SizedBox(height: 6),
            Text('${value > def.target ? def.target : value} / ${def.target} ${def.unit}', style: const TextStyle(fontSize: 12, color: kMuted)),
            const SizedBox(height: 10),
            if (!joined)
              FilledButton(onPressed: () => store.joinChallenge(def.id), child: const Text('Join challenge'))
            else ...[
              Row(
                children: [
                  Text('You are #$rank of ${board.length}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const Spacer(),
                  TextButton(onPressed: () => store.leaveChallenge(def.id), child: const Text('Leave')),
                ],
              ),
              const SizedBox(height: 4),
              for (var i = 0; i < board.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: board[i].you ? kLime.withValues(alpha: .12) : null,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      SizedBox(width: 26, child: Text('${i + 1}', style: const TextStyle(color: kMuted))),
                      Expanded(child: Text(board[i].you ? '${board[i].name} (you)' : board[i].name, style: TextStyle(fontWeight: board[i].you ? FontWeight.w800 : FontWeight.w500))),
                      Text('${board[i].value}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ trend charts

/// Line chart of recent values against a fixed scale. Points are spaced
/// evenly in the order they were recorded.
class TrendCard extends StatelessWidget {
  final String title, empty;
  final List<int> values;
  final int maxValue;
  final Color color;
  final String? insight;
  const TrendCard({super.key, required this.title, required this.values, required this.maxValue, required this.color, required this.empty, this.insight});
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 12),
          if (values.length < 2)
            Text(empty, style: const TextStyle(color: kMuted, height: 1.4))
          else
            SizedBox(
              height: 120,
              child: CustomPaint(size: Size.infinite, painter: _TrendPainter(values, maxValue, color)),
            ),
          if (insight != null) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.insights, size: 16, color: color),
                const SizedBox(width: 8),
                Expanded(child: Text(insight!, style: const TextStyle(fontSize: 13, height: 1.4))),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}

class _TrendPainter extends CustomPainter {
  final List<int> v;
  final int maxValue;
  final Color color;
  _TrendPainter(this.v, this.maxValue, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = kLine
      ..strokeWidth = 1;
    for (final f in [0.0, .5, 1.0]) {
      final y = size.height * (1 - f);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    Offset at(int i) => Offset(size.width * i / (v.length - 1), size.height * (1 - (v[i] / maxValue).clamp(0, 1)));
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < v.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
    for (var i = 0; i < v.length; i++) {
      canvas.drawCircle(at(i), 4, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) => old.v != v || old.maxValue != maxValue;
}
