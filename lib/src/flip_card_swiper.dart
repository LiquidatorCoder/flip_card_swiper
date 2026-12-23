import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'card_layer.dart';
import 'deck_motion.dart';

part 'flip_card_swiper_controller.dart';

/// A stack of cards. Swipe up to flip the top card over to the back of the stack.
///
/// ```dart
/// FlipCardSwiper<Color>(
///   cardData: const [Colors.blue, Colors.red, Colors.green],
///   onCardChange: (index) => debugPrint('Now showing $index'),
///   cardBuilder: (context, index, visibleIndex) => Container(
///     key: ValueKey(index),
///     width: 300,
///     height: 200,
///     color: colors[index],
///   ),
/// )
/// ```
///
/// The stack loops: after the last card comes the first one again. Use a
/// [FlipCardSwiperController] to flip it from code.
///
/// **Animation.** A flip runs over [animationDuration]. The first half follows the
/// finger; once past the midpoint, or when released past [thresholdValue], the flip
/// finishes on its own, starting at the speed of the finger. How long that takes depends
/// on that speed and on [completionPhaseScale].
class FlipCardSwiper<T> extends StatefulWidget {
  /// Creates a stack of cards from [cardData].
  const FlipCardSwiper({
    required this.cardData,
    required this.cardBuilder,
    this.controller,
    this.initialIndex = 0,
    this.keepTopCardOnDataChange = false,
    this.animationDuration = const Duration(milliseconds: 600),
    this.completionPhaseScale = 1,
    this.downDragDuration = const Duration(milliseconds: 300),
    this.maxDragDistance = 220.0,
    this.dragDownLimit = -40.0,
    this.thresholdValue = 0.3,
    this.onCardChange,
    this.enableGestures = true,
    this.enableSwipeBack = false,
    this.enableHaptics = true,
    this.semanticsLabel,
    this.semanticsHint,
    this.semanticsValueBuilder,
    @Deprecated('Has no effect. Will be removed in 3.0.0.') this.topCardOffsetStart = 0.0,
    @Deprecated('Has no effect. Will be removed in 3.0.0.') this.topCardOffsetEnd = -15.0,
    @Deprecated('Has no effect. Will be removed in 3.0.0.') this.topCardScaleStart = 1.0,
    @Deprecated('Has no effect. Will be removed in 3.0.0.') this.topCardScaleEnd = 0.9,
    this.secondCardOffsetStart = -15.0,
    this.secondCardOffsetEnd = 0.0,
    this.secondCardScaleStart = 0.95,
    this.secondCardScaleEnd = 1.0,
    this.thirdCardOffsetStart = -30.0,
    this.thirdCardOffsetEnd = -15.0,
    this.thirdCardScaleStart = 0.9,
    this.thirdCardScaleEnd = 0.95,
    this.rotationStartFraction = 0.28,
    this.earlyLiftBoost = 0.1,
    this.perspectiveDepth = 0.002,
    this.flipShading = 0.12,
    this.cardEdgeThickness = 6.0,
    this.cardEdgeColorBuilder,
    this.cardBorderRadius,
    super.key,
  }) : assert(initialIndex >= 0),
       assert(maxDragDistance > 0),
       assert(thresholdValue >= 0 && thresholdValue <= 1),
       assert(dragDownLimit <= 0),
       assert(rotationStartFraction >= 0.0 && rotationStartFraction <= 0.48),
       assert(earlyLiftBoost >= 0.0 && earlyLiftBoost <= 0.35),
       assert(completionPhaseScale > 0.0 && completionPhaseScale <= 3.0),
       assert(perspectiveDepth > 0.0 && perspectiveDepth <= 0.01),
       assert(flipShading >= 0.0 && flipShading <= 1.0),
       assert(cardEdgeThickness >= 0.0);

  /// The data behind the cards, in stack order. May be empty.
  ///
  /// When it changes, the stack restarts at the first card and [onCardChange] is not
  /// called; see [keepTopCardOnDataChange] to stay on the current card instead.
  ///
  /// Changes made to the same list instance are noticed the next time the parent
  /// rebuilds. If its length is the same, the items are taken to have been edited and the
  /// stack stays where it is.
  final List<T> cardData;

