import '../models/card.dart';
import '../models/player.dart';
import '../models/game_state.dart';

class GameLogic {
  /// Phát bài cho người chơi
  static GameState dealCards(GameState state) {
    final deck = Card.shuffledDeck();
    final players = state.players;
    final cardsPerPlayer = deck.length ~/ players.length;
    final hands = <List<Card>>[];

    for (int i = 0; i < players.length; i++) {
      final start = i * cardsPerPlayer;
      final end = start + cardsPerPlayer;
      hands.add(deck.sublist(start, end));
    }

    // Còn dư bài thì đưa cho người có 3♠
    if (deck.length > players.length * cardsPerPlayer) {
      final remaining = deck.sublist(players.length * cardsPerPlayer);
      hands.last.addAll(remaining);
    }

    final updatedPlayers = <Player>[];
    for (int i = 0; i < players.length; i++) {
      final player = players[i].copyWith(hand: hands[i]);
      player.sortHand();
      updatedPlayers.add(player);
    }

    // Tìm người có 3♠ để đi trước
    int startingPlayer = _findStartingPlayer(updatedPlayers);

    return state.copyWith(
      players: updatedPlayers,
      remainingDeck: [],
      phase: GamePhase.playing,
      currentPlayerIndex: startingPlayer,
      lastMove: null,
      passCount: 0,
      turnOrder: 0,
    );
  }

  static int _findStartingPlayer(List<Player> players) {
    const threeSpades = Card(Rank.three, Suit.spades);
    for (int i = 0; i < players.length; i++) {
      if (players[i].hand.contains(threeSpades)) {
        return i;
      }
    }
    return 0;
  }

  /// Xác định loại bài
  static MoveType classifyCards(List<Card> cards) {
    if (cards.isEmpty) return MoveType.none;

    final sorted = List<Card>.from(cards)
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    if (sorted.length == 1) return MoveType.single;

    if (sorted.length == 2) {
      if (sorted[0].rank == sorted[1].rank) return MoveType.pair;
      return MoveType.none;
    }

    if (sorted.length == 3) {
      if (sorted[0].rank == sorted[1].rank &&
          sorted[1].rank == sorted[2].rank) {
        return MoveType.threeOfAKind;
      }
      return MoveType.none;
    }

    if (sorted.length == 4) {
      // Tứ quý
      if (sorted[0].rank == sorted[1].rank &&
          sorted[1].rank == sorted[2].rank &&
          sorted[2].rank == sorted[3].rank) {
        return MoveType.fourOfAKind;
      }
      // Có thể là sảnh 4 lá
      if (_isStraight(sorted)) return MoveType.straight;
      return MoveType.none;
    }

    if (sorted.length == 6) {
      // 3 đôi thông
      if (_isNConsecutivePairs(sorted, 3)) return MoveType.threePairs;
    }

    if (sorted.length == 8) {
      // 4 đôi thông
      if (_isNConsecutivePairs(sorted, 4)) return MoveType.fourPairs;
    }

    // Sảnh 3+ lá
    if (sorted.length >= 3 && _isStraight(sorted)) {
      return MoveType.straight;
    }

    return MoveType.none;
  }

  static bool _isStraight(List<Card> sorted) {
    // Sảnh không được chứa 2
    if (sorted.any((c) => c.rank == Rank.two)) return false;

    for (int i = 1; i < sorted.length; i++) {
      if (sorted[i].rank.value - sorted[i - 1].rank.value != 1) {
        return false;
      }
    }
    return true;
  }

  static bool _isNConsecutivePairs(List<Card> sorted, int n) {
    if (sorted.length != n * 2) return false;
    if (sorted.any((c) => c.rank == Rank.two)) return false;

    for (int i = 0; i < n; i++) {
      // Kiểm tra 2 lá cùng rank (có thể không liền kề nếu sắp xếp theo rank+suit)
      final pairs = <Card>[];
      for (final card in sorted) {
        if (card.rank == Rank.values.firstWhere((r) =>
            r.value == sorted[i * 2].rank.value)) {
          pairs.add(card);
        }
      }
      if (pairs.length != 2) return false;
    }

    // Kiểm tra các đôi liên tiếp
    final pairRanks = <int>{};
    for (int i = 0; i < sorted.length; i += 2) {
      if (sorted[i].rank != sorted[i + 1].rank) return false;
      pairRanks.add(sorted[i].rank.value);
    }

    final sortedRanks = pairRanks.toList()..sort();
    for (int i = 1; i < sortedRanks.length; i++) {
      if (sortedRanks[i] - sortedRanks[i - 1] != 1) return false;
    }

    return true;
  }

  /// Kiểm tra nước đi có hợp lệ không
  static bool isValidMove(
    List<Card> cards,
    Move? lastMove,
    List<Card> hand,
  ) {
    if (cards.isEmpty) return false;

    // Kiểm tra cards có trong hand không
    final handCopy = List<Card>.from(hand);
    for (final card in cards) {
      if (!handCopy.remove(card)) return false;
    }

    final moveType = classifyCards(cards);
    if (moveType == MoveType.none) return false;

    // Nếu là nước đi đầu tiên (không có lastMove hoặc lastMove là none)
    if (lastMove == null || lastMove.type == MoveType.none) {
      return true;
    }

    // Nếu lastMove và currentMove cùng loại, so sánh giá trị
    if (moveType == lastMove.type) {
      return _compareMoves(cards, lastMove.cards, moveType);
    }

    // Trường hợp đặc biệt: chặt heo
    // 3 đôi thông chặt được 1 heo
    if (moveType == MoveType.threePairs &&
        lastMove.type == MoveType.single &&
        lastMove.cards.first.rank == Rank.two) {
      return true;
    }

    // Tứ quý chặt được 1 heo hoặc 3 đôi thông
    if (moveType == MoveType.fourOfAKind) {
      if (lastMove.type == MoveType.single &&
          lastMove.cards.first.rank == Rank.two) {
        return true;
      }
      if (lastMove.type == MoveType.threePairs) return true;
    }

    // 4 đôi thông chặt được 1 heo, 2 heo, 3 đôi thông, tứ quý
    if (moveType == MoveType.fourPairs) {
      if (lastMove.type == MoveType.single &&
          lastMove.cards.first.rank == Rank.two) {
        return true;
      }
      if (lastMove.type == MoveType.pair &&
          lastMove.cards.first.rank == Rank.two) {
        return true;
      }
      if (lastMove.type == MoveType.threePairs) return true;
      if (lastMove.type == MoveType.fourOfAKind) return true;
    }

    return false;
  }

  static bool _compareMoves(
      List<Card> current, List<Card> previous, MoveType type) {
    final currentSorted = List<Card>.from(current)
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final previousSorted = List<Card>.from(previous)
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    switch (type) {
      case MoveType.single:
        // So sánh rank trước, nếu bằng thì so chất (Cơ > Rô > Nhép > Bích)
        final cur = currentSorted.last;
        final prev = previousSorted.last;
        if (cur.rank.value != prev.rank.value) {
          return cur.rank.value > prev.rank.value;
        }
        return cur.suitStrength > prev.suitStrength;

      case MoveType.pair:
      case MoveType.threeOfAKind:
        return currentSorted.first.rank.value >
            previousSorted.first.rank.value;

      case MoveType.straight:
        if (currentSorted.length != previousSorted.length) return false;
        // So sánh rank trước, nếu bằng thì so chất (Cơ > Rô > Nhép > Bích)
        final currentLast = currentSorted.last;
        final previousLast = previousSorted.last;
        if (currentLast.rank.value != previousLast.rank.value) {
          return currentLast.rank.value > previousLast.rank.value;
        }
        return currentLast.suitStrength > previousLast.suitStrength;

      case MoveType.threePairs:
      case MoveType.fourPairs:
        // So sánh đôi cao nhất
        final currentRank =
            currentSorted[currentSorted.length - 2].rank.value;
        final previousRank =
            previousSorted[previousSorted.length - 2].rank.value;
        return currentRank > previousRank;

      case MoveType.fourOfAKind:
        return currentSorted.first.rank.value >
            previousSorted.first.rank.value;

      case MoveType.none:
        return false;
    }
  }

