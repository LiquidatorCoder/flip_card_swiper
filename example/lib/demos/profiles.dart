import 'package:flip_card_swiper/flip_card_swiper.dart';
import 'package:flutter/material.dart';

import '../demo_page.dart';

typedef _Person = ({String name, String role, List<String> skills, Color color});

/// Paper-thin cards. Swiping down brings the previous card back.
class ProfilesDemo extends StatelessWidget {
  const ProfilesDemo({super.key});

  static const List<_Person> _people = [
    (name: 'Alex Kim', role: 'Product designer', skills: ['Figma', 'Motion', 'iOS'], color: Color(0xFF6A4CFF)),
    (name: 'Sara Chen', role: 'Backend engineer', skills: ['Go', 'Postgres', 'gRPC'], color: Color(0xFF00796B)),
    (name: 'Jordan Lee', role: 'ML researcher', skills: ['PyTorch', 'Vision', 'Audio'], color: Color(0xFFC2410C)),
    (name: 'Maya Patel', role: 'iOS developer', skills: ['Swift', 'Metal', 'Flutter'], color: Color(0xFF1D4ED8)),
    (name: 'Luca Rossi', role: 'DevOps engineer', skills: ['AWS', 'Terraform', 'CI'], color: Color(0xFF475569)),
  ];

  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'Profile Cards',
      cardCount: _people.length,
      builder: (controller, onCardChange) => FlipCardSwiper<_Person>(
        controller: controller,
        cardData: _people,
        onCardChange: onCardChange,
        enableSwipeBack: true,
        semanticsHint: 'Swipe up for the next person, down for the previous one.',
        cardEdgeThickness: 0,
        cardBuilder: (context, index, visibleIndex) => _ProfileCard(key: ValueKey(index), person: _people[index]),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({super.key, required this.person});

  final _Person person;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool dark = colors.brightness == Brightness.dark;
    final Color accent = dark ? Color.lerp(person.color, Colors.white, 0.45)! : person.color;
    return Container(
      width: 312,
      height: 204,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color.lerp(person.color, dark ? const Color(0xFF1C1D22) : Colors.white, dark ? 0.78 : 0.88),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: person.color,
                child: Text(
                  person.name.split(' ').map((word) => word[0]).join(),
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.name,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    Text(person.role, style: TextStyle(color: colors.onSurfaceVariant, fontSize: 14)),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final String skill in person.skills)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    skill,
                    style: TextStyle(color: accent, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
