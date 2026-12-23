import 'dart:math' as math;

import 'package:flip_card_swiper/src/deck_motion.dart';
import 'package:flutter_test/flutter_test.dart';

DeckMotion _motion(int count) => DeckMotion(
  cardCount: count,
  travel: 220,
  liftBoost: 0.1,
  liftPeak: 0.28,
  secondOffsetStart: -15,
  secondOffsetEnd: 0,
  secondScaleStart: 0.95,
  secondScaleEnd: 1,
  thirdOffsetStart: -30,
  thirdOffsetEnd: -15,
  thirdScaleStart: 0.9,
  thirdScaleEnd: 0.95,
);

void _expectSamePose(CardPose a, CardPose b) {
  expect(a.dy, moreOrLessEquals(b.dy, epsilon: 1e-6));
  expect(a.scale, moreOrLessEquals(b.scale, epsilon: 1e-6));
  expect(a.tilt, moreOrLessEquals(b.tilt, epsilon: 1e-6));
}

void main() {
  test('a finished flip looks exactly like the next stack at rest', () {
    for (final int count in <int>[3, 5]) {
      final DeckMotion m = _motion(count);
      _expectSamePose(m.behind(1, 1), m.flipping(0));
      _expectSamePose(m.behind(2, 1), m.behind(1, 0));
      _expectSamePose(m.flipping(1), m.behind(2, 0));
      _expectSamePose(m.incoming(1), m.behind(2, 0));
    }
    final DeckMotion pair = _motion(2);
    _expectSamePose(pair.behind(1, 1), pair.flipping(0));
    _expectSamePose(pair.flipping(1), pair.behind(1, 0));
  });

  test('no card jumps at any point of the flip', () {
    const int steps = 1000;
    for (final int count in <int>[2, 3, 5]) {
      final DeckMotion m = _motion(count);
      for (final CardPose Function(double) pose in <CardPose Function(double)>[
        m.flipping,
        (t) => m.behind(1, t),
        if (count > 2) (t) => m.behind(2, t),
      ]) {
        for (int i = 0; i < steps; i++) {
          final CardPose a = pose(i / steps);
          final CardPose b = pose((i + 1) / steps);
          expect((b.dy - a.dy).abs(), lessThan(1.0), reason: '$count cards, t = ${i / steps}');
          expect((b.scale - a.scale).abs(), lessThan(0.002), reason: '$count cards, t = ${i / steps}');
        }
      }
    }
  });

  test('the card is edge-on at the midpoint and never drawn mirrored', () {
    final DeckMotion m = _motion(5);
    expect(m.flipping(0.4999).tilt, moreOrLessEquals(-math.pi / 2, epsilon: 0.01));
    expect(m.flipping(0.5).tilt, moreOrLessEquals(math.pi / 2, epsilon: 1e-9));
    for (int i = 0; i <= 100; i++) {
      expect(m.flipping(i / 100).tilt.abs(), lessThanOrEqualTo(math.pi / 2 + 1e-9));
    }
  });

  test('the card waiting behind the deck is hidden when it is first painted', () {
    final DeckMotion m = _motion(5);
    _expectSamePose(m.incoming(0.5), m.behind(2, 0.5));
  });

  group('HandoffSimulation', () {
    test('starts at the finger speed, arrives exactly on time and never turns back', () {
      for (final (double from, double to) in <(double, double)>[(0.4, 1.0), (0.6, 0.0)]) {
        final double direction = (to - from).sign;
        final HandoffSimulation s = HandoffSimulation(from: from, to: to, velocity: 2.0 * direction, seconds: 0.3);
        expect(s.x(0), from);
        expect(s.dx(0), moreOrLessEquals(2.0 * direction));
        expect(s.x(0.3), to);
        expect(s.isDone(0.3), isTrue);
        double last = from;
        for (int i = 1; i <= 100; i++) {
          final double x = s.x(0.003 * i);
          expect((x - last) * direction, greaterThanOrEqualTo(-1e-9));
          last = x;
        }
      }
    });

    test('caps an extreme fling, and ignores one the wrong way', () {
      for (final double velocity in <double>[1000, -1000]) {
        final HandoffSimulation s = HandoffSimulation(from: 0.5, to: 1, velocity: velocity, seconds: 0.2);
        for (int i = 0; i <= 100; i++) {
          expect(s.x(0.002 * i), inInclusiveRange(0.5, 1.0));
        }
      }
    });
  });

  test('inverseRubberBand undoes rubberBand', () {
    for (final double pull in <double>[0, 5, 40, 90]) {
      expect(inverseRubberBand(rubberBand(pull, 40), 40), moreOrLessEquals(pull, epsilon: 1e-6));
    }
    expect(rubberBand(50, 0), 0);
    expect(inverseRubberBand(5, 0), 0);
  });
}
