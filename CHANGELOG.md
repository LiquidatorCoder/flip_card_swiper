## 2.3.0

**New**

- `FlipCardSwiperController` flips the stack from code: `flipToNext()`, `flipToPrevious()`, `jumpTo(index)`, and `currentIndex`, `isAttached`, `isAnimating` and `isUserTouching` to read its state. Thanks to [@tamilnambi](https://github.com/tamilnambi) for the controller (#12).
- `enableSwipeBack`: swipe down to bring the previous card back.
- `keepTopCardOnDataChange`: stay on the current card when cards are added or removed, without interrupting a flip. Made for loading more cards while the user swipes.
- `initialIndex`, `enableGestures`, `flipShading` and `semanticsValueBuilder` (to translate "2 of 5").
- `cardBorderRadius` now does what it says: the 3D edge follows rounded corners. It can be combined with `cardEdgeThickness`, which used to fail an assertion.

**A better flip**

- The card no longer jumps at the midpoint (about 35 px in a single frame for a 200 px card), and it is truly edge-on when it moves behind the stack.
- The far side of the card is drawn upright instead of upside down and mirrored, together with its shadow.
- Decks of two and three cards end their flip without a pop, like larger ones already did.
- Every movement now eases in and out: no corner at the top of the arc, and the cards underneath move straight to their new place instead of dipping first.
- The card continues at the speed of the finger when it is let go, and a very fast swipe still shows the second half of the flip.
- The card catches light as it tips up, falls into shade on the way over, and shades the card below it. Set `flipShading: 0` for the old look.

**Fixed**

- Catching a card while it sprang back and then pulling down left it stuck half flipped.
- Changing `cardData` during a drag yanked the new stack down by up to `dragDownLimit`.
- A swipe that started while the stack rebounded from a pull was dropped, and could make the card jump.
- A downward fling now cancels a flip that is already past `thresholdValue`.
- Touching a card that contains a focused text field no longer closes the keyboard, and arrow keys typed into it no longer flip the stack.
- Cards underneath can no longer be tapped or focused with Tab.
- A stack that cannot flip (one card, or `enableGestures: false`) leaves vertical drags to the scroll view around it, and is no longer announced as swipeable.
- Drags follow the finger when the stack is scaled or a second finger touches down.
- Custom `secondCard…` and `thirdCard…` offsets and scales land where they should.

**Performance**

- The next card is built and laid out before the flip that reveals it, not in the middle of it. This means that one more card than before is alive, and `cardBuilder` is called for it with `visibleIndex` 2.
- pub.dev: no more dependency on the deprecated `package:flutter/material.dart`.

**Good to know when upgrading**

- With the stack focused, the down arrow key now flips back, as do the decrease and scroll-down actions of screen readers.
- `topCardOffsetStart`, `topCardOffsetEnd`, `topCardScaleStart` and `topCardScaleEnd` never had an effect since 2.1.0 and are deprecated.

## 2.2.0

- **Fix (crash):** Changing `cardData` to a single card or to an empty list threw a `StackOverflowError` (the listener's reset re-notified itself forever).
- **Fix:** Removing items from the same list instance (then `setState`) is now picked up instead of passing stale indices to `cardBuilder`.
- **Fix:** One slow or long drag could flip several cards in a row (up to the whole deck); a drag now flips at most one card.
- **Fix:** A swipe started while the previous flip is finishing is no longer dropped; it finishes that flip and starts the next.
- **Fix:** A short, fast upward flick now flips the card even before `thresholdValue` is reached.
- **Fix:** Cancelled flips spring back without overshoot and stop ticking once settled (~300 ms instead of ~600 ms).
- **Fix:** The arrow-up shortcut now works: touching the stack gives it keyboard focus, even when a card handles taps itself.
- **Accessibility:** VoiceOver / TalkBack can flip the stack (increase or scroll-up action), and announce "N of M"; cards hidden underneath are no longer read out.
- **Fix:** `cardBuilder` can now use inherited widgets such as `Theme.of(context)`; previously it threw because cards were built in `initState`.
- **Fix:** Cards rebuild when the parent rebuilds with a new `cardBuilder` (they were cached until `cardData` changed).
- **Fix:** Cards keep their `State` through a flip. Every flip used to remount the visible cards, so images reloaded and stateful cards reset.
- **Fix:** Fired haptic timers are released instead of accumulating for the widget's lifetime.
- **Performance:** Each card paints into its own layer, so only its transform changes per frame. UI-thread frame time during flips drops ~30–40% for cards with shadows and gradients (iOS simulator).
- **Look:** The end of a flip no longer pops. The flipped card used to land on the third slot and then swap for the next card in the deck on the last frame. Now the next card slides out from behind the deck and the flipped card tucks in underneath it.
- **Feel:** Flings carry their momentum. The second half of a flung flip now runs at 0.7×–1.15× of `animationDuration` depending on release speed, instead of 0.85×–1.55× (which made most real flings *slower*). Fling release→settled is 35–60% shorter.
- **Feel:** Pulling the stack down resists like a rubber band and eases toward `dragDownLimit`, instead of tracking 1:1 and then freezing.
- **Accessibility:** With Reduce Motion on, a cancelled drag snaps back instead of running the spring (flips were already instant).
- **Package size:** Screenshots ship as WebP, cutting the download from ~16 MB to ~2 MB.
- **Example:** Six styles with a card counter, tap-to-reveal flash cards, adding and restoring cards at runtime, and an iOS e2e suite that reports latency and frame metrics.

## 2.1.0

- **3D edge support:** Cards now show a 3D edge effect during the flip. New `show3DEdge` parameter (and related options) let you tune the look.
- **Deeper perspective:** Increased the default depth perspective transform for a more pronounced 3D feel.
- **Curve fixes:** Refined animation curves for smoother, more natural flip transitions.
- **Removed card collection animation:** Simplified the API by dropping the card-collection entrance animation.
- **Animation rewrite and hardening:** Internally rewrote and optimised the animation logic; improved reliability when flips are interrupted or rapidly triggered.

## 2.0.0

Animation, gestures, and reliability:

- **Smoother timing:** The main flip uses ease-in-out. After the halfway point, completion runs with a linear curve so the end of the rotation does not feel doubly eased. New **`completionPhaseScale`** (default **1.35**) stretches the second half of the flip; default **`animationDuration`** is **1000 ms**. How long completion takes scales with how much of the flip is left and how fast you flicked, clamped between **100 ms** and **6000 ms**. Keyboard-triggered flips use a straight `forward()` on the controller.
- **Less jumpiness mid-flip:** Vertical correction after the midpoint eases in over a short window instead of jumping in one step. The blend ramp is wider so auto-complete feels steadier.
- **Lifting your finger always finishes or cancels the flip:** Past the visual halfway point, or past **`thresholdValue`** before halfway → the flip completes. Otherwise → it springs back to the start. You no longer get stuck after release just because an internal animation guard was active.
- **Releases between threshold and halfway still complete:** If you let go past **`thresholdValue`** but before the visual halfway point, the animation still runs to the end. The deck order still updates when the animation crosses the true halfway point. Completion is scheduled immediately (not deferred in a microtask) so the deck does not sit half-committed with flags set and nothing moving.
- **Recovery when the second half does not start:** A short watchdog (~72 ms) retries starting completion if it never attaches. Internal flags clear when a flip finishes or when **`cardData`** changes; completion gates reset if scheduling fails.
- **Stable card widgets:** The top card’s widget is reused when it moves behind the stack so keys and state stay consistent. **`cardBuilder`** docs recommend **`ValueKey`** (or similar) on your data **`index`** or another stable id-not only on **`visibleIndex`**.
- **Bugfix:** Removed a debounce path that could mark the card as switched without actually reordering the list.
- **Documentation:** Class-level notes on how main easing and completion animations work together.

## 1.0.0

- **First stable release**  
  Introduced a polished and reliable swipeable card flipping solution:
  - Smooth flipping animations with refined transitions.
  - Enhanced customization options for scaling, offsets, and card reordering.
  - Better performance and stability.

## 0.0.1

- **Initial Release:**  
  Debut of the Flip Card Swiper with:
  - Vertical flipping animations for a deck of cards.
  - Mid-animation card reorder for continuous looping.
  - Basic customization of scale and offsets.
  - Integrated haptic feedback to enhance user interaction.

  Compatible with Android and iOS, enabling in-app gesture-driven navigation through card sets.
