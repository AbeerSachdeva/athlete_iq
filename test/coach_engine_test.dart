import 'dart:math' as math;

import 'package:athlete_iq/rehab/coach_engine.dart';
import 'package:athlete_iq/rehab/exercises.dart';
import 'package:athlete_iq/rehab/pose.dart';
import 'package:athlete_iq/rehab/programs.dart';
import 'package:athlete_iq/rehab/tracked.dart';
import 'package:flutter_test/flutter_test.dart';

/// Builds a side-on standing pose (left side visible) with a given knee angle
/// and trunk lean in degrees.
Pose squatPose(double kneeDeg, {double lean = 0}) {
  final pts = List<Lm>.filled(33, const Lm(0.5, 0.5, 0.0));
  const ankle = Lm(0.5, 0.9, 1);
  const knee = Lm(0.5, 0.65, 1);
  final t = kneeDeg * math.pi / 180;
  final hip = Lm(knee.x + 0.25 * math.sin(t), knee.y + 0.25 * math.cos(t), 1);
  final l = lean * math.pi / 180;
  final shoulder = Lm(hip.x + 0.3 * math.sin(l), hip.y - 0.3 * math.cos(l), 1);
  pts[Idx.lAnkle] = ankle;
  pts[Idx.lKnee] = knee;
  pts[Idx.lHip] = hip;
  pts[Idx.lShoulder] = shoulder;
  return Pose(pts);
}

