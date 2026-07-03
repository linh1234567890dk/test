import 'dart:convert';
import 'dart:async';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/card.dart';

enum ClientMessageType {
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

class ClientMessage {
  final ClientMessageType type;
  final Map<String, dynamic> data;

  const ClientMessage({required this.type, required this.data});

  factory ClientMessage.fromJson(String jsonStr) {
    final map = jsonDecode(jsonStr) as Map<String, dynamic>;
    return ClientMessage(
      type: ClientMessageType.values[map['type'] as int],
      data: map['data'] as Map<String, dynamic>? ?? {},
    );
  }
}

class GameClient {
  WebSocketChannel? _channel;
  final _messageController = StreamController<ClientMessage>.broadcast();
  bool _isConnected = false;
  String? _playerId;
  String? _gameId;
  bool? _isHost;
  String? _serverAddress;
  int _port = 8080;

  Stream<ClientMessage> get messageStream => _messageController.stream;
  bool get isConnected => _isConnected;
  String? get playerId => _playerId;
  String? get gameId => _gameId;
  bool? get isHost => _isHost;
  String? get serverAddress => _serverAddress;

  Future<bool> connect(String host, int port, String playerName) async {
    try {
      _serverAddress = host;
      _port = port;
      final uri = Uri.parse('ws://$host:$port/ws');
      _channel = WebSocketChannel.connect(uri);

      await _channel!.ready;

      _isConnected = true;

      _channel!.stream.listen(
        (data) {
          try {
            final message = ClientMessage.fromJson(data as String);
            _handleMessage(message);
          } catch (e) {
            // Ignore invalid messages
          }
        },
        onDone: () {
          _isConnected = false;
        },
        onError: (error) {
          _isConnected = false;
        },
      );

      // Gửi thông tin join
      _send({
        'type': ClientMessageType.playerJoined.index,
        'data': {'name': playerName},
      });

      return true;
    } catch (e) {
      _isConnected = false;
      return false;
    }
  }

  void _handleMessage(ClientMessage message) {
    switch (message.type) {
      case ClientMessageType.playerJoined:
        _playerId = message.data['playerId'] as String?;
        _isHost = message.data['isHost'] as bool?;
        _gameId = message.data['gameId'] as String?;
        break;
      default:
        break;
    }
    _messageController.add(message);
  }

  void _send(Map<String, dynamic> message) {
    if (_channel != null && _isConnected) {
      _channel!.sink.add(jsonEncode(message));
    }
  }

  /// Gửi nước đi
  void sendMove(List<Card> cards) {
    _send({
      'type': ClientMessageType.playerMove.index,
      'data': {
        'playerId': _playerId,
        'cards': cards.map((c) => c.toJson()).toList(),
      },
    });
  }

  /// Bỏ lượt
  void passTurn() {
    _send({
      'type': ClientMessageType.playerMove.index,
      'data': {
        'playerId': _playerId,
        'cards': [],
      },
    });
  }

  /// Báo sẵn sàng
  void sendReady() {
    _send({
      'type': ClientMessageType.playerReady.index,
      'data': {
        'playerId': _playerId,
      },
    });
  }

  /// Ngắt kết nối
  void disconnect() {
    _channel?.sink.close();
    _isConnected = false;
    _messageController.close();
  }
}