  /// Builds the card for `cardData[index]`.
  ///
  /// `visibleIndex` is its place in the visible stack: 0 for the top card, then 1 and 2.
  /// One more card is built ahead of time, hidden behind the third, so that it is ready
  /// (images loaded, layout done) before a flip reveals it; it is also passed 2. A card
  /// that is leaving the visible stack is passed 0 until it is gone.
  ///
  /// A card keeps its `State` for as long as it stays in the stack.
  final Widget Function(BuildContext context, int index, int visibleIndex) cardBuilder;

  /// Flips the stack from code: a "next" button, or auto-play on a timer.
  final FlipCardSwiperController? controller;

  /// Index into [cardData] of the card that starts on top. Only read when the swiper is
  /// first built.
  final int initialIndex;

  /// Whether to stay on the current card when [cardData] changes, for example when more
  /// cards are appended while the user swipes.
  ///
  /// The current item is looked up in the new list with `==`. If it is gone, the stack
  /// restarts at the first card, unless the list kept its length: then the item is taken
  /// to have been edited and the stack stays where it is. A running flip is not
  /// interrupted. [onCardChange] is not called, so read
  /// [FlipCardSwiperController.currentIndex] if items may move.
  final bool keepTopCardOnDataChange;

  /// How long a whole flip takes when it is not driven by a finger.
  final Duration animationDuration;

  /// Scales how long a flip takes to finish after the finger lets go or passes the
  /// midpoint. `1.0` is proportional to [animationDuration]; `1.35` is 35% longer.
  final double completionPhaseScale;

  /// How long the stack takes to return after being pulled down.
  final Duration downDragDuration;

  /// Finger travel, in logical pixels, of a whole flip. Half of it reaches the midpoint.
  ///
  /// The card rises with the finger, so this also decides how high it goes. Make it at
  /// least the height of your cards, so that they clear the stack before tucking behind it.
  final double maxDragDistance;

  /// How far (in logical pixels, zero or negative) the stack can be pulled down.
  ///
  /// The pull resists like a rubber band and approaches this limit. Pulling the finger
  /// this far plays the "blocked" haptic. Not used when [enableSwipeBack] is true.
  final double dragDownLimit;

  /// Progress (0–1) past which letting go finishes the flip instead of cancelling it.
  ///
  /// A flip always finishes from the midpoint on, so values above 0.5 act like 0.5. A
  /// quick flick finishes the flip from any point.
  final double thresholdValue;

  /// Called with the index into [cardData] of the new top card, halfway through a flip.
  final void Function(int)? onCardChange;

  /// Whether the stack can be dragged. When false it can still be flipped with
  /// [controller], the keyboard and assistive technologies.
  final bool enableGestures;

  /// Whether swiping down brings back the previous card, instead of pulling the stack
  /// against [dragDownLimit].
  final bool enableSwipeBack;

  /// Whether flips and blocked pulls play haptic feedback.
  final bool enableHaptics;

  /// What assistive technologies call the stack. Defaults to "Card stack".
  final String? semanticsLabel;

  /// How to flip, for assistive technologies. Defaults to an English hint while the
  /// stack can be swiped.
  final String? semanticsHint;

  /// Describes the position for assistive technologies, e.g. to translate it.
  /// `position` counts from 1. Defaults to "2 of 5".
  final String Function(int position, int total)? semanticsValueBuilder;

  /// Has no effect.
  @Deprecated('Has no effect. Will be removed in 3.0.0.')
  final double topCardOffsetStart;

  /// Has no effect.
  @Deprecated('Has no effect. Will be removed in 3.0.0.')
  final double topCardOffsetEnd;

  /// Has no effect.
  @Deprecated('Has no effect. Will be removed in 3.0.0.')
  final double topCardScaleStart;

  /// Has no effect.
  @Deprecated('Has no effect. Will be removed in 3.0.0.')
  final double topCardScaleEnd;

  /// Vertical offset of the second card at rest.
  final double secondCardOffsetStart;

  /// Vertical offset the second card ends a flip at, as it becomes the top card.
  final double secondCardOffsetEnd;

  /// Scale of the second card at rest.
  final double secondCardScaleStart;

  /// Scale the second card ends a flip at, as it becomes the top card.
  final double secondCardScaleEnd;

  /// Vertical offset of the third card at rest.
  final double thirdCardOffsetStart;

  /// Vertical offset the third card ends a flip at. Match [secondCardOffsetStart].
  final double thirdCardOffsetEnd;

