import 'dart:convert';
import 'dart:io';
import 'dart:async';
import '../models/card.dart';
import '../models/player.dart';
import '../models/game_state.dart';
import '../game/game_logic.dart';
import '../game/ai_player.dart';

enum ServerMessageType {
  playerJoined,
  playerLeft,
  gameStarted,
  gameStateUpdate,
  yourTurn,
  playerMove,
  playerPassed,
  gameOver,
  error,
  playerList,
  playerReady,
}

class ServerMessage {
  final ServerMessageType type;
  final Map<String, dynamic> data;

  const ServerMessage({required this.type, required this.data});

  String toJson() => jsonEncode({
        'type': type.index,
        'data': data,
      });

  factory ServerMessage.fromJson(String jsonStr) {
    final map = jsonDecode(jsonStr) as Map<String, dynamic>;
    return ServerMessage(
      type: ServerMessageType.values[map['type'] as int],
      data: map['data'] as Map<String, dynamic>? ?? {},
    );
  }
}

class GameServer {
  final int port;
  final String hostName;
  HttpServer? _httpServer;
  final Map<String, WebSocket> _clients = {};
  final Map<String, Player> _players = {};
  final _messageController = StreamController<ServerMessage>.broadcast();
  GameState? _gameState;
  String? _gameId;
  bool _isRunning = false;
  Timer? _turnTimer;
  int _turnTimeLimit = 30; // seconds

  Stream<ServerMessage> get messageStream => _messageController.stream;
  bool get isRunning => _isRunning;
  Map<String, Player> get players => Map.unmodifiable(_players);
  Map<String, WebSocket> get clients => Map.unmodifiable(_clients);

  GameServer({required this.port, required this.hostName});

  Future<bool> start() async {
    try {
      _httpServer = await HttpServer.bind(InternetAddress.anyIPv4, port);
      _isRunning = true;
      _gameId = DateTime.now().millisecondsSinceEpoch.toString();

      _httpServer!.listen((request) {
        if (request.uri.path == '/ws') {
          WebSocketTransformer.upgrade(request).then((websocket) {
            _handleConnection(websocket);
          }).catchError((error) {
            request.response.statusCode = 400;
            request.response.close();
          });
        } else {
          request.response.statusCode = 404;
          request.response.close();
        }
      });

      return true;
    } catch (e) {
      _isRunning = false;
      return false;
    }
  }

  void _handleConnection(WebSocket socket) {
    String? playerId;

    socket.listen(
      (data) {
        try {
          final message = ServerMessage.fromJson(data as String);
          _handleMessage(socket, message, (id) {
            playerId = id;
          });
        } catch (e) {
          _sendToSocket(socket, ServerMessage(
            type: ServerMessageType.error,
            data: {'message': 'Invalid message format'},
          ));
        }
      },
      onDone: () {
        if (playerId != null && _players.containsKey(playerId)) {
          _handleDisconnect(playerId!);
        }
      },
      onError: (error) {
        if (playerId != null && _players.containsKey(playerId)) {
          _handleDisconnect(playerId!);
        }
      },
    );
  }

  void _handleMessage(
    WebSocket socket,
    ServerMessage message,
    void Function(String) setPlayerId,
  ) {
    switch (message.type) {
      case ServerMessageType.playerJoined:
        _handleJoin(socket, message, setPlayerId);
        break;
      case ServerMessageType.playerReady:
        _handleReady(socket, message);
        break;
      case ServerMessageType.playerMove:
        _handlePlayerMove(message);
        break;
      default:
        break;
    }
  }

  void _handleJoin(
    WebSocket socket,
    ServerMessage message,
    void Function(String) setPlayerId,
  ) {
    final playerName = message.data['name'] as String? ?? 'Player';
    final isHost = _players.isEmpty;
    final playerId = isHost ? 'host' : 'player_${_players.length}';

    final player = Player(
      id: playerId,
      name: playerName,
      type: PlayerType.human,
      isHost: isHost,
    );

    _clients[playerId] = socket;
    _players[playerId] = player;
    setPlayerId(playerId);

    // Gửi thông tin player cho client
    _sendToSocket(socket, ServerMessage(
      type: ServerMessageType.playerJoined,
      data: {
        'playerId': playerId,
        'isHost': isHost,
        'gameId': _gameId,
        'players': _players.values.map((p) => p.toJson()).toList(),
      },
    ));

    // Thông báo cho tất cả về danh sách người chơi mới
    _broadcast(ServerMessage(
      type: ServerMessageType.playerList,
      data: {
        'players': _players.values.map((p) => p.toJson()).toList(),
      },
    ));
  }

  void _handleReady(WebSocket socket, ServerMessage message) {
    final playerId = message.data['playerId'] as String;
    if (!_players.containsKey(playerId)) return;

    final player = _players[playerId]!;
    _players[playerId] = player;
  }

  void _handleDisconnect(String playerId) {
    if (!_players.containsKey(playerId)) return;

    _players.remove(playerId);
    _clients.remove(playerId);

    _broadcast(ServerMessage(
      type: ServerMessageType.playerLeft,
      data: {
        'playerId': playerId,
        'players': _players.values.map((p) => p.toJson()).toList(),
      },
    ));

    if (_players.isEmpty) {
      stop();
    }
  }

  void _sendToSocket(WebSocket socket, ServerMessage message) {
    socket.add(message.toJson());
  }

  void _broadcast(ServerMessage message) {
    for (final socket in _clients.values) {
      socket.add(message.toJson());
    }
  }