void main() {
  trackedTests();
  lyingGateTests();
  wristTests();
  final squat = exerciseById('mini_squat')!;

  /// Feeds one down-and-up squat cycle taking [seconds].
  DateTime run(
    CoachEngine e,
    DateTime t, {
    double bottom = 105,
    double seconds = 3,
    double lean = 0,
  }) {
    const fps = 30;
    final n = (seconds * fps).round();
    for (var i = 0; i <= n; i++) {
      final phase = math.sin(math.pi * i / n); // 0 → 1 → 0
      final angle = 170 - (170 - bottom) * phase;
      e.onPose(squatPose(angle, lean: lean), at: t);
      t = t.add(Duration(milliseconds: 1000 ~/ fps));
    }
    // The person keeps standing for a moment after the rep.
    for (var i = 0; i < 4; i++) {
      e.onPose(squatPose(170, lean: lean), at: t);
      t = t.add(Duration(milliseconds: 1000 ~/ fps));
    }
    return t;
  }

  DateTime ready(CoachEngine e, DateTime t) {
    for (var i = 0; i < 12; i++) {
      e.onPose(squatPose(170), at: t);
      t = t.add(const Duration(milliseconds: 50));
    }
    return t;
  }

  test('angle maths: right angle and straight line', () {
    final p = squatPose(90);
    expect(p.angle(Idx.lHip, Idx.lKnee, Idx.lAnkle), closeTo(90, 0.5));
    expect(squatPose(180).angle(Idx.lHip, Idx.lKnee, Idx.lAnkle), closeTo(180, 0.5));
  });

  test('waits for body to be visible before counting', () {
    final e = CoachEngine(squat);
    e.onPose(null);
    expect(e.stage, CoachStage.positioning);
    expect(e.bodyVisible, isFalse);
    ready(e, DateTime(2026));
    expect(e.stage, CoachStage.active);
  });

  test('counts full-range, well-formed reps with a perfect score', () {
    final e = CoachEngine(squat, sets: 1, reps: 3);
    var t = ready(e, DateTime(2026));
    for (var i = 0; i < 2; i++) {
      t = run(e, t);
    }
    expect(e.totalReps, 2);
    expect(e.stage, CoachStage.active);
    t = run(e, t);
    expect(e.totalReps, 3);
    expect(e.stage, CoachStage.done);
    expect(e.averageScore, 100);
  });

  test('does not count shallow reps and says so', () {
    final e = CoachEngine(squat, sets: 1, reps: 5);
    var t = ready(e, DateTime(2026));
    t = run(e, t, bottom: 130); // ~67% of range
    expect(e.totalReps, 0);
    expect(e.incompleteReps, 1);
    expect(e.message, contains('further'));
  });

  test('flags leaning forward and lowers the score', () {
    final e = CoachEngine(squat, sets: 1, reps: 5);
    var t = ready(e, DateTime(2026));
    t = run(e, t, lean: 70);
    expect(e.totalReps, 1);
    expect(e.results.single.issues, contains('lean'));
    expect(e.results.single.score, lessThan(100));
    expect(e.mostCommonIssue, contains('chest'));
  });

  test('flags reps that are too fast', () {
    final e = CoachEngine(squat, sets: 1, reps: 5);
    var t = ready(e, DateTime(2026));
    t = run(e, t, seconds: 1.0);
    expect(e.results.single.issues, contains('tempo'));
  });

  test('rests between sets and continues', () {
    final e = CoachEngine(squat, sets: 2, reps: 1);
    var t = ready(e, DateTime(2026));
    t = run(e, t);
    expect(e.stage, CoachStage.resting);
    e.startNextSet();
    expect(e.stage, CoachStage.active);
    expect(e.currentSet, 2);
    t = run(e, t);
    expect(e.stage, CoachStage.done);
    expect(e.totalReps, 2);
  });

  group('timed holds', () {
    Pose plankPose(double deg) {
      final pts = List<Lm>.filled(33, const Lm(0.5, 0.5, 0.0));
      final a = deg * math.pi / 180;
      const hip = Lm(0.5, 0.8, 1);
      pts[Idx.lHip] = hip;
      pts[Idx.lAnkle] = const Lm(0.9, 0.8, 1);
      pts[Idx.lShoulder] = Lm(0.5 + 0.4 * math.cos(a), 0.8 + 0.4 * math.sin(a), 1);
      return Pose(pts);
    }

    DateTime hold(CoachEngine e, DateTime t, double deg, double seconds) {
      for (var i = 0; i < seconds * 10; i++) {
        e.onPose(plankPose(deg), at: t);
        t = t.add(const Duration(milliseconds: 100));
      }
      return t;
    }

    final plank = exerciseById('plank')!;

    test('counts a hold only after the full time', () {
      final e = CoachEngine(plank, sets: 1, reps: 2);
      var t = hold(e, DateTime(2026), 178, 1); // get into position
      t = hold(e, t, 178, 10);
      expect(e.totalReps, 0);
      expect(e.holdElapsed, greaterThan(5));
      t = hold(e, t, 178, 12);
      expect(e.totalReps, 1);
    });

    test('a broken hold does not count and restarts the timer', () {
      final e = CoachEngine(plank, sets: 1, reps: 2);
      var t = hold(e, DateTime(2026), 178, 1);
      t = hold(e, t, 178, 15);
      t = hold(e, t, 125, 2); // hips drop and stay down
      expect(e.totalReps, 0);
      expect(e.holdElapsed, 0);
      expect(e.message, contains('Hold broken'));
    });

    test('a brief tracking dropout does not break the hold', () {
      final e = CoachEngine(plank, sets: 1, reps: 2);
      var t = hold(e, DateTime(2026), 178, 1);
      t = hold(e, t, 178, 10);
      t = hold(e, t, 125, 0.5); // half a second of noisy frames
      expect(e.holdElapsed, greaterThan(9));
      t = hold(e, t, 178, 11);
      expect(e.totalReps, 1);
    });

    test('must release before the next hold counts', () {
      final e = CoachEngine(plank, sets: 1, reps: 3);
      var t = hold(e, DateTime(2026), 178, 1);
      t = hold(e, t, 178, 22);
      expect(e.totalReps, 1);
      t = hold(e, t, 178, 30); // still holding, no relax
      expect(e.totalReps, 1);
      t = hold(e, t, 120, 1); // relax
      t = hold(e, t, 178, 22);
      expect(e.totalReps, 2);
    });
  });
}

