import 'dart:async';

import 'package:flutter/material.dart';

import 'coach_engine.dart';
import 'demo.dart';
import 'exercises.dart';
import 'pose.dart';
import 'pose_source.dart';
import 'pain.dart';
import 'programs.dart';
import 'replay.dart';
import 'routine_page.dart';
import 'store.dart';
import 'theme.dart';
import 'threads_page.dart';

enum _Stage { setup, loading, live, summary }

/// The core feature: set up → live camera form coaching → summary.
class SessionPage extends StatefulWidget {
  final Exercise exercise;
  final int? sets, reps;

  /// Set (e.g. "2 of 4") when this is one step of a warm-up/cool-down routine:
  /// no pain check or saving here; the routine records it and gets the rep
  /// count back as the page result.
  final String? step;
  const SessionPage({
    super.key,
    required this.exercise,
    this.sets,
    this.reps,
    this.step,
  });
  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage> {
  late final PoseSource source = createPoseSource();
  late CoachEngine engine;
  final latest = ValueNotifier<Pose?>(null);
  StreamSubscription<Pose?>? sub;
  Timer? restTimer, clock;
  _Stage stage = _Stage.setup;
  String? error;
  int painBefore = 0, painAfter = 0;
  bool voice = true, stoppedForPain = false, saved = false;
  int restLeft = 0, seconds = 0;
  bool get inRoutine => widget.step != null;
  late int sets = widget.sets ?? widget.exercise.sets,
      reps = widget.reps ?? widget.exercise.reps;

  bool _painInit = false;

  @override
  void initState() {
    super.initState();
    engine = _newEngine();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_painInit) {
      _painInit = true;
      painBefore = RehabScope.of(context).painLevel;
      painAfter = painBefore;
    }
  }

  CoachEngine _newEngine() => CoachEngine(
    widget.exercise,
    sets: sets,
    reps: reps,
    onSpeak: (t) {
      if (voice) speak(t);
    },
    onSound: _onSound,
  )..addListener(_onEngine);

  void _onSound(CoachSound s) {
    if (!mounted || !(context.getInheritedWidgetOfExactType<RehabScope>()?.notifier?.sounds ?? true)) return;
    playCue(switch (s) {
      CoachSound.goodRep => 'good',
      CoachSound.flawedRep => 'flawed',
      CoachSound.fault => 'fault',
      CoachSound.setDone => 'set',
      CoachSound.done => 'done',
    });
  }

  int _seenReps = 0;
  Color? flash;
  Timer? _flashTimer;

