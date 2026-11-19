import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:athlete_iq/training_camera.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:athlete_iq/main.dart';
import 'package:athlete_iq/onboarding.dart';
import 'package:athlete_iq/training.dart';

void main() {
  testWidgets('Profile supports multiple sports and Other, then sign in', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.ensureVisible(find.text('Create account  →'));
    await tester.tap(find.text('Create account  →'));
    await tester.pumpAndSettle();
    expect(find.text('I’m joining as'), findsNothing);
    expect(find.text('Coach'), findsNothing);
    expect(find.text('Physio'), findsNothing);
    await tester.enterText(find.byType(TextFormField).at(0), 'Alex Rivera');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'alex@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'sample123');
    await tester.ensureVisible(find.text('Basketball'));
    await tester.tap(find.text('Basketball'));
    await tester.tap(find.text('Football'));
    await tester.ensureVisible(find.text('Other'));
    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Volleyball');
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Create account'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileHome), findsOneWidget);
    await tester.tap(find.byTooltip('Your profile'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Volleyball'),
      ),
      findsOneWidget,
    );
    expect(find.text('Alex Rivera'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(OutlinedButton, 'Sign in'));
    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign in'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'alex@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'sample123');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileHome), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('Every supported sport has distinct routines and accurate duration', () {
    expect(
      plans.values
          .map((p) => p.warmup.map((m) => m.name).join('|'))
          .toSet()
          .length,
      5,
    );
    expect(
      plans.values
          .map((p) => p.cooldown.map((m) => m.name).join('|'))
          .toSet()
          .length,
      5,
    );
    for (final plan in plans.values) {
      for (final type in ['Warm-up', 'Cool-down']) {
        expect(
          plan.routine(type).every((m) => m.seconds > 0 && m.cue.isNotEmpty),
          isTrue,
        );
        expect(
          plan.duration(type),
          '${plan.routine(type).fold<int>(0, (n, m) => n + m.seconds) ~/ 60} min',
        );
      }
    }
    expect(normalizeSports(['Swimming', 'swimming, Volleyball, Cycling']), [
      'Swimming',
      'Volleyball',
      'Cycling',
    ]);
    expect(planFor('Volleyball').general, isTrue);
  });
  testWidgets('Profile sports filter dashboard and switch personalized plans', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AthleteHome(
          profile: AthleteProfile(
            name: 'Sam',
            email: 'sam@example.com',
            sports: ['Tennis', 'Swimming', 'Climbing'],
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Tennis'));
    expect(find.text('Basketball'), findsNothing);
    expect(find.text('Football'), findsNothing);
    expect(find.text('Climbing'), findsOneWidget);
    await tester.tap(find.text('Protocols').last);
    await tester.pumpAndSettle();
    expect(find.text('Tennis • session plan'), findsOneWidget);
    expect(find.text('Easy shadow swings'), findsOneWidget);
    await tester.ensureVisible(find.text('Swimming'));
    await tester.tap(find.text('Swimming'));
    await tester.pumpAndSettle();
    expect(find.text('Swimming • session plan'), findsOneWidget);
    expect(find.text('Relaxed stroke rehearsal'), findsOneWidget);
    expect(find.text('Easy shadow swings'), findsNothing);
    await tester.ensureVisible(find.text('SWIMMING WARM-UP'));
    await tester.tap(find.text('SWIMMING WARM-UP'));
    await tester.pumpAndSettle();
    expect(find.text('Easy poolside march'), findsOneWidget);
    expect(find.text('2:00'), findsOneWidget);
    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(find.text('Small arm circles'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Personalized dashboard renders at phone and desktop sizes', (
    tester,
  ) async {
    addTearDown(() => tester.view.resetPhysicalSize());
    addTearDown(() => tester.view.resetDevicePixelRatio());
    tester.view.devicePixelRatio = 1;
    for (final size in [const Size(390, 844), const Size(1440, 900)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        const MaterialApp(
          home: AthleteHome(
            profile: AthleteProfile(
              name: 'Sam',
              email: 'sam@example.com',
              sports: ['Running'],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('Camera requests access only on opt-in and handles denial', (
    tester,
  ) async {
    var calls = 0;
    const channel = MethodChannel('plugins.flutter.io/camera');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls++;
          throw PlatformException(
            code: 'CameraAccessDenied',
            message: 'Permission denied',
          );
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TrainingCamera())),
    );
    expect(calls, 0);
    await tester.tap(find.text('Enable camera'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(
      find.textContaining('Camera permission was denied.'),
      findsOneWidget,
    );
    expect(find.text('Enable camera'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Camera handles missing hardware without blocking workouts', (
    tester,
  ) async {
    const channel = MethodChannel('plugins.flutter.io/camera');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (_) async => <Map<String, dynamic>>[],
        );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TrainingCamera())),
    );
    await tester.tap(find.text('Enable camera'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Camera unavailable.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Energy check-in and visit goal update performance rings', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpWidget(
      MaterialApp(theme: ThemeData.dark(), home: const AthleteHome()),
    );
    await tester.ensureVisible(find.text('Tap to check in'));
    await tester.tap(find.text('Tap to check in'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ActionChip, '4'));
    await tester.pumpAndSettle();
    expect(find.text('4'), findsOneWidget);
    expect(find.text('Self-reported · tap to edit'), findsOneWidget);
    await tester.tap(find.text('Tap to set your goal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2 sessions'));
    await tester.pumpAndSettle();
    expect(find.text('OF 2 SESSIONS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Dashboard opens protocols and switches sport', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AthleteHome()));
    expect(find.text('Train smarter.\nPlay stronger.'), findsOneWidget);
    await tester.tap(find.text('Protocols').last);
    await tester.pumpAndSettle();
    expect(find.text('Basketball • session plan'), findsOneWidget);
    await tester.tap(find.text('Football'));
    await tester.pumpAndSettle();
    expect(find.text('Football • session plan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Venue inspection validates and saves a named venue', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AthleteHome()));
    await tester.tap(find.text('Venue audit').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'School court');
    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.ensureVisible(find.text('Save inspection'));
    await tester.tap(find.text('Save inspection'));
    await tester.pumpAndSettle();
    expect(find.text('School court • 1/6 checked'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
