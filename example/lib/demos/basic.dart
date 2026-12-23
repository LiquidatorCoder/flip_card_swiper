import 'package:flip_card_swiper/flip_card_swiper.dart';
import 'package:flutter/material.dart';

import '../demo_page.dart';

/// The default look, with cards added and removed while the app runs.
class BasicDemo extends StatefulWidget {
  const BasicDemo({super.key});

  @override
  State<BasicDemo> createState() => _BasicDemoState();
}

class _BasicDemoState extends State<BasicDemo> {
  static const List<Color> _all = [
    Color(0xFF3D5AFE),
    Color(0xFFFF5470),
    Color(0xFF00A884),
    Color(0xFFF59E0B),
    Color(0xFF7C4DFF),
    Color(0xFF0091EA),
    Color(0xFFE64A19),
    Color(0xFF43A047),
    Color(0xFFC2185B),
    Color(0xFF455A64),
  ];

  List<Color> _cards = _all;

  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'Basic',
      cardCount: _cards.length,
      actions: [
        IconButton(
          key: const Key('remove-card'),
          tooltip: 'Remove last card',
          icon: const Icon(Icons.playlist_remove_rounded),
          onPressed: _cards.isEmpty ? null : () => setState(() => _cards = _cards.sublist(0, _cards.length - 1)),
        ),
        IconButton(
          key: const Key('reset-cards'),
          tooltip: 'Restore all cards',
          icon: const Icon(Icons.refresh_rounded),
          onPressed: () => setState(() => _cards = _all),
        ),
      ],
      builder: (controller, onCardChange) => FlipCardSwiper<Color>(
        controller: controller,
        cardData: _cards,
        onCardChange: onCardChange,
        cardBorderRadius: BorderRadius.circular(16),
        cardEdgeColorBuilder: (index) => edgeOf(_cards[index]),
        cardBuilder: (context, index, visibleIndex) => Container(
          key: ValueKey(index),
          width: 300,
          height: 200,
          padding: const EdgeInsets.all(22),
          alignment: Alignment.bottomLeft,
          decoration: BoxDecoration(color: _cards[index], borderRadius: BorderRadius.circular(16)),
          child: Text(
            'Card ${index + 1}',
            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.5),
          ),
        ),
      ),
    );
  }
}
