import 'package:flip_card_swiper/flip_card_swiper.dart';
import 'package:flutter/material.dart';

import '../demo_page.dart';

typedef _Story = ({String section, String headline, String minutes});

/// Flat cards and a fast, shallow flip, with no edge and no shading.
class NewsDemo extends StatelessWidget {
  const NewsDemo({super.key});

  static const List<_Story> _stories = [
    (section: 'Technology', headline: 'The quiet return of the pocket-sized phone', minutes: '3 min'),
    (section: 'Science', headline: 'What a decade of listening to whales taught us', minutes: '6 min'),
    (section: 'Design', headline: 'Why good interfaces feel heavier than they are', minutes: '4 min'),
    (section: 'Business', headline: 'Small bakeries are winning the breakfast war', minutes: '5 min'),
    (section: 'Health', headline: 'A short walk after lunch beats a long one at night', minutes: '2 min'),
  ];

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return DemoPage(
      title: 'Minimal News',
      cardCount: _stories.length,
      background: colors.surfaceContainerHigh,
      builder: (controller, onCardChange) => FlipCardSwiper<_Story>(
        controller: controller,
        cardData: _stories,
        onCardChange: onCardChange,
        animationDuration: const Duration(milliseconds: 420),
        perspectiveDepth: 0.001,
        flipShading: 0,
        cardEdgeThickness: 0,
        cardBuilder: (context, index, visibleIndex) {
          final _Story story = _stories[index];
          final TextStyle small = TextStyle(color: colors.onSurfaceVariant, fontSize: 13);
          return Container(
            key: ValueKey(index),
            width: 320,
            height: 200,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    story.headline,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                      height: 1.2,
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(child: Text(story.section, style: small)),
                    Text(story.minutes, style: small),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
