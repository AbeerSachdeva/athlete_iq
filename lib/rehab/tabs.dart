import 'package:flutter/material.dart';

import 'demo.dart';
import 'achievements.dart' show achievements;
import 'engage_pages.dart';
import 'exercises.dart';
import 'guided_page.dart';
import 'pain.dart';
import 'programs.dart';
import 'replay.dart';
import 'rehab_app.dart' show Onboarding;
import 'routine_page.dart';
import 'threads_page.dart' show openThreads;
import 'session_page.dart';
import 'store.dart';
import 'theme.dart';

void _start(BuildContext context, Exercise e, {int? sets, int? reps}) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RehabScope(
          store: RehabScope.of(context),
          child: SessionPage(exercise: e, sets: sets, reps: reps),
        ),
      ),
    );

void _startGuided(
  BuildContext context,
  GuidedExercise g, {
  int? sets,
  int? reps,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => RehabScope(
      store: RehabScope.of(context),
      child: GuidedPage(exercise: g, sets: sets, reps: reps),
    ),
  ),
);

void _openDetail(BuildContext context, Exercise e) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RehabScope(
          store: RehabScope.of(context),
          child: ExerciseDetail(exercise: e),
        ),
      ),
    );

void _openRoutine(BuildContext context, Routine r) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => RoutinePage(routine: r)));

