import 'card.dart';

enum PlayerType { human, ai }

class Player {
  final String id;
  final String name;
  final PlayerType type;
  List<Card> hand;
  bool isHost;
  bool isConnected;

  Player({
    required this.id,
    required this.name,
    this.type = PlayerType.human,
    List<Card>? hand,
    this.isHost = false,
    this.isConnected = true,
  }) : hand = hand ?? [];

  bool get isHuman => type == PlayerType.human;

  void sortHand() {
    hand.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  void removeCards(List<Card> cards) {
    for (final card in cards) {
      hand.remove(card);
    }
  }

  void addCards(List<Card> cards) {
    hand.addAll(cards);
    sortHand();
  }

  bool get hasCards => hand.isNotEmpty;

  int get cardCount => hand.length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.index,
        'hand': hand.map((c) => c.toJson()).toList(),
        'isHost': isHost,
        'isConnected': isConnected,
      };

  factory Player.fromJson(Map<String, dynamic> json) => Player(
        id: json['id'] as String,
        name: json['name'] as String,
        type: PlayerType.values[json['type'] as int],
        hand: (json['hand'] as List)
            .map((c) => Card.fromJson(c as Map<String, dynamic>))
            .toList(),
        isHost: json['isHost'] as bool? ?? false,
        isConnected: json['isConnected'] as bool? ?? true,
      );
}