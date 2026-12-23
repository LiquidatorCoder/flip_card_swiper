import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// Where one card is drawn: its offset, scale and tilt around the horizontal axis.
@immutable
class CardPose {
  const CardPose({this.dy = 0.0, this.scale = 1.0, this.tilt = 0.0});

  /// Vertical offset in logical pixels (negative = up).
  final double dy;

  final double scale;

  /// Rotation around the X axis in radians, always within [-π/2, π/2] so the face of
  /// the card is never drawn mirrored.
  final double tilt;

  CardPose shifted(double offset) => CardPose(dy: dy + offset, scale: scale, tilt: tilt);
}

/// The choreography of a flip: a pure function of its progress `t` in [0, 1].
///
/// `t == 0` is the stack at rest. At `t == 0.5` the flipping card is edge-on, which is
/// when it can move from the front of the stack to the back unseen. `t == 1` looks
/// exactly like the next stack at rest, so finishing a flip changes nothing on screen,
/// and running `t` backwards is a flip to the previous card.
///
/// Every segment starts and ends with zero velocity, so no card changes speed in a
/// single frame.
@immutable
class DeckMotion {
  const DeckMotion({
    required this.cardCount,
    required this.travel,
    required this.liftBoost,
    required this.liftPeak,
    required this.secondOffsetStart,
    required this.secondOffsetEnd,
    required this.secondScaleStart,
    required this.secondScaleEnd,
    required this.thirdOffsetStart,
    required this.thirdOffsetEnd,
    required this.thirdScaleStart,
    required this.thirdScaleEnd,
  });

  final int cardCount;

  /// Finger travel, in logical pixels, of a whole flip.
  final double travel;

  /// Extra early lift as a fraction of [travel], and where in the flip it peaks.
  final double liftBoost;
  final double liftPeak;

  final double secondOffsetStart;
  final double secondOffsetEnd;
  final double secondScaleStart;
  final double secondScaleEnd;
  final double thirdOffsetStart;
  final double thirdOffsetEnd;
  final double thirdScaleStart;
  final double thirdScaleEnd;

  /// Height of the arc the card travels, as a fraction of [travel] (so it is level with
  /// the finger at the midpoint), and where it peaks.
  static const double _arcHeight = 0.5;
  static const double _arcPeak = 0.44;

  bool get _isPair => cardCount == 2;

  /// The slot at the back of the visible stack, where a flipped card lands.
  double get _backOffset => _isPair ? secondOffsetStart : thirdOffsetStart;
  double get _backScale => _isPair ? secondScaleStart : thirdScaleStart;

  static double _smooth(double t) => Curves.easeInOut.transform(t.clamp(0.0, 1.0));

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  /// The card being flipped.
  CardPose flipping(double t) {
    final double eased = _smooth(t);

    // Up and over: a quarter sine on each side of the peak, so the card slows to a
    // stop at the top of the arc instead of bouncing off it.
    final double arc = eased <= _arcPeak
        ? math.sin(eased / _arcPeak * math.pi / 2)
        : math.cos((eased - _arcPeak) / (1.0 - _arcPeak) * math.pi / 2);

    double lift = 0.0;
    if (liftBoost > 0.0 && liftPeak > 0.0) {
      final double peak = liftPeak.clamp(0.05, 0.48);
      lift = t <= peak
          ? Curves.easeOutBack.transform((t / peak).clamp(0.0, 1.0))
          : 1.0 - Curves.easeInOut.transform(((t - peak) / (1.0 - peak)).clamp(0.0, 1.0));
    }

    final double landing = _smooth((t - 0.5) / 0.5);
    final double shrink = _smooth((t - 0.25) / 0.35);
    final double turned = -math.pi * eased;
    return CardPose(
      dy: -travel * (_arcHeight * arc + liftBoost * lift) + _backOffset * landing,
      scale: _lerp(1.0, _backScale, shrink),
      // Past edge-on, show the far side the right way up rather than mirrored. The card
      // then lands in exactly the pose it has at rest at the back of the stack.
      tilt: t < 0.5 ? math.max(turned, -math.pi / 2) : math.min(turned + math.pi, math.pi / 2),
    );
  }

  /// The card [depth] places behind the flipping one (1 or 2), moving up one place.
  CardPose behind(int depth, double t) {
    final double p = _smooth(t);
    return depth == 1
        ? CardPose(dy: _lerp(secondOffsetStart, secondOffsetEnd, p), scale: _lerp(secondScaleStart, secondScaleEnd, p))
        : CardPose(dy: _lerp(thirdOffsetStart, thirdOffsetEnd, p), scale: _lerp(thirdScaleStart, thirdScaleEnd, p));
  }

  /// The card that becomes the third one: exactly behind the current third card at the
  /// midpoint, when it is first painted, then sliding out to the back slot.
  CardPose incoming(double t) {
    final CardPose hidden = behind(2, 0.5);
    final double p = _smooth((t - 0.5) / 0.5);
    return CardPose(dy: _lerp(hidden.dy, thirdOffsetStart, p), scale: _lerp(hidden.scale, thirdScaleStart, p));
  }

  /// How strongly (0–1) the flipping card shades the one below it: at once as it lifts
  /// off, then less and less as it moves away.
  static double contactShadow(double t) => _smooth(t / 0.12) * (1.0 - _smooth((t - 0.12) / 0.38));
}

/// Moves from [from] to [to] in exactly [seconds], starting at [velocity] (units per
/// second), so an animation picks up at the speed the finger let go at.
///
/// A cubic Hermite segment: the start slope is the release velocity, limited so the
/// curve never overshoots or turns back.
class HandoffSimulation extends Simulation {
  HandoffSimulation({required this.from, required this.to, required double velocity, required this.seconds})
    : assert(seconds > 0),
      _startSlope = from == to ? 0.0 : (velocity * seconds / (to - from)).clamp(0.0, 2.8);

  final double from;
  final double to;
  final double seconds;

  /// Slope at the start in units of the average speed. The end slope is 1.0.
  final double _startSlope;

  @override
  double x(double time) {
    final double s = (time / seconds).clamp(0.0, 1.0);
    if (s >= 1.0) return to;
    final double s2 = s * s;
    final double s3 = s2 * s;
    final double progress = (s3 - 2 * s2 + s) * _startSlope + (3 * s2 - 2 * s3) + (s3 - s2);
    return from + (to - from) * progress;
  }

  @override
  double dx(double time) {
    final double s = (time / seconds).clamp(0.0, 1.0);
    final double slope = (3 * s * s - 4 * s + 1) * _startSlope + (6 * s - 6 * s * s) + (3 * s * s - 2 * s);
    return (to - from) * slope / seconds;
  }

  @override
  bool isDone(double time) => time >= seconds;
}

/// Pull-down resistance: tracks the finger at first, then eases toward [limit].
double rubberBand(double pull, double limit) => limit <= 0.0 ? 0.0 : limit * (1.0 - math.exp(-pull / limit));

/// The finger distance that [rubberBand] maps to [offset].
double inverseRubberBand(double offset, double limit) {
  if (limit <= 0.0 || offset <= 0.0) return 0.0;
  return -limit * math.log(1.0 - math.min(offset / limit, 0.99));
}
