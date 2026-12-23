# flip_card_swiper example

Six styles of card stack and a playground where every setting has a slider.

| Demo | Shows |
| --- | --- |
| [Basic](lib/demos/basic.dart) | The defaults, and cards removed and restored at runtime |
| [Credit Cards](lib/demos/credit_cards.dart) | `cardBorderRadius` with a physical edge |
| [Flash Cards](lib/demos/flash_cards.dart) | Stateful cards that handle taps |
| [Travel](lib/demos/travel.dart) | Tall cards, a thick edge and a slow flip |
| [Profile Cards](lib/demos/profiles.dart) | `enableSwipeBack` |
| [Minimal News](lib/demos/news.dart) | A flat, fast flip |
| [Playground](lib/demos/playground.dart) | Live settings, and auto-play with a controller |

[demo_page.dart](lib/demo_page.dart) shows how to drive a stack with previous / next buttons.

```bash
flutter run
flutter test integration_test -d <device-id>   # end-to-end tests
```
