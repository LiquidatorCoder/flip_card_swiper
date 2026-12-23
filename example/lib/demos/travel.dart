import 'package:flip_card_swiper/flip_card_swiper.dart';
import 'package:flutter/material.dart';

import '../demo_page.dart';

/// Sky from top to horizon, the sun, and three ridges from far to near.
typedef _Place = ({String city, String country, List<Color> sky, Color sun, Offset sunAt, List<Color> ridges});

/// Tall cards with a slow flip and a thick edge.
class TravelDemo extends StatelessWidget {
  const TravelDemo({super.key});

  static const List<_Place> _places = [
    (
      city: 'Kyoto',
      country: 'Japan',
      sky: [Color(0xFFF9C784), Color(0xFFF26B4E)],
      sun: Color(0xFFFFF1D6),
      sunAt: Offset(0.72, 0.34),
      ridges: [Color(0xFFC8433A), Color(0xFF8E2B38), Color(0xFF4F1B2E)],
    ),
    (
      city: 'Santorini',
      country: 'Greece',
      sky: [Color(0xFF7CC6F5), Color(0xFFDDF1FB)],
      sun: Color(0xFFFFFFFF),
      sunAt: Offset(0.26, 0.3),
      ridges: [Color(0xFF4E9ED4), Color(0xFF2A72B5), Color(0xFF123F75)],
    ),
    (
      city: 'Machu Picchu',
      country: 'Peru',
      sky: [Color(0xFFB9E3C6), Color(0xFFF5F3C8)],
      sun: Color(0xFFFFE08A),
      sunAt: Offset(0.6, 0.26),
      ridges: [Color(0xFF6FA66F), Color(0xFF3B7A4F), Color(0xFF17452F)],
    ),
    (
      city: 'Marrakech',
      country: 'Morocco',
      sky: [Color(0xFFFFD9A0), Color(0xFFF7A35C)],
      sun: Color(0xFFFF6B3D),
      sunAt: Offset(0.36, 0.4),
      ridges: [Color(0xFFE07B39), Color(0xFFB04E22), Color(0xFF6B2A16)],
    ),
    (
      city: 'Reykjavik',
      country: 'Iceland',
      sky: [Color(0xFF0D1B3E), Color(0xFF2F8F83)],
      sun: Color(0xFFE8F6F3),
      sunAt: Offset(0.8, 0.22),
      ridges: [Color(0xFF1F5A6B), Color(0xFF143A52), Color(0xFF0A1D33)],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'Travel',
      cardCount: _places.length,
      background: const Color(0xFF101116),
      brightness: Brightness.dark,
      builder: (controller, onCardChange) => FlipCardSwiper<_Place>(
        controller: controller,
        cardData: _places,
        onCardChange: onCardChange,
        animationDuration: const Duration(milliseconds: 850),
        maxDragDistance: 350, // Lifts a card this tall clear of the deck.
        earlyLiftBoost: 0.15,
        perspectiveDepth: 0.0014, // The taller the card, the stronger this looks.
        flipShading: 0.22,
        cardEdgeThickness: 9,
        cardBorderRadius: BorderRadius.circular(24),
        cardEdgeColorBuilder: (index) => Color.lerp(_places[index].ridges.last, Colors.white, 0.18)!,
        cardBuilder: (context, index, visibleIndex) => _PlaceCard(key: ValueKey(index), place: _places[index]),
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({super.key, required this.place});

  final _Place place;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: CustomPaint(
        painter: _LandscapePainter(place),
        child: SizedBox(
          width: 268,
          height: 340,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  place.city,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    height: 1.1,
                  ),
                ),
                Text(place.country, style: const TextStyle(color: Colors.white, fontSize: 16)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LandscapePainter extends CustomPainter {
  const _LandscapePainter(this.place);

  final _Place place;

  /// Heights of each ridge line from left to right, as fractions of the card.
  static const List<List<double>> _heights = [
    [0.62, 0.46, 0.58, 0.40, 0.54],
    [0.66, 0.70, 0.54, 0.66, 0.58],
    [0.74, 0.66, 0.72, 0.68, 0.76],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: place.sky,
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.65],
        ).createShader(rect),
    );
    canvas.drawCircle(place.sunAt.scale(size.width, size.height), size.width * 0.13, Paint()..color = place.sun);

    for (int r = 0; r < _heights.length; r++) {
      final List<double> h = _heights[r];
      final double step = size.width / (h.length - 1);
      final Path ridge = Path()..moveTo(0, h[0] * size.height);
      for (int i = 1; i < h.length; i++) {
        final double x = step * i;
        ridge.cubicTo(x - step / 2, h[i - 1] * size.height, x - step / 2, h[i] * size.height, x, h[i] * size.height);
      }
      ridge
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(ridge, Paint()..color = place.ridges[r]);
    }
  }

  @override
  bool shouldRepaint(_LandscapePainter old) => old.place != place;
}
