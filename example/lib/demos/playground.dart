import 'dart:async';

import 'package:flip_card_swiper/flip_card_swiper.dart';
import 'package:flutter/material.dart';

import '../demo_page.dart';

/// Try the settings on a live deck, including auto-play with a controller and a timer.
class PlaygroundDemo extends StatefulWidget {
  const PlaygroundDemo({super.key});

  @override
  State<PlaygroundDemo> createState() => _PlaygroundDemoState();
}

class _PlaygroundDemoState extends State<PlaygroundDemo> {
  static const List<Color> _cards = [
    Color(0xFF00A396),
    Color(0xFFE93B66),
    Color(0xFFEAA400),
    Color(0xFF5B5BD6),
    Color(0xFF2B8A3E),
  ];

  final FlipCardSwiperController _controller = FlipCardSwiperController();
  Timer? _autoPlay;

  double _duration = 600;
  double _perspective = 0.002;
  double _edge = 8;
  double _corner = 20;
  double _shading = 0.2;
  bool _swipeBack = true;

  void _setAutoPlay(bool on) {
    setState(() {
      _autoPlay?.cancel();
      // flipToNext does nothing while the user is touching the deck.
      _autoPlay = on ? Timer.periodic(const Duration(seconds: 2), (_) => _controller.flipToNext()) : null;
    });
  }

  @override
  void dispose() {
    _autoPlay?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(_corner);
    return DemoPage(
      title: 'Playground',
      cardCount: _cards.length,
      controller: _controller,
      builder: (controller, onCardChange) => FlipCardSwiper<Color>(
        controller: controller,
        cardData: _cards,
        onCardChange: onCardChange,
        animationDuration: Duration(milliseconds: _duration.round()),
        perspectiveDepth: _perspective,
        flipShading: _shading,
        cardEdgeThickness: _edge,
        cardBorderRadius: radius,
        enableSwipeBack: _swipeBack,
        cardEdgeColorBuilder: (index) => edgeOf(_cards[index]),
        cardBuilder: (context, index, visibleIndex) => Container(
          key: ValueKey(index),
          width: 280,
          height: 176,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: _cards[index], borderRadius: radius),
          child: Text(
            '${index + 1}',
            style: const TextStyle(color: Colors.white, fontSize: 64, fontWeight: FontWeight.w800, letterSpacing: -2),
          ),
        ),
      ),
      settings: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        children: [
          _Setting('Duration', '${_duration.round()} ms', _duration, 200, 1500, (v) => _duration = v, setState),
          _Setting(
            'Perspective',
            _perspective.toStringAsFixed(4),
            _perspective,
            0.0005,
            0.005,
            (v) => _perspective = v,
            setState,
          ),
          _Setting('Edge', '${_edge.round()} px', _edge, 0, 24, (v) => _edge = v, setState),
          _Setting('Corners', '${_corner.round()} px', _corner, 0, 60, (v) => _corner = v, setState),
          _Setting('Shading', '${(_shading * 100).round()}%', _shading, 0, 1, (v) => _shading = v, setState),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Swipe down to go back'),
            value: _swipeBack,
            onChanged: (value) => setState(() => _swipeBack = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Auto-play'),
            value: _autoPlay != null,
            onChanged: _setAutoPlay,
          ),
        ],
      ),
    );
  }
}

class _Setting extends StatelessWidget {
  const _Setting(this.label, this.text, this.value, this.min, this.max, this.apply, this.setState);

  final String label;
  final String text;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> apply;
  final StateSetter setState;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 92, child: Text(label)),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            label: text,
            semanticFormatterCallback: (_) => '$label $text',
            onChanged: (v) => setState(() => apply(v)),
          ),
        ),
        SizedBox(
          width: 64,
          child: Text(
            text,
            textAlign: TextAlign.end,
            style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
          ),
        ),
      ],
    );
  }
}
