import 'package:athlete_iq/community.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Phone and desktop layouts support messaging and feed sharing', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final size in [const Size(390, 844), const Size(1440, 1000)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(const CommunityApp());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (size.width < 760) {
        await tester.tap(find.text('The daily grind'));
        await tester.pumpAndSettle();
      }
      await tester.enterText(
        find.byType(TextField).last,
        'Great session today!',
      );
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
      expect(find.text('Great session today!'), findsWidgets);
      expect(tester.takeException(), isNull);
      if (size.width < 760) {
        await tester.tap(find.byTooltip('Back to conversations'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Training feed'));
      } else {
        await tester.tap(find.byTooltip('Training feed'));
      }
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField),
        'Progress over perfection.',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Share').last);
      await tester.pumpAndSettle();
      expect(find.text('Progress over perfection.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