  void _onEngine() {
    if (!mounted) return;
    if (engine.results.length > _seenReps) {
      _seenReps = engine.results.length;
      flash = engine.results.last.score >= 80 ? kLime : kWarn;
      _flashTimer?.cancel();
      _flashTimer = Timer(const Duration(milliseconds: 700), () {
        if (mounted) setState(() => flash = null);
      });
    }
    if (engine.stage == CoachStage.resting && restTimer == null) {
      restLeft = 30;
      restTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        setState(() => restLeft--);
        if (restLeft <= 0) _nextSet();
      });
    }
    if (engine.stage == CoachStage.done && stage == _Stage.live) _finish();
  }

  void _nextSet() {
    restTimer?.cancel();
    restTimer = null;
    engine.startNextSet();
    if (mounted) setState(() {});
  }

  Future<void> _start() async {
    setState(() {
      stage = _Stage.loading;
      error = null;
    });
    painAfter = painBefore;
    engine.removeListener(_onEngine);
    engine.dispose();
    engine = _newEngine();
    _seenReps = 0;
    try {
      await source.start();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        stage = _Stage.setup;
        error = e.toString();
      });
      return;
    }
    if (!mounted) {
      source.stop();
      return;
    }
    sub = source.frames.listen((p) {
      latest.value = p;
      engine.onPose(p);
    });
    seconds = 0;
    clock = Timer.periodic(const Duration(seconds: 1), (_) => seconds++);
    setState(() => stage = _Stage.live);
  }

  void _teardown() {
    sub?.cancel();
    sub = null;
    restTimer?.cancel();
    restTimer = null;
    _flashTimer?.cancel();
    clock?.cancel();
    clock = null;
    source.stop();
    stopSpeaking();
  }

  void _finish({bool pain = false}) {
    if (stage == _Stage.summary) return;
    stage = _Stage.summary;
    _teardown();
    if (pain) {
      stoppedForPain = true;
      engine.finishEarly();
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _teardown();
    engine.removeListener(_onEngine);
    engine.dispose();
    latest.dispose();
    super.dispose();
  }

  void _save() {
    if (saved || inRoutine) return;
    saved = true;
    RehabScope.of(context).addSession(
      SessionRecord(
        exerciseId: widget.exercise.id,
        at: DateTime.now(),
        reps: engine.totalReps,
        sets: engine.currentSet,
        score: engine.averageScore,
        seconds: seconds,
        painBefore: painBefore,
        painAfter: painAfter,
        topIssue: engine.mostCommonIssue,
        stoppedForPain: stoppedForPain,
        replay: engine.worstRep,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(inRoutine ? '${widget.exercise.name}  ·  ${widget.step}' : widget.exercise.name),
      leading: IconButton(
        icon: const Icon(Icons.close),
        onPressed: () => Navigator.pop(context),
      ),
    ),
    body: SafeArea(
      child: switch (stage) {
        _Stage.setup => _setup(),
        _Stage.loading => _loading(),
        _Stage.live => _live(),
        _Stage.summary => _summary(),
      },
    ),
  );

  // ---------------------------------------------------------------- setup

  Widget _setup() {
    final e = widget.exercise;
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: _HowTo(e),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.videocam_outlined, color: kLime),
                      const SizedBox(width: 8),
                      Text(
                        'Camera setup · ${e.view} view',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(e.setup, style: const TextStyle(color: kMuted, height: 1.5)),
                  const SizedBox(height: 10),
                  const _Tip(Icons.smartphone, 'Prop your phone upright and level, at about waist height.'),
                  const _Tip(Icons.light_mode_outlined, 'Use good lighting and wear fitted clothing.'),
                  const _Tip(Icons.lock_outline, 'Video is analysed on your device and never uploaded.'),
                ],
              ),
            ),
          ),
          if (!inRoutine) ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Your plan today', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _Stepper('Sets', sets, 1, 6, (v) => setState(() => sets = v)),
                      const SizedBox(width: 24),
                      _Stepper('Reps', reps, 3, 20, (v) => setState(() => reps = v)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Pain right now: $painBefore / 10',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Slider(
                    value: painBefore.toDouble(),
                    min: 0,
                    max: 10,
                    divisions: 10,
                    label: '$painBefore',
                    onChanged: (v) => setState(() => painBefore = v.round()),
                  ),
                  if (painBefore >= 7)
                    Text(
                      intensityOf(e.id) == Intensity.strong
                          ? 'Your pain is high and this is a strengthening exercise. Resting today is a good choice — or pick a gentle exercise from the Session tab. If the pain is severe or getting worse, speak to your physiotherapist or doctor.'
                          : 'Your pain is high. Keep the movement small and gentle, and stop if it increases. If it is severe or getting worse, speak to your physiotherapist or doctor.',
                      style: const TextStyle(color: kBad, height: 1.4),
                    )
                  else if (painBefore >= 4)
                    const Text(
                      'Moderate pain: use a smaller range, move slowly, and stop if the pain rises.',
                      style: TextStyle(color: kWarn, height: 1.4),
                    ),
                ],
              ),
            ),
          ),
          ],
          if (!inRoutine) ...[
          const SizedBox(height: 14),
          Builder(builder: (context) {
            final r = RehabScope.of(context).routine(RoutineKind.warmup, e.area);
            return OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => RoutinePage(routine: r)),
              ),
              icon: const Icon(Icons.wb_sunny_outlined, color: kWarn),
              label: Text('Warm up first · about ${r.minutes} min'),
            );
          }),
          ],
          if (error != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: kBad.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(error!, style: const TextStyle(color: kBad, height: 1.4)),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _start,
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(painBefore >= 7 && !inRoutine ? 'Start anyway' : 'Start camera coaching'),
          ),
          if (inRoutine) ...[
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, 0),
              child: const Text('Skip this exercise'),
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            'Stop immediately if you feel sharp pain, dizziness or numbness. AthleteIQ is a training aid, not medical advice.',
            style: TextStyle(color: kMuted, fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _loading() => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(color: kLime),
        SizedBox(height: 18),
        Text('Starting camera and loading the pose model…'),
        SizedBox(height: 6),
        Text('The first load can take a few seconds.', style: TextStyle(color: kMuted, fontSize: 12)),
      ],
    ),
  );

  // ----------------------------------------------------------------- live

  Widget _live() => ListenableBuilder(
    listenable: engine,
    builder: (context, _) {
      final good = engine.messageGood;
      final accent = good ? kLime : kWarn;
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ValueListenableBuilder<double>(
                  valueListenable: source.aspect,
                  builder: (context, aspect, _) => AspectRatio(
                    aspectRatio: aspect,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          source.preview(),
                          ValueListenableBuilder<Pose?>(
                            valueListenable: latest,
                            builder: (_, pose, _) => CustomPaint(
                              painter: _SkeletonPainter(
                                pose,
                                engine.bodyVisible,
                                engine.activeIssues.isEmpty ? kLime : kWarn,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 12,
                            left: 12,
                            right: 12,
                            child: Row(
                              children: [
                                _Hud('SET', '${engine.currentSet}/${engine.sets}'),
                                const SizedBox(width: 8),
                                _RepRing(
                                  label: engine.holdTarget > 0 ? 'HOLDS' : 'REPS',
                                  done: engine.repInSet,
                                  total: engine.reps,
                                  flash: flash,
                                ),
                                if (engine.holdTarget > 0) ...[
                                  const SizedBox(width: 8),
                                  _Hud('HOLD', '${engine.holdElapsed.floor()}/${engine.holdTarget}s'),
                                ],
                                const Spacer(),
                                if (engine.angle != null)
                                  _Hud('ANGLE', '${engine.angle!.round()}°'),
                              ],
                            ),
                          ),
                          Positioned(
                            right: 12,
                            top: 70,
                            bottom: 90,
                            child: _ProgressBar(engine.progress.clamp(0, 1).toDouble(), accent),
                          ),
                          Positioned(
                            left: 12,
                            right: 12,
                            bottom: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: .72),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: accent, width: 1.5),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    good ? Icons.check_circle : Icons.warning_amber_rounded,
                                    color: accent,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      engine.message,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (engine.stage == CoachStage.resting) _rest(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                IconButton.filledTonal(
                  tooltip: voice ? 'Mute voice' : 'Voice coaching',
                  onPressed: () {
                    setState(() => voice = !voice);
                    if (!voice) stopSpeaking();
                  },
                  icon: Icon(voice ? Icons.volume_up : Icons.volume_off),
                ),
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  tooltip: 'How to do this exercise',
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: kCard,
                    builder: (_) => SafeArea(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(22),
                        child: _HowTo(widget.exercise),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.help_outline),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: kBad),
                    onPressed: () => _finish(pain: true),
                    icon: const Icon(Icons.healing_outlined),
                    label: const Text('Pain — stop'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => _finish(),
                    child: const Text('Finish'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );

  Widget _rest() => Container(
    color: Colors.black.withValues(alpha: .8),
    alignment: Alignment.center,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Rest', style: TextStyle(color: kMuted, letterSpacing: 2)),
        Text('$restLeft', style: const TextStyle(fontSize: 72, fontWeight: FontWeight.w800, color: kLime)),
        Text('Set ${engine.currentSet + 1} is next', style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 14),
        FilledButton(onPressed: _nextSet, child: const Text('Skip rest')),
      ],
    ),
  );

  // -------------------------------------------------------------- summary

  Widget _summary() {
    final score = engine.averageScore;
    final color = score >= 80 ? kLime : (score >= 60 ? kWarn : kBad);
    final tip = engine.mostCommonIssue;
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Column(
              children: [
                Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: color, width: 8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    engine.totalReps == 0 ? '–' : '$score',
                    style: TextStyle(fontSize: 46, fontWeight: FontWeight.w800, color: color),
                  ),
                ),
                const SizedBox(height: 10),
                const Text('Form score', style: TextStyle(color: kMuted)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _Stat(widget.exercise.holdSeconds > 0 ? 'Holds' : 'Reps', '${engine.totalReps}'),
              const SizedBox(width: 10),
              _Stat('Sets', '${engine.currentSet}'),
              const SizedBox(width: 10),
              _Stat('Time', '$mins:$secs'),
            ],
          ),
          if (stoppedForPain) ...[
            const SizedBox(height: 14),
            _Note(Icons.healing_outlined, kWarn,
                'You stopped because of pain. Rest, and if it continues or worsens please speak to your physiotherapist or doctor.'),
          ],
          if (!inRoutine && painAfter >= painBefore + 2 && painAfter >= 4) ...[
            const SizedBox(height: 14),
            _Note(Icons.trending_up, kBad,
                'Your pain went up from $painBefore to $painAfter during this session. Tomorrow\'s plan will be lighter. If it keeps rising or lasts, please speak to your physiotherapist or doctor.'),
          ],
          if (tip.isNotEmpty) ...[
            const SizedBox(height: 14),
            _Note(Icons.tips_and_updates_outlined, kBlue, 'Focus next time: $tip'),
          ],
          if (engine.incompleteReps > 0) ...[
            const SizedBox(height: 10),
            _Note(Icons.straighten, kBlue,
                '${engine.incompleteReps} rep${engine.incompleteReps == 1 ? '' : 's'} did not reach the full range and were not counted.'),
          ],
          if (engine.totalReps > 0) ...[
            const SizedBox(height: 18),
            const Text('Rep by rep', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final r in engine.results)
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: (r.score >= 80 ? kLime : (r.score >= 60 ? kWarn : kBad)).withValues(alpha: .18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('${r.score}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
          ],
          if (engine.worstRep case final clip?) ...[
            const SizedBox(height: 18),
            Text(clip.score >= 100 ? 'Replay: your cleanest rep (rep ${clip.rep})' : 'Replay: your weakest rep (rep ${clip.rep}, score ${clip.score})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 4),
            if (clip.notes.isNotEmpty) Text(clip.notes.join(' · '), style: const TextStyle(color: kWarn, fontSize: 13)),
            const SizedBox(height: 8),
            ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: ReplayView(clip: clip)),
          ],
          const SizedBox(height: 18),
          if (!inRoutine) ...[
            Text('Pain now: $painAfter / 10', style: const TextStyle(fontWeight: FontWeight.w600)),
            Slider(
              value: painAfter.toDouble(),
              min: 0,
              max: 10,
              divisions: 10,
              label: '$painAfter',
              onChanged: (v) => setState(() => painAfter = v.round()),
            ),
          ],
          const SizedBox(height: 10),
          if (engine.totalReps > 0 && !inRoutine)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OutlinedButton.icon(
                onPressed: () => shareToThreads(
                  context,
                  title: 'Finished ${widget.exercise.name}: ${engine.totalReps} ${widget.exercise.holdSeconds > 0 ? 'holds' : 'reps'}, form $score',
                  body: '${engine.currentSet} set${engine.currentSet == 1 ? '' : 's'} in $mins:$secs.${tip.isEmpty ? '' : ' Working on: $tip'}',
                ),
                icon: const Icon(Icons.forum_outlined, color: kBlue),
                label: const Text('Share to Threads'),
              ),
            ),
          if (!stoppedForPain && !inRoutine)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OutlinedButton.icon(
                onPressed: () {
                  if (engine.totalReps > 0) _save();
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => RoutinePage(routine: RehabScope.of(context).routine(RoutineKind.cooldown, widget.exercise.area)),
                    ),
                  );
                },
                icon: const Icon(Icons.spa_outlined, color: kBlue),
                label: Text('Save & cool down · about ${RehabScope.of(context).routine(RoutineKind.cooldown, widget.exercise.area).minutes} min'),
              ),
            ),
          FilledButton(
            onPressed: () {
              if (engine.totalReps > 0 || stoppedForPain) _save();
              Navigator.pop(context, inRoutine ? engine.totalReps : null);
            },
            child: Text(inRoutine ? 'Next' : (engine.totalReps > 0 || stoppedForPain ? 'Save session' : 'Close')),
          ),
        ],
      ),
    );
  }
}