// ---------------------------------------------------------------------------
// Camera tracking for the guided exercises (warm-ups, stretches, mobility).

Pose frontStanding({double shrug = 0, double tilt = 0}) {
  final pts = List<Lm>.filled(33, const Lm(0.5, 0.5, 1.0));
  void set(int i, double x, double y) => pts[i] = Lm(x, y, 1);
  set(Idx.nose, .5, .13);
  set(Idx.lEar, .46, .15 + tilt);
  set(Idx.rEar, .54, .15 - tilt);
  set(Idx.lShoulder, .4, .25 - shrug);
  set(Idx.rShoulder, .6, .25 - shrug);
  set(Idx.lElbow, .36, .4);
  set(Idx.rElbow, .64, .4);
  set(Idx.lWrist, .34, .55);
  set(Idx.rWrist, .66, .55);
  set(Idx.lIndex, .34, .59);
  set(Idx.rIndex, .66, .59);
  set(Idx.lHip, .44, .55);
  set(Idx.rHip, .56, .55);
  set(Idx.lKnee, .44, .75);
  set(Idx.rKnee, .56, .75);
  set(Idx.lAnkle, .44, .95);
  set(Idx.rAnkle, .56, .95);
  set(Idx.lHeel, .44, .97);
  set(Idx.rHeel, .56, .97);
  set(Idx.lFoot, .46, .98);
  set(Idx.rFoot, .58, .98);
  return Pose(pts, w: 640, h: 480);
}

void trackedTests() {
  group('guided exercises are camera-tracked', () {
    test('every guided exercise has a camera-tracked twin', () {
      for (final g in guidedExercises) {
        final t = trackedFor(g.id);
        expect(t, isNotNull, reason: '${g.id} has no tracking');
        expect(t!.rules, isNotEmpty, reason: g.id);
        expect(t.startAngle, isNot(t.targetAngle), reason: g.id);
        expect(t.steps, g.steps);
      }
    });

    test('measures and form rules never crash or return NaN', () {
      final poses = [frontStanding(), frontStanding(shrug: .04, tilt: .03)];
      for (final g in guidedExercises) {
        final t = trackedFor(g.id)!;
        for (final p in poses) {
          for (final side in [0, 1]) {
            final j = Joints(side);
            final m = t.measure(p, j);
            expect(m.isFinite, isTrue, reason: '${g.id} measure=$m');
            expect(t.progress(m).isFinite, isTrue, reason: g.id);
            for (final r in t.rules) {
              r.violated(p, j); // must not throw
            }
          }
        }
      }
    });

    test('shoulder rolls adapt to the person: baseline, then counts shrugs', () {
      final t = trackedFor('w_shoulder_rolls')!;
      final e = CoachEngine(t, sets: 1, reps: 3);
      var at = DateTime(2026);
      void feed(double shrug, int n) {
        for (var i = 0; i < n; i++) {
          e.onPose(frontStanding(shrug: shrug), at: at);
          at = at.add(const Duration(milliseconds: 50));
        }
      }
      feed(0, 12); // gets into position, learns neutral
      expect(e.stage, CoachStage.active);
      for (var i = 0; i < 3; i++) {
        feed(.04, 12); // shoulders up
        feed(0, 12); // back down
      }
      expect(e.totalReps, 3);
    });

    test('neck stretch counts a 20 s hold only when the head stays tilted', () {
      final t = trackedFor('c_neck_stretch')!;
      final e = CoachEngine(t, sets: 1, reps: 1);
      var at = DateTime(2026);
      for (var i = 0; i < 12; i++) {
        e.onPose(frontStanding(tilt: .04), at: at);
        at = at.add(const Duration(milliseconds: 100));
      }
      expect(e.stage, CoachStage.active);
      for (var i = 0; i < 100; i++) {
        e.onPose(frontStanding(tilt: .04), at: at);
        at = at.add(const Duration(milliseconds: 100));
      }
      expect(e.totalReps, 0);
      for (var i = 0; i < 120; i++) {
        e.onPose(frontStanding(tilt: .04), at: at);
        at = at.add(const Duration(milliseconds: 100));
      }
      expect(e.totalReps, 1);
    });
  });
}

