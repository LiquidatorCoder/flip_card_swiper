import 'dart:async';

import 'package:flip_card_swiper/flip_card_swiper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<int> changes;

  Widget swiper(FlipCardSwiperController? controller, {int count = 5}) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: FlipCardSwiper<int>(
            controller: controller,
            cardData: List<int>.generate(count, (i) => i),
            animationDuration: const Duration(milliseconds: 600),
            onCardChange: changes.add,
            cardBuilder: (context, index, visibleIndex) =>
                SizedBox(key: ValueKey<int>(index), width: 300, height: 200, child: Text('card $index')),
          ),
        ),
      ),
    );
  }

  setUp(() => changes = <int>[]);

  testWidgets('flipToNext flips exactly one card', (tester) async {
    final controller = FlipCardSwiperController();
    await tester.pumpWidget(swiper(controller));
    expect(controller.isAttached, isTrue);

    expect(controller.flipToNext(), isTrue);
    await tester.pumpAndSettle();

    expect(changes, <int>[1]);
    expect(controller.isAnimating, isFalse);
  });

  testWidgets('flipToNext does nothing while a pointer is down on the stack', (tester) async {
    final controller = FlipCardSwiperController();
    await tester.pumpWidget(swiper(controller));

    final TestGesture g = await tester.startGesture(tester.getCenter(find.byType(FlipCardSwiper<int>)));
    await tester.pump();
    expect(controller.isUserTouching, isTrue);
    expect(controller.flipToNext(), isFalse);
    await tester.pumpAndSettle();
    expect(changes, isEmpty);

    await g.up();
    await tester.pump();
    expect(controller.isUserTouching, isFalse);
    expect(controller.flipToNext(), isTrue);
    await tester.pumpAndSettle();
    expect(changes, <int>[1]);
  });

  testWidgets('flipToNext does nothing while a flip is running', (tester) async {
    final controller = FlipCardSwiperController();
    await tester.pumpWidget(swiper(controller));

    expect(controller.flipToNext(), isTrue);
    await tester.pump(const Duration(milliseconds: 100));
    expect(controller.isAnimating, isTrue);
    expect(controller.flipToNext(), isFalse);
    await tester.pumpAndSettle();

    expect(changes, <int>[1]);
  });

  testWidgets('flipToNext does nothing with a single card', (tester) async {
    final controller = FlipCardSwiperController();
    await tester.pumpWidget(swiper(controller, count: 1));

    expect(controller.flipToNext(), isFalse);
    await tester.pumpAndSettle();
    expect(changes, isEmpty);
  });

  test('an unattached controller does nothing', () {
    final controller = FlipCardSwiperController();
    expect(controller.isAttached, isFalse);
    expect(controller.isUserTouching, isFalse);
    expect(controller.isAnimating, isFalse);
    expect(controller.currentIndex, isNull);
    expect(controller.flipToNext(), isFalse);
    expect(controller.flipToPrevious(), isFalse);
    expect(controller.jumpTo(0), isFalse);
  });

  testWidgets('the controller detaches when the swiper is disposed', (tester) async {
    final controller = FlipCardSwiperController();
    await tester.pumpWidget(swiper(controller));
    expect(controller.isAttached, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(controller.isAttached, isFalse);
    expect(controller.flipToNext(), isFalse);
  });

  testWidgets('swapping controllers detaches the old one and attaches the new one', (tester) async {
    final first = FlipCardSwiperController();
    final second = FlipCardSwiperController();
    await tester.pumpWidget(swiper(first));

    await tester.pumpWidget(swiper(second));
    expect(first.isAttached, isFalse);
    expect(second.isAttached, isTrue);
    expect(first.flipToNext(), isFalse);
    expect(second.flipToNext(), isTrue);
    await tester.pumpAndSettle();
    expect(changes, <int>[1]);

    await tester.pumpWidget(swiper(null));
    expect(second.isAttached, isFalse);
  });

  testWidgets('a periodic timer auto-plays the stack and skips beats while touched', (tester) async {
    final controller = FlipCardSwiperController();
    await tester.pumpWidget(swiper(controller));
    final Timer timer = Timer.periodic(const Duration(seconds: 2), (_) => controller.flipToNext());

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(changes, <int>[1]);

    final TestGesture g = await tester.startGesture(tester.getCenter(find.byType(FlipCardSwiper<int>)));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(changes, <int>[1]);

    await g.up();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(changes, <int>[1, 2]);
    timer.cancel();
  });

  testWidgets('a swiper replaced by another one with the same controller hands it over', (tester) async {
    final controller = FlipCardSwiperController();
    await tester.pumpWidget(KeyedSubtree(key: const ValueKey<int>(1), child: swiper(controller)));
    await tester.pumpWidget(KeyedSubtree(key: const ValueKey<int>(2), child: swiper(controller)));

    expect(tester.takeException(), isNull);
    expect(controller.isAttached, isTrue);
    expect(controller.flipToNext(), isTrue);
    await tester.pumpAndSettle();
    expect(changes, <int>[1]);
  });

  testWidgets('flipToPrevious brings the last card back, wrapping around', (tester) async {
    final controller = FlipCardSwiperController();
    await tester.pumpWidget(swiper(controller));

    controller.flipToNext();
    await tester.pumpAndSettle();
    expect(controller.flipToPrevious(), isTrue);
    await tester.pumpAndSettle();
    expect(controller.currentIndex, 0);
    controller.flipToPrevious();
    await tester.pumpAndSettle();

    expect(changes, <int>[1, 0, 4]);
    expect(controller.currentIndex, 4);
  });

  testWidgets('jumpTo changes the card at once and stops a running flip', (tester) async {
    final controller = FlipCardSwiperController();
    await tester.pumpWidget(swiper(controller));

    controller.flipToNext();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(controller.jumpTo(3), isTrue);
    expect(controller.isAnimating, isFalse);
    await tester.pump();
    expect(controller.currentIndex, 3);
    expect(changes, <int>[3]);

    expect(controller.jumpTo(3), isTrue);
    expect(controller.jumpTo(5), isFalse);
    expect(controller.jumpTo(-1), isFalse);
    expect(changes, <int>[3]);
  });

  testWidgets('flips work repeatedly with reduced motion', (tester) async {
    final controller = FlipCardSwiperController();
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: FlipCardSwiper<int>(
            controller: controller,
            cardData: const <int>[0, 1, 2],
            onCardChange: changes.add,
            cardBuilder: (context, index, visibleIndex) => SizedBox(width: 300, height: 200, child: Text('$index')),
          ),
        ),
      ),
    );

    expect(controller.flipToNext(), isTrue);
    expect(controller.isAnimating, isFalse);
    expect(controller.flipToNext(), isTrue);
    expect(controller.flipToPrevious(), isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(changes, <int>[1, 2, 1]);
  });

  testWidgets('calling the controller from onCardChange is safe', (tester) async {
    final controller = FlipCardSwiperController();
    await tester.pumpWidget(
      MaterialApp(
        home: FlipCardSwiper<int>(
          controller: controller,
          cardData: const <int>[0, 1, 2, 3],
          onCardChange: (index) {
            changes.add(index);
            if (index == 1) controller.jumpTo(3);
          },
          cardBuilder: (context, index, visibleIndex) => SizedBox(width: 300, height: 200, child: Text('$index')),
        ),
      ),
    );
    controller.flipToNext();
    await tester.pumpAndSettle();
    expect(changes, <int>[1, 3]);
    expect(controller.currentIndex, 3);
    expect(controller.flipToNext(), isTrue);
    await tester.pumpAndSettle();
    expect(changes, <int>[1, 3, 0]);
  });

  testWidgets('a controller returns to the first swiper when a second one goes away', (tester) async {
    final controller = FlipCardSwiperController();
    final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
    Widget deck(int count) => FlipCardSwiper<int>(
      controller: controller,
      cardData: List<int>.generate(count, (i) => i),
      cardBuilder: (context, index, visibleIndex) => const SizedBox(width: 300, height: 200),
    );
    await tester.pumpWidget(MaterialApp(navigatorKey: navigator, home: deck(3)));
    controller.jumpTo(2);
    navigator.currentState!.push<void>(MaterialPageRoute<void>(builder: (_) => deck(5)));
    await tester.pumpAndSettle();
    expect(controller.currentIndex, 0);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(controller.isAttached, isTrue);
    expect(controller.currentIndex, 2);
  });
}