class _SkeletonPainter extends CustomPainter {
  final Pose? pose;
  final bool tracked;
  final Color color;
  _SkeletonPainter(this.pose, this.tracked, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final p = pose;
    if (p == null) return;
    // The preview is mirrored, so mirror the overlay too.
    Offset at(Lm l) => Offset((1 - l.x) * size.width, l.y * size.height);
    final line = Paint()
      ..color = color.withValues(alpha: tracked ? .95 : .4)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final (a, b) in skeleton) {
      if (p[a].v < .5 || p[b].v < .5) continue;
      canvas.drawLine(at(p[a]), at(p[b]), line);
    }
    final dot = Paint()..color = Colors.white;
    for (final i in const [11, 12, 13, 14, 15, 16, 23, 24, 25, 26, 27, 28]) {
      if (p[i].v < .5) continue;
      canvas.drawCircle(at(p[i]), 5.5, dot);
      canvas.drawCircle(at(p[i]), 5.5, Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(_SkeletonPainter old) => true;
}

/// Rep counter drawn as a ring that fills per rep and flashes on each count.
class _RepRing extends StatelessWidget {
  final String label;
  final int done, total;
  final Color? flash;
  const _RepRing({required this.label, required this.done, required this.total, this.flash});
  @override
  Widget build(BuildContext context) {
    final color = flash ?? kLime;
    return AnimatedScale(
      scale: flash == null ? 1 : 1.18,
      duration: const Duration(milliseconds: 180),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .6), shape: BoxShape.circle),
        child: SizedBox(
          width: 64,
          height: 64,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: total == 0 ? 0 : (done / total).clamp(0, 1).toDouble(),
                  strokeWidth: 6,
                  color: color,
                  backgroundColor: kLine,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('$done/$total', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                  Text(label, style: const TextStyle(color: kMuted, fontSize: 8, letterSpacing: 1.2)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  final String label, value;
  const _Hud(this.label, this.value);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: .6),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: kMuted, fontSize: 9, letterSpacing: 1.4)),
        Text(value, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
      ],
    ),
  );
}

class _ProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  const _ProgressBar(this.value, this.color);
  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: .5),
      borderRadius: BorderRadius.circular(8),
    ),
    alignment: Alignment.bottomCenter,
    child: FractionallySizedBox(
      heightFactor: value.clamp(0.02, 1),
      child: Container(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8))),
    ),
  );
}

/// What the exercise is, how to do it, and what the coach will check.
class _HowTo extends StatelessWidget {
  final Exercise e;
  const _HowTo(this.e);
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(e.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text(e.summary, style: const TextStyle(color: kMuted, height: 1.45)),
      const SizedBox(height: 14),
      ExerciseDemo(e.id),
      const SizedBox(height: 16),
      const Text('How to do it', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
      const SizedBox(height: 6),
      for (var i = 0; i < e.steps.length; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: kLime,
                child: Text('${i + 1}', style: const TextStyle(color: kBg, fontSize: 12, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(e.steps[i], style: const TextStyle(height: 1.45))),
            ],
          ),
        ),
      const SizedBox(height: 12),
      const Text('The coach will watch for', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
      const SizedBox(height: 6),
      for (final r in e.rules)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.check_circle_outline, size: 17, color: kBlue),
              const SizedBox(width: 10),
              Expanded(child: Text(r.cue, style: const TextStyle(height: 1.4))),
            ],
          ),
        ),
    ],
  );
}

class _Tip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Tip(this.icon, this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: kBlue),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
      ],
    ),
  );
}

class _Stepper extends StatelessWidget {
  final String label;
  final int value, min, max;
  final ValueChanged<int> onChanged;
  const _Stepper(this.label, this.value, this.min, this.max, this.onChanged);
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(label, style: const TextStyle(color: kMuted)),
      const SizedBox(width: 8),
      IconButton(
        onPressed: value > min ? () => onChanged(value - 1) : null,
        icon: const Icon(Icons.remove_circle_outline),
      ),
      Text('$value', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      IconButton(
        onPressed: value < max ? () => onChanged(value + 1) : null,
        icon: const Icon(Icons.add_circle_outline),
      ),
    ],
  );
}

class _Stat extends StatelessWidget {
  final String label, value;
  const _Stat(this.label, this.value);
  @override
  Widget build(BuildContext context) => Expanded(
    child: Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            Text(label, style: const TextStyle(color: kMuted, fontSize: 12)),
          ],
        ),
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const _Note(this.icon, this.color, this.text);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
      ],
    ),
  );
}