/// Daily pain check-in. The plan below changes with this number.
class _PainCard extends StatelessWidget {
  final RehabStore store;
  const _PainCard(this.store);
  @override
  Widget build(BuildContext context) {
    final band = store.painBand;
    final advice = adviceFor(band, store.painLevel);
    final color = switch (band) {
      PainBand.low => kLime,
      PainBand.medium => kWarn,
      PainBand.high => kBad,
    };
    final days = store.painAt == null
        ? null
        : DateTime.now().difference(store.painAt!).inDays;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: color.withValues(alpha: .6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.healing_outlined, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    store.painStale ? 'How is your pain today?' : advice.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i <= 10; i++)
                  ChoiceChip(
                    label: Text('$i'),
                    selected: !store.painStale && store.painLevel == i,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => store.setPain(i),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              store.painStale
                  ? 'Tap a number from 0 (none) to 10 (worst). Your plan adjusts to it.${days != null && days > 0 ? ' Last answer: $days day${days == 1 ? '' : 's'} ago (${store.painLevel}/10).' : ''}'
                  : advice.body,
              style: const TextStyle(color: kMuted, fontSize: 13, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoutineCard extends StatelessWidget {
  final Routine r;
  final bool done;
  const _RoutineCard(this.r, {this.done = false});
  @override
  Widget build(BuildContext context) {
    final warm = r.kind == RoutineKind.warmup;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openRoutine(context, r),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  warm ? Icons.wb_sunny_outlined : Icons.spa_outlined,
                  color: warm ? kWarn : kBlue,
                  size: 28,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        warm ? 'Warm-up first' : 'Cool-down after',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${r.area.label} · ${r.items.length} exercises · about ${r.minutes} min',
                        style: const TextStyle(color: kMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                done
                    ? const Icon(Icons.check_circle, color: kLime)
                    : const Icon(Icons.chevron_right, color: kMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const _tips = [
  'Slow and controlled beats fast and heavy. Take 2 seconds up and 2 seconds down.',
  'Mild muscle effort is normal. Sharp or joint pain is a signal to stop.',
  'Consistency matters more than intensity — short sessions most days work best.',
  'Breathe out on the effort, in on the way back. Never hold your breath.',
  'Warm up with a 5-minute walk before you start your exercises.',
];

// ------------------------------------------------------------------ home

// ------------------------------------------------- today's flow (shared)

BodyArea _areaFor(RehabStore s) => s.program?.area ?? s.area ?? BodyArea.knee;

void _startRx(BuildContext context, Rx rx) {
  final e = exerciseById(rx.id);
  final g = guidedById(rx.id);
  if (e != null) {
    _start(context, e, sets: rx.sets, reps: rx.reps);
  } else if (g != null) {
    _startGuided(context, g, sets: rx.sets, reps: rx.reps);
  }
}

/// The next thing to do today, in order: check-in, warm-up, each exercise,
/// cool-down. `go` is null when the user must check in first.
class _Next {
  final String title, button;
  final VoidCallback? go;
  const _Next(this.title, this.button, this.go);
}

_Next? _nextUp(BuildContext context, RehabStore s) {
  if (s.painStale) {
    return const _Next(
      'Check in first',
      'Answer the pain check-in above',
      null,
    );
  }
  final area = _areaFor(s);
  final warm = s.routine(RoutineKind.warmup, area);
  if (!s.doneToday(warm.id)) {
    return _Next('Warm-up', 'Start warm-up', () => _openRoutine(context, warm));
  }
  for (final rx in s.todayPlan) {
    if (!s.doneToday(rx.id)) {
      final name = nameForId(rx.id);
      return _Next(name, 'Start: $name', () => _startRx(context, rx));
    }
  }
  final cool = s.routine(RoutineKind.cooldown, area);
  if (!s.doneToday(cool.id)) {
    return _Next(
      'Cool-down',
      'Start cool-down',
      () => _openRoutine(context, cool),
    );
  }
  return null;
}

class _Progress {
  final int done, total;
  final bool checkin, warm, exercises, cool;
  const _Progress(
    this.done,
    this.total,
    this.checkin,
    this.warm,
    this.exercises,
    this.cool,
  );
}

_Progress _progressToday(RehabStore s) {
  final area = _areaFor(s);
  final warm = s.doneToday(s.routine(RoutineKind.warmup, area).id);
  final cool = s.doneToday(s.routine(RoutineKind.cooldown, area).id);
  final plan = s.todayPlan;
  final ex = plan.where((r) => s.doneToday(r.id)).length;
  final total = 2 + plan.length;
  final done = (warm ? 1 : 0) + (cool ? 1 : 0) + ex;
  return _Progress(
    done,
    total,
    !s.painStale,
    warm,
    plan.isNotEmpty && ex == plan.length,
    cool,
  );
}

// ------------------------------------------------------------------ home

/// The dashboard: how you are, what is next, and how you are doing overall.
class HomeTab extends StatelessWidget {
  /// Switches the bottom tab: 1 Session, 2 Exercises, 3 Progress, 4 Profile.
  final void Function(int tab) onGoTab;
  const HomeTab({super.key, required this.onGoTab});

  @override
  Widget build(BuildContext context) {
    final store = RehabScope.of(context);
    final prog = store.program;
    final pr = _progressToday(store);
    final hour = DateTime.now().hour;
    final greet = hour < 12
        ? 'Good morning'
        : (hour < 18 ? 'Good afternoon' : 'Good evening');
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: kLime,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.accessibility_new,
                  color: kBg,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'AthleteIQ',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            '$greet, ${store.name}',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            prog != null
                ? '${prog.name} · week ${store.programWeek}'
                : '${store.area?.label ?? ''} rehab',
            style: const TextStyle(color: kMuted),
          ),
          const SizedBox(height: 18),
          GoalCard(onTap: () => onGoTab(3)),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, c) => GridView.count(
              crossAxisCount: c.maxWidth > 560 ? 3 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: c.maxWidth > 560 ? 2.1 : 1.7,
              children: [
                _FeatureButton(
                  Icons.healing_outlined,
                  kLime,
                  'Rehab',
                  pr.done >= pr.total
                      ? 'Session complete'
                      : '${pr.done} of ${pr.total} steps done today',
                  () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => RehabHubPage(onGoTab: onGoTab),
                    ),
                  ),
                ),
                _FeatureButton(
                  Icons.forum_outlined,
                  kBlue,
                  'Threads',
                  'Discuss any sport',
                  () => openThreads(context),
                ),
                _FeatureButton(
                  Icons.emoji_events_outlined,
                  kWarn,
                  'Challenges',
                  'Weekly, with a leaderboard',
                  () => openChallenges(context),
                ),
                _FeatureButton(
                  Icons.insights_outlined,
                  kLime,
                  'Progress',
                  'Charts and history',
                  () => onGoTab(3),
                ),
                _FeatureButton(
                  Icons.military_tech_outlined,
                  kWarn,
                  'Badges',
                  '${store.badgesEarned.length} of ${achievements.length} earned',
                  () => openBadges(context),
                ),
                _FeatureButton(
                  Icons.settings_outlined,
                  kMuted,
                  'Settings',
                  'Setup, voice, safety',
                  () => onGoTab(4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _Tile(
                Icons.local_fire_department,
                kWarn,
                '${store.streak}',
                'Day streak',
              ),
              const SizedBox(width: 10),
              _Tile(
                Icons.verified_outlined,
                kLime,
                store.hasScore ? '${store.averageScore}' : '–',
                'Avg form',
              ),
              const SizedBox(width: 10),
              _Tile(Icons.repeat, kBlue, '${store.totalReps}', 'Total reps'),
            ],
          ),
        ],
      ),
    );
  }
}

class RehabHubPage extends StatelessWidget {
  /// Switches the bottom tab (after closing this page): 1 Session, 2 Exercises.
  final void Function(int tab) onGoTab;
  const RehabHubPage({super.key, required this.onGoTab});

  @override
  Widget build(BuildContext context) {
    final store = RehabScope.of(context);
    final prog = store.program;
    final stage = store.programStage;
    final pr = _progressToday(store);
    final next = _nextUp(context, store);
    void go(int i) {
      Navigator.of(context).pop();
      onGoTab(i);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Rehab')),
      body: PageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PainCard(store),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            "Today's session",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          '${pr.done} / ${pr.total} done',
                          style: const TextStyle(color: kMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _Dot('Check-in', pr.checkin),
                        _Dot('Warm-up', pr.warm),
                        _Dot('Exercises', pr.exercises),
                        _Dot('Cool-down', pr.cool),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: pr.total == 0 ? 0 : pr.done / pr.total,
                        minHeight: 8,
                        color: kLime,
                        backgroundColor: kLine,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (next == null) ...[
                      const Row(
                        children: [
                          Icon(Icons.celebration_outlined, color: kLime),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Session complete — great work today. Rest well!',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Text(
                        'Up next: ${next.title}',
                        style: const TextStyle(color: kMuted),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: next.go,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(next.button),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => go(1),
                        child: const Text('See the full session  →'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Rehab tools',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, c) => GridView.count(
                crossAxisCount: c.maxWidth > 560 ? 3 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: c.maxWidth > 560 ? 2.1 : 1.55,
                children: [
                  _FeatureButton(
                    Icons.playlist_add_check,
                    kLime,
                    "Today's session",
                    'Check-in to cool-down',
                    () => go(1),
                  ),
                  _FeatureButton(
                    Icons.videocam_outlined,
                    kBlue,
                    'Camera exercises',
                    '${exercises.length + guidedExercises.length} coached moves',
                    () => go(2),
                  ),
                  _FeatureButton(
                    Icons.wb_sunny_outlined,
                    kWarn,
                    'Warm-up',
                    'Get ready to move',
                    () => _openRoutine(
                      context,
                      store.routine(RoutineKind.warmup, _areaFor(store)),
                    ),
                  ),
                  _FeatureButton(
                    Icons.spa_outlined,
                    kBlue,
                    'Cool-down',
                    'Stretch and settle',
                    () => _openRoutine(
                      context,
                      store.routine(RoutineKind.cooldown, _areaFor(store)),
                    ),
                  ),
                  _FeatureButton(
                    Icons.flag_outlined,
                    kLime,
                    'Programmes',
                    '${programs.length} recovery plans',
                    () => go(2),
                  ),
                  _FeatureButton(
                    Icons.healing_outlined,
                    store.painStale ? kWarn : kLime,
                    'Pain check-in',
                    store.painStale
                        ? 'Not done today'
                        : 'Pain ${store.painLevel}/10',
                    () => _openPainSheet(context, store),
                  ),
                ],
              ),
            ),
            if (prog != null && stage != null) ...[
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.flag_outlined, color: kLime),
                          SizedBox(width: 8),
                          Text(
                            'Your programme',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Chip2('${stage.weeks} · ${stage.label}', color: kBlue),
                      const SizedBox(height: 6),
                      Text(
                        stage.note,
                        style: const TextStyle(
                          color: kMuted,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.tips_and_updates_outlined, color: kBlue),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Recovery tip',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _tips[DateTime.now().day % _tips.length],
                            style: const TextStyle(color: kMuted, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _openPainSheet(BuildContext context, RehabStore store) =>
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kBg,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ListenableBuilder(
            listenable: store,
            builder: (_, _) => _PainCard(store),
          ),
        ),
      ),
    );

class _FeatureButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, sub;
  final VoidCallback onTap;
  const _FeatureButton(this.icon, this.color, this.title, this.sub, this.onTap);
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: onTap,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 26),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: kMuted, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _Dot extends StatelessWidget {
  final String label;
  final bool done;
  const _Dot(this.label, this.done);
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: done ? kLime : kCard2,
          child: Icon(
            done ? Icons.check : Icons.circle_outlined,
            size: 15,
            color: done ? kBg : kMuted,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: done ? kText : kMuted),
        ),
      ],
    ),
  );
}

// --------------------------------------------------------------- session

/// The whole day in order: check-in, warm-up, exercises, cool-down.
class SessionTab extends StatelessWidget {
  const SessionTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = RehabScope.of(context);
    final area = _areaFor(store);
    final warm = store.routine(RoutineKind.warmup, area);
    final cool = store.routine(RoutineKind.cooldown, area);
    final plan = store.todayPlan;
    final pr = _progressToday(store);
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Today's session",
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            '${pr.done} of ${pr.total} done · do these in order',
            style: const TextStyle(color: kMuted),
          ),
          const SizedBox(height: 16),
          _StepHeader(1, 'Check in', pr.checkin),
          Card(
            child: ListTile(
              leading: Icon(
                Icons.healing_outlined,
                color: store.painStale ? kWarn : kLime,
              ),
              title: Text(
                store.painStale
                    ? 'How is your pain today?'
                    : 'Pain ${store.painLevel}/10',
              ),
              subtitle: Text(
                store.painStale
                    ? 'Your plan adjusts to it.'
                    : adviceFor(store.painBand, store.painLevel).title,
                style: const TextStyle(color: kMuted),
              ),
              trailing: const Icon(Icons.chevron_right, color: kMuted),
              onTap: () => showModalBottomSheet<void>(
                context: context,
                backgroundColor: kBg,
                isScrollControlled: true,
                builder: (_) => SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: ListenableBuilder(
                      listenable: store,
                      builder: (_, _) => _PainCard(store),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          _StepHeader(2, 'Warm up', pr.warm),
          _RoutineCard(warm, done: pr.warm),
          const SizedBox(height: 8),
          _StepHeader(3, 'Exercises', pr.exercises),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (store.program?.stageForWeek(store.programWeek)
                      case final st?) ...[
                    Chip2(
                      '${st.weeks} · ${st.label}',
                      color: kBlue,
                      icon: Icons.flag_outlined,
                    ),
                    const SizedBox(height: 4),
                  ],
                  if (plan.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Your plan is empty. Add exercises from the Exercises tab.',
                        style: TextStyle(color: kMuted),
                      ),
                    ),
                  for (final r in plan) _PlanRow(r, store.doneToday(r.id)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          _StepHeader(4, 'Cool down', pr.cool),
          _RoutineCard(cool, done: pr.cool),
        ],
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  final int n;
  final String title;
  final bool done;
  const _StepHeader(this.n, this.title, this.done);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: done ? kLime : kCard2,
          child: done
              ? const Icon(Icons.check, size: 15, color: kBg)
              : Text(
                  '$n',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        if (done) ...[
          const SizedBox(width: 8),
          const Text('done', style: TextStyle(color: kLime, fontSize: 12)),
        ],
      ],
    ),
  );
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value, label;
  const _Tile(this.icon, this.color, this.value, this.label);
  @override
  Widget build(BuildContext context) => Expanded(
    child: Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            Text(label, style: const TextStyle(color: kMuted, fontSize: 11)),
          ],
        ),
      ),
    ),
  );
}

