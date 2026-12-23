import 'package:flip_card_swiper/flip_card_swiper.dart';
import 'package:flutter/material.dart';

import '../demo_page.dart';

typedef _Account = ({String plan, String number, String expiry, List<Color> colors});

/// Rounded cards with a physical edge: [FlipCardSwiper.cardBorderRadius] makes the edge
/// follow the corners.
class CreditCardsDemo extends StatelessWidget {
  const CreditCardsDemo({super.key});

  static const List<_Account> _accounts = [
    (plan: 'Everyday', number: '4021', expiry: '08/29', colors: [Color(0xFF3A3F4F), Color(0xFF1B1D25)]),
    (plan: 'Travel', number: '7718', expiry: '03/30', colors: [Color(0xFF8E6BFF), Color(0xFF4B2BD6)]),
    (plan: 'Savings', number: '3340', expiry: '11/28', colors: [Color(0xFF1BC49A), Color(0xFF067A63)]),
    (plan: 'Business', number: '9052', expiry: '06/31', colors: [Color(0xFFFF9A5A), Color(0xFFD94A1E)]),
  ];

  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'Credit Cards',
      cardCount: _accounts.length,
      background: const Color(0xFF0E0F13),
      brightness: Brightness.dark,
      builder: (controller, onCardChange) => FlipCardSwiper<_Account>(
        controller: controller,
        cardData: _accounts,
        onCardChange: onCardChange,
        animationDuration: const Duration(milliseconds: 700),
        cardEdgeThickness: 5,
        cardBorderRadius: BorderRadius.circular(20),
        cardEdgeColorBuilder: (index) => Color.lerp(_accounts[index].colors.last, Colors.white, 0.25)!,
        cardBuilder: (context, index, visibleIndex) => _CreditCard(key: ValueKey(index), account: _accounts[index]),
      ),
    );
  }
}

class _CreditCard extends StatelessWidget {
  const _CreditCard({super.key, required this.account});

  final _Account account;

  @override
  Widget build(BuildContext context) {
    const TextStyle small = TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500);
    const TextStyle strong = TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700);
    return Container(
      width: 320,
      height: 202,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(colors: account.colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(account.plan, style: strong)),
              const Icon(Icons.contactless_outlined, color: Colors.white),
            ],
          ),
          const Spacer(),
          Container(
            width: 38,
            height: 28,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              gradient: const LinearGradient(colors: [Color(0xFFF7E2A6), Color(0xFFCFA64A)]),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '••••  ••••  ••••  ${account.number}',
            style: strong.copyWith(letterSpacing: 1.2, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Expanded(child: Text('Abhay Maurya', style: small)),
              Text(account.expiry, style: small),
            ],
          ),
        ],
      ),
    );
  }
}
