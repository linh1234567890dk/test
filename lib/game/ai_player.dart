import '../models/card.dart';
import '../models/game_state.dart';
import 'game_logic.dart';

class AIPlayer {

  /// AI tự động chọn nước đi
  static List<Card> chooseMove(
    List<Card> hand,
    Move? lastMove,
  ) {
    final availableMoves = GameLogic.getAvailableMoves(hand, lastMove);

    if (availableMoves.isEmpty) {
      // Không có nước đi nào, phải bỏ lượt hoặc bỏ qua
      return [];
    }

    // Nếu sắp hết bài (<= 3 lá), ưu tiên đánh mạnh
    if (hand.length <= 3) {
      return _chooseAggressiveMove(availableMoves);
    }

    // Nếu không có lastMove (đi đầu), đánh bài yếu nhất
    if (lastMove == null || lastMove.type == MoveType.none) {
      return _chooseWeakestMove(availableMoves, hand);
    }

    // Cần đánh hơn lastMove, chọn nước yếu nhất có thể
    return _chooseWeakestBeatingMove(availableMoves, hand);
  }

  /// Chọn nước đi yếu nhất
  static List<Card> _chooseWeakestMove(
    List<List<Card>> availableMoves,
    List<Card> hand,
  ) {
    // Ưu tiên đánh bài rác yếu nhất
    final singleMoves = availableMoves
        .where((m) => GameLogic.classifyCards(m) == MoveType.single)
        .toList();

    if (singleMoves.isNotEmpty) {
      // Đánh bài rác yếu nhất (không phải heo)
      final nonTwoMoves = singleMoves
          .where((m) => m.first.rank != Rank.two)
          .toList();
      if (nonTwoMoves.isNotEmpty) {
        nonTwoMoves.sort((a, b) => a.first.sortOrder.compareTo(b.first.sortOrder));
        return nonTwoMoves.first;
      }
      // Nếu chỉ còn heo thì đánh heo
      return singleMoves.first;
    }

    // Nếu không có bài rác, đánh đôi yếu nhất
    final pairMoves = availableMoves
        .where((m) => GameLogic.classifyCards(m) == MoveType.pair)
        .toList();
    if (pairMoves.isNotEmpty) {
      pairMoves.sort((a, b) => a.first.sortOrder.compareTo(b.first.sortOrder));
      return pairMoves.first;
    }

    // Mặc định: đánh nước yếu nhất
    availableMoves.sort((a, b) {
      final typeA = GameLogic.classifyCards(a);
      final typeB = GameLogic.classifyCards(b);
      if (typeA.index != typeB.index) return typeA.index.compareTo(typeB.index);
      return a.last.sortOrder.compareTo(b.last.sortOrder);
    });
    return availableMoves.first;
  }

  /// Chọn nước đi yếu nhất có thể đè được
  static List<Card> _chooseWeakestBeatingMove(
    List<List<Card>> availableMoves,
    List<Card> hand,
  ) {
    if (availableMoves.isEmpty) return [];

    // Chia các nước đi theo loại
    final singles = availableMoves
        .where((m) => GameLogic.classifyCards(m) == MoveType.single)
        .toList();

    // Nếu có đánh được bài rác, ưu tiên đánh rác yếu nhất
    if (singles.isNotEmpty) {
      final nonTwoMoves = singles
          .where((m) => m.first.rank != Rank.two)
          .toList();
      if (nonTwoMoves.isNotEmpty) {
        nonTwoMoves.sort((a, b) => a.first.sortOrder.compareTo(b.first.sortOrder));
        return nonTwoMoves.first;
      }
    }

    // Mặc định: đánh nước yếu nhất
    availableMoves.sort((a, b) {
      final typeA = GameLogic.classifyCards(a);
      final typeB = GameLogic.classifyCards(b);
      if (typeA.index != typeB.index) return typeA.index.compareTo(typeB.index);
      return a.last.sortOrder.compareTo(b.last.sortOrder);
    });
    return availableMoves.first;
  }

  /// Chọn nước đi mạnh khi sắp hết bài
  static List<Card> _chooseAggressiveMove(
    List<List<Card>> availableMoves,
  ) {
    // Ưu tiên đánh hết bài trong 1 lần nếu có thể
    availableMoves.sort((a, b) => b.length.compareTo(a.length));
    return availableMoves.last;
  }
}