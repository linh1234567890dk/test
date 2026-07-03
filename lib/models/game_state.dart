import 'card.dart';
import 'player.dart';

enum GamePhase {
  waitingForPlayers,
  dealing,
  playing,
  finished,
}

enum MoveType {
  single,       // Bài rác (1 lá)
  pair,         // Đôi
  threeOfAKind, // Xám (3 lá cùng số)
  straight,     // Sảnh (3+ lá liên tiếp)
  threePairs,   // 3 đôi thông
  fourPairs,    // 4 đôi thông
  fourOfAKind,  // Tứ quý
  none,         // Bỏ lượt
}

class Move {
  final MoveType type;
  final List<Card> cards;
  final String playerId;

  const Move({
    required this.type,
    required this.cards,
    required this.playerId,
  });

  Card? get highestCard => cards.isEmpty ? null : cards.last;

  Map<String, dynamic> toJson() => {
        'type': type.index,
        'cards': cards.map((c) => c.toJson()).toList(),
        'playerId': playerId,
      };

  factory Move.fromJson(Map<String, dynamic> json) => Move(
        type: MoveType.values[json['type'] as int],
        cards: (json['cards'] as List)
            .map((c) => Card.fromJson(c as Map<String, dynamic>))
            .toList(),
        playerId: json['playerId'] as String,
      );
}

class GameState {
  final String gameId;
  final List<Player> players;
  final List<Card> remainingDeck;
  final GamePhase phase;
  final int currentPlayerIndex;
  final List<Move> moveHistory;
  final Move? lastMove;
  final int passCount;
  final String? winnerId;
  final int turnOrder;

  GameState({
    required this.gameId,
    this.players = const [],
    this.remainingDeck = const [],
    this.phase = GamePhase.waitingForPlayers,
    this.currentPlayerIndex = 0,
    this.moveHistory = const [],
    this.lastMove,
    this.passCount = 0,
    this.winnerId,
    this.turnOrder = 0,
  });

  GameState copyWith({
    String? gameId,
    List<Player>? players,
    List<Card>? remainingDeck,
    GamePhase? phase,
    int? currentPlayerIndex,
    List<Move>? moveHistory,
    Move? lastMove,
    int? passCount,
    String? winnerId,
    int? turnOrder,
  }) =>
      GameState(
        gameId: gameId ?? this.gameId,
        players: players ?? this.players,
        remainingDeck: remainingDeck ?? this.remainingDeck,
        phase: phase ?? this.phase,
        currentPlayerIndex: currentPlayerIndex ?? this.currentPlayerIndex,
        moveHistory: moveHistory ?? this.moveHistory,
        lastMove: lastMove ?? this.lastMove,
        passCount: passCount ?? this.passCount,
        winnerId: winnerId ?? this.winnerId,
        turnOrder: turnOrder ?? this.turnOrder,
      );

  Player get currentPlayer => players[currentPlayerIndex];

  int get activePlayerCount => players.where((p) => p.isConnected).length;

  bool get isGameOver => phase == GamePhase.finished;

  Map<String, dynamic> toJson() => {
        'gameId': gameId,
        'players': players.map((p) => p.toJson()).toList(),
        'remainingDeck': remainingDeck.map((c) => c.toJson()).toList(),
        'phase': phase.index,
        'currentPlayerIndex': currentPlayerIndex,
        'moveHistory': moveHistory.map((m) => m.toJson()).toList(),
        'lastMove': lastMove?.toJson(),
        'passCount': passCount,
        'winnerId': winnerId,
        'turnOrder': turnOrder,
      };

  factory GameState.fromJson(Map<String, dynamic> json) => GameState(
        gameId: json['gameId'] as String,
        players: (json['players'] as List)
            .map((p) => Player.fromJson(p as Map<String, dynamic>))
            .toList(),
        remainingDeck: (json['remainingDeck'] as List)
            .map((c) => Card.fromJson(c as Map<String, dynamic>))
            .toList(),
        phase: GamePhase.values[json['phase'] as int],
        currentPlayerIndex: json['currentPlayerIndex'] as int,
        moveHistory: (json['moveHistory'] as List)
            .map((m) => Move.fromJson(m as Map<String, dynamic>))
            .toList(),
        lastMove: json['lastMove'] != null
            ? Move.fromJson(json['lastMove'] as Map<String, dynamic>)
            : null,
        passCount: json['passCount'] as int? ?? 0,
        winnerId: json['winnerId'] as String?,
        turnOrder: json['turnOrder'] as int? ?? 0,
      );
}