import 'dart:async';

import 'package:flutter/material.dart';

import 'demo.dart';
import 'exercises.dart';
import 'pose_source.dart' show speak, stopSpeaking;
import 'programs.dart';
import 'session_page.dart';
import 'tracked.dart';
import 'store.dart';
import 'theme.dart';

enum _Phase { intro, ready, hold, rest, setRest, done }

/// Instructions plus a timed player for warm-ups, stretches and mobility work.
/// Offers camera tracking when the exercise has one, otherwise a timer.
class GuidedPage extends StatefulWidget {
  final GuidedExercise exercise;
  final int? sets, reps;

  /// Set when this page is one step of a warm-up/cool-down routine, e.g.
  /// "2 of 4". The routine saves one combined record, so this page does not.
  final String? step;
  const GuidedPage({
    super.key,
    required this.exercise,
    this.sets,
    this.reps,
    this.step,
  });
  @override
  State<GuidedPage> createState() => _GuidedPageState();
}

class _GuidedPageState extends State<GuidedPage> {
  Timer? timer;
  _Phase phase = _Phase.intro;
  int left = 0, rep = 0, set = 1, seconds = 0, repsDone = 0;
  bool paused = false, saved = false;
  late final int sets = widget.sets ?? widget.exercise.sets;
  late final int reps = widget.reps ?? widget.exercise.reps;
  bool get inRoutine => widget.step != null;
  Exercise? get tracked => trackedFor(widget.exercise.id);

