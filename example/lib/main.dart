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
    _Example('Basic', 'Defaults, live data', Icons.layers_rounded, [
      Color(0xFF3D5AFE),
      Color(0xFFFF5470),
      Color(0xFF00A884),
    ], BasicDemo()),
    _Example('Credit Cards', 'Rounded edge', Icons.contactless_outlined, [
      Color(0xFF3A3F4F),
      Color(0xFF7550F5),
      Color(0xFF0FA37F),
    ], CreditCardsDemo()),
    _Example('Flash Cards', 'Tap to reveal', Icons.lightbulb_outline_rounded, [
      Color(0xFFFFFFFF),
      Color(0xFFCBD3E1),
      Color(0xFFABB6C9),
    ], FlashCardsDemo()),
    _Example('Travel', 'Tall and thick', Icons.landscape_rounded, [
      Color(0xFFF26B4E),
      Color(0xFF7CC6F5),
      Color(0xFF6FA66F),
    ], TravelDemo()),
    _Example('Profile Cards', 'Swipe back', Icons.person_rounded, [
      Color(0xFF6A4CFF),
      Color(0xFF00897B),
      Color(0xFFD9480F),
    ], ProfilesDemo()),
    _Example('Minimal News', 'Flat and fast', Icons.article_outlined, [
      Color(0xFFFFFFFF),
      Color(0xFFD2D2D6),
      Color(0xFFB2B2B8),
    ], NewsDemo()),
  ];

  static const _Example _playground = _Example('Playground', 'Every setting, on a live deck', Icons.tune_rounded, [
    Color(0xFF00A396),
    Color(0xFFE93B66),
    Color(0xFFEAA400),
  ], PlaygroundDemo());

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
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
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
            SliverPadding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.paddingOf(context).bottom),
              sliver: const SliverToBoxAdapter(child: _ExampleTile(example: _playground, wide: true)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Example {
  const _Example(this.title, this.subtitle, this.icon, this.colors, this.page);

  final String title;
  final String subtitle;
  final IconData icon;

  /// Top, second and third card of the tile's picture.
  final List<Color> colors;
  final Widget page;
}

class _ExampleTile extends StatelessWidget {
  const _ExampleTile({required this.example, this.wide = false});

  final _Example example;

  /// Lays the picture out beside the text instead of above it.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Widget picture = _DeckPicture(colors: example.colors, icon: example.icon);
    final Widget text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
    );
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => example.page)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
          child: wide
              ? Row(
                  children: [
                    SizedBox(width: 96, height: 72, child: picture),
                    const SizedBox(width: 16),
                    Expanded(child: text),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: picture),
                    const SizedBox(height: 12),
                    text,
                  ],
                ),
        ),
      ),
    );
  }
}

/// A small still of a deck at rest.
class _DeckPicture extends StatelessWidget {
  const _DeckPicture({required this.colors, required this.icon});

  final List<Color> colors;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final Color outline = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.12);
    final Color ink = colors.first.computeLuminance() > 0.5 ? const Color(0xFF3D4452) : Colors.white;
    return Stack(
      children: [
        for (int i = 2; i >= 0; i--)
          Positioned.fill(
            top: 12.0 - 6 * i,
            bottom: 6.0 * i,
            left: 6.0 * i,
            right: 6.0 * i,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors[i],
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: outline),
              ),
              child: i == 0 ? Icon(icon, color: ink, size: 26) : null,
            ),
          ),
      ],
    );
  }
}