  /// Xử lý nước đi của người chơi
  static GameState processMove(
    GameState state,
    String playerId,
    List<Card> cards,
  ) {
    if (state.phase != GamePhase.playing) return state;
    if (state.currentPlayer.id != playerId) return state;

    // Bỏ lượt
    if (cards.isEmpty) {
      final lastMove = state.lastMove;
      // Nếu không có lastMove thì không thể bỏ lượt (phải ra bài)
      if (lastMove == null || lastMove.type == MoveType.none) {
        return state;
      }

      final newPassCount = state.passCount + 1;
      final nextIndex = (state.currentPlayerIndex + 1) % state.players.length;

      // Nếu tất cả đều bỏ lượt, reset lastMove cho người mới
      Move? newLastMove = state.lastMove;
      if (newPassCount >= state.activePlayerCount - 1) {
        newLastMove = null;
      }

      return state.copyWith(
        currentPlayerIndex: nextIndex,
        passCount: newPassCount >= state.activePlayerCount - 1
            ? 0
            : newPassCount,
        lastMove: newPassCount >= state.activePlayerCount - 1
            ? null
            : newLastMove,
      );
    }

    // Kiểm tra nước đi hợp lệ
    final player = state.players.firstWhere((p) => p.id == playerId);
    if (!isValidMove(cards, state.lastMove, player.hand)) return state;

    // Xóa bài khỏi tay người chơi
    final updatedPlayers = state.players.map((p) {
      if (p.id == playerId) {
        final newPlayer = p.copyWith(hand: List<Card>.from(p.hand));
        newPlayer.removeCards(cards);
        return newPlayer;
      }
      return p;
    }).toList();

    // Tạo move
    final moveType = classifyCards(cards);
    final move = Move(
      type: moveType,
      cards: cards,
      playerId: playerId,
    );

    final newMoveHistory = List<Move>.from(state.moveHistory)..add(move);

    // Kiểm tra người thắng
    final winningPlayer = updatedPlayers.firstWhere((p) => p.id == playerId);
    String? winnerId;
    GamePhase newPhase = GamePhase.playing;

    if (!winningPlayer.hasCards) {
      winnerId = playerId;
      newPhase = GamePhase.finished;
    }

    final nextIndex = (state.currentPlayerIndex + 1) % state.players.length;

    return state.copyWith(
      players: updatedPlayers,
      currentPlayerIndex: nextIndex,
      moveHistory: newMoveHistory,
      lastMove: move,
      passCount: 0,
      winnerId: winnerId,
      phase: newPhase,
      turnOrder: state.turnOrder + 1,
    );
  }

  /// Lấy danh sách nước đi khả dụng
  static List<List<Card>> getAvailableMoves(
    List<Card> hand,
    Move? lastMove,
  ) {
    final moves = <List<Card>>[];

    if (lastMove == null || lastMove.type == MoveType.none) {
      // Có thể ra bất kỳ loại bài nào
      for (int i = 0; i < hand.length; i++) {
        moves.add([hand[i]]);
      }
      // Đôi
      _addPairs(moves, hand);
      // Xám
      _addThreeOfAKind(moves, hand);
      // Sảnh
      _addStraights(moves, hand);
      // Tứ quý
      _addFourOfAKind(moves, hand);
      // 3 đôi thông
      _addNPairs(moves, hand, 3);
      // 4 đôi thông
      _addNPairs(moves, hand, 4);
    } else {
      // Phải ra bài cùng loại và cao hơn
      switch (lastMove.type) {
        case MoveType.single:
          for (final card in hand) {
            if (card.rank.value > lastMove.cards.first.rank.value) {
              moves.add([card]);
            }
          }
          break;
        case MoveType.pair:
          _addPairsHigher(moves, hand, lastMove.cards.first.rank.value);
          break;
        case MoveType.threeOfAKind:
          _addThreeOfAKindHigher(
              moves, hand, lastMove.cards.first.rank.value);
          break;
        case MoveType.straight:
          _addStraightsOfLength(
              moves, hand, lastMove.cards.length, lastMove.cards.last.rank.value);
          break;
        case MoveType.threePairs:
          _add3DoiThongHigher(moves, hand, lastMove);
          break;
        case MoveType.fourPairs:
          _add4DoiThongHigher(moves, hand, lastMove);
          break;
        case MoveType.fourOfAKind:
          _addFourOfAKindHigher(
              moves, hand, lastMove.cards.first.rank.value);
          break;
        case MoveType.none:
          break;
      }

      // Nếu lastMove là single và là heo, có thể chặt bằng 3 đôi thông, tứ quý
      if (lastMove.type == MoveType.single &&
          lastMove.cards.first.rank == Rank.two) {
        _addNPairs(moves, hand, 3);
        _addFourOfAKind(moves, hand);
      }

      // Nếu lastMove là 3 đôi thông, có thể chặt bằng tứ quý hoặc 4 đôi thông
      if (lastMove.type == MoveType.threePairs) {
        _addFourOfAKind(moves, hand);
        _addNPairs(moves, hand, 4);
      }

      // Chặt heo đôi
      if (lastMove.type == MoveType.pair &&
          lastMove.cards.first.rank == Rank.two) {
        _addNPairs(moves, hand, 4);
      }
    }

    // Loại bỏ duplicate
    final uniqueMoves = <List<Card>>[];
    final seen = <String>{};
    for (final move in moves) {
      final key = move.map((c) => c.toString()).join(',');
      if (!seen.contains(key)) {
        seen.add(key);
        uniqueMoves.add(move);
      }
    }

    // Sắp xếp: nước đi mạnh hơn ở cuối
    uniqueMoves.sort((a, b) {
      final typeA = classifyCards(a);
      final typeB = classifyCards(b);
      if (typeA.index != typeB.index) return typeA.index.compareTo(typeB.index);
      return a.last.sortOrder.compareTo(b.last.sortOrder);
    });

    return uniqueMoves;
  }

