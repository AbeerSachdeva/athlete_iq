import 'package:flutter/material.dart';

import 'guided_page.dart';
import 'programs.dart';
import 'store.dart';
import 'theme.dart';

/// Overview of a warm-up or cool-down, with the instructions for every
/// exercise, and a runner that plays them one after another.
class RoutinePage extends StatefulWidget {
  final Routine routine;
  const RoutinePage({super.key, required this.routine});
  @override
  State<RoutinePage> createState() => _RoutinePageState();
}

class _RoutinePageState extends State<RoutinePage> {
  bool finished = false;
  int done = 0, total = 0, seconds = 0;

  Future<void> _run() async {
    final items = widget.routine.items;
    final watch = Stopwatch()..start();
    var completed = 0;
    var aborted = false;
    for (var i = 0; i < items.length; i++) {
      final result = await Navigator.of(context).push<int>(
        MaterialPageRoute(
          builder: (_) => GuidedPage(
            exercise: items[i],
            sets: 1,
            step: '${i + 1} of ${items.length}',
          ),
        ),
      );
      if (!mounted) return;
      if (result == null) {
        aborted = true;
        break;
      }
      if (result > 0) completed++;
    }
    watch.stop();
    if (completed > 0) {
      RehabScope.of(context).addSession(
        SessionRecord(
          exerciseId: widget.routine.id,
          at: DateTime.now(),
          reps: completed,
          sets: 1,
          score: -1,
          seconds: watch.elapsed.inSeconds,
        ),
      );
    }
    if (!aborted || completed > 0) {
      setState(() {
        finished = true;
        done = completed;
        total = items.length;
        seconds = watch.elapsed.inSeconds;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.routine;
    final warm = r.kind == RoutineKind.warmup;
    return Scaffold(
      appBar: AppBar(title: Text(r.name)),
      body: SafeArea(
        child: PageBody(
          child: finished ? _summary(warm) : _overview(r, warm),
        ),
      ),
    );
  }

  Widget _overview(Routine r, bool warm) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        warm
            ? 'Raise your heart rate and loosen the joints you are about to use. Never skip it — warm muscles move better and are less likely to be strained.'
            : 'Let your heart rate settle and gently lengthen the muscles you worked. Breathe slowly and never stretch into pain.',
        style: const TextStyle(color: kMuted, height: 1.5),
      ),
      const SizedBox(height: 12),
      Wrap(spacing: 6, runSpacing: 6, children: [
        Chip2('${r.items.length} exercises', color: kBlue),
        Chip2('about ${r.minutes} min', icon: Icons.timer_outlined),
        const Chip2('Camera coached', icon: Icons.videocam_outlined, color: kLime),
      ]),
      const SizedBox(height: 18),
      for (var i = 0; i < r.items.length; i++) _Item(i + 1, r.items[i]),
      const SizedBox(height: 18),
      FilledButton.icon(
        onPressed: _run,
        icon: const Icon(Icons.play_arrow_rounded),
        label: Text(warm ? 'Start warm-up' : 'Start cool-down'),
      ),
      const SizedBox(height: 10),
      const Text(
        'Each exercise shows its instructions first, then the camera tracks your body and coaches your form. Prefer no camera? Choose "Timer only". You can skip any exercise.',
        style: TextStyle(color: kMuted, fontSize: 12, height: 1.5),
      ),
    ],
  );

  Widget _summary(bool warm) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return Column(
      children: [
        const SizedBox(height: 20),
        const Icon(Icons.check_circle, size: 90, color: kLime),
        const SizedBox(height: 14),
        Text(
          warm ? 'Warmed up — you’re ready!' : 'Cooled down — nicely done!',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text('$done of $total exercises · $mins:$secs', style: const TextStyle(color: kMuted)),
        const SizedBox(height: 26),
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
      ],
    );
  }
}

class _Item extends StatelessWidget {
  final int n;
  final GuidedExercise g;
  const _Item(this.n, this.g);
  @override
  Widget build(BuildContext context) {
    final detail = g.reps == 1
        ? '${g.holdSeconds}s'
        : '${g.reps} × ${g.holdSeconds}s${g.perSide ? ' (each side)' : ''}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            leading: CircleAvatar(
              radius: 14,
              backgroundColor: kLime,
              child: Text('$n', style: const TextStyle(color: kBg, fontWeight: FontWeight.w800, fontSize: 12)),
            ),
            title: Text(g.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(detail, style: const TextStyle(color: kMuted)),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(g.summary, style: const TextStyle(color: kMuted, height: 1.4)),
              const SizedBox(height: 8),
              for (var i = 0; i < g.steps.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text('${i + 1}.  ${g.steps[i]}', style: const TextStyle(height: 1.4)),
                ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.health_and_safety_outlined, size: 16, color: kWarn),
                  const SizedBox(width: 8),
                  Expanded(child: Text(g.caution, style: const TextStyle(color: kWarn, fontSize: 12, height: 1.4))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