  /// Scale of the third card at rest.
  final double thirdCardScaleStart;

  /// Scale the third card ends a flip at. Match [secondCardScaleStart].
  final double thirdCardScaleEnd;

  /// Where in the flip (0–0.48) the extra lift of [earlyLiftBoost] peaks.
  final double rotationStartFraction;

  /// Extra lift at the start of a flip, as a fraction of [maxDragDistance].
  final double earlyLiftBoost;

  /// Strength of the 3D perspective, from `0.001` (subtle) to `0.004` (dramatic).
  final double perspectiveDepth;

  /// Strength (0–1) of the light on the card as it tilts: it catches some light on the
  /// way up, falls into shade on the way over, and shades the card below as it lifts off.
  /// `0` turns it off.
  final double flipShading;

  /// Thickness of a card in logical pixels. Its side becomes visible as it tilts.
  /// `0` makes the cards paper-thin.
  final double cardEdgeThickness;

  /// The color of the side of the card at `index` in [cardData]. Defaults to white.
  final Color Function(int index)? cardEdgeColorBuilder;

  /// The corner radius of your cards, so that their side follows the rounded corners.
  /// Only used when [cardEdgeThickness] is above 0. It does not clip the cards.
  final BorderRadius? cardBorderRadius;

  @override
  State<FlipCardSwiper<T>> createState() => _FlipCardSwiperState<T>();
}

/// Its own type, so that it never equals a `ValueKey` on one of the app's cards.
class _LayerKey extends ValueKey<int> {
  const _LayerKey(super.value);
}

/// What currently decides the progress of the flip.
enum _Phase {
  /// Nothing: the stack is at rest (or only pulled down).
  rest,

  /// The user's finger.
  drag,

  /// An animation that finishes a flip. It always runs to the end.
  flipping,

  /// An animation that returns a card to where the drag found it.
  cancelling,
}

class _FlipCardSwiperState<T> extends State<FlipCardSwiper<T>> with TickerProviderStateMixin {
  /// Release speed (px/s) that decides a flip whatever its progress.
  static const double _flingVelocity = 700.0;

  static final SpringDescription _spring = SpringDescription.withDampingRatio(mass: 1.0, stiffness: 400.0, ratio: 1.0);

  /// Progress of the flip of card [_base]: 0 = on top, 1 = at the back of the stack.
  ///
  /// The stack looks the same at (`_base`, 1) and (`_base + 1`, 0), which is how one
  /// flip hands over to the next, and how a flip backwards starts.
  late final AnimationController _progress;

  /// How far the stack is pulled down, in logical pixels.
  late final AnimationController _pull;

  late final Listenable _frame;

  _Phase _phase = _Phase.rest;

  /// Where [_progress] is heading while [_Phase.flipping] or [_Phase.cancelling].
  double _target = 0.0;

  int _base = 0;

  /// The card on top right now: [_base], or the next one from the midpoint on.
  int _top = 0;

  /// A copy of [FlipCardSwiper.cardData], to notice changes to the same list instance.
  late List<T> _data;

  /// Added to a card's index to get the key of its layer, so that cards keep their State
  /// when their index changes (see [FlipCardSwiper.keepTopCardOnDataChange]).
  int _keyOffset = 0;

  int get _count => _data.length;

  bool get _canFlip => _count > 1;

  bool get _isAnimating =>
      _phase == _Phase.flipping || _phase == _Phase.cancelling || (_phase == _Phase.rest && _pull.isAnimating);

  // The current drag. [_travel] is the signed distance from the resting stack: positive
  // flips [_dragTop] away, negative pulls the stack down or brings the previous card back.
  int _dragTop = 0;
  double _travel = 0.0;
  bool _blockedHapticPlayed = false;
  VelocityTracker? _velocity;

  int _pointersDown = 0;

  bool get _isTouched => _pointersDown > 0 || _phase == _Phase.drag;

  bool _reduceMotion = false;

  final Set<Timer> _hapticTimers = <Timer>{};
  final FocusNode _focusNode = FocusNode(debugLabel: 'FlipCardSwiper');

  int _wrap(int index) => index % _count;

