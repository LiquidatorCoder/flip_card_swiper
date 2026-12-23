<h1 align="center">Flip Card Swiper</h1>

<p align="center">
  <b>Swipeable cards with flip animations, optional haptics, and a simple API.</b>
</p><br>

<p align="center">
  <a href="https://flutter.dev">
    <img src="https://img.shields.io/badge/Platform-Flutter-02569B?logo=flutter" alt="Platform" />
  </a>
  <a href="https://pub.dev/packages/flip_card_swiper">
    <img src="https://img.shields.io/pub/v/flip_card_swiper.svg" alt="Pub Package" />
  </a>
  <a href="https://github.com/LiquidatorCoder/flip_card_swiper/actions/workflows/ci.yml">
    <img src="https://github.com/LiquidatorCoder/flip_card_swiper/actions/workflows/ci.yml/badge.svg" alt="CI" />
  </a>
  <a href="https://opensource.org/licenses/MIT">
    <img src="https://img.shields.io/github/license/LiquidatorCoder/flip_card_swiper?color=red" alt="License: MIT" />
  </a>
  <a href="https://www.paypal.me/codenameakshay">
    <img src="https://img.shields.io/badge/Donate-PayPal-00457C?logo=paypal" alt="Donate" />
  </a>
</p><br>

<p align="center">
  <a href="#features">Features</a> •
  <a href="#installation">Installation</a> •
  <a href="#usage">Usage</a> •
  <a href="#changelog">Changelog</a> •
  <a href="#license">License</a> •
  <a href="#bugs-or-requests">Bugs or Requests</a>
</p><br>

---

| ![A tall travel card flipping over, with a thick edge](https://raw.githubusercontent.com/LiquidatorCoder/flip_card_swiper/main/screenshots/3d.webp) | ![A credit card with rounded corners flipping over](https://raw.githubusercontent.com/LiquidatorCoder/flip_card_swiper/main/screenshots/credit.webp) | ![A flat news card flipping over](https://raw.githubusercontent.com/LiquidatorCoder/flip_card_swiper/main/screenshots/minimal.webp) |
| --- | --- | --- |
| **Tall and thick** | **Rounded edge** | **Flat and fast** |

---

## Features

- **A real 3D flip.** The card has thickness, follows your corner radius, catches the light as it tilts and shades the card below. The last frame of a flip is the first frame of the next stack, so nothing pops.
- **Gestures that always resolve.** The card follows the finger, picks up its speed on release, and can be caught mid-air. A quick flick is enough; one drag never flips more than one card.
- **Back as well as forward.** Set `enableSwipeBack` to bring the previous card back by swiping down, or call `flipToPrevious()`.
- **Control from code.** A `FlipCardSwiperController` flips, goes back, jumps to a card and tells you where you are.
- **Your cards stay alive.** Cards keep their `State`, and the next one is built before it is needed, so images are loaded and nothing stutters mid-flip.
- **Accessible.** Works with screen readers, arrow keys and the system's reduce-motion setting. Only the top card can be read, focused or tapped. Every announcement can be translated.
- **No dependencies.** Android, iOS, web, macOS, Windows and Linux.

## Installation

```bash
flutter pub add flip_card_swiper
```

## Usage

```dart
import 'package:flip_card_swiper/flip_card_swiper.dart';
import 'package:flutter/material.dart';

class Deck extends StatelessWidget {
  const Deck({super.key});

  static const cards = [Colors.blue, Colors.red, Colors.green, Colors.orange];

  @override
  Widget build(BuildContext context) {
    return FlipCardSwiper<Color>(
      cardData: cards,
      onCardChange: (index) => debugPrint('Now showing card $index'),
      cardBorderRadius: BorderRadius.circular(16),
      cardEdgeColorBuilder: (index) => Color.lerp(cards[index], Colors.black, 0.35)!,
      cardBuilder: (context, index, visibleIndex) => Container(
        key: ValueKey(index),
        width: 300,
        height: 200,
        decoration: BoxDecoration(
          color: cards[index],
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}
```

Give the swiper some room: a card rises above the stack as it flips. If your cards are taller than about 220 px, raise `maxDragDistance` to at least their height so that they clear the stack.

### Flip from code

```dart
final controller = FlipCardSwiperController();

FlipCardSwiper<Item>(controller: controller, cardData: items, cardBuilder: buildCard);

controller.flipToNext();
controller.flipToPrevious();
controller.jumpTo(3); // no animation
controller.currentIndex; // null while no swiper uses the controller
```

The flips return `false` and do nothing while a finger is on the stack or an animation is running, so a timer can auto-play the stack without ever fighting the user:

```dart
class _AutoPlayDeckState extends State<AutoPlayDeck> {
  final controller = FlipCardSwiperController();
  late final Timer timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 5), (_) => controller.flipToNext());
  }

  @override
  void dispose() {
    timer.cancel(); // The controller itself needs no dispose.
    super.dispose();
  }

  // ...
}
```

### Change the cards

Pass a new list and the stack restarts at its first card. To load more cards while the user swipes, set `keepTopCardOnDataChange: true`: the current card stays on top, keeps its state, and a running flip is not interrupted. Items are compared with `==`.

### Options

| Option | Default | |
| --- | --- | --- |
| `animationDuration` | 600 ms | A whole flip. |
| `completionPhaseScale` | `1` | Stretches the part after the finger lets go. |
| `maxDragDistance` | `220` | Finger travel of a whole flip, and how high the card rises. |
| `thresholdValue` | `0.3` | Progress past which letting go finishes the flip. |
| `enableSwipeBack` | `false` | Swipe down for the previous card. |
| `dragDownLimit` | `-40` | How far the stack can be pulled down when `enableSwipeBack` is off. |
| `enableGestures` | `true` | Turn off to flip only from code, keyboard and screen readers. |
| `enableHaptics` | `true` | |
| `initialIndex` | `0` | The card that starts on top. |
| `perspectiveDepth` | `0.002` | `0.001` is subtle, `0.004` dramatic. Taller cards need less. |
| `flipShading` | `0.12` | Strength of the light and shade. `0` turns it off. |
| `cardEdgeThickness` | `6` | Thickness of a card. `0` for paper-thin. |
| `cardEdgeColorBuilder` | white | The color of each card's side. |
| `cardBorderRadius` | none | Your cards' corner radius, so the side follows it. |
| `secondCard…`, `thirdCard…` | | Offset and scale of the cards underneath. |
| `semanticsLabel`, `semanticsHint`, `semanticsValueBuilder` | English | What screen readers say. |

See the [API reference](https://pub.dev/documentation/flip_card_swiper/latest/) for the rest.

## Example and tests

The [example](example/lib) app has six styles and a playground where every setting has a slider.

```bash
flutter test                                   # package tests
cd example && flutter test integration_test -d <simulator-id>   # e2e on a device or simulator
```

The e2e suite drives every example (slow drags, flings, flicks, cancels, pull-down, swipe back, rapid swipes, wrap-around, keyboard, screen reader) and prints `METRIC` lines with latency and frame timings.

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for version history.

## License

```
MIT License

Copyright (c) 2024 Abhay Maurya

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## Bugs or Requests

- [Report a bug](https://github.com/LiquidatorCoder/flip_card_swiper/issues/new).
- [Request a feature](https://github.com/LiquidatorCoder/flip_card_swiper/issues/new).
- Pull requests are welcome.
