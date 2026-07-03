enum Suit { hearts, diamonds, clubs, spades }

enum Rank {
  three(3),
  four(4),
  five(5),
  six(6),
  seven(7),
  eight(8),
  nine(9),
  ten(10),
  jack(11),
  queen(12),
  king(13),
  ace(14),
  two(15);

  final int value;
  const Rank(this.value);

  String get displayName {
    switch (this) {
      case Rank.three: return '3';
      case Rank.four: return '4';
      case Rank.five: return '5';
      case Rank.six: return '6';
      case Rank.seven: return '7';
      case Rank.eight: return '8';
      case Rank.nine: return '9';
      case Rank.ten: return '10';
      case Rank.jack: return 'J';
      case Rank.queen: return 'Q';
      case Rank.king: return 'K';
      case Rank.ace: return 'A';
      case Rank.two: return '2';
    }
  }
}

class Card {
  final Rank rank;
  final Suit suit;

  const Card(this.rank, this.suit);

  String get displayName => '${rank.displayName}${_suitSymbol}';

  String get _suitSymbol {
    switch (suit) {
      case Suit.hearts: return '♥';
      case Suit.diamonds: return '♦';
      case Suit.clubs: return '♣';
      case Suit.spades: return '♠';
    }
  }

  bool get isRed => suit == Suit.hearts || suit == Suit.diamonds;

  /// Sức mạnh chất (để so sánh hơn/thua):
  /// Cơ=3 > Rô=2 > Nhép=1 > Bích=0
  int get suitStrength {
    switch (suit) {
      case Suit.hearts: return 3;
      case Suit.diamonds: return 2;
      case Suit.clubs: return 1;
      case Suit.spades: return 0;
    }
  }

  /// Sắp xếp theo rank (3 nhỏ nhất, 2 lớn nhất), nếu cùng rank thì so chất
  /// Thứ tự chất: Cơ(3) > Rô(2) > Nhép(1) > Bích(0)
  int get sortOrder => (rank.value * 4) + suitStrength;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Card && rank == other.rank && suit == other.suit;

  @override
  int get hashCode => rank.hashCode ^ suit.hashCode;

  @override
  String toString() => displayName;

  Map<String, dynamic> toJson() => {
        'rank': rank.value,
        'suit': suit.index,
      };

  factory Card.fromJson(Map<String, dynamic> json) {
    final rankValue = json['rank'] as int;
    final suitIndex = json['suit'] as int;
    final rank = Rank.values.firstWhere((r) => r.value == rankValue);
    final suit = Suit.values[suitIndex];
    return Card(rank, suit);
  }

  static List<Card> deck() {
    final cards = <Card>[];
    for (final suit in Suit.values) {
      for (final rank in Rank.values) {
        cards.add(Card(rank, suit));
      }
    }
    return cards;
  }

  static List<Card> shuffledDeck() {
    final cards = deck()..shuffle();
    return cards;
  }
}