  Future<void> _startCamera() async {
    final result = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => SessionPage(
          exercise: tracked!,
          sets: sets,
          reps: reps,
          step: widget.step,
        ),
      ),
    );
    if (mounted) Navigator.pop(context, result);
  }
  String get _verb => widget.exercise.verb[0] + widget.exercise.verb.substring(1).toLowerCase();

  void _say(String t) {
    if (RehabScope.of(context).voice) speak(t);
  }

  void _begin() {
    set = 1;
    rep = 0;
    repsDone = 0;
    seconds = 0;
    _enter(_Phase.ready, 3, 'Get ready');
    timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _enter(_Phase p, int secs, [String? say]) {
    phase = p;
    left = secs;
    if (say != null) _say(say);
  }

  void _tick() {
    if (paused || !mounted) return;
    seconds++;
    setState(() {
      left--;
      if (left > 0) return;
      switch (phase) {
        case _Phase.ready:
          rep++;
          _enter(_Phase.hold, widget.exercise.holdSeconds, _verb);
        case _Phase.hold:
          repsDone++;
          if (rep >= reps) {
            if (set >= sets) {
              _finish();
            } else {
              _enter(_Phase.setRest, 20, 'Set $set complete. Rest.');
            }
          } else {
            _enter(_Phase.rest, 3, widget.exercise.perSide ? 'Switch sides' : 'Relax');
          }
        case _Phase.rest:
          rep++;
          _enter(_Phase.hold, widget.exercise.holdSeconds, _verb);
        case _Phase.setRest:
          set++;
          rep = 0;
          _enter(_Phase.ready, 3, 'Set $set. Get ready');
        default:
      }
    });
  }

  void _finish() {
    timer?.cancel();
    phase = _Phase.done;
    _say('Well done. Session complete.');
  }

  void _skip() => setState(() => left = 1);

  @override
  void dispose() {
    timer?.cancel();
    stopSpeaking();
    super.dispose();
  }

  void _save() {
    if (saved || repsDone == 0 || inRoutine) return;
    saved = true;
    RehabScope.of(context).addSession(
      SessionRecord(
        exerciseId: widget.exercise.id,
        at: DateTime.now(),
        reps: repsDone,
        sets: set,
        score: -1,
        seconds: seconds,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.exercise;
    return Scaffold(
      appBar: AppBar(
        title: Text(inRoutine ? '${e.name}  ·  ${widget.step}' : e.name),
        leading: IconButton(
          tooltip: inRoutine ? 'End routine' : 'Close',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context), // null result ends a routine
        ),
      ),
      body: SafeArea(
        child: PageBody(
          child: switch (phase) {
            _Phase.intro => _intro(e),
            _Phase.done => _done(),
            _ => _running(e),
          },
        ),
      ),
    );
  }

  Widget _intro(GuidedExercise e) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(e.summary, style: const TextStyle(fontSize: 16, height: 1.5)),
      const SizedBox(height: 12),
      Wrap(spacing: 6, runSpacing: 6, children: [
        Chip2(e.area.label, color: kBlue),
        Chip2(e.kind.label, color: kLime),
        if (tracked != null) const Chip2('Camera coached', icon: Icons.videocam_outlined, color: kBlue),
        Chip2(sets == 1 ? '$reps × ${e.holdSeconds}s' : '$sets sets × $reps'),
        if (sets != 1) Chip2('${e.holdSeconds}s each', icon: Icons.timer_outlined),
      ]),
      const SizedBox(height: 16),
      ExerciseDemo(e.id),
      const SizedBox(height: 20),
      const Text('How to do it', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
      const SizedBox(height: 8),
      for (var i = 0; i < e.steps.length; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(radius: 13, backgroundColor: kLime, child: Text('${i + 1}', style: const TextStyle(color: kBg, fontSize: 12, fontWeight: FontWeight.w800))),
              const SizedBox(width: 12),
              Expanded(child: Text(e.steps[i], style: const TextStyle(height: 1.45))),
            ],
          ),
        ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: kWarn.withValues(alpha: .12), borderRadius: BorderRadius.circular(14)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.health_and_safety_outlined, color: kWarn),
            const SizedBox(width: 10),
            Expanded(child: Text(e.caution, style: const TextStyle(height: 1.4))),
          ],
        ),
      ),
      const SizedBox(height: 10),
      if (tracked != null) ...[
        const SizedBox(height: 6),
        Text(
          tracked!.setup,
          style: const TextStyle(color: kMuted, fontSize: 12, height: 1.5),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: _startCamera,
          icon: const Icon(Icons.videocam_outlined),
          label: const Text('Start with camera'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _begin,
          icon: const Icon(Icons.timer_outlined),
          label: const Text('Timer only (no camera)'),
        ),
      ] else ...[
        const SizedBox(height: 18),
        FilledButton.icon(onPressed: _begin, icon: const Icon(Icons.play_arrow_rounded), label: const Text('Start')),
      ],
      if (inRoutine) ...[
        const SizedBox(height: 10),
        OutlinedButton(onPressed: () => Navigator.pop(context, 0), child: const Text('Skip this exercise')),
      ],
    ],
  );

  Widget _running(GuidedExercise e) {
    final resting = phase == _Phase.rest || phase == _Phase.setRest;
    final label = switch (phase) {
      _Phase.ready => 'GET READY',
      _Phase.hold => e.verb,
      _Phase.rest => e.perSide ? 'SWITCH SIDES' : 'RELAX',
      _ => 'REST',
    };
    final color = phase == _Phase.hold ? kLime : (resting ? kBlue : kWarn);
    return Column(
      children: [
        const SizedBox(height: 10),
        Text('Set $set of $sets  ·  Rep ${rep.clamp(0, reps)} of $reps', style: const TextStyle(color: kMuted)),
        const SizedBox(height: 26),
        Container(
          width: 230,
          height: 230,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color, width: 10)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: TextStyle(color: color, letterSpacing: 3, fontWeight: FontWeight.w700)),
              Text('$left', style: const TextStyle(fontSize: 84, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Text(
          phase == _Phase.hold ? e.steps[e.steps.length > 1 ? 1 : 0] : 'Follow step 1: ${e.steps.first}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: kMuted, height: 1.5),
        ),
        const SizedBox(height: 26),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() => paused = !paused),
                icon: Icon(paused ? Icons.play_arrow : Icons.pause),
                label: Text(paused ? 'Resume' : 'Pause'),
              ),
            ),
            if (resting) ...[
              const SizedBox(width: 10),
              Expanded(child: OutlinedButton(onPressed: _skip, child: const Text('Skip rest'))),
            ],
            const SizedBox(width: 10),
            Expanded(child: FilledButton(onPressed: () => setState(_finish), child: const Text('Finish'))),
          ],
        ),
      ],
    );
  }

  Widget _done() {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return Column(
      children: [
        const SizedBox(height: 20),
        const Icon(Icons.check_circle, size: 90, color: kLime),
        const SizedBox(height: 14),
        Text(repsDone == 0 ? 'Session ended' : 'Nice work!', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('$repsDone ${widget.exercise.verb == 'HOLD' ? 'holds' : 'rounds'} · $mins:$secs', style: const TextStyle(color: kMuted)),
        const SizedBox(height: 26),
        FilledButton(
          onPressed: () {
            _save();
            Navigator.pop(context, inRoutine ? repsDone : null);
          },
          child: Text(inRoutine ? 'Next' : (repsDone == 0 ? 'Close' : 'Save session')),
        ),
      ],
    );
  }
}
