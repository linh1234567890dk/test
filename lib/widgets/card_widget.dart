import 'package:flutter/material.dart';
import '../models/card.dart' as models;

class CardWidget extends StatelessWidget {
  final models.Card card;
  final bool faceDown;
  final bool isSelected;
  final VoidCallback? onTap;
  final double width;
  final double height;

  const CardWidget({
    super.key,
    required this.card,
    this.faceDown = false,
    this.isSelected = false,
    this.onTap,
    this.width = 60,
    this.height = 85,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: width,
        height: height,
        transform: isSelected
            ? (Matrix4.identity()..translate(0.0, -20.0))
            : Matrix4.identity(),
        child: faceDown ? _buildFaceDown() : _buildFaceUp(),
      ),
    );
  }

  Widget _buildFaceDown() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.blue.shade800,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.blue.shade900, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 3,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Icon(
          Icons.pattern,
          color: Colors.blue.shade200,
          size: 24,
        ),
      ),
    );
  }

  String _suitSymbol(models.Suit suit) {
    switch (suit) {
      case models.Suit.hearts: return '♥';
      case models.Suit.diamonds: return '♦';
      case models.Suit.clubs: return '♣';
      case models.Suit.spades: return '♠';
    }
  }

  Widget _buildFaceUp() {
    final isRed = card.isRed;
    final textColor = isRed ? Colors.red : Colors.black;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey.shade300, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 3,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top-left rank and suit
            Text(
              card.rank.displayName,
              style: TextStyle(
                color: textColor,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              _suitSymbol(card.suit),
              style: TextStyle(
                color: textColor,
                fontSize: 10,
              ),
            ),
            const Spacer(),
            // Center suit
            Center(
              child: Text(
                _suitSymbol(card.suit),
                style: TextStyle(
                  color: textColor,
                  fontSize: 22,
                ),
              ),
            ),
            const Spacer(),
            // Bottom-right rank and suit
            Align(
              alignment: Alignment.bottomRight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _suitSymbol(card.suit),
                    style: TextStyle(
                      color: textColor,
                      fontSize: 10,
                    ),
                  ),
                  Text(
                    card.rank.displayName,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}