  static void _addPairs(List<List<Card>> moves, List<Card> hand) {
    for (int i = 0; i < hand.length; i++) {
      for (int j = i + 1; j < hand.length; j++) {
        if (hand[i].rank == hand[j].rank) {
          moves.add([hand[i], hand[j]]);
        }
      }
    }
  }

  static void _addPairsHigher(
      List<List<Card>> moves, List<Card> hand, int minRank) {
    for (int i = 0; i < hand.length; i++) {
      if (hand[i].rank.value <= minRank) continue;
      for (int j = i + 1; j < hand.length; j++) {
        if (hand[i].rank == hand[j].rank) {
          moves.add([hand[i], hand[j]]);
        }
      }
    }
  }

  static void _addThreeOfAKind(List<List<Card>> moves, List<Card> hand) {
    final rankCount = <int, List<Card>>{};
    for (final card in hand) {
      rankCount.putIfAbsent(card.rank.value, () => []).add(card);
    }
    for (final entry in rankCount.entries) {
      if (entry.value.length >= 3) {
        moves.add(entry.value.take(3).toList());
      }
    }
  }

  static void _addThreeOfAKindHigher(
      List<List<Card>> moves, List<Card> hand, int minRank) {
    final rankCount = <int, List<Card>>{};
    for (final card in hand) {
      rankCount.putIfAbsent(card.rank.value, () => []).add(card);
    }
    for (final entry in rankCount.entries) {
      if (entry.key > minRank && entry.value.length >= 3) {
        moves.add(entry.value.take(3).toList());
      }
    }
  }

  static void _addAllStraightsForRanks(
    List<List<Card>> moves,
    List<Card> sorted,
    List<int> rankValues,
  ) {
    // Lấy danh sách các lá bài cho mỗi rank
    final rankToCards = <int, List<Card>>{};
    for (final card in sorted) {
      rankToCards.putIfAbsent(card.rank.value, () => []).add(card);
    }

    // Tạo 1 straight cơ bản (lấy lá bài đầu tiên của mỗi rank)
    final basicStraight = <Card>[];
    for (final rank in rankValues) {
      basicStraight.add(rankToCards[rank]!.first);
    }
    moves.add(basicStraight);

    // Nếu có nhiều hơn 1 card cho rank cao nhất, tạo thêm variant
    final highestRank = rankValues.last;
    if (rankToCards[highestRank]!.length > 1) {
      for (int i = 1; i < rankToCards[highestRank]!.length; i++) {
        final variant = List<Card>.from(basicStraight);
        variant[rankValues.length - 1] = rankToCards[highestRank]![i];
        moves.add(variant);
      }
    }
  }

