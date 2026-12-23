import 'package:example/main.dart';
import 'package:flip_card_swiper/flip_card_swiper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const List<String> _titles = [
  'Basic',
  'Credit Cards',
  'Flash Cards',
  'Travel',
  'Profile Cards',
  'Minimal News',
  'Playground',
];

void main() {
  String counter(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('card-counter'))).data!;

  for (final String title in _titles) {
    for (final Brightness brightness in Brightness.values) {
      testWidgets('$title flips with its buttons on a small phone (${brightness.name})', (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

        await tester.pumpWidget(const MyApp());
        await tester.scrollUntilVisible(find.text(title), 100);
        await tester.ensureVisible(find.text(title));
        await tester.pump();
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
        expect(find.byWidgetPredicate((w) => w is FlipCardSwiper), findsOneWidget);
        expect(counter(tester), startsWith('1 / '));

        await tester.tap(find.byKey(const Key('next-card')));
        await tester.pumpAndSettle();
        expect(counter(tester), startsWith('2 / '));

        await tester.tap(find.byKey(const Key('previous-card')));
        await tester.pumpAndSettle();
        expect(counter(tester), startsWith('1 / '));
      });
    }
  }

  testWidgets('the playground auto-plays until it is closed', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.scrollUntilVisible(find.text('Playground'), 100);
    await tester.tap(find.text('Playground'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Auto-play'), 100, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(find.text('Auto-play'));
    await tester.pump();
    await tester.tap(find.text('Auto-play'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(counter(tester), '2 / 5');

    await tester.pageBack();
    await tester.pumpAndSettle(); // A timer left running would fail the test.
  });
}
