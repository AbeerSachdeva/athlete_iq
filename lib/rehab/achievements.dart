import 'package:flutter/material.dart';

import 'challenges.dart';
import 'store.dart';
import 'theme.dart';

class Achievement {
  final String id, name, how;
  final IconData icon;
  final Color color;
  const Achievement(this.id, this.name, this.how, this.icon, this.color);
}

const achievements = <Achievement>[
  Achievement('first', 'First step', 'Finish your first session', Icons.flag_outlined, kLime),
  Achievement('sessions10', 'Regular', 'Finish 10 sessions', Icons.event_repeat, kBlue),
  Achievement('streak3', 'On a roll', 'Train 3 days in a row', Icons.local_fire_department, kWarn),
  Achievement('streak7', 'Week warrior', 'Train 7 days in a row', Icons.whatshot, kWarn),
  Achievement('streak30', 'Unstoppable', 'Train 30 days in a row', Icons.workspace_premium, kBad),
  Achievement('reps100', 'Hundred club', 'Complete 100 reps', Icons.repeat, kLime),
  Achievement('reps500', 'Five hundred', 'Complete 500 reps', Icons.repeat_on, kLime),
  Achievement('reps1000', 'Thousand reps', 'Complete 1,000 reps', Icons.military_tech_outlined, kLime),
  Achievement('perfect', 'Flawless', 'A session of 5+ reps with a perfect form score', Icons.verified, kBlue),
  Achievement('goal', 'Goal getter', 'Hit your weekly goal', Icons.track_changes, kLime),
  Achievement('challenge', 'Challenger', 'Complete a weekly challenge', Icons.emoji_events_outlined, kWarn),
  Achievement('pain', 'Pain easing', 'Pain down by 2 or more points from where you started', Icons.trending_down, kBlue),
];

Achievement? achievementById(String id) => achievements.where((a) => a.id == id).firstOrNull;

/// Which achievements the user currently qualifies for.
Set<String> qualifying(RehabStore s, DateTime now) {
  final out = <String>{};
  final n = s.sessions.length;
  if (n >= 1) out.add('first');
  if (n >= 10) out.add('sessions10');
  final streak = s.streak;
  if (streak >= 3) out.add('streak3');
  if (streak >= 7) out.add('streak7');
  if (streak >= 30) out.add('streak30');
  final reps = s.totalReps;
  if (reps >= 100) out.add('reps100');
  if (reps >= 500) out.add('reps500');
  if (reps >= 1000) out.add('reps1000');
  if (s.sessions.any((e) => e.reps >= 5 && e.score == 100)) out.add('perfect');
  if (n > 0 && s.activeDaysThisWeek >= s.weeklyGoal) out.add('goal');
  for (final id in s.joinedChallenges) {
    final d = challengeById(id);
    if (d != null && challengeProgress(d, s.sessions, now) >= d.target) out.add('challenge');
  }
  final log = s.painLog;
  if (log.length >= 4) {
    final first = log.first.level, last = log.last.level;
    if (first - last >= 2) out.add('pain');
  }
  return out;
}

/// Grid of every achievement, locked ones greyed.
class AchievementGrid extends StatelessWidget {
  final Set<String> earned;
  const AchievementGrid({super.key, required this.earned});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => GridView.count(
      crossAxisCount: c.maxWidth > 560 ? 4 : 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: .86,
      children: [
        for (final a in achievements)
          Tooltip(
            message: a.how,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(earned.contains(a.id) ? a.icon : Icons.lock_outline, size: 30, color: earned.contains(a.id) ? a.color : kMuted.withValues(alpha: .5)),
                    const SizedBox(height: 8),
                    Text(a.name, textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: earned.contains(a.id) ? kText : kMuted)),
                    const SizedBox(height: 2),
                    Text(a.how, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 10, height: 1.25)),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