class _PlanRow extends StatelessWidget {
  final Rx rx;
  final bool done;
  const _PlanRow(this.rx, this.done);
  @override
  Widget build(BuildContext context) {
    final e = exerciseById(rx.id);
    final g = guidedById(rx.id);
    if (e == null && g == null) return const SizedBox.shrink();
    final name = e?.name ?? g!.name;
    final area = (e?.area ?? g!.area).label;
    final sub = e != null
        ? '${rx.sets} × ${rx.reps}${e.holdSeconds > 0 ? ' × ${e.holdSeconds}s hold' : ''} · camera coached'
        : '${rx.sets} × ${rx.reps}${g!.holdSeconds > 0 ? ' × ${g.holdSeconds}s' : ''} · camera coached';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: e != null ? () => _openDetail(context, e) : null,
      leading: CircleAvatar(
        backgroundColor: done ? kLime : kCard2,
        child: Icon(
          done ? Icons.check : areaIcon(area),
          color: done ? kBg : kMuted,
        ),
      ),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(sub, style: const TextStyle(color: kMuted)),
      trailing: FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size(72, 40),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        onPressed: () => _startRx(context, rx),
        child: Text(done ? 'Again' : 'Start'),
      ),
    );
  }
}

// --------------------------------------------------------------- library

class LibraryTab extends StatefulWidget {
  const LibraryTab({super.key});
  @override
  State<LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends State<LibraryTab> {
  BodyArea? filter;
  String query = '';

  @override
  Widget build(BuildContext context) {
    final list = exercises
        .where((e) => filter == null || e.area == filter)
        .where(
          (e) =>
              e.name.toLowerCase().contains(query.toLowerCase()) ||
              e.goodFor.any(
                (g) => g.toLowerCase().contains(query.toLowerCase()),
              ),
        )
        .toList();
    final q = query.toLowerCase();
    final guided = guidedExercises
        .where((g) => filter == null || g.area == filter)
        .where(
          (g) =>
              g.name.toLowerCase().contains(q) ||
              g.summary.toLowerCase().contains(q),
        )
        .toList();
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Exercises',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Every exercise can be coached live with your camera.',
            style: TextStyle(color: kMuted),
          ),
          const SizedBox(height: 14),
          TextField(
            onChanged: (v) => setState(() => query = v),
            decoration: InputDecoration(
              hintText: 'Search exercises or goals',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: filter == null,
                    onSelected: (_) => setState(() => filter = null),
                  ),
                ),
                for (final a in BodyArea.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(a.label),
                      selected: filter == a,
                      onSelected: (_) => setState(() => filter = a),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (query.isEmpty && filter == null) ...[
            const Text(
              'Recovery programmes',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            const SizedBox(height: 4),
            const Text(
              'Week-by-week plans that progress as you recover.',
              style: TextStyle(color: kMuted, fontSize: 13),
            ),
            const SizedBox(height: 10),
            for (final p in programs) _ProgramCard(p),
            const SizedBox(height: 14),
          ],
          if (query.isEmpty) ...[
            Text(
              'Warm-up & cool-down · ${(filter ?? RehabScope.of(context).area ?? BodyArea.knee).label}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            const SizedBox(height: 10),
            _RoutineCard(
              RehabScope.of(context).routine(
                RoutineKind.warmup,
                filter ?? RehabScope.of(context).area ?? BodyArea.knee,
              ),
            ),
            _RoutineCard(
              RehabScope.of(context).routine(
                RoutineKind.cooldown,
                filter ?? RehabScope.of(context).area ?? BodyArea.knee,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              filter == null && query.isEmpty ? 'More exercises' : 'Exercises',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            const SizedBox(height: 10),
          ],
          if (list.isEmpty && guided.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'No exercises match.',
                  style: TextStyle(color: kMuted),
                ),
              ),
            ),
          for (final e in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _openDetail(context, e),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: kCard2,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(areaIcon(e.area.label), color: kLime),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                e.summary,
                                style: const TextStyle(
                                  color: kMuted,
                                  fontSize: 13,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  Chip2(e.area.label, color: kBlue),
                                  Chip2('${e.sets} × ${e.reps}'),
                                  Chip2(
                                    '${e.view} view',
                                    icon: Icons.videocam_outlined,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          for (final g in guided)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _startGuided(context, g),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: kCard2,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(areaIcon(g.area.label), color: kBlue),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                g.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                g.summary,
                                style: const TextStyle(
                                  color: kMuted,
                                  fontSize: 13,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  Chip2(g.area.label, color: kBlue),
                                  Chip2('${g.sets} × ${g.reps}'),
                                  Chip2(
                                    g.kind == GuidedKind.exercise
                                        ? 'Mobility'
                                        : g.kind.label,
                                    color: kLime,
                                  ),
                                  const Chip2(
                                    'Camera coached',
                                    icon: Icons.videocam_outlined,
                                    color: kBlue,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProgramCard extends StatelessWidget {
  final Program p;
  const _ProgramCard(this.p);
  @override
  Widget build(BuildContext context) {
    final store = RehabScope.of(context);
    final active = store.programId == p.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: kCard,
          builder: (_) => RehabScope(store: store, child: _ProgramSheet(p)),
        ),
        child: Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: active ? kLime : kLine,
              width: active ? 1.5 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(areaIcon(p.area.label), color: kLime, size: 30),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        p.summary,
                        style: const TextStyle(color: kMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (active)
                  const Chip2('Active', color: kLime)
                else
                  const Icon(Icons.chevron_right, color: kMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgramSheet extends StatelessWidget {
  final Program p;
  const _ProgramSheet(this.p);
  @override
  Widget build(BuildContext context) {
    final store = RehabScope.of(context);
    final active = store.programId == p.id;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * .85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                p.name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(p.summary, style: const TextStyle(color: kMuted)),
              const SizedBox(height: 16),
              for (final st in p.stages) ...[
                Chip2('${st.weeks} · ${st.label}', color: kBlue),
                const SizedBox(height: 6),
                Text(
                  st.note,
                  style: const TextStyle(
                    color: kMuted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                for (final r in st.items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      '•  ${nameForId(r.id)}  —  ${r.sets} × ${r.reps}',
                    ),
                  ),
                const SizedBox(height: 14),
              ],
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: kWarn.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'This is a general progression for education. If your surgeon or physiotherapist gave you a protocol, follow theirs — it always takes priority.',
                  style: TextStyle(fontSize: 12, height: 1.45),
                ),
              ),
              const SizedBox(height: 16),
              if (active)
                OutlinedButton(
                  onPressed: () {
                    store.stopProgram();
                    Navigator.pop(context);
                  },
                  child: const Text('Stop this programme'),
                )
              else
                FilledButton(
                  onPressed: () {
                    store.startProgram(p.id);
                    Navigator.pop(context);
                  },
                  child: const Text('Start programme today'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class ExerciseDetail extends StatelessWidget {
  final Exercise exercise;
  const ExerciseDetail({super.key, required this.exercise});

  @override
  Widget build(BuildContext context) {
    final store = RehabScope.of(context);
    final e = exercise;
    return Scaffold(
      appBar: AppBar(title: Text(e.name)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) => PageBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (store.painBand != PainBand.low &&
                    intensityOf(e.id) == Intensity.strong) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (store.painBand == PainBand.high ? kBad : kWarn)
                          .withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: store.painBand == PainBand.high ? kBad : kWarn,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            store.painBand == PainBand.high
                                ? 'This is a strengthening exercise and your pain is ${store.painLevel}/10. Rest or choose a gentle exercise today.'
                                : 'This is a strengthening exercise and your pain is ${store.painLevel}/10. Use a smaller range and stop if pain rises.',
                            style: const TextStyle(height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  e.summary,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Chip2(e.area.label, color: kBlue),
                    Chip2(
                      e.holdSeconds > 0
                          ? '${e.sets} sets × ${e.reps} × ${e.holdSeconds}s hold'
                          : '${e.sets} sets × ${e.reps} reps',
                    ),
                    Chip2('${e.view} view', icon: Icons.videocam_outlined),
                  ],
                ),
                const SizedBox(height: 16),
                ExerciseDemo(e.id),
                const SizedBox(height: 20),
                const Text(
                  'How to do it',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < e.steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 13,
                          backgroundColor: kLime,
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(
                              color: kBg,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            e.steps[i],
                            style: const TextStyle(height: 1.45),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.videocam_outlined, color: kLime),
                            SizedBox(width: 8),
                            Text(
                              'Where to put your phone',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          e.setup,
                          style: const TextStyle(color: kMuted, height: 1.45),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'What the coach checks',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                ),
                const SizedBox(height: 8),
                for (final r in e.rules)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          size: 18,
                          color: kBlue,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            r.cue,
                            style: const TextStyle(height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                const Text(
                  'Good for',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final g in e.goodFor) Chip2(g, color: kLime)],
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => _start(context, e),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Start live coaching'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => store.togglePlan(e.id),
                  icon: Icon(
                    store.inPlan(e.id)
                        ? Icons.remove_circle_outline
                        : Icons.add_circle_outline,
                  ),
                  label: Text(
                    store.inPlan(e.id)
                        ? 'Remove from my plan'
                        : 'Add to my plan',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------------- progress

class ProgressTab extends StatelessWidget {
  const ProgressTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = RehabScope.of(context);
    final week = store.lastWeek;
    final maxReps = week.fold<int>(1, (m, d) => d.$2 > m ? d.$2 : m);
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final recent = store.sessions.reversed.take(20).toList();
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Progress',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _Tile(
                Icons.event_available,
                kLime,
                '${store.sessions.length}',
                'Sessions',
              ),
              const SizedBox(width: 10),
              _Tile(
                Icons.local_fire_department,
                kWarn,
                '${store.streak}',
                'Streak',
              ),
              const SizedBox(width: 10),
              _Tile(
                Icons.verified_outlined,
                kBlue,
                store.hasScore ? '${store.averageScore}' : '–',
                'Avg form',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Reps this week',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 130,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (final (d, reps) in week)
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  reps == 0 ? '' : '$reps',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: kMuted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  height: 8 + 80 * reps / maxReps,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: reps == 0 ? kLine : kLime,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  days[d.weekday - 1],
                                  style: const TextStyle(
                                    color: kMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          TrendCard(
            title: 'Pain over time',
            values: [for (final e in store.painLog.reversed.take(30).toList().reversed) e.level],
            maxValue: 10,
            color: kWarn,
            insight: store.painInsight,
            empty: 'Log your pain a few times (the check-in on the Rehab page) to see how it changes.',
          ),
          const SizedBox(height: 12),
          TrendCard(
            title: 'Form score over time',
            values: [for (final e in store.sessions.where((e) => e.score >= 0 && e.reps > 0).toList().reversed.take(30).toList().reversed) e.score],
            maxValue: 100,
            color: kLime,
            empty: 'Finish two camera-coached sessions to see your form trend.',
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => openBadges(context),
            icon: const Icon(Icons.military_tech_outlined, color: kWarn),
            label: Text('Badges · ${store.badgesEarned.length} of ${achievements.length} earned'),
          ),
          const SizedBox(height: 16),
          const Text(
            'History',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          ),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'No sessions yet. Finish your first coached exercise and it will appear here.',
                  style: TextStyle(color: kMuted, height: 1.4),
                ),
              ),
            ),
          for (final s in recent) _HistoryRow(s),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final SessionRecord s;
  const _HistoryRow(this.s);
  @override
  Widget build(BuildContext context) {
    final color = s.score < 0
        ? kBlue
        : s.score >= 80
        ? kLime
        : (s.score >= 60 ? kWarn : kBad);
    final d = s.at;
    const m = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 3),
                ),
                child: s.score < 0
                    ? Icon(Icons.check, color: color)
                    : Text(
                        s.reps == 0 ? '–' : '${s.score}',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nameForId(s.exerciseId),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${d.day} ${m[d.month - 1]} · ${s.reps} ${s.exerciseId.startsWith('r_') ? 'exercises' : 'reps'}'
                      '${s.painBefore != null && s.painAfter != null ? ' · pain ${s.painBefore}→${s.painAfter}' : ''}'
                      '${s.stoppedForPain ? ' · stopped for pain' : ''}',
                      style: const TextStyle(color: kMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (s.replay case final clip?)
                IconButton(
                  tooltip: 'Watch replay',
                  icon: const Icon(Icons.play_circle_outline, color: kBlue),
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    backgroundColor: kCard,
                    isScrollControlled: true,
                    builder: (_) => SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${nameForId(s.exerciseId)} · rep ${clip.rep}, score ${clip.score}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                            if (clip.notes.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(clip.notes.join(' · '), style: const TextStyle(color: kWarn, fontSize: 13)),
                            ],
                            const SizedBox(height: 10),
                            ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: ReplayView(clip: clip)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------------------- profile

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = RehabScope.of(context);
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Settings',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const Onboarding(edit: true)),
            ),
            icon: const Icon(Icons.tune),
            label: const Text('Edit my setup (name, area, pain)'),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store.name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Rehab focus', style: TextStyle(color: kMuted)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final a in BodyArea.values)
                        ChoiceChip(
                          label: Text(a.label),
                          selected: store.area == a,
                          onSelected: (_) => store.updateProfile(area: a),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Changing focus rebuilds your plan.',
                    style: TextStyle(color: kMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          if (store.program != null) ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.flag_outlined, color: kLime),
                title: Text(store.program!.name),
                subtitle: Text(
                  'Week ${store.programWeek} · ${store.programStage!.label}',
                ),
                trailing: TextButton(
                  onPressed: store.stopProgram,
                  child: const Text('Stop'),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              value: store.voice,
              onChanged: (v) => store.updateProfile(voice: v),
              title: const Text('Voice coaching'),
              subtitle: const Text(
                'Spoken form corrections and rep counts during a session.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              value: store.sounds,
              onChanged: (v) => store.updateProfile(sounds: v),
              title: const Text('Sounds and vibration'),
              subtitle: const Text('A tone for each rep, and a buzz when form slips.'),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              title: const Text('Weekly goal'),
              subtitle: Text('${store.weeklyGoal} training ${store.weeklyGoal == 1 ? 'day' : 'days'} a week'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Fewer days',
                    onPressed: store.weeklyGoal > 1 ? () => store.updateProfile(weeklyGoal: store.weeklyGoal - 1) : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  IconButton(
                    tooltip: 'More days',
                    onPressed: store.weeklyGoal < 7 ? () => store.updateProfile(weeklyGoal: store.weeklyGoal + 1) : null,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lock_outline, color: kLime),
                      SizedBox(width: 8),
                      Text(
                        'Your privacy',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Pose tracking runs on your device using a machine-learning model (MediaPipe BlazePose). Your camera video is never recorded or uploaded. Only your session results are stored, on this device, plus a stick-figure replay (just body points, no video) of one rep per recent session.',
                    style: TextStyle(color: kMuted, height: 1.45),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.health_and_safety_outlined, color: kWarn),
                      SizedBox(width: 8),
                      Text(
                        'Safety',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'AthleteIQ gives general feedback from camera angles and is not a substitute for a physiotherapist or doctor. Stop if you feel sharp pain, dizziness or numbness, and follow your clinician’s plan.',
                    style: TextStyle(color: kMuted, height: 1.45),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: kBad),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Reset all data?'),
                  content: const Text(
                    'This deletes your profile, plan and session history from this device.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Reset'),
                    ),
                  ],
                ),
              );
              if (ok == true) await store.reset();
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('Reset my data'),
          ),
        ],
      ),
    );
  }
}
