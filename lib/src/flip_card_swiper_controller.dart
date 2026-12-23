part of 'flip_card_swiper.dart';

/// Drives a [FlipCardSwiper] from code.
///
/// Pass it as [FlipCardSwiper.controller], then call [flipToNext], for example from a
/// button or from a timer that auto-plays the stack:
///
/// ```dart
/// final controller = FlipCardSwiperController();
/// final timer = Timer.periodic(const Duration(seconds: 5), (_) => controller.flipToNext());
/// ```
///
/// A controller drives one swiper at a time: of those using it, the one that was added
/// last. It holds no resources, so it needs no `dispose`.
class FlipCardSwiperController {
  final List<_FlipCardSwiperState<dynamic>> _states = <_FlipCardSwiperState<dynamic>>[];

  _FlipCardSwiperState<dynamic>? get _state => _states.isEmpty ? null : _states.last;

  /// Whether a [FlipCardSwiper] is currently using this controller.
  bool get isAttached => _state != null;

  /// Whether a finger (or other pointer) is down on the stack.
  bool get isUserTouching => _state?._isTouched ?? false;

  /// Whether a flip, or the stack springing back after a drag, is still running.
  bool get isAnimating => _state?._isAnimating ?? false;

  /// The index into [FlipCardSwiper.cardData] of the top card, or null when no swiper
  /// is attached or it has no cards.
  int? get currentIndex {
    final _FlipCardSwiperState<dynamic>? state = _state;
    return state == null || state._count == 0 ? null : state._top;
  }

  bool get _canMove {
    final _FlipCardSwiperState<dynamic>? state = _state;
    return state != null && !state._isTouched && !state._isAnimating;
  }

  /// Flips the top card to the back of the stack with the same animation as the
  /// keyboard and screen-reader flips, and calls [FlipCardSwiper.onCardChange].
  ///
  /// Does nothing, and returns false, when no swiper is attached, the user is touching
  /// the stack, a flip or spring-back is still running, or there are fewer than two
  /// cards. A timer that calls this simply skips a beat instead of interrupting the user.
  bool flipToNext() => _canMove && _state!._flip(forward: true);

  /// Brings the previous card back to the top: the flip of [flipToNext], in reverse.
  ///
  /// From the first card this wraps around to the last one. Returns false in the same
  /// cases as [flipToNext].
  bool flipToPrevious() => _canMove && _state!._flip(forward: false);

  /// Puts the card at [index] on top without animating, and calls
  /// [FlipCardSwiper.onCardChange] if that changes the top card.
  ///
  /// Stops a running flip. Does nothing, and returns false, when no swiper is attached,
  /// the user is touching the stack, or [index] is out of range.
  bool jumpTo(int index) {
    final _FlipCardSwiperState<dynamic>? state = _state;
    if (state == null || state._isTouched || index < 0 || index >= state._count) return false;
    state._jumpTo(index);
    return true;
  }

  // A swiper that replaces another one attaches before the old one detaches.
  void _attach(_FlipCardSwiperState<dynamic> state) => _states.add(state);

  void _detach(_FlipCardSwiperState<dynamic> state) => _states.remove(state);
}
