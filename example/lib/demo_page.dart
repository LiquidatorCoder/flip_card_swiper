import 'package:flip_card_swiper/flip_card_swiper.dart';
import 'package:flutter/material.dart';

/// The frame around every demo: the deck, where you are in it, and buttons that flip it
/// through a [FlipCardSwiperController].
class DemoPage extends StatefulWidget {
  const DemoPage({
    super.key,
    required this.title,
    required this.cardCount,
    required this.builder,
    this.background,
    this.brightness,
    this.actions,
    this.settings,
    this.controller,
  });

  final String title;
  final int cardCount;

  /// Builds the swiper. Pass both arguments on to it.
  final Widget Function(FlipCardSwiperController controller, ValueChanged<int> onCardChange) builder;

  final Color? background;

  /// Defaults to the brightness of the app.
  final Brightness? brightness;
  final List<Widget>? actions;

  /// Shown under the deck.
  final Widget? settings;
  final FlipCardSwiperController? controller;

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  late final FlipCardSwiperController _controller = widget.controller ?? FlipCardSwiperController();
  int _index = 0;

  @override
  void didUpdateWidget(DemoPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // New data restarts the stack at its first card, without calling onCardChange.
    if (oldWidget.cardCount != widget.cardCount) _index = 0;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData base = Theme.of(context);
    final Brightness brightness = widget.brightness ?? base.brightness;
    final ThemeData theme = brightness == base.brightness
        ? base
        : ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF3D5AFE),
              brightness: brightness,
              dynamicSchemeVariant: DynamicSchemeVariant.neutral,
            ),
          );
    final Widget deck = widget.builder(_controller, (index) => setState(() => _index = index));
    final Widget controls = _Controls(controller: _controller, index: _index, count: widget.cardCount);
    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: widget.background,
        appBar: AppBar(
          title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          scrolledUnderElevation: 0,
          actions: widget.actions,
        ),
        body: SafeArea(
          child: widget.settings == null
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [deck, const SizedBox(height: 40), controls]),
                )
              : Column(
                  children: [
                    Expanded(child: Center(child: deck)),
                    controls,
                    Expanded(child: widget.settings!),
                  ],
                ),
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.controller, required this.index, required this.count});

  final FlipCardSwiperController controller;
  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool canFlip = count > 1;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton.filledTonal(
            key: const Key('previous-card'),
            tooltip: 'Previous card',
            onPressed: canFlip ? controller.flipToPrevious : null,
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
          ),
          SizedBox(
            width: 168,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  count == 0 ? 'No cards' : '${index + 1} / $count',
                  key: const Key('card-counter'),
                  style: TextStyle(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 10),
                ExcludeSemantics(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (int i = 0; i < count; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOut,
                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                          width: i == index ? 18 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: i == index ? colors.onSurface : colors.outline,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            key: const Key('next-card'),
            tooltip: 'Next card',
            onPressed: canFlip ? controller.flipToNext : null,
            icon: const Icon(Icons.keyboard_arrow_up_rounded),
          ),
        ],
      ),
    );
  }
}

/// A darker shade of [color], for the side of a card.
Color edgeOf(Color color) => Color.lerp(color, Colors.black, 0.35)!;