void lyingGateTests() {
  Pose lyingPose(double tiltDeg) {
    final pts = List<Lm>.filled(33, const Lm(0.5, 0.5, 0.0));
    final a = tiltDeg * math.pi / 180;
    const hip = Lm(.6, .8, 1);
    pts[Idx.lHip] = hip;
    pts[Idx.lKnee] = const Lm(.75, .7, 1);
    pts[Idx.lAnkle] = const Lm(.85, .8, 1);
    pts[Idx.lShoulder] = Lm(.6 - .4 * math.sin(a), .8 - .4 * math.cos(a), 1);
    return Pose(pts, w: 640, h: 480);
  }

  test('breathing will not start until you are lying down', () {
    final e = CoachEngine(trackedFor('g_breathing')!, sets: 1, reps: 2);
    var t = DateTime(2026);
    for (var i = 0; i < 30; i++) {
      e.onPose(lyingPose(5), at: t); // sitting upright
      t = t.add(const Duration(milliseconds: 50));
    }
    expect(e.stage, CoachStage.positioning);
    expect(e.message, contains('Lie down'));
    for (var i = 0; i < 12; i++) {
      e.onPose(lyingPose(88), at: t); // lying flat
      t = t.add(const Duration(milliseconds: 50));
    }
    expect(e.stage, CoachStage.active);
  });
}

void wristTests() {
  // Arm straight out to the right, palm up; fingers bent down by [bend] degrees.
  Pose arm(double bend, {double handVis = 1}) {
    final pts = List<Lm>.filled(33, const Lm(0.5, 0.5, 0.0));
    pts[Idx.lShoulder] = const Lm(.2, .4, 1);
    pts[Idx.lElbow] = const Lm(.4, .4, 1);
    pts[Idx.lWrist] = const Lm(.6, .4, 1);
    pts[Idx.lHip] = const Lm(.2, .8, 1);
    final r = bend * math.pi / 180;
    final hand = Lm(.6 + .08 * math.cos(r), .4 + .08 * math.sin(r) * 640 / 480, handVis);
    for (final i in [17, 19, 21]) {
      pts[i] = hand;
    }
    return Pose(pts, w: 640, h: 480);
  }

  test('wrist stretch reads the bend even when hand points are low confidence', () {
    final t = trackedFor('g_wrist_stretch')!;
    const j = Joints(0);
    expect(t.measure(arm(0, handVis: .35), j), closeTo(180, 1));
    expect(t.measure(arm(40, handVis: .35), j), closeTo(140, 2));
    // Required joints no longer include the flaky fingertip.
    expect(t.required(j).contains(Idx.lIndex), isFalse);
  });

  test('no hand detected reads as straight and the coach says so', () {
    final t = trackedFor('g_wrist_stretch')!;
    const j = Joints(0);
    expect(t.measure(arm(40, handVis: .1), j), 180);
    expect(t.rules.any((r) => r.id == 'hand' && r.violated(arm(40, handVis: .1), j)), isTrue);
  });

  test('wrist flexor stretch counts a hold with the hand bent', () {
    final e = CoachEngine(trackedFor('g_wrist_stretch')!, sets: 1, reps: 1);
    var at = DateTime(2026);
    void feed(double bend, double secs) {
      for (var i = 0; i < secs * 10; i++) {
        e.onPose(arm(bend, handVis: .35), at: at);
        at = at.add(const Duration(milliseconds: 100));
      }
    }
    feed(0, 1.5); // arm out, straight wrist: gets into position
    expect(e.stage, CoachStage.active);
    feed(45, 22); // stretch for 22 s
    expect(e.totalReps, 1);
  });
}
