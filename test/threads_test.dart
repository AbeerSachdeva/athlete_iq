import 'package:athlete_iq/rehab/exercises.dart';
import 'package:athlete_iq/rehab/storage.dart';
import 'package:athlete_iq/rehab/store.dart';
import 'package:athlete_iq/rehab/threads.dart';
import 'package:athlete_iq/rehab/threads_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ThreadsStore', () {
    test('seeds every sport once, then persists changes', () async {
      final disk = MemoryRehabStorage();
      final s = ThreadsStore(disk);
      await s.ensureLoaded();
      expect(s.all, isNotEmpty);
      for (final sp in sports) {
        expect(s.countFor(sp.name), greaterThan(0), reason: sp.name);
      }
      final t = s.create(sport: 'Tennis', title: 'Serve toss help', body: 'Inconsistent toss', author: 'Sam')!;
      expect(s.reply(t.id, 'Try a lower toss', 'Sam'), isTrue);
      s.toggleLike(t.id);

      final again = ThreadsStore(disk);
      await again.ensureLoaded();
      final back = again.byId(t.id)!;
      expect(back.title, 'Serve toss help');
      expect(back.replies.single.text, 'Try a lower toss');
      expect(back.likes, 1);
      expect(back.likedByMe, isTrue);
      expect(again.all.length, s.all.length);
    });

    test('rejects tiny titles and empty replies, filters and sorts', () async {
      final s = ThreadsStore(MemoryRehabStorage());
      await s.ensureLoaded();
      final before = s.all.length;
      expect(s.create(sport: 'Running', title: 'hi', body: '', author: 'x'), isNull);
      expect(s.all.length, before);
      final t = s.create(sport: 'Running', title: 'Marathon pacing', body: '', author: '')!;
      expect(t.author, 'Athlete');
      expect(s.reply(t.id, '   ', 'x'), isFalse);

      final running = s.visible(sport: 'Running');
      expect(running.every((e) => e.sport == 'Running'), isTrue);
      expect(running.first.id, t.id); // newest first
      expect(s.visible(query: 'marathon').map((e) => e.id), contains(t.id));
      expect(s.visible(query: 'zzzz-no-match'), isEmpty);
      final pop = s.visible(sort: ThreadSort.popular);
      for (var i = 1; i < pop.length; i++) {
        expect(pop[i - 1].likes + pop[i - 1].replies.length >= pop[i].likes + pop[i].replies.length, isTrue);
      }
    });

    test('only own threads can be deleted; others can be hidden', () async {
      final s = ThreadsStore(MemoryRehabStorage());
      await s.ensureLoaded();
      final other = s.all.firstWhere((t) => !t.mine);
      s.delete(other.id);
      expect(s.byId(other.id), isNotNull);
      s.report(other.id);
      expect(s.visible().any((t) => t.id == other.id), isFalse);
      final mine = s.create(sport: 'General', title: 'My own thread', body: '', author: 'a')!;
      s.report(mine.id);
      expect(s.visible().any((t) => t.id == mine.id), isTrue);
      s.delete(mine.id);
      expect(s.byId(mine.id), isNull);
    });
  });

  testWidgets('threads page: filter by sport, post a thread, reply', (tester) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = RehabStore(storage: MemoryRehabStorage())..completeOnboarding('Sam', BodyArea.knee, 2);
    await tester.pumpWidget(RehabScope(store: store, child: const MaterialApp(home: ThreadsPage())));
    await tester.pump();
    await tester.pump();

    expect(find.text('Threads'), findsOneWidget);
    expect(find.text('Shin splints every time I increase mileage'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Football'));
    await tester.pump();
    expect(find.text('Hamstring tightness after matches'), findsOneWidget);
    expect(find.text('Shin splints every time I increase mileage'), findsNothing);

    await tester.tap(find.text('New thread'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Best boots for hard pitches?');
    await tester.pump();
    await tester.tap(find.text('Post thread'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Best boots for hard pitches?'), findsOneWidget);
    expect(find.text('0 replies'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Try soft-ground studs');
    await tester.pump();
    await tester.tap(find.byTooltip('Send reply'));
    await tester.pump();
    expect(find.text('1 reply'), findsOneWidget);
    expect(find.text('Try soft-ground studs'), findsOneWidget);
    expect(store.threads.all.first.author, 'Sam');
  });

  testWidgets('sharing a session opens a pre-filled thread that can be posted', (tester) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = RehabStore(storage: MemoryRehabStorage())..completeOnboarding('Sam', BodyArea.knee, 2);
    await tester.pumpWidget(RehabScope(
      store: store,
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) => TextButton(
              onPressed: () => shareToThreads(c, title: 'Finished Mini squat: 10 reps, form 92', body: '2 sets in 03:10.'),
              child: const Text('share'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('share'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Finished Mini squat: 10 reps, form 92'), findsOneWidget);
    await tester.tap(find.text('Post thread'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final t = store.threads.all.first;
    expect(t.sport, 'Rehab & recovery');
    expect(t.title, contains('Mini squat'));
    expect(t.author, 'Sam');
    expect(find.text('Shared to Threads'), findsOneWidget);
  });
}
