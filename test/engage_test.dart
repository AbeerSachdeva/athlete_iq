import 'dart:math' as math;

import 'package:athlete_iq/rehab/achievements.dart';
import 'package:athlete_iq/rehab/challenges.dart';
import 'package:athlete_iq/rehab/coach_engine.dart';
import 'package:athlete_iq/rehab/engage_pages.dart';
import 'package:athlete_iq/rehab/exercises.dart';
import 'package:athlete_iq/rehab/pose.dart';
import 'package:athlete_iq/rehab/replay.dart';
import 'package:athlete_iq/rehab/storage.dart';
import 'package:athlete_iq/rehab/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Pose squatPose(double kneeDeg, {double lean = 0}) {
  final pts = List<Lm>.filled(33, const Lm(0.5, 0.5, 0.0));
  const ankle = Lm(0.5, 0.9, 1);
  const knee = Lm(0.5, 0.65, 1);
  final t = kneeDeg * math.pi / 180;
  final hip = Lm(knee.x + 0.25 * math.sin(t), knee.y + 0.25 * math.cos(t), 1);
  final l = lean * math.pi / 180;
  pts[Idx.lAnkle] = ankle;
  pts[Idx.lKnee] = knee;
  pts[Idx.lHip] = hip;
  pts[Idx.lShoulder] = Lm(hip.x + 0.3 * math.sin(l), hip.y - 0.3 * math.cos(l), 1);
  return Pose(pts, w: 640, h: 480);
}

SessionRecord rec(DateTime at, {int reps = 10, int score = 90, int? pb, int? pa, ReplayClip? replay}) =>
    SessionRecord(exerciseId: 'mini_squat', at: at, reps: reps, sets: 2, score: score, seconds: 120, painBefore: pb, painAfter: pa, replay: replay);