  /// Gửi thông tin game state cho từng client (ẩn bài của người khác)
  void _broadcastGameState(GameState state) {
    for (final entry in _clients.entries) {
      final playerId = entry.key;
      final socket = entry.value;

      // Tạo bản copy với thông tin phù hợp cho từng người chơi
      final playerView = _createPlayerView(state, playerId);
      socket.add(ServerMessage(
        type: ServerMessageType.gameStateUpdate,
        data: {'gameState': playerView.toJson()},
      ).toJson());
    }
  }

  GameState _createPlayerView(GameState state, String playerId) {
    final playerView = state.copyWith(
      players: state.players.map((p) {
        if (p.id == playerId) {
          return p;
        }
        // Ẩn bài của người khác, chỉ hiện số lượng
        return Player(
          id: p.id,
          name: p.name,
          type: p.type,
          hand: [],
          isHost: p.isHost,
          isConnected: p.isConnected,
        );
      }).toList(),
    );
    return playerView;
  }

  /// Bắt đầu game
  void startGame() {
    if (_players.length < 2) {
      _broadcast(ServerMessage(
        type: ServerMessageType.error,
        data: {'message': 'Cần ít nhất 2 người chơi để bắt đầu'},
      ));
      return;
    }

    final gameState = GameState(
      gameId: _gameId!,
      players: _players.values.toList(),
      phase: GamePhase.waitingForPlayers,
    );

    _gameState = GameLogic.dealCards(gameState);
    _broadcast(ServerMessage(
      type: ServerMessageType.gameStarted,
      data: {'message': 'Game started!'},
    ));

    _broadcastGameState(_gameState!);
    _notifyTurn();
  }

  void _handlePlayerMove(ServerMessage message) {
    if (_gameState == null || _gameState!.phase != GamePhase.playing) return;

    final playerId = message.data['playerId'] as String;
    final cardsJson = message.data['cards'] as List;
    final cards = cardsJson
        .map((c) => Card.fromJson(c as Map<String, dynamic>))
        .toList();

    final newState = GameLogic.processMove(_gameState!, playerId, cards);

    if (newState == _gameState) return; // Nước đi không hợp lệ

    _gameState = newState;

    _broadcastGameState(_gameState!);

    // Kiểm tra game over
    if (_gameState!.isGameOver) {
      _broadcast(ServerMessage(
        type: ServerMessageType.gameOver,
        data: {
          'winnerId': _gameState!.winnerId,
          'winnerName': _players[_gameState!.winnerId]?.name ?? '',
        },
      ));
      return;
    }

    _notifyTurn();
  }

  void _notifyTurn() {
    if (_gameState == null) return;

    final currentPlayer = _gameState!.currentPlayer;

    // Nếu đến lượt AI
    if (currentPlayer.type == PlayerType.ai) {
      _handleAITurn();
      return;
    }

    // Gửi thông báo đến người chơi hiện tại
    final socket = _clients[currentPlayer.id];
    if (socket != null) {
      _sendToSocket(socket, ServerMessage(
        type: ServerMessageType.yourTurn,
        data: {
          'playerId': currentPlayer.id,
          'timeLimit': _turnTimeLimit,
        },
      ));
    }

    // Thông báo cho tất cả ai đang đến lượt
    _broadcast(ServerMessage(
      type: ServerMessageType.playerMove,
      data: {
        'currentPlayerId': currentPlayer.id,
        'currentPlayerName': currentPlayer.name,
      },
    ));

    // Bắt đầu timer
    _startTurnTimer(currentPlayer.id);
  }

  void _handleAITurn() {
    if (_gameState == null) return;

    final currentPlayer = _gameState!.currentPlayer;
    final hand = _players[currentPlayer.id]?.hand ?? [];

    Future.delayed(const Duration(seconds: 1), () {
      final cards = AIPlayer.chooseMove(hand, _gameState!.lastMove);
      final newState = GameLogic.processMove(_gameState!, currentPlayer.id, cards);

      if (newState != _gameState) {
        _gameState = newState;
        _broadcastGameState(_gameState!);

        if (_gameState!.isGameOver) {
          _broadcast(ServerMessage(
            type: ServerMessageType.gameOver,
            data: {
              'winnerId': _gameState!.winnerId,
              'winnerName': currentPlayer.name,
            },
          ));
          return;
        }

        _notifyTurn();
      }
    });
  }

  void _startTurnTimer(String playerId) {
    _turnTimer?.cancel();
    _turnTimer = Timer(Duration(seconds: _turnTimeLimit), () {
      if (_gameState != null && _gameState!.phase == GamePhase.playing) {
        // Tự động bỏ lượt nếu hết giờ
        final newState = GameLogic.processMove(_gameState!, playerId, []);
        if (newState != _gameState) {
          _gameState = newState;
          _broadcastGameState(_gameState!);

          _broadcast(ServerMessage(
            type: ServerMessageType.playerPassed,
            data: {
              'playerId': playerId,
              'playerName': _players[playerId]?.name ?? '',
            },
          ));

          if (!_gameState!.isGameOver) {
            _notifyTurn();
          }
        }
      }
    });
  }

  void stop() {
    _turnTimer?.cancel();
    _isRunning = false;
    for (final socket in _clients.values) {
      socket.close();
    }
    _clients.clear();
    _players.clear();
    _httpServer?.close();
    _messageController.close();
  }

  String get serverAddress {
    // This will be replaced with actual IP discovery at runtime
    return '127.0.0.1';
  }
}