  @override
  void initState() {
    super.initState();
    _data = List<T>.of(widget.cardData);
    if (_count > 0) _base = _top = math.min(widget.initialIndex, _count - 1);
    _progress = AnimationController(vsync: this)
      ..addListener(_syncTopCard)
      ..addStatusListener(_onProgressStatus);
    _pull = AnimationController.unbounded(vsync: this);
    _frame = Listenable.merge(<Listenable>[_progress, _pull]);
    widget.controller?._attach(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(FlipCardSwiper<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller?._detach(this);
      widget.controller?._attach(this);
    }
    if (!listEquals(widget.cardData, _data)) {
      final bool editedInPlace = identical(widget.cardData, oldWidget.cardData) && widget.cardData.length == _count;
      editedInPlace ? _data = List<T>.of(widget.cardData) : _onDataChanged();
    }
    // Never finish the flip here: that calls onCardChange, which may not happen during
    // a build.
    if (!widget.enableGestures && _phase == _Phase.drag) _cancelDrag(0.0);
  }

  @override
  void dispose() {
    widget.controller?._detach(this);
    for (final Timer timer in _hapticTimers) {
      timer.cancel();
    }
    _progress.dispose();
    _pull.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onDataChanged() {
    final List<T> old = _data;
    _data = List<T>.of(widget.cardData);

    final int? kept = widget.keepTopCardOnDataChange && old.isNotEmpty && _canFlip ? _indexInNewData(old) : null;
    if (kept == null) {
      _phase = _Phase.rest;
      _base = _top = _keyOffset = 0;
      _progress.value = 0.0;
      _pull.value = 0.0;
      return;
    }
    // Everything is relative to the top card, so a drag or a flip can just carry on.
    _keyOffset += _top - kept;
    _base = _top == _base ? kept : _wrap(kept - 1);
    _top = _dragTop = kept;
  }

  int? _indexInNewData(List<T> old) {
    final T item = old[_top];
    if (_top < _count && _data[_top] == item) return _top;
    final int found = _data.indexOf(item);
    if (found >= 0) return found;
    return old.length == _count ? _top : null;
  }

  // ── Flip progress ─────────────────────────────────────────────────────────

  /// Notices when the flip passes the midpoint, in either direction.
  void _syncTopCard() {
    if (!_canFlip) return;
    final int top = _progress.value >= 0.5 ? _wrap(_base + 1) : _base;
    if (top == _top) return;
    // Focus inside the card that leaves would be lost, and arrow keys with it.
    final bool keepFocus = _focusNode.hasFocus && !_focusNode.hasPrimaryFocus;
    setState(() => _top = top);
    if (keepFocus) _focusNode.requestFocus();
    _playSwitchHaptic();
    widget.onCardChange?.call(top);
  }

  void _onProgressStatus(AnimationStatus status) {
    if (!status.isAnimating) _settle();
  }

  /// Ends an animation that reached its target, leaving the stack at rest.
  void _settle() {
    if (_phase != _Phase.flipping && _phase != _Phase.cancelling) return;
    _phase = _Phase.rest;
    if (_target == 1.0) setState(() => _base = _wrap(_base + 1));
    if (_progress.value != 0.0) _progress.value = 0.0;
  }

  /// Jumps a running animation to its end.
  void _finishNow() {
    if (_phase != _Phase.flipping && _phase != _Phase.cancelling) return;
    _progress.value = _target;
    _settle(); // In case the status did not change.
  }

  /// Finishes the flip towards [target] over [duration], starting at [velocity]
  /// (progress per second).
  void _flipTowards(double target, Duration duration, double velocity) {
    _phase = _Phase.flipping;
    _target = target;
    if (_reduceMotion || duration <= Duration.zero || _progress.value == target) {
      _finishNow();
      return;
    }
    _progress.animateWith(
      HandoffSimulation(
        from: _progress.value,
        to: target,
        velocity: velocity,
        seconds: duration.inMicroseconds / Duration.microsecondsPerSecond,
      ),
    );
  }

  /// Springs the card back to where the drag found it.
  void _cancelTowards(double target, double velocity) {
    _phase = _Phase.cancelling;
    _target = target;
    if (_reduceMotion || _progress.value == target) {
      _finishNow();
      return;
    }
    _progress.animateWith(
      SpringSimulation(
        _spring,
        _progress.value,
        target,
        // Only speed towards the target counts: the other way, the spring would carry the
        // card past the midpoint and back.
        target == 0.0 ? velocity.clamp(-8.0, 0.0) : velocity.clamp(0.0, 8.0),
        // Stop once within half a pixel, rather than ticking identical frames.
        tolerance: Tolerance(distance: 0.5 / widget.maxDragDistance, velocity: 20.0 / widget.maxDragDistance),
      ),
    );
  }

  /// Flips one card from code, the keyboard or an assistive technology.
  bool _flip({required bool forward}) {
    if (!_canFlip || _phase == _Phase.drag) return false;
    final double target = forward ? 1.0 : 0.0;
    // A cancelled drag towards the same side turns around where it is.
    final bool resume = _phase == _Phase.cancelling && _target != target;
    if (!resume) {
      _finishNow();
      if (!forward) {
        setState(() => _base = _wrap(_base - 1));
        _progress.value = 1.0;
      }
    }
    final double remaining = target - _progress.value;
    final Duration duration = widget.animationDuration * remaining.abs();
    // Constant speed: DeckMotion already eases in and out.
    _flipTowards(target, duration, duration <= Duration.zero ? 0.0 : remaining / (duration.inMicroseconds / 1e6));
    return true;
  }

  void _jumpTo(int index) {
    _phase = _Phase.rest;
    final bool changed = index != _top;
    setState(() => _base = _top = index);
    _progress.value = 0.0;
    _pull.value = 0.0;
    if (changed) widget.onCardChange?.call(index);
  }

  // ── Gestures ──────────────────────────────────────────────────────────────

  void _onDragStart(DragStartDetails details) {
    _takeFocus();
    // A new swipe never waits for the last one: a committed flip jumps to its end, and
    // a card that is still springing back is caught where it is.
    if (_phase == _Phase.flipping) _finishNow();
    if (_phase == _Phase.cancelling) {
      _travel = (_target == 1.0 ? _progress.value - 1.0 : _progress.value) * widget.maxDragDistance;
    } else {
      _travel = -inverseRubberBand(_pull.value, -widget.dragDownLimit);
    }
    _progress.stop();
    _pull.stop();
    _phase = _Phase.drag;
    _dragTop = _top;
    _blockedHapticPlayed = false;
    _velocity = VelocityTracker.withKind(details.kind ?? PointerDeviceKind.touch);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_phase != _Phase.drag) return; // This drag has already flipped its card.
    final Duration? time = details.sourceTimeStamp;
    if (time != null) _velocity?.addPosition(time, details.localPosition);
    _travel -= details.primaryDelta ?? 0.0;
    _followFinger();

    // Past the midpoint the flip finishes on its own.
    final bool forward = _base == _dragTop;
    if (forward ? _progress.value >= 0.5 : _progress.value <= 0.5) {
      _commit(upwardVelocity: -(_velocity?.getVelocity().pixelsPerSecond.dy ?? 0.0));
    }
  }

  /// Poses the stack for [_travel]. Stops at the midpoint, so that even a very fast
  /// swipe shows the second half of the flip.
  void _followFinger() {
    final double progress = (_travel / widget.maxDragDistance).clamp(-0.5, 0.5);
    if (_travel < 0.0 && widget.enableSwipeBack) {
      _setBase(_wrap(_dragTop - 1));
      _progress.value = 1.0 + progress;
      _pull.value = 0.0;
      return;
    }
    _setBase(_dragTop);
    _progress.value = math.max(0.0, progress);
    final double limit = -widget.dragDownLimit;
    final double pull = math.max(0.0, -_travel);
    _pull.value = rubberBand(pull, limit);
    if (pull > 0.0 && pull >= limit && !_blockedHapticPlayed) {
      _blockedHapticPlayed = true;
      _playBlockedHaptic();
    }
  }

  void _setBase(int base) {
    if (base != _base) setState(() => _base = base);
  }

  void _onDragEnd(DragEndDetails details) => _release(-(details.primaryVelocity ?? 0.0));

  void _release(double upwardVelocity) {
    if (_phase != _Phase.drag) return;
    final bool forward = _base == _dragTop;
    final double moved = forward ? _progress.value : 1.0 - _progress.value;
    final double speed = forward ? upwardVelocity : -upwardVelocity;
    final bool commit =
        moved > 0.0 && speed > -_flingVelocity && (moved >= widget.thresholdValue || speed >= _flingVelocity);
    if (commit) {
      _commit(upwardVelocity: upwardVelocity);
    } else {
      _cancelDrag(upwardVelocity);
    }
  }

  void _cancelDrag(double upwardVelocity) {
    // When nothing moved this ends at once; the stack may still be pulled down.
    _cancelTowards(_base == _dragTop ? 0.0 : 1.0, upwardVelocity / widget.maxDragDistance);
    if (_pull.value == 0.0) return;
    if (_reduceMotion || widget.downDragDuration <= Duration.zero) {
      _pull.value = 0.0;
    } else {
      _pull.animateTo(0.0, duration: widget.downDragDuration, curve: Curves.easeOutBack);
    }
  }

  void _commit({required double upwardVelocity}) {
    final double target = _base == _dragTop ? 1.0 : 0.0;
    final double remaining = (target - _progress.value).abs();
    final double speed = math.max(0.0, target == 1.0 ? upwardVelocity : -upwardVelocity);

    // A fling carries its momentum and finishes faster; a slow release takes a little
    // longer than [animationDuration]. Typical flings are 1000–3000 px/s.
    final double pace = 1.15 - 0.45 * (speed / 3000.0).clamp(0.0, 1.0);
    final double ms = widget.animationDuration.inMilliseconds * remaining * pace * widget.completionPhaseScale;
    _flipTowards(
      target,
      ms <= 0.0 ? Duration.zero : Duration(milliseconds: ms.round().clamp(100, 6000)),
      upwardVelocity / widget.maxDragDistance,
    );
  }

  // ── Haptics ───────────────────────────────────────────────────────────────

  void _playSwitchHaptic() {
    if (!widget.enableHaptics) return;
    HapticFeedback.lightImpact();
    _hapticLater(const Duration(milliseconds: 250), HapticFeedback.selectionClick);
  }

  void _playBlockedHaptic() {
    if (!widget.enableHaptics) return;
    HapticFeedback.lightImpact();
    _hapticLater(const Duration(milliseconds: 100), HapticFeedback.lightImpact);
    _hapticLater(const Duration(milliseconds: 300), HapticFeedback.mediumImpact);
  }

  void _hapticLater(Duration delay, VoidCallback play) {
    late final Timer timer;
    timer = Timer(delay, () {
      _hapticTimers.remove(timer);
      if (widget.enableHaptics) play();
    });
    _hapticTimers.add(timer);
  }

  // ── Keyboard and focus ────────────────────────────────────────────────────

  /// Focuses the stack for the arrow keys, unless something inside it already has focus
  /// (taking it from a text field would close the keyboard).
  void _takeFocus() {
    if (_canFlip && !_focusNode.hasFocus) _focusNode.requestFocus();
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    final bool up = event.logicalKey == LogicalKeyboardKey.arrowUp;
    if (!up && event.logicalKey != LogicalKeyboardKey.arrowDown) return KeyEventResult.ignored;
    if (event is KeyUpEvent || !_canFlip) return KeyEventResult.ignored;
    // Arrow keys move the caret while the user types into a card.
    final BuildContext? focused = FocusManager.instance.primaryFocus?.context;
    if (focused?.findAncestorWidgetOfExactType<EditableText>() != null) return KeyEventResult.ignored;
    // Repeats are swallowed so that holding the key does not scroll the page instead.
    if (event is KeyDownEvent) _flip(forward: up);
    return KeyEventResult.handled;
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  String _describe(int index) {
    final int position = index + 1;
    return widget.semanticsValueBuilder?.call(position, _count) ?? '$position of $_count';
  }

  @override
  Widget build(BuildContext context) {
    final String label = widget.semanticsLabel ?? 'Card stack';
    if (_count == 0) {
      return Semantics(label: label, hint: widget.semanticsHint, child: const SizedBox.shrink());
    }

    final bool canFlip = _canFlip;
    final bool canDrag = canFlip && widget.enableGestures;
    return Semantics(
      container: true,
      label: label,
      hint: widget.semanticsHint ?? (canDrag ? 'Swipe up to move to the next card.' : null),
      value: _describe(_top),
      increasedValue: canFlip ? _describe(_wrap(_top + 1)) : null,
      decreasedValue: canFlip ? _describe(_wrap(_top - 1)) : null,
      onIncrease: canFlip ? () => _flip(forward: true) : null,
      onDecrease: canFlip ? () => _flip(forward: false) : null,
      onScrollUp: canFlip ? () => _flip(forward: true) : null,
      onScrollDown: canFlip ? () => _flip(forward: false) : null,
      child: Focus(
        focusNode: _focusNode,
        canRequestFocus: canFlip,
        onKeyEvent: _onKeyEvent,
        // Outside the gesture arena, so this also sees touches that a card's own tap
        // handler wins.
        child: Listener(
          onPointerDown: (_) {
            _pointersDown++;
            _takeFocus();
          },
          onPointerUp: _onPointerGone,
          onPointerCancel: _onPointerGone,
          child: RepaintBoundary(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              // Assistive technologies use the actions above.
              excludeFromSemantics: true,
              // Without handlers, drags are left to a surrounding scroll view.
              onVerticalDragStart: canDrag ? _onDragStart : null,
              onVerticalDragUpdate: canDrag ? _onDragUpdate : null,
              onVerticalDragEnd: canDrag ? _onDragEnd : null,
              child: _buildDeck(context),
            ),
          ),
        ),
      ),
    );
  }

  void _onPointerGone(PointerEvent event) => _pointersDown = math.max(0, _pointersDown - 1);

  /// Builds the cards here and only poses them per frame, so [FlipCardSwiper.cardBuilder]
  /// can use inherited widgets and is not called while a flip runs.
  Widget _buildDeck(BuildContext context) {
    // The flipping card, the two behind it and the one waiting out of sight: the same
    // four for the whole flip.
    final List<int> indices = <int>[for (int i = 0; i < math.min(_count, 4); i++) _wrap(_base + i)];
    final List<Widget> cards = <Widget>[
      for (int i = 0; i < indices.length; i++)
        // Its own layer: the content is recorded once, not every frame.
        RepaintBoundary(child: widget.cardBuilder(context, indices[i], _visibleIndex(i))),
    ];
    final List<Color> edgeColors = <Color>[
      for (final int index in indices) widget.cardEdgeColorBuilder?.call(index) ?? const Color(0xFFFFFFFF),
    ];
    final DeckMotion motion = DeckMotion(
      cardCount: _count,
      travel: widget.maxDragDistance,
      liftBoost: widget.earlyLiftBoost,
      liftPeak: widget.rotationStartFraction,
      secondOffsetStart: widget.secondCardOffsetStart,
      secondOffsetEnd: widget.secondCardOffsetEnd,
      secondScaleStart: widget.secondCardScaleStart,
      secondScaleEnd: widget.secondCardScaleEnd,
      thirdOffsetStart: widget.thirdCardOffsetStart,
      thirdOffsetEnd: widget.thirdCardOffsetEnd,
      thirdScaleStart: widget.thirdCardScaleStart,
      thirdScaleEnd: widget.thirdCardScaleEnd,
    );

    return AnimatedBuilder(
      animation: _frame,
      builder: (BuildContext context, Widget? _) {
        final double t = _progress.value;
        final bool turned = _canFlip && t >= 0.5;

        Widget layer(int i, CardPose pose, {bool isHidden = false}) => CardLayer(
          // Keyed by card, so its element moves with it when the order changes.
          key: _LayerKey(indices[i] + _keyOffset),
          // The cards underneath follow a pull-down less and less.
          pose: pose.shifted(_pull.value * math.pow(0.4, i)),
          perspective: widget.perspectiveDepth,
          thickness: widget.cardEdgeThickness,
          edgeColor: edgeColors[i],
          borderRadius: widget.cardBorderRadius ?? BorderRadius.zero,
          shading: widget.flipShading,
          shadow: i == 1 ? DeckMotion.contactShadow(t) : 0.0,
          isTop: i == (turned ? 1 : 0),
          isHidden: isHidden,
          child: cards[i],
        );

        final Widget flipping = layer(0, _canFlip ? motion.flipping(t) : const CardPose());
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: <Widget>[
            if (turned) flipping,
            if (indices.length > 3) layer(3, motion.incoming(t), isHidden: !turned),
            if (indices.length > 2) layer(2, motion.behind(2, t)),
            if (indices.length > 1) layer(1, motion.behind(1, t)),
            if (!turned) flipping,
          ],
        );
      },
    );
  }

  /// The `visibleIndex` of the card [i] places after [_base].
  int _visibleIndex(int i) {
    if (_top == _base) return math.min(i, 2);
    if (i > 0) return i - 1;
    // The card tucking in at the back, unless it is about to leave the visible stack.
    return _count <= 3 ? _count - 1 : 0;
  }
}