void main() {
  group('replay and sounds', () {
    DateTime rep(CoachEngine e, DateTime t, {double lean = 0}) {
      const n = 90;
      for (var i = 0; i <= n; i++) {
        e.onPose(squatPose(170 - 65 * math.sin(math.pi * i / n), lean: lean), at: t);
        t = t.add(const Duration(milliseconds: 33));
      }
      for (var i = 0; i < 4; i++) {
        e.onPose(squatPose(170, lean: lean), at: t);
        t = t.add(const Duration(milliseconds: 33));
      }
      return t;
    }

    test('keeps the weakest rep as a clip and fires rep sounds', () {
      final sounds = <CoachSound>[];
      final e = CoachEngine(exerciseById('mini_squat')!, sets: 1, reps: 3, onSound: sounds.add);
      var t = DateTime(2026, 1, 1);
      for (var i = 0; i < 12; i++) {
        e.onPose(squatPose(170), at: t);
        t = t.add(const Duration(milliseconds: 50));
      }
      t = rep(e, t); // clean
      t = rep(e, t, lean: 70); // leaning: flawed
      t = rep(e, t);
      expect(e.totalReps, 3);
      final clip = e.worstRep!;
      expect(clip.rep, 2);
      expect(clip.score, lessThan(100));
      expect(clip.notes, isNotEmpty);
      expect(clip.frames.length, greaterThan(10));
      expect(clip.frames.first.length, replayPoints.length * 2);
      expect(sounds, contains(CoachSound.goodRep));
      expect(sounds, contains(CoachSound.flawedRep));
      expect(sounds.last, CoachSound.done);

      final back = ReplayClip.fromJson(clip.toJson());
      expect(back.frames.length, clip.frames.length);
      expect(back.rep, 2);
    });
  });

  group('store: goal, badges, pain, challenges', () {
    RehabStore fresh() => RehabStore(storage: MemoryRehabStorage())..completeOnboarding('Sam', BodyArea.knee, 6);

    test('weekly goal counts distinct training days and unlocks badges', () {
      final s = fresh();
      final now = DateTime.now();
      expect(s.activeDaysThisWeek, 0);
      s.updateProfile(weeklyGoal: 1);
      s.addSession(rec(now, reps: 10, score: 100));
      expect(s.activeDaysThisWeek, 1);
      expect(s.badgesEarned.keys, containsAll(['first', 'goal', 'perfect']));
      expect(s.pendingBadges, containsAll(['first', 'goal', 'perfect']));
      s.ackBadges();
      expect(s.pendingBadges, isEmpty);
      s.addSession(rec(now, reps: 95)); // total reps now 105
      expect(s.badgesEarned.containsKey('reps100'), isTrue);
      expect(s.pendingBadges, ['reps100']); // earned once, not repeated
      expect(achievementById('streak3'), isNotNull);
      expect(qualifying(s, now), contains('first'));
    });

    test('weekly goal is clamped and saved with badges and challenges', () async {
      final disk = MemoryRehabStorage();
      final s = RehabStore(storage: disk)..completeOnboarding('Sam', BodyArea.knee, 3);
      s.updateProfile(weeklyGoal: 99, sounds: false);
      expect(s.weeklyGoal, 7);
      s.joinChallenge('c_reps');
      s.addSession(rec(DateTime.now(), reps: 120));
      final again = RehabStore(storage: disk);
      await again.load();
      expect(again.weeklyGoal, 7);
      expect(again.sounds, isFalse);
      expect(again.joinedChallenges, {'c_reps'});
      expect(again.badgesEarned.keys, containsAll(['first', 'challenge']));
      expect(again.pendingBadges, isEmpty); // backfilled silently
    });

    test('pain log builds a trend and an insight', () {
      final s = fresh(); // logs 6
      expect(s.painInsight, isNull);
      for (final p in [5, 4, 3, 2, 2]) {
        s.setPain(p);
      }
      expect(s.painLog.map((e) => e.level), [6, 5, 4, 3, 2, 2]);
      expect(s.painInsight, contains('down'));
      expect(s.badgesEarned.containsKey('pain') || qualifying(s, DateTime.now()).contains('pain'), isTrue);
      s.setPain(8);
      s.setPain(9);
      s.setPain(9);
      expect(s.painInsight, contains('up'));
    });

    test('replay clips are saved for recent sessions only', () async {
      final disk = MemoryRehabStorage();
      final s = RehabStore(storage: disk)..completeOnboarding('Sam', BodyArea.knee, 3);
      final clip = ReplayClip(rep: 1, score: 60, notes: const ['x'], aspect: 1.33, frames: [List.filled(32, 500)]);
      for (var i = 0; i < 15; i++) {
        s.addSession(rec(DateTime.now(), replay: clip));
      }
      final again = RehabStore(storage: disk);
      await again.load();
      expect(again.sessions.length, 15);
      expect(again.sessions.where((e) => e.replay != null).length, 12);
      expect(again.sessions.last.replay!.score, 60);
    });

    test('challenges measure this week and rank you on a stable leaderboard', () {
      final now = DateTime(2026, 5, 14, 12); // a Thursday
      expect(weekStart(now), DateTime(2026, 5, 11));
      final sessions = [
        rec(DateTime(2026, 5, 10), reps: 50), // last week: ignored
        rec(DateTime(2026, 5, 11), reps: 30, score: 95),
        rec(DateTime(2026, 5, 11), reps: 20, score: 80),
        rec(DateTime(2026, 5, 13), reps: 25, score: 92),
      ];
      expect(challengeProgress(challengeById('c_reps')!, sessions, now), 75);
      expect(challengeProgress(challengeById('c_days')!, sessions, now), 2);
      expect(challengeProgress(challengeById('c_form')!, sessions, now), 2);

      final def = challengeById('c_reps')!;
      final a = leaderboard(def, 'Sam', 75, now);
      final b = leaderboard(def, 'Sam', 75, now);
      expect(a.map((e) => '${e.name}${e.value}'), b.map((e) => '${e.name}${e.value}'));
      expect(a.where((e) => e.you), hasLength(1));
      for (var i = 1; i < a.length; i++) {
        expect(a[i - 1].value >= a[i].value, isTrue);
      }
      // A different week gives different sample numbers.
      final next = leaderboard(def, 'Sam', 75, now.add(const Duration(days: 7)));
      expect(next.map((e) => e.value).toList(), isNot(a.map((e) => e.value).toList()));
    });
  });

  testWidgets('goal card, challenges page and badges page render and respond', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = RehabStore(storage: MemoryRehabStorage())..completeOnboarding('Sam', BodyArea.knee, 3);
    s.addSession(rec(DateTime.now(), reps: 40, score: 95));

    await tester.pumpWidget(RehabScope(store: s, child: const MaterialApp(home: Scaffold(body: GoalCard()))));
    expect(find.text('1/4'), findsOneWidget);
    expect(find.text('1 of 4 training days this week'), findsOneWidget);

    await tester.pumpWidget(RehabScope(store: s, child: const MaterialApp(home: ChallengesPage())));
    expect(find.text('Century week'), findsOneWidget);
    expect(find.text('40 / 100 reps'), findsOneWidget);
    await tester.tap(find.text('Join challenge').first);
    await tester.pump();
    expect(find.textContaining('You are #'), findsOneWidget);
    expect(find.textContaining('(you)'), findsOneWidget);

    await tester.pumpWidget(RehabScope(store: s, child: const MaterialApp(home: BadgesPage())));
    expect(find.text('First step'), findsOneWidget);
    expect(find.textContaining('of ${achievements.length} earned'), findsOneWidget);
  });
}
