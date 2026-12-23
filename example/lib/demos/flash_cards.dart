import 'package:flip_card_swiper/flip_card_swiper.dart';
import 'package:flutter/material.dart';

import '../demo_page.dart';

typedef _Question = ({String topic, String question, String answer, Color color});

/// Stateful cards that handle taps themselves. A card keeps its State while it is in the
/// visible stack, so dragging or cancelling never hides a revealed answer.
class FlashCardsDemo extends StatelessWidget {
  const FlashCardsDemo({super.key});

  static const List<_Question> _questions = [
    (
      topic: 'Algorithms',
      question: 'What is the time\ncomplexity of\nbinary search?',
      answer: 'O(log n)',
      color: Color(0xFF1B7F4B),
    ),
    (
      topic: 'Principles',
      question: 'What does\nDRY stand for?',
      answer: "Don't Repeat\nYourself",
      color: Color(0xFF1F5FBF),
    ),
    (
      topic: 'Concepts',
      question: 'What is a\nclosure?',
      answer: 'A function that\ncaptures its scope',
      color: Color(0xFF7B3FB5),
    ),
    (
      topic: 'OOP',
      question: 'Name the four\npillars of OOP',
      answer: 'Encapsulation, abstraction,\ninheritance, polymorphism',
      color: Color(0xFFB4235A),
    ),
    (
      topic: 'Concurrency',
      question: 'What is a\ndeadlock?',
      answer: 'Threads waiting on\neach other forever',
      color: Color(0xFFB8460E),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'Flash Cards',
      cardCount: _questions.length,
      background: const Color(0xFFE3E7EF),
      brightness: Brightness.light,
      builder: (controller, onCardChange) => FlipCardSwiper<_Question>(
        controller: controller,
        cardData: _questions,
        onCardChange: onCardChange,
        animationDuration: const Duration(milliseconds: 480),
        perspectiveDepth: 0.003,
        cardEdgeThickness: 3,
        cardBorderRadius: BorderRadius.circular(18),
        cardEdgeColorBuilder: (_) => const Color(0xFFB4BBC8),
        cardBuilder: (context, index, visibleIndex) => _FlashCard(key: ValueKey(index), question: _questions[index]),
      ),
    );
  }
}

class _FlashCard extends StatefulWidget {
  const _FlashCard({super.key, required this.question});

  final _Question question;

  @override
  State<_FlashCard> createState() => _FlashCardState();
}

class _FlashCardState extends State<_FlashCard> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final _Question q = widget.question;
    const Duration duration = Duration(milliseconds: 200);
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: () => setState(() => _revealed = !_revealed),
        child: AnimatedContainer(
          duration: duration,
          width: 300,
          height: 208,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _revealed ? q.color : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _revealed ? q.color : const Color(0xFFC3C9D4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                q.topic,
                style: TextStyle(color: _revealed ? Colors.white : q.color, fontSize: 13, fontWeight: FontWeight.w700),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedSwitcher(
                    duration: duration,
                    layoutBuilder: (current, previous) =>
                        Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
                    child: Text(
                      _revealed ? q.answer : q.question,
                      key: ValueKey(_revealed),
                      style: TextStyle(
                        color: _revealed ? Colors.white : const Color(0xFF1D2129),
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        height: 1.25,
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                _revealed ? 'Tap to hide' : 'Tap to reveal',
                style: TextStyle(color: _revealed ? Colors.white70 : const Color(0xFF6B7280), fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
