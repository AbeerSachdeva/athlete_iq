import 'package:athlete_iq/rehab/demo.dart';
import 'package:athlete_iq/rehab/exercises.dart';
import 'package:athlete_iq/rehab/pain.dart';
import 'package:athlete_iq/rehab/programs.dart';
import 'package:athlete_iq/rehab/rehab_app.dart';
import 'package:athlete_iq/rehab/routine_page.dart';
import 'package:athlete_iq/rehab/storage.dart';
import 'package:athlete_iq/rehab/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('every body area has a sensible warm-up and cool-down', () {
    for (final a in BodyArea.values) {
      for (final k in RoutineKind.values) {
        final r = routineFor(k, a);
        expect(r.items.length, r.ids.length, reason: '${r.id} has unknown ids');
        expect(r.items, isNotEmpty);
        expect(r.minutes, inInclusiveRange(1, 8), reason: r.id);
        expect(routineById(r.id)?.id, r.id);
      }
    }
  });

  test('all guided exercises have instructions and a caution', () {
    for (final g in guidedExercises) {
      expect(g.steps.length, greaterThanOrEqualTo(3), reason: g.id);
      expect(g.caution, isNotEmpty, reason: g.id);
      expect(g.holdSeconds, greaterThan(0), reason: g.id);
    }
  });

  test('every exercise, guided or coached, has an illustration', () {
    for (final e in exercises) {
      expect(demos.containsKey(e.id), isTrue, reason: e.id);
    }
    for (final g in guidedExercises) {
      expect(demos.containsKey(g.id), isTrue, reason: g.id);
    }
  });

  test('every programme item points at a real exercise', () {
    for (final p in programs) {
      for (final st in p.stages) {
        for (final r in st.items) {
          expect(
            exerciseById(r.id) != null || guidedById(r.id) != null,
            isTrue,
            reason: '${p.id} references unknown ${r.id}',
          );
        }
      }
    }
  });

  test('exercise ids are unique and ranges are sensible', () {
    final ids = {
      ...exercises.map((e) => e.id),
      ...guidedExercises.map((g) => g.id),
    };
    expect(ids.length, exercises.length + guidedExercises.length);
    for (final e in exercises) {
      expect(e.startAngle, isNot(e.targetAngle), reason: e.id);
      expect(e.rules, isNotEmpty, reason: e.id);
    }
  });

  test('every body area has something to do', () {
    for (final a in BodyArea.values) {
      final any =
          exercises.any((e) => e.area == a) ||
          guidedExercises.any((g) => g.area == a);
      expect(any, isTrue, reason: a.label);
    }
  });

  testWidgets('onboarding builds a plan and opens the app', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const RehabApp());
    await tester.pumpAndSettle();
    expect(find.text('Build my plan'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Sam');
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.text('Build my plan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sam'), findsWidgets);
    expect(find.text('Rehab'), findsWidgets);
    expect(find.text('Threads'), findsOneWidget);
    // The Rehab page points at the first thing to do: warm-up (pain was just entered).
    await tester.tap(find.text('Rehab').first);
    await tester.pumpAndSettle();
    expect(find.text("Today's session"), findsWidgets);
    expect(find.text('Check-in'), findsOneWidget);
    expect(find.text('Cool-down'), findsWidgets);
    expect(find.text('Start warm-up'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Session')));
    await tester.pumpAndSettle();
    expect(find.text('Check in'), findsOneWidget);
    expect(find.text('Warm up'), findsOneWidget);
    expect(find.text('Cool down'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Exercises')));
    await tester.pumpAndSettle();
    expect(find.text('Recovery programmes'), findsOneWidget);
  });

  testWidgets(
    'a warm-up routine shows instructions and can be stepped through',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(900, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = RehabStore();
      final routine = routineFor(RoutineKind.warmup, BodyArea.knee);
      await tester.pumpWidget(
        RehabScope(
          store: store,
          child: MaterialApp(home: RoutinePage(routine: routine)),
        ),
      );
      expect(find.text('Warm-up · Knee'), findsOneWidget);
      expect(find.text('Gentle knee bends'), findsOneWidget);
      await tester.tap(find.text('Gentle knee bends'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Bend both knees a short way'),
        findsOneWidget,
      );
      await tester.tap(find.text('Start warm-up'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      for (var i = 0; i < routine.items.length; i++) {
        expect(find.text('How to do it'), findsOneWidget);
      expect(find.text('Start with camera'), findsOneWidget);
      expect(find.text('Timer only (no camera)'), findsOneWidget);
        await tester.ensureVisible(find.text('Skip this exercise'));
        await tester.tap(find.text('Skip this exercise'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
      }
      expect(find.textContaining('Warmed up'), findsOneWidget);
    },
  );

  group('plan adapts to pain', () {
    RehabStore elbow(int pain) {
      final s = RehabStore();
      s.completeOnboarding('Sam', BodyArea.elbow, pain);
      return s;
    }

    List<String> ids(RehabStore s) => s.todayPlan.map((r) => r.id).toList();

    test('elbow at pain 2 and pain 8 are very different', () {
      final low = elbow(2), high = elbow(8);
      expect(ids(low), contains('elbow_curl'));
      expect(ids(high), isNot(contains('elbow_curl')));
      expect(ids(low), isNot(equals(ids(high))));
    });

    test('high pain: gentle only, one short set, ends with relaxed breathing', () {
      final plan = elbow(8).todayPlan;
      for (final r in plan) {
        expect(intensityOf(r.id), Intensity.gentle, reason: r.id);
        expect(r.sets, 1);
        expect(r.reps, lessThanOrEqualTo(6));
      }
      expect(plan.last.id, 'g_breathing');
      expect(plan.map((r) => r.id), contains('g_elbow_rom'));
    });

    test('moderate pain: no strengthening, lighter volume than the full plan', () {
      final mid = elbow(5), low = elbow(1);
      expect(ids(mid), isNot(contains('elbow_curl')));
      expect(mid.todayPlan.fold<int>(0, (a, r) => a + r.sets * r.reps),
          lessThan(low.todayPlan.fold<int>(0, (a, r) => a + r.sets * r.reps)));
    });

    test('moderate pain swaps a strengthening exercise when nothing lighter is planned', () {
      final plan = adaptPlan([const Rx('mini_squat', 3, 10)], BodyArea.knee, PainBand.medium);
      expect(plan.map((r) => r.id), isNot(contains('mini_squat')));
      expect(plan, isNotEmpty);
      expect(plan.every((r) => intensityOf(r.id) != Intensity.strong), isTrue);
    });

    test('pain checked in during a session changes tomorrow, and bands are right', () {
      final s = elbow(1);
      expect(s.painBand, PainBand.low);
      s.setPain(5);
      expect(s.painBand, PainBand.medium);
      s.setPain(9);
      expect(s.painBand, PainBand.high);
      expect(bandFor(3), PainBand.low);
      expect(bandFor(4), PainBand.medium);
      expect(bandFor(7), PainBand.high);
    });

    test('high pain warm-up and cool-down keep only gentle movements', () {
      for (final a in BodyArea.values) {
        for (final k in RoutineKind.values) {
          final r = routineFor(k, a, gentleOnly: true);
          expect(r.items, isNotEmpty);
          for (final g in r.items) {
            expect(intensityOf(g.id), Intensity.gentle, reason: '${r.id} ${g.id}');
          }
        }
      }
    });

    test('every body area has a gentle option for high-pain days', () {
      for (final a in BodyArea.values) {
        final any = guidedExercises.any((g) => g.area == a && intensityOf(g.id) == Intensity.gentle) ||
            exercises.any((e) => e.area == a && intensityOf(e.id) == Intensity.gentle);
        expect(any, isTrue, reason: a.label);
      }
    });
  });

  group('saved choices', () {
    test('survive a restart: no sign-up again, plan and history kept', () async {
      final disk = MemoryRehabStorage();
      final a = RehabStore(storage: disk)..completeOnboarding('Sam', BodyArea.elbow, 3);
      a.addSession(SessionRecord(exerciseId: 'elbow_curl', at: DateTime.now(), reps: 8, sets: 1, score: 90, seconds: 60));
      a.togglePlan('elbow_curl');
      await Future<void>.delayed(Duration.zero);

      final b = RehabStore(storage: disk);
      await b.load();
      expect(b.onboarded, isTrue);
      expect(b.name, 'Sam');
      expect(b.area, BodyArea.elbow);
      expect(b.painLevel, 3);
      expect(b.sessions.length, 1);
      expect(b.plan, a.plan);
    });

    test('editing setup keeps history; plan only rebuilds when the area changes', () {
      final s = RehabStore(storage: MemoryRehabStorage())..completeOnboarding('Sam', BodyArea.elbow, 3);
      s.addSession(SessionRecord(exerciseId: 'elbow_curl', at: DateTime.now(), reps: 8, sets: 1, score: 90, seconds: 60));
      s.togglePlan('elbow_curl'); // user customised the plan
      final custom = [...s.plan];
      s.updateSetup(name: 'Samir', area: BodyArea.elbow, pain: 6);
      expect(s.name, 'Samir');
      expect(s.painLevel, 6);
      expect(s.plan, custom, reason: 'same area keeps the customised plan');
      expect(s.sessions.length, 1);
      s.updateSetup(name: 'Samir', area: BodyArea.knee, pain: 6);
      expect(s.area, BodyArea.knee);
      expect(s.plan, isNot(custom));
      expect(s.sessions.length, 1);
    });
  });

  testWidgets('home shows a few main buttons; rehab opens its tools; setup is in Settings', (tester) async {
    tester.view.physicalSize = const Size(900, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = RehabStore(storage: MemoryRehabStorage())..completeOnboarding('Sam', BodyArea.knee, 2);
    await tester.pumpWidget(RehabScope(store: store, child: MaterialApp(home: const Shell())));
    await tester.pump();

    for (final t in ['Rehab', 'Threads', 'Challenges', 'Progress', 'Badges', 'Settings', 'Weekly goal']) {
      expect(find.text(t), findsWidgets, reason: t);
    }
    // The detailed rehab tools are not crowding Home.
    for (final t in ['Camera exercises', 'Warm-up', 'Cool-down', 'Programmes', 'Pain check-in']) {
      expect(find.text(t), findsNothing, reason: t);
    }

    await tester.tap(find.text('Rehab').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    for (final t in ["Today's session", 'Camera exercises', 'Warm-up', 'Cool-down', 'Programmes', 'Pain check-in']) {
      expect(find.text(t), findsWidgets, reason: t);
    }
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Settings')));
    await tester.pump();
    await tester.tap(find.textContaining('Edit my setup'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Save changes'), findsOneWidget);
    expect(find.text('Sam'), findsOneWidget); // pre-filled, not asked from scratch
    await tester.enterText(find.byType(TextField), 'Samir');
    await tester.tap(find.text('Save changes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(store.name, 'Samir');
  });
}
