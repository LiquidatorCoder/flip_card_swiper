import 'package:flip_card_swiper/flip_card_swiper.dart';
import 'package:flip_card_swiper/src/card_layer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const Size _card = Size(300, 200);

Matrix4 _tilted(double tilt) => Matrix4.identity()
  ..setEntry(3, 2, 0.002)
  ..rotateX(tilt);

CardEdgePainter _painter(double tilt, {BorderRadius radius = BorderRadius.zero}) =>
    CardEdgePainter(transform: _tilted(tilt), thickness: 10, color: Colors.black, borderRadius: radius);

/// The painters that draw something in the current frame.
Iterable<CardEdgePainter> _visible(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is CardEdgePainter))
    .map((w) => w.painter! as CardEdgePainter)
    .where((p) => p.thickness > 0 && p.visibleWall(_card) != null);

void main() {
  testWidgets('the edge shows only while the card is tilted', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: FlipCardSwiper<int>(
            cardData: const <int>[0, 1, 2, 3],
            cardEdgeColorBuilder: (index) => Colors.primaries[index],
            // Rounded cards can have an edge too.
            cardBorderRadius: BorderRadius.circular(16),
            cardBuilder: (context, index, visibleIndex) => SizedBox.fromSize(size: _card, child: Text('card $index')),
          ),
        ),
      ),
    );
    expect(_visible(tester), isEmpty);

    final TestGesture g = await tester.startGesture(tester.getCenter(find.byType(FlipCardSwiper<int>)));
    await g.moveBy(const Offset(0, -60));
    await tester.pump();
    expect(_visible(tester).single.color, Colors.primaries[0]);

    await g.up();
    await tester.pumpAndSettle();
    expect(_visible(tester), isEmpty);
  });

  test('an edge-on card is as thick as asked', () {
    final Rect wall = _painter(-1.5707963).visibleWall(_card)!.getBounds();
    // Slightly more than 10 px: this side of the card is nearer than its center.
    expect(wall.height, inInclusiveRange(10, 13));
    expect(wall.center.dy, moreOrLessEquals(_card.height / 2, epsilon: 0.5));
  });

  test('the edge is on the near side, on whichever way the card tilts', () {
    expect(_painter(-0.8).visibleWall(_card)!.getBounds().center.dy, greaterThan(_card.height / 2 + 40));
    expect(_painter(0.8).visibleWall(_card)!.getBounds().center.dy, lessThan(_card.height / 2 - 40));
    expect(_painter(0).visibleWall(_card), isNull);
  });

  test('the edge follows rounded corners instead of poking out of them', () {
    final Rect square = _painter(-0.8).visibleWall(_card)!.getBounds();
    final Path rounded = _painter(-0.8, radius: BorderRadius.circular(40)).visibleWall(_card)!;
    expect(rounded.contains(square.bottomLeft + const Offset(4, -3)), isFalse);
    expect(rounded.contains(square.bottomCenter + const Offset(0, -3)), isTrue);
    // The corner arcs are part of the wall, so it reaches further up than a square one.
    expect(rounded.getBounds().height, greaterThan(square.height));
  });

  test('a card too tall for the perspective draws no edge rather than a huge one', () {
    expect(_painter(-1.5).visibleWall(const Size(300, 1100)), isNull);
  });
}
