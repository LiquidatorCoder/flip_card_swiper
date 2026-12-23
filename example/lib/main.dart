import 'package:flutter/material.dart';

import 'demos/basic.dart';
import 'demos/credit_cards.dart';
import 'demos/flash_cards.dart';
import 'demos/news.dart';
import 'demos/playground.dart';
import 'demos/profiles.dart';
import 'demos/travel.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness brightness) => ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF3D5AFE),
        brightness: brightness,
        dynamicSchemeVariant: DynamicSchemeVariant.neutral,
      ),
    );
    return MaterialApp(
      title: 'Flip Card Swiper',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      home: const ExamplesHome(),
    );
  }
}

class ExamplesHome extends StatelessWidget {
  const ExamplesHome({super.key});

  static const List<_Example> _examples = [
    _Example('Basic', 'Defaults, live data', [Color(0xFF3D5AFE), Color(0xFFFF5470), Color(0xFFFFB020)], BasicDemo()),
    _Example('Credit Cards', 'Rounded edge', [
      Color(0xFF23262F),
      Color(0xFF7A5CFF),
      Color(0xFF0FA37F),
    ], CreditCardsDemo()),
    _Example('Flash Cards', 'Tap to reveal', [
      Color(0xFF1B7F4B),
      Color(0xFF1F5FBF),
      Color(0xFF7B3FB5),
    ], FlashCardsDemo()),
    _Example('Travel Destinations', 'Deep perspective', [
      Color(0xFFE4572E),
      Color(0xFF2D7DD2),
      Color(0xFF2E294E),
    ], TravelDemo()),
    _Example('Profile Cards', 'Swipe back', [Color(0xFF6A4CFF), Color(0xFF00897B), Color(0xFFD9480F)], ProfilesDemo()),
    _Example('Minimal News', 'Flat and fast', [Color(0xFF5F6368), Color(0xFF9AA0A6), Color(0xFFC4C7CC)], NewsDemo()),
    _Example('Playground', 'Every setting', [
      Color(0xFF00B8A9),
      Color(0xFFF6416C),
      Color(0xFFFFDE7D),
    ], PlaygroundDemo()),
  ];

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              sliver: SliverToBoxAdapter(
                child: Text(
                  'Flip Card Swiper',
                  style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.8),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.paddingOf(context).bottom),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 240,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  // Room for two lines of text at any text size.
                  mainAxisExtent: 96 + MediaQuery.textScalerOf(context).scale(56),
                ),
                itemCount: _examples.length,
                itemBuilder: (context, i) => _ExampleTile(example: _examples[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Example {
  const _Example(this.title, this.subtitle, this.colors, this.page);

  final String title;
  final String subtitle;

  /// Top, second and third card of the tile's picture.
  final List<Color> colors;
  final Widget page;
}

class _ExampleTile extends StatelessWidget {
  const _ExampleTile({required this.example});

  final _Example example;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => example.page)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _DeckPicture(colors: example.colors)),
              const SizedBox(height: 12),
              Text(
                example.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                example.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small still of a deck at rest.
class _DeckPicture extends StatelessWidget {
  const _DeckPicture({required this.colors});

  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 1.5,
        child: Stack(
          children: [
            for (int i = 2; i >= 0; i--)
              Positioned.fill(
                top: 12.0 - 6 * i,
                bottom: 6.0 * i,
                left: 5.0 * i,
                right: 5.0 * i,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: colors[i], borderRadius: BorderRadius.circular(8)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
