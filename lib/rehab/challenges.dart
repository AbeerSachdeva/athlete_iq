import 'package:flutter/material.dart';

import 'store.dart';

enum ChallengeMetric { reps, days, cleanSessions }

class ChallengeDef {
  final String id, title, blurb, unit;
  final ChallengeMetric metric;
  final int target;
  final IconData icon;
  const ChallengeDef(this.id, this.title, this.blurb, this.metric, this.target, this.unit, this.icon);
}

/// Weekly challenges. Progress is measured from the user's own sessions
/// between Monday and Sunday of the current week.
const challengeDefs = <ChallengeDef>[
  ChallengeDef('c_reps', 'Century week', 'Complete 100 reps this week.', ChallengeMetric.reps, 100, 'reps', Icons.repeat),
  ChallengeDef('c_days', 'Show up 5 days', 'Train on 5 different days this week.', ChallengeMetric.days, 5, 'days', Icons.event_available),
  ChallengeDef('c_form', 'Form focus', 'Finish 4 sessions with a form score of 90 or more.', ChallengeMetric.cleanSessions, 4, 'sessions', Icons.verified_outlined),
];

ChallengeDef? challengeById(String id) => challengeDefs.where((c) => c.id == id).firstOrNull;

DateTime weekStart(DateTime d) {
  final day = DateTime(d.year, d.month, d.day);
  return day.subtract(Duration(days: day.weekday - 1));
}

int challengeProgress(ChallengeDef def, List<SessionRecord> sessions, DateTime now) {
  final from = weekStart(now);
  final week = sessions.where((s) => !s.at.isBefore(from)).toList();
  switch (def.metric) {
    case ChallengeMetric.reps:
      return week.fold(0, (a, s) => a + s.reps);
    case ChallengeMetric.days:
      return week.map((s) => DateTime(s.at.year, s.at.month, s.at.day)).toSet().length;
    case ChallengeMetric.cleanSessions:
      return week.where((s) => s.reps > 0 && s.score >= 90).length;
  }
}

class LeaderEntry {
  final String name;
  final int value;
  final bool you;
  const LeaderEntry(this.name, this.value, {this.you = false});
}

const _sampleNames = ['Maya R.', 'Dev P.', 'Aisha', 'Joel', 'Priya', 'Karan S.', 'Mei'];

/// The leaderboard for [def] this week.
///
/// The other names are SAMPLE athletes with stable made-up scores, so the
/// board has something to compare against. Real rankings need a shared
/// database; swap this function for a query there.
List<LeaderEntry> leaderboard(ChallengeDef def, String userName, int userValue, DateTime now) {
  final seed = '${def.id}|${weekStart(now).millisecondsSinceEpoch}';
  final list = <LeaderEntry>[
    for (final n in _sampleNames)
      LeaderEntry(n, _hash('$seed|$n') % (def.target * 13 ~/ 10 + 1)),
    LeaderEntry(userName.trim().isEmpty ? 'You' : userName.trim(), userValue, you: true),
  ];
  list.sort((a, b) {
    final c = b.value.compareTo(a.value);
    return c != 0 ? c : (a.you ? -1 : (b.you ? 1 : 0));
  });
  return list;
}

int _hash(String s) {
  var h = 17;
  for (final c in s.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return h;
}
