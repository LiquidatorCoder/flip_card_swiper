import 'dart:ui' as ui;

import 'package:flip_card_swiper/flip_card_swiper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final Finder _swiper = find.byType(FlipCardSwiper<int>);

void main() {
  late List<int> changes;
  late FlipCardSwiperController controller;

  setUp(() {
    changes = <int>[];
    controller = FlipCardSwiperController();
  });

  Widget card(BuildContext context, int index, int visibleIndex) => SizedBox(
    width: 300,
    height: 200,
    child: ColoredBox(color: Colors.white, child: Text('card $index')),
  );

  Widget swiper({
    List<int> data = const <int>[0, 1, 2, 3, 4],
    Widget Function(BuildContext, int, int)? builder,
    bool swipeBack = false,
    bool gestures = true,
    bool keepTop = false,
    int initialIndex = 0,
  }) => FlipCardSwiper<int>(
    controller: controller,
    cardData: data,
    initialIndex: initialIndex,
    enableSwipeBack: swipeBack,
    enableGestures: gestures,
    keepTopCardOnDataChange: keepTop,
    onCardChange: changes.add,
    cardBuilder: builder ?? card,
  );

  Widget app(Widget child) => MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );

  double topY(WidgetTester tester, int index) => tester.getCenter(find.text('card $index')).dy;

  /// Drags slowly enough that the release has no fling speed.
  Future<TestGesture> dragBy(WidgetTester tester, double dy, {int steps = 10, TestGesture? gesture}) async {
    final TestGesture g = gesture ?? await tester.startGesture(tester.getCenter(_swiper));
    for (int i = 1; i <= steps; i++) {
      await g.moveBy(Offset(0, dy / steps));
      await tester.pump(const Duration(milliseconds: 16));
    }
    return g;
  }

  group('interrupted gestures', () {
    testWidgets('pulling down on a card that is springing back does not leave it half flipped', (tester) async {
      await tester.pumpWidget(app(swiper()));
      final double rest = topY(tester, 0);

      await (await dragBy(tester, -55)).up();
      await tester.pump(const Duration(milliseconds: 30));
      expect(controller.isAnimating, isTrue);

      final TestGesture g = await tester.startGesture(tester.getCenter(_swiper));
      await dragBy(tester, 150, gesture: g);
      await g.up();
      await tester.pumpAndSettle();

      expect(changes, isEmpty);
      expect(controller.isAnimating, isFalse);
      expect(topY(tester, 0), moreOrLessEquals(rest, epsilon: 0.01));
    });

    testWidgets('a swipe that starts while the stack rebounds from a pull is not lost', (tester) async {
      await tester.pumpWidget(app(swiper()));
      await (await dragBy(tester, 120)).up();
      await tester.pump(const Duration(milliseconds: 50));
      expect(controller.isAnimating, isTrue);

      await (await dragBy(tester, -200)).up();
      await tester.pumpAndSettle();
      expect(changes, <int>[1]);
    });

    testWidgets('new data during a drag does not pull the new stack away', (tester) async {
      await tester.pumpWidget(app(swiper()));
      final double rest = topY(tester, 0);
      final TestGesture g = await dragBy(tester, -60);

      await tester.pumpWidget(app(swiper(data: const <int>[7, 8, 9])));
      await dragBy(tester, -10, gesture: g);
      expect(topY(tester, 0), moreOrLessEquals(rest, epsilon: 0.01));
      await g.up();
      await tester.pumpAndSettle();
      expect(changes, isEmpty);

      await (await dragBy(tester, -200)).up();
      await tester.pumpAndSettle();
      expect(changes, <int>[1]);
    });

    testWidgets('a downward fling cancels a flip that is past the threshold', (tester) async {
      await tester.pumpWidget(app(swiper()));
      final TestGesture g = await tester.startGesture(tester.getCenter(_swiper));
      Duration time = Duration.zero;
      Future<void> move(double dy) async {
        time += const Duration(milliseconds: 10);
        await g.moveBy(Offset(0, dy), timeStamp: time);
        await tester.pump(const Duration(milliseconds: 10));
      }

      for (int i = 0; i < 9; i++) {
        await move(-10);
      }
      time += const Duration(milliseconds: 100); // A pause, so only the way down counts as a fling.
      for (int i = 0; i < 4; i++) {
        await move(12);
      }
      await g.up(timeStamp: time);
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
    });

    testWidgets('disabling gestures during a drag returns the card', (tester) async {
      await tester.pumpWidget(app(swiper()));
      final double rest = topY(tester, 0);
      final TestGesture g = await dragBy(tester, -60);
      await tester.pumpWidget(app(swiper(gestures: false)));
      await tester.pumpAndSettle();
      await g.up();
      expect(topY(tester, 0), moreOrLessEquals(rest, epsilon: 0.01));
      expect(controller.flipToNext(), isTrue);
      await tester.pumpAndSettle();
      expect(changes, <int>[1]);
    });

    testWidgets('disabling gestures during a drag never finishes the flip inside the build', (tester) async {
      late StateSetter setOuter;
      bool gestures = true;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: StatefulBuilder(
              builder: (context, setState) {
                setOuter = setState;
                return FlipCardSwiper<int>(
                  cardData: const <int>[0, 1, 2, 3],
                  enableGestures: gestures,
                  onCardChange: (index) => setOuter(() => changes.add(index)),
                  cardBuilder: card,
                );
              },
            ),
          ),
        ),
      );
      final TestGesture g = await dragBy(tester, -90); // past the threshold
      setOuter(() => gestures = false);
      await tester.pumpAndSettle();
      await g.up();
      expect(tester.takeException(), isNull);
      expect(changes, isEmpty);
    });

    testWidgets('a cancelled drag never passes the midpoint on its way back', (tester) async {
      await tester.pumpWidget(
        app(
          FlipCardSwiper<int>(
            cardData: const <int>[0, 1, 2, 3],
            thresholdValue: 1,
            onCardChange: changes.add,
            cardBuilder: card,
          ),
        ),
      );
      final TestGesture g = await tester.startGesture(tester.getCenter(_swiper));
      for (int i = 1; i <= 16; i++) {
        await g.moveBy(const Offset(0, -6.7), timeStamp: Duration(milliseconds: 10 * i)); // 670 px/s, up to 107 px
        await tester.pump(const Duration(milliseconds: 10));
      }
      expect(changes, isEmpty);
      await g.up(timeStamp: const Duration(milliseconds: 160));
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
    });

    testWidgets('one jump of the finger past the end still animates the second half', (tester) async {
      await tester.pumpWidget(app(swiper()));
      await tester.drag(_swiper, const Offset(0, -400));
      await tester.pump();
      expect(changes, <int>[1]);
      expect(controller.isAnimating, isTrue);
      await tester.pumpAndSettle();
    });
  });

  testWidgets('drags are measured in the space of the card, so a scaled stack tracks the finger', (tester) async {
    await tester.pumpWidget(app(Transform.scale(scale: 0.5, child: swiper())));
    // 50 px on screen is 100 px for the card, minus slop: past the 0.3 threshold.
    await (await dragBy(tester, -60)).up();
    await tester.pumpAndSettle();
    expect(changes, <int>[1]);
  });

  group('swipe back', () {
    testWidgets('swiping down brings the previous card back', (tester) async {
      await tester.pumpWidget(app(swiper(swipeBack: true)));
      await (await dragBy(tester, -200)).up();
      await tester.pumpAndSettle();
      await (await dragBy(tester, 200)).up();
      await tester.pumpAndSettle();
      expect(changes, <int>[1, 0]);
    });

    testWidgets('a small pull springs back, and the finger can change its mind', (tester) async {
      await tester.pumpWidget(app(swiper(swipeBack: true)));
      final double rest = topY(tester, 0);
      await (await dragBy(tester, 50)).up();
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
      expect(topY(tester, 0), moreOrLessEquals(rest, epsilon: 0.01));

      final TestGesture g = await dragBy(tester, 60);
      await dragBy(tester, -220, gesture: g);
      await g.up();
      await tester.pumpAndSettle();
      expect(changes, <int>[1]);
    });

    testWidgets('works with two cards', (tester) async {
      await tester.pumpWidget(app(swiper(swipeBack: true, data: const <int>[0, 1])));
      await (await dragBy(tester, 200)).up();
      await tester.pumpAndSettle();
      await (await dragBy(tester, 200)).up();
      await tester.pumpAndSettle();
      expect(changes, <int>[1, 0]);
    });
  });

  group('inside other widgets', () {
    for (final (String name, List<int> data, bool gestures) in <(String, List<int>, bool)>[
      ('a single card', const <int>[0], true),
      ('enableGestures: false', const <int>[0, 1, 2], false),
    ]) {
      testWidgets('$name leaves vertical drags to the surrounding list', (tester) async {
        final ScrollController scroll = ScrollController();
        addTearDown(scroll.dispose);
        await tester.pumpWidget(
          MaterialApp(
            home: ListView(
              controller: scroll,
              children: <Widget>[
                swiper(data: data, gestures: gestures),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        );
        await tester.drag(_swiper, const Offset(0, -100));
        await tester.pumpAndSettle();
        expect(scroll.offset, greaterThan(50));
        expect(changes, isEmpty);
      });
    }

    testWidgets('only the top card can be tapped or focused', (tester) async {
      final List<int> taps = <int>[];
      await tester.pumpWidget(
        app(
          swiper(
            builder: (context, index, visibleIndex) => SizedBox(
              width: 300,
              height: 200,
              child: TextButton(onPressed: () => taps.add(index), child: Text('card $index')),
            ),
          ),
        ),
      );

      for (int i = 0; i < 6; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
      }
      expect(taps.toSet(), <int>{0});

      // Arrow keys still work, and keep working, while a button in the card has focus.
      Focus.of(tester.element(find.text('card 0'))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(changes, <int>[1, 2, 1]);
    });

    testWidgets('a text field in a card keeps focus and its arrow keys', (tester) async {
      await tester.pumpWidget(
        app(
          swiper(
            builder: (context, index, visibleIndex) => Material(
              child: SizedBox(width: 300, height: 200, child: TextField(key: ValueKey<int>(index))),
            ),
          ),
        ),
      );
      final Finder field = find.byKey(const ValueKey<int>(0));
      await tester.tap(field);
      await tester.pump();
      final EditableText editable = tester.widget(find.descendant(of: field, matching: find.byType(EditableText)));
      expect(editable.focusNode.hasPrimaryFocus, isTrue);

      final TestGesture g = await tester.startGesture(tester.getCenter(field));
      await tester.pump();
      expect(editable.focusNode.hasPrimaryFocus, isTrue, reason: 'touching the card must not close the keyboard');
      await g.up();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
    });
  });

  group('data', () {
    testWidgets('initialIndex picks the first card, clamped to the data', (tester) async {
      await tester.pumpWidget(app(swiper(initialIndex: 3)));
      expect(controller.currentIndex, 3);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app(swiper(initialIndex: 99)));
      expect(controller.currentIndex, 4);
    });

    testWidgets('editing an item inside the same list instance keeps the position', (tester) async {
      final List<int> data = <int>[0, 1, 2, 3];
      await tester.pumpWidget(app(swiper(data: data)));
      controller.flipToNext();
      await tester.pumpAndSettle();
      data[1] = 100;
      await tester.pumpWidget(app(swiper(data: data)));
      expect(controller.currentIndex, 1);
      // A later change to another list is still compared with the edited items.
      await tester.pumpWidget(app(swiper(data: List<int>.of(data))));
      expect(controller.currentIndex, 1);
      await tester.pumpWidget(app(swiper(data: const <int>[0, 1, 2, 3])));
      expect(controller.currentIndex, 0);
    });

    testWidgets('keepTopCardOnDataChange keeps the State of a card whose index changes', (tester) async {
      Widget build(List<int> data) => app(
        swiper(
          keepTop: true,
          data: data,
          builder: (context, index, visibleIndex) => Material(
            child: SizedBox(width: 300, height: 200, child: TextField(key: ValueKey<int>(data[index]))),
          ),
        ),
      );
      await tester.pumpWidget(build(const <int>[1, 2, 3]));
      await tester.enterText(find.byKey(const ValueKey<int>(1)), 'hello');
      await tester.pumpWidget(build(const <int>[0, 1, 2, 3]));
      expect(controller.currentIndex, 1);
      expect(find.text('hello'), findsOneWidget);
      await tester.pumpWidget(build(const <int>[1, 2, 3]));
      expect(controller.currentIndex, 0);
      expect(find.text('hello'), findsOneWidget);
    });

    testWidgets('keepTopCardOnDataChange: appending mid-flip lets the flip finish', (tester) async {
      await tester.pumpWidget(app(swiper(data: const <int>[0, 1, 2], keepTop: true)));
      controller.flipToNext();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(changes, <int>[1]);

      await tester.pumpWidget(app(swiper(data: const <int>[0, 1, 2, 3, 4], keepTop: true)));
      expect(controller.isAnimating, isTrue);
      await tester.pumpAndSettle();
      expect(controller.currentIndex, 1);
      for (int i = 0; i < 3; i++) {
        controller.flipToNext();
        await tester.pumpAndSettle();
      }
      expect(changes, <int>[1, 2, 3, 4]);
    });

    testWidgets('keepTopCardOnDataChange follows the item, and restarts when it is gone', (tester) async {
      await tester.pumpWidget(app(swiper(keepTop: true, initialIndex: 2)));
      await tester.pumpWidget(app(swiper(keepTop: true, data: const <int>[2, 3, 4])));
      expect(controller.currentIndex, 0);
      await tester.pumpWidget(app(swiper(keepTop: true, data: const <int>[9, 9, 9, 2])));
      expect(controller.currentIndex, 3);
      await tester.pumpWidget(app(swiper(keepTop: true, data: const <int>[9, 9, 9, 5])));
      expect(controller.currentIndex, 3, reason: 'same length: the item was edited');
      await tester.pumpWidget(app(swiper(keepTop: true, data: const <int>[1, 2])));
      expect(controller.currentIndex, 0);
      await tester.pumpWidget(app(swiper(keepTop: true, data: const <int>[])));
      expect(controller.currentIndex, isNull);
      await tester.pumpWidget(app(swiper(keepTop: true)));
      expect(controller.currentIndex, 0);
      expect(tester.takeException(), isNull);
    });
  });

  // Compares pixels rather than poses, so it also covers shading, edges and paint order.
  for (final int count in <int>[2, 3, 5]) {
    testWidgets('the last frame of a flip matches the stack at rest ($count cards)', (tester) async {
      final GlobalKey boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: app(
            swiper(
              data: List<int>.generate(count, (i) => i),
              builder: (context, index, visibleIndex) => Container(
                width: 300,
                height: 200,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[Colors.primaries[index * 3], Colors.black],
                  ),
                  boxShadow: const <BoxShadow>[BoxShadow(blurRadius: 12, offset: Offset(0, 8))],
                ),
              ),
            ),
          ),
        ),
      );

      Future<ByteData> pixels() async {
        final RenderRepaintBoundary box = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        return (await tester.runAsync(() async {
          final ui.Image image = await box.toImage();
          final ByteData? data = await image.toByteData();
          image.dispose();
          return data;
        }))!;
      }

      controller.flipToNext();
      await tester.pump();
      await tester.pump(const Duration(microseconds: 599500));
      expect(controller.isAnimating, isTrue);
      final ByteData last = await pixels();
      await tester.pumpAndSettle();
      final ByteData rest = await pixels();

      int different = 0;
      for (int i = 0; i < rest.lengthInBytes; i++) {
        if ((rest.getUint8(i) - last.getUint8(i)).abs() > 24) different++;
      }
      expect(different, lessThan(200), reason: '$different color values change when the flip ends');
      await tester.pump(const Duration(milliseconds: 300));
    });
  }
}