  static void _addStraights(List<List<Card>> moves, List<Card> hand) {
    final sorted = List<Card>.from(hand)
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final uniqueRanks = sorted
        .map((c) => c.rank.value)
        .toSet()
        .where((r) => r != Rank.two.value)
        .toList()
      ..sort();

    for (int len = 3; len <= uniqueRanks.length; len++) {
      for (int start = 0; start <= uniqueRanks.length - len; start++) {
        bool isConsecutive = true;
        for (int i = 1; i < len; i++) {
          if (uniqueRanks[start + i] - uniqueRanks[start + i - 1] != 1) {
            isConsecutive = false;
            break;
          }
        }
        if (isConsecutive) {
          _addAllStraightsForRanks(
            moves,
            sorted,
            uniqueRanks.sublist(start, start + len),
          );
        }
      }
    }
  }

  static void _addStraightsOfLength(List<List<Card>> moves, List<Card> hand,
      int length, int minRank) {
    final sorted = List<Card>.from(hand)
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final uniqueRanks = sorted
        .map((c) => c.rank.value)
        .toSet()
        .where((r) => r != Rank.two.value)
        .toList()
      ..sort();

    for (int start = 0; start <= uniqueRanks.length - length; start++) {
      bool isConsecutive = true;
      for (int i = 1; i < length; i++) {
        if (uniqueRanks[start + i] - uniqueRanks[start + i - 1] != 1) {
          isConsecutive = false;
          break;
        }
      }
      if (!isConsecutive) continue;

      final highRank = uniqueRanks[start + length - 1];
      if (highRank < minRank) continue;

      final straightRanks = uniqueRanks.sublist(start, start + length).toSet();
      final result = <Card>[];
      for (final rank in straightRanks.toList()..sort()) {
        result.add(sorted.firstWhere((c) => c.rank.value == rank));
      }
      if (result.length == length) {
        moves.add(result);
      }
    }
  }

  static void _addFourOfAKind(List<List<Card>> moves, List<Card> hand) {
    final rankCount = <int, List<Card>>{};
    for (final card in hand) {
      rankCount.putIfAbsent(card.rank.value, () => []).add(card);
    }
    for (final entry in rankCount.entries) {
      if (entry.value.length == 4) {
        moves.add(entry.value);
      }
    }
  }

  static void _addFourOfAKindHigher(
      List<List<Card>> moves, List<Card> hand, int minRank) {
    final rankCount = <int, List<Card>>{};
    for (final card in hand) {
      rankCount.putIfAbsent(card.rank.value, () => []).add(card);
    }
    for (final entry in rankCount.entries) {
      if (entry.key > minRank && entry.value.length == 4) {
        moves.add(entry.value);
      }
    }
  }

  static void _addNPairs(
      List<List<Card>> moves, List<Card> hand, int n) {
    final pairRanks = <int>[];
    final rankCount = <int, List<Card>>{};
    for (final card in hand) {
      rankCount.putIfAbsent(card.rank.value, () => []).add(card);
    }
    for (final entry in rankCount.entries) {
      if (entry.value.length >= 2 && entry.key != Rank.two.value) {
        pairRanks.add(entry.key);
      }
    }
    pairRanks.sort();

    if (pairRanks.length < n) return;

    for (int start = 0; start <= pairRanks.length - n; start++) {
      bool isConsecutive = true;
      for (int i = 1; i < n; i++) {
        if (pairRanks[start + i] - pairRanks[start + i - 1] != 1) {
          isConsecutive = false;
          break;
        }
      }
      if (isConsecutive) {
        final moveCards = <Card>[];
        for (int i = 0; i < n; i++) {
          moveCards.addAll(rankCount[pairRanks[start + i]]!.take(2));
        }
        moves.add(moveCards);
      }
    }
  }

  static void _add3DoiThongHigher(
      List<List<Card>> moves, List<Card> hand, Move lastMove) {
    _addNPairs(moves, hand, 3);
  }

  static void _add4DoiThongHigher(
      List<List<Card>> moves, List<Card> hand, Move lastMove) {
    _addNPairs(moves, hand, 4);
  }
}

extension PlayerCopy on Player {
  Player copyWith({
    String? id,
    String? name,
    PlayerType? type,
    List<Card>? hand,
    bool? isHost,
    bool? isConnected,
  }) =>
      Player(
        id: id ?? this.id,
        name: name ?? this.name,
        type: type ?? this.type,
        hand: hand ?? List<Card>.from(this.hand),
        isHost: isHost ?? this.isHost,
        isConnected: isConnected ?? this.isConnected,
      );
}