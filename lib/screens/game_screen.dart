import 'dart:async';
import 'package:flutter/material.dart';
import '../models/card.dart' as models;
import '../models/player.dart';
import '../models/game_state.dart';
import '../game/game_logic.dart';
import '../game/ai_player.dart';
import '../network/websocket_client.dart';
import '../widgets/card_widget.dart';

class GameScreen extends StatefulWidget {
  final GameState? gameState;
  final String playerId;
  final bool isHost;
  final bool isOnline;
  final GameClient? client;

  const GameScreen({
    super.key,
    required this.gameState,
    required this.playerId,
    required this.isHost,
    required this.isOnline,
    this.client,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  GameState? _gameState;
  final Set<int> _selectedIndexes = {};
  Move? _selectedMove;
  List<List<models.Card>> _availableMoves = [];
  bool _showAvailableMoves = false;
  StreamSubscription? _messageSubscription;
  int? _myPlayerIndex;

  @override
  void initState() {
    super.initState();
    _gameState = widget.gameState;

    if (widget.isOnline && widget.client != null) {
      _messageSubscription = widget.client!.messageStream.listen(_handleMessage);
    }

    if (_gameState != null) {
      _updateAvailableMoves();
      _findMyIndex();
      // Nếu người đầu tiên là AI, tự động kích hoạt
      if (!widget.isOnline && _gameState!.currentPlayer.type == PlayerType.ai) {
        Future.microtask(() => _handleAITurn());
      }
    }
  }

  @override
  void dispose() {
    _messageSubscription?.cancel();
    super.dispose();
  }

  void _findMyIndex() {
    if (_gameState == null) return;
    for (int i = 0; i < _gameState!.players.length; i++) {
      if (_gameState!.players[i].id == widget.playerId) {
        _myPlayerIndex = i;
        return;
      }
    }
  }

  void _handleMessage(ClientMessage message) {
    switch (message.type) {
      case ClientMessageType.gameStateUpdate:
        final stateJson = message.data['gameState'] as Map<String, dynamic>;
        setState(() {
          _gameState = GameState.fromJson(stateJson);
          _updateAvailableMoves();
          _findMyIndex();
        });
        break;
      case ClientMessageType.gameOver:
        _showGameOverDialog(message.data);
        break;
      case ClientMessageType.yourTurn:
        // It's this player's turn
        setState(() {});
        break;
      case ClientMessageType.error:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message.data['message'] as String? ?? 'Lỗi')),
        );
        break;
      default:
        break;
    }
  }

  void _showGameOverDialog(Map<String, dynamic> data) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('KẾT THÚC TRÒ CHƠI'),
        content: Text(
          'Người thắng: ${data['winnerName'] ?? 'Unknown'}',
          style: const TextStyle(fontSize: 18),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back to home
            },
            child: const Text('VỀ MÀN HÌNH CHÍNH'),
          ),
        ],
      ),
    );
  }

  bool get _isMyTurn {
    if (_gameState == null) return false;
    if (_gameState!.phase != GamePhase.playing) return false;
    return _gameState!.currentPlayer.id == widget.playerId;
  }

  void _toggleCardSelection(int index) {
    if (!_isMyTurn) return;
    setState(() {
      if (_selectedIndexes.contains(index)) {
        _selectedIndexes.remove(index);
      } else {
        _selectedIndexes.add(index);
      }
      _selectedMove = null;
    });
  }

  List<models.Card> _getSelectedCards() {
    if (_gameState == null) return [];
    final myPlayer = _gameState!.players.firstWhere(
      (p) => p.id == widget.playerId,
    );
    return _selectedIndexes.map((i) => myPlayer.hand[i]).toList();
  }

  void _updateAvailableMoves() {
    if (_gameState == null) return;
    try {
      final myPlayer = _gameState!.players.firstWhere(
        (p) => p.id == widget.playerId,
      );
      _availableMoves = GameLogic.getAvailableMoves(
        myPlayer.hand,
        _gameState!.lastMove,
      );
    } catch (e) {
      _availableMoves = [];
    }
  }

  void _playSelectedCards() {
    if (_gameState == null || !_isMyTurn) return;

    final selectedCards = _getSelectedCards();
    if (selectedCards.isEmpty) return;

    final moveType = GameLogic.classifyCards(selectedCards);
    if (moveType == MoveType.none) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nước đi không hợp lệ!')),
      );
      return;
    }

    if (widget.isOnline && widget.client != null) {
      widget.client!.sendMove(selectedCards);
    } else {
      _processLocalMove(selectedCards);
    }

    setState(() {
      _selectedIndexes.clear();
      _selectedMove = null;
    });
  }

  void _passTurn() {
    if (_gameState == null || !_isMyTurn) return;

    // Không thể bỏ lượt nếu là nước đi đầu tiên
    if (_gameState!.lastMove == null || _gameState!.lastMove!.type == MoveType.none) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bạn phải ra bài!')),
      );
      return;
    }

    if (widget.isOnline && widget.client != null) {
      widget.client!.passTurn();
    } else {
      _processLocalMove([]);
    }
  }

  void _processLocalMove(List<models.Card> cards) {
    if (_gameState == null) return;

    final newState = GameLogic.processMove(
      _gameState!,
      widget.playerId,
      cards,
    );

    if (newState == _gameState) return; // Nước đi không hợp lệ

    setState(() {
      _gameState = newState;
      _updateAvailableMoves();
      _findMyIndex();
    });

    // Kiểm tra game over
    if (_gameState!.isGameOver) {
      final winnerName = _gameState!.players
          .firstWhere((p) => p.id == _gameState!.winnerId)
          .name;
      _showGameOverDialog({'winnerName': winnerName});
      return;
    }

    // Nếu đến lượt AI, tự động đi
    if (_gameState!.currentPlayer.type == PlayerType.ai) {
      _handleAITurn();
    }
  }

  bool _aiTurnInProgress = false;

  void _handleAITurn() {
    if (_aiTurnInProgress) return; // Tránh stack overflow
    _aiTurnInProgress = true;
    
    Future.delayed(const Duration(milliseconds: 800), () {
      _processNextAITurn();
    });
  }

  void _processNextAITurn() {
    if (!mounted || _gameState == null) {
      _aiTurnInProgress = false;
      return;
    }
    if (_gameState!.phase != GamePhase.playing) {
      _aiTurnInProgress = false;
      return;
    }
    if (_gameState!.currentPlayer.type != PlayerType.ai) {
      _aiTurnInProgress = false;
      return;
    }

    final aiPlayer = _gameState!.currentPlayer;
    final cards = AIPlayer.chooseMove(
      aiPlayer.hand,
      _gameState!.lastMove,
    );

    final newState = GameLogic.processMove(
      _gameState!,
      aiPlayer.id,
      cards,
    );

    if (newState == _gameState) {
      // AI không đi được, bỏ qua lượt này
      _gameState = newState;
      setState(() {
        _updateAvailableMoves();
        _findMyIndex();
      });
      if (_gameState!.isGameOver) {
        final winnerName = _gameState!.players
            .firstWhere((p) => p.id == _gameState!.winnerId)
            .name;
        _showGameOverDialog({'winnerName': winnerName});
        _aiTurnInProgress = false;
        return;
      }
      // AI tiếp theo
      Future.delayed(const Duration(milliseconds: 600), () {
        _processNextAITurn();
      });
      return;
    }

    setState(() {
      _gameState = newState;
      _updateAvailableMoves();
      _findMyIndex();
    });

    if (_gameState!.isGameOver) {
      final winnerName = _gameState!.players
          .firstWhere((p) => p.id == _gameState!.winnerId)
          .name;
      _showGameOverDialog({'winnerName': winnerName});
      _aiTurnInProgress = false;
      return;
    }

    // Nếu vẫn là lượt AI, tiếp tục
    if (_gameState!.currentPlayer.type == PlayerType.ai) {
      Future.delayed(const Duration(milliseconds: 600), () {
        _processNextAITurn();
      });
    } else {
      _aiTurnInProgress = false;
    }
  }

  void _toggleAvailableMoves() {
    setState(() {
      _showAvailableMoves = !_showAvailableMoves;
    });
  }

  void _playAvailableMove(List<models.Card> cards) {
    if (!_isMyTurn || cards.isEmpty) return;

    if (widget.isOnline && widget.client != null) {
      widget.client!.sendMove(cards);
    } else {
      _processLocalMove(cards);
    }

    setState(() {
      _showAvailableMoves = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_gameState == null) {
      return Scaffold(
        backgroundColor: Colors.green.shade800,
        body: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    // Tìm thông tin người chơi
    final otherPlayers = _gameState!.players
        .where((p) => p.id != widget.playerId)
        .toList();

    // Tìm hand của mình
    Player? myPlayer;
    try {
      myPlayer = _gameState!.players.firstWhere(
        (p) => p.id == widget.playerId,
      );
    } catch (e) {
      myPlayer = null;
    }

    return Scaffold(
      backgroundColor: Colors.green.shade800,
      body: SafeArea(
        child: Column(
          children: [
            // Other players area
            _buildOtherPlayers(otherPlayers),
            
            const Divider(height: 1, color: Colors.white24),

            // Game info
            _buildGameInfo(),

            // Main play area (last move)
            Expanded(
              child: _buildPlayArea(),
            ),

            // Available moves
            if (_showAvailableMoves)
              _buildAvailableMovesList(),

            // Action buttons
            _buildActionButtons(),

            // My hand
            if (myPlayer != null)
              _buildMyHand(myPlayer),
          ],
        ),
      ),
    );
  }

  Widget _buildOtherPlayers(List<Player> players) {
    return Container(
      height: 100,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: players.map((player) {
          final isCurrentTurn = _gameState!.currentPlayer.id == player.id;
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isCurrentTurn
                    ? Colors.amber.withOpacity(0.3)
                    : Colors.black.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
                border: isCurrentTurn
                    ? Border.all(color: Colors.amber, width: 2)
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    player.isHost ? Icons.star : Icons.person,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    player.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${player.cardCount} lá',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 10,
                    ),
                  ),
                  // Hiển thị cards nếu player là AI (cho offline)
                  if (!widget.isOnline && player.type == PlayerType.ai && player.hand.isNotEmpty)
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: player.hand.take(5).map((card) {
                          return CardWidget(
                            card: card,
                            width: 16,
                            height: 24,
                            faceDown: true,
                          );
                        }).toList(),
                      ),
                    ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildGameInfo() {
    final lastMove = _gameState!.lastMove;
    final currentPlayer = _gameState!.currentPlayer;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color: Colors.black.withOpacity(0.2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Lượt: ${currentPlayer.name}',
              style: TextStyle(
                color: _isMyTurn ? Colors.amber : Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (lastMove != null && lastMove.type != MoveType.none)
            Text(
              'Bài trước: ${lastMove.cards.map((c) => c.displayName).join(' ')}',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 11,
              ),
            ),
          if (_isMyTurn)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.amber,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'LƯỢT BẠN',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlayArea() {
    final lastMove = _gameState!.lastMove;
    final currentPlayer = _gameState!.currentPlayer;

    if (_gameState!.phase != GamePhase.playing) {
      return Center(
        child: Text(
          _gameState!.phase == GamePhase.finished ? 'TRÒ CHƠI KẾT THÚC' : 'ĐANG PHÁT BÀI...',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (lastMove != null && lastMove.type != MoveType.none) ...[
            Text(
              '${currentPlayer.name} đã đánh:',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: lastMove.cards.map((card) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: CardWidget(
                    card: card,
                    width: 50,
                    height: 72,
                  ),
                );
              }).toList(),
            ),
          ] else
            Text(
              'Bắt đầu ván mới!',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 16,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAvailableMovesList() {
    return Container(
      height: 100,
      margin: const EdgeInsets.only(bottom: 4),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        itemCount: _availableMoves.length,
        itemBuilder: (context, index) {
          final move = _availableMoves[index];
          return GestureDetector(
            onTap: () => _playAvailableMove(move),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.shade300),
              ),
              child: Row(
                children: move.map((card) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: CardWidget(
                      card: card,
                      width: 30,
                      height: 45,
                    ),
                  );
                }).toList(),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildActionButtons() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _isMyTurn && _selectedIndexes.isNotEmpty
                  ? _playSelectedCards
                  : null,
              icon: const Icon(Icons.play_arrow, size: 20),
              label: const Text('ĐÁNH', style: TextStyle(fontSize: 14)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade600,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _isMyTurn && _availableMoves.isNotEmpty
                  ? _toggleAvailableMoves
                  : null,
              icon: Icon(
                _showAvailableMoves ? Icons.close : Icons.lightbulb,
                size: 20,
              ),
              label: Text(
                _showAvailableMoves ? 'ĐÓNG' : 'GỢI Ý',
                style: const TextStyle(fontSize: 14),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade600,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _isMyTurn ? _passTurn : null,
              icon: const Icon(Icons.skip_next, size: 20),
              label: const Text('BỎ QUA', style: TextStyle(fontSize: 14)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade600,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyHand(Player player) {
    return Container(
      height: 130,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: player.hand.length,
        itemBuilder: (context, index) {
          final card = player.hand[index];
          final isSelected = _selectedIndexes.contains(index);

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: CardWidget(
              card: card,
              isSelected: isSelected,
              onTap: () => _toggleCardSelection(index),
            ),
          );
        },
      ),
    );
  }
}