import 'package:flutter/foundation.dart';

import 'exercises.dart';
import 'pose.dart';
import 'replay.dart';

enum CoachStage { positioning, active, resting, done }

/// Short audio/haptic cues the UI can play.
enum CoachSound { goodRep, flawedRep, fault, setDone, done }

class RepResult {
  final int number, set;
  final int score; // 0..100
  final List<String> issues; // rule ids
  final double seconds;
  const RepResult(this.number, this.set, this.score, this.issues, this.seconds);
}

/// Turns a stream of detected poses into rep counts and form feedback for one
/// exercise. Pure Dart: no camera or UI dependencies, so it is unit-testable.
class CoachEngine extends ChangeNotifier {
  final Exercise exercise;
  final int sets, reps;

  /// Called with short spoken cues (rate-limited).
  final void Function(String text)? onSpeak;

  /// Called for rep-counted, fault and set/session-complete moments.
  final void Function(CoachSound sound)? onSound;

  CoachEngine(this.exercise, {int? sets, int? reps, this.onSpeak, this.onSound})
    : sets = sets ?? exercise.sets,
      reps = reps ?? exercise.reps;

  static const _readyFrames = 8; // consecutive good frames to start
  static const _ruleFrames = 5; // consecutive bad frames to flag a rule
  static const _startThreshold = 0.2;
  static const _endThreshold = 0.12;
  static const _fullRange = 0.85;

  CoachStage stage = CoachStage.positioning;
  int currentSet = 1, repInSet = 0, totalReps = 0;
  double progress = 0;
  double? angle;
  String message = 'Get into position';
  bool messageGood = true;
  bool bodyVisible = false;
  Joints? joints;
  final results = <RepResult>[];
  final issueCounts = <String, int>{};
  final Set<String> activeIssues = {};
  int incompleteReps = 0;

  /// The lowest-scoring rep (first one if all tie), kept as a stick-figure clip.
  ReplayClip? worstRep;
  final _frames = <List<int>>[];
  int _tick = 0;
  double _aspect = 4 / 3;

  /// Seconds the current hold has lasted (timed-hold exercises only).
  double holdElapsed = 0;
  int get holdTarget => exercise.holdSeconds;

  int _goodFrames = 0;
  double? _ema;
  bool _repActive = false;
  double _maxProg = 0;
  DateTime? _repStart;
  final Set<String> _repIssues = {};
  final _ruleStreak = <String, int>{};
  DateTime? _lastSpoke;
  DateTime? _holdStart;
  double _baseSum = 0;
  int _baseN = 0;
  bool _awaitRelease = false;
  DateTime? _outSince;

  /// A hold only breaks after being out of position this long, so one noisy
  /// frame (common with hands and fingers) does not reset the timer.
  static const _holdGrace = Duration(milliseconds: 1200);

  int get averageScore => results.isEmpty
      ? 0
      : (results.fold<int>(0, (s, r) => s + r.score) / results.length).round();

  String cueFor(String ruleId) => exercise.rules
      .firstWhere(
        (r) => r.id == ruleId,
        orElse: () => FormRule(ruleId, ruleId, (_, _) => false),
      )
      .cue;

  void _say(String text, {bool good = true, bool speak = true, DateTime? at}) {
    message = text;
    messageGood = good;
    if (!speak || onSpeak == null) return;
    final now = at ?? DateTime.now();
    if (_lastSpoke == null ||
        now.difference(_lastSpoke!) > const Duration(seconds: 3)) {
      _lastSpoke = now;
      onSpeak!(text);
    }
  }

  void onPose(Pose? pose, {DateTime? at}) {
    if (stage == CoachStage.done || stage == CoachStage.resting) return;
    final now = at ?? DateTime.now();

    // Pick the side of the body that the camera sees best, once.
    if (pose != null && joints == null) {
      if (exercise.bothSides) {
        joints = const Joints(0);
      } else {
        final l = pose.meanVisibility(exercise.required(const Joints(0)));
        final r = pose.meanVisibility(exercise.required(const Joints(1)));
        joints = Joints(l >= r ? 0 : 1);
      }
    }
    final j = joints;
    final ok = pose != null && j != null && pose.visible(exercise.required(j));
    bodyVisible = ok;

    if (!ok) {
      _goodFrames = 0;
      if (stage == CoachStage.positioning) {
        _say(
          'Step back so I can see your ${exercise.bodyHint}.',
          good: false,
          speak: false,
          at: now,
        );
      } else {
        _say('I lost you — move back into view.', good: false, at: now);
      }
      notifyListeners();
      return;
    }

    var reading = exercise.measure(pose, j);
    if (exercise.relative) {
      if (stage == CoachStage.positioning) {
        _baseSum += reading;
        _baseN++;
      }
      reading -= _baseN == 0 ? reading : _baseSum / _baseN;
    }
    angle = reading;
    final raw = exercise.progress(angle!);
    _ema = _ema == null ? raw : _ema! * 0.55 + raw * 0.45;
    progress = _ema!;

    if (stage == CoachStage.positioning &&
        exercise.ready != null &&
        !exercise.ready!(pose, j)) {
      _goodFrames = 0;
      _say(exercise.readyCue, good: false, at: now);
      notifyListeners();
      return;
    }

    if (stage == CoachStage.positioning) {
      if (++_goodFrames >= _readyFrames) {
        stage = CoachStage.active;
        _say('You are in position — start when ready.', at: now);
      } else {
        _say('Hold still…', speak: false, at: now);
      }
      notifyListeners();
      return;
    }

    _checkRules(pose, j, now);
    _record(pose);

    if (exercise.holdSeconds > 0) {
      _holdStep(now);
    } else {
      if (!_repActive && progress > _startThreshold) {
        _repActive = true;
        _repStart = now;
        _maxProg = progress;
        _repIssues.clear();
        _repIssues.addAll(activeIssues);
      } else if (_repActive) {
        if (progress > _maxProg) _maxProg = progress;
        if (progress < _endThreshold) _finishRep(now);
      }
      if (_repActive && activeIssues.isEmpty && messageGood) {
        message = progress >= _fullRange
            ? 'Great depth — now return slowly.'
            : 'Good — keep going.';
      }
    }
    notifyListeners();
  }

  void _record(Pose pose) {
    if (++_tick % 2 != 0) return;
    _aspect = pose.h == 0 ? _aspect : pose.w / pose.h;
    _frames.add(ReplayClip.encode(pose));
    if (!_repActive && _frames.length > 5) _frames.removeAt(0);
    if (_frames.length > 90) _frames.removeAt(0);
  }

  void _holdStep(DateTime now) {
    if (_awaitRelease) {
      if (progress < _endThreshold) _awaitRelease = false;
      return;
    }
    if (!_repActive) {
      if (progress > _startThreshold) {
        _repActive = true;
        _repStart = now;
        _repIssues.clear();
        _repIssues.addAll(activeIssues);
        _holdStart = null;
        holdElapsed = 0;
      }
      return;
    }
    final inPosition = _holdStart != null ? progress >= 0.6 : progress >= _fullRange;
    if (inPosition) {
      _outSince = null;
      _holdStart ??= now;
      holdElapsed = now.difference(_holdStart!).inMilliseconds / 1000;
      if (holdElapsed >= exercise.holdSeconds) {
        final secs = holdElapsed;
        holdElapsed = 0;
        _holdStart = null;
        _repActive = false;
        _awaitRelease = true;
        _countRep(now, {..._repIssues}, secs);
        return;
      }
      if (activeIssues.isEmpty) {
        final left = (exercise.holdSeconds - holdElapsed).ceil();
        message = 'Hold steady… ${left}s';
        messageGood = true;
      }
    } else if (_holdStart != null) {
      _outSince ??= now;
      // Keep the clock running through brief dropouts.
      holdElapsed = now.difference(_holdStart!).inMilliseconds / 1000;
      if (now.difference(_outSince!) > _holdGrace) {
        _holdStart = null;
        _outSince = null;
        holdElapsed = 0;
        _say('Hold broken — get back into position.', good: false, at: now);
      }
    } else if (progress < _endThreshold) {
      _repActive = false;
    }
  }

  void _checkRules(Pose pose, Joints j, DateTime now) {
    for (final rule in exercise.rules) {
      if (rule.violated(pose, j)) {
        final n = (_ruleStreak[rule.id] ?? 0) + 1;
        _ruleStreak[rule.id] = n;
        if (n == _ruleFrames) {
          activeIssues.add(rule.id);
          if (_repActive) _repIssues.add(rule.id);
          _say(rule.cue, good: false, at: now);
          onSound?.call(CoachSound.fault);
        }
      } else {
        _ruleStreak[rule.id] = 0;
        if (activeIssues.remove(rule.id) && activeIssues.isEmpty) {
          message = 'Better — keep it controlled.';
          messageGood = true;
        }
      }
    }
    if (_repActive) _repIssues.addAll(activeIssues);
  }

  void _finishRep(DateTime now) {
    final seconds = _repStart == null
        ? 0.0
        : now.difference(_repStart!).inMilliseconds / 1000;
    final reached = _maxProg >= _fullRange;
    final issues = {..._repIssues};
    _repActive = false;

    if (!reached) {
      if (_maxProg > 0.4) {
        incompleteReps++;
        _say('Go a little further — aim for the full range.', good: false, at: now);
      }
      return;
    }
    if (seconds < 1.2) {
      issues.add('tempo');
      _say('Slow down — control the movement.', good: false, at: now);
    }
    _countRep(now, issues, seconds);
  }

  void _countRep(DateTime now, Set<String> issues, double seconds) {
    for (final id in issues) {
      issueCounts[id] = (issueCounts[id] ?? 0) + 1;
    }
    final score = (100 - issues.length * 20).clamp(40, 100);
    repInSet++;
    totalReps++;
    results.add(RepResult(totalReps, currentSet, score, issues.toList(), seconds));
    if (_frames.length >= 6 && (worstRep == null || score < worstRep!.score)) {
      worstRep = ReplayClip(
        rep: totalReps,
        score: score,
        notes: [for (final id in issues) id == 'tempo' ? 'Moving too fast' : cueFor(id)],
        aspect: _aspect,
        frames: List.of(_frames),
      );
    }
    _frames.clear();
    onSound?.call(issues.isEmpty ? CoachSound.goodRep : CoachSound.flawedRep);

    if (issues.isEmpty) {
      _say('$repInSet — good rep!', at: now);
    } else if (!issues.contains('tempo')) {
      _say('$repInSet counted. ${cueFor(issues.first)}', good: false, at: now);
    }

    if (repInSet >= reps) {
      if (currentSet >= sets) {
        stage = CoachStage.done;
        _say('Session complete. Well done!', at: now);
        onSound?.call(CoachSound.done);
      } else {
        stage = CoachStage.resting;
        _say('Set $currentSet complete. Rest and breathe.', at: now);
        onSound?.call(CoachSound.setDone);
      }
    }
  }

  /// Called by the UI when the rest countdown ends or is skipped.
  void startNextSet() {
    if (stage != CoachStage.resting) return;
    currentSet++;
    repInSet = 0;
    _repActive = false;
    _ema = null;
    progress = 0;
    activeIssues.clear();
    _ruleStreak.clear();
    stage = CoachStage.active;
    _say('Set $currentSet — begin when ready.');
    notifyListeners();
  }

  /// End the session early (for example when the user reports pain).
  void finishEarly() {
    stage = CoachStage.done;
    notifyListeners();
  }

  String get mostCommonIssue {
    if (issueCounts.isEmpty) return '';
    final top = issueCounts.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return top.key == 'tempo'
        ? 'Moving too fast — slow, controlled reps protect the joint.'
        : cueFor(top.key);
  }
}
