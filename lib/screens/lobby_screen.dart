import 'dart:async';
import 'package:flutter/material.dart';
import '../models/player.dart';
import '../network/websocket_server.dart';
import '../network/websocket_client.dart';
import 'game_screen.dart';

class LobbyScreen extends StatefulWidget {
  final GameServer? server;
  final GameClient client;
  final bool isHost;

  const LobbyScreen({
    super.key,
    required this.server,
    required this.client,
    required this.isHost,
  });

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  List<Player> _players = [];
  String? _errorMessage;
  StreamSubscription? _messageSubscription;

  @override
  void initState() {
    super.initState();
    _messageSubscription = widget.client.messageStream.listen(_handleMessage);
  }

  @override
  void dispose() {
    _messageSubscription?.cancel();
    super.dispose();
  }

  void _handleMessage(ClientMessage message) {
    switch (message.type) {
      case ClientMessageType.playerList:
        final playersJson = message.data['players'] as List;
        setState(() {
          _players = playersJson
              .map((p) => Player.fromJson(p as Map<String, dynamic>))
              .toList();
        });
        break;
      case ClientMessageType.playerJoined:
        // Cập nhật playerId cho host
        break;
      case ClientMessageType.gameStarted:
        _navigateToGame();
        break;
      case ClientMessageType.error:
        setState(() {
          _errorMessage = message.data['message'] as String?;
        });
        break;
      default:
        break;
    }
  }

  void _navigateToGame() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => GameScreen(
          gameState: null,
          playerId: widget.client.playerId ?? '',
          isHost: widget.isHost,
          isOnline: true,
          client: widget.client,
        ),
      ),
    );
  }

  void _startGame() {
    if (widget.server == null) return;
    widget.server!.startGame();
  }

  void _leaveLobby() {
    widget.client.disconnect();
    widget.server?.stop();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.green.shade800,
      body: SafeArea(
        child: Column(
          children: [
            // App Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.green.shade900,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: _leaveLobby,
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PHÒNG CHỜ',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        widget.isHost
                            ? 'Host - IP: ${widget.server?.serverAddress ?? "N/A"}'
                            : 'Đã kết nối',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  if (widget.isHost)
                    Text(
                      'Port: ${widget.server?.port ?? "N/A"}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),

            // Error message
            if (_errorMessage != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                color: Colors.red.shade700,
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
              ),

            const SizedBox(height: 24),

            // Players list
            Expanded(
              child: _players.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(
                            color: Colors.white.withOpacity(0.7),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Đang chờ người chơi khác...',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      itemCount: _players.length + (4 - _players.length),
                      itemBuilder: (context, index) {
                        if (index < _players.length) {
                          final player = _players[index];
                          return _buildPlayerCard(player);
                        }
                        return _buildEmptySlot();
                      },
                    ),
            ),

            // Action button
            if (widget.isHost)
              Padding(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: _players.length >= 2 ? _startGame : null,
                    icon: const Icon(Icons.play_arrow, size: 28),
                    label: Text(
                      'BẮT ĐẦU (${_players.length}/4)',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade600,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 5,
                    ),
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Đang chờ host bắt đầu game...',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 16,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerCard(Player player) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: player.isHost ? Colors.amber.shade100 : Colors.white,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: player.isHost ? Colors.amber : Colors.green,
          child: Icon(
            player.isHost ? Icons.star : Icons.person,
            color: Colors.white,
          ),
        ),
        title: Text(
          player.name,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: player.isHost ? Colors.brown.shade800 : Colors.black87,
          ),
        ),
        subtitle: Text(
          player.isHost ? 'Host' : 'Người chơi',
          style: TextStyle(
            color: player.isHost ? Colors.brown.shade600 : Colors.grey,
          ),
        ),
        trailing: player.isConnected
            ? const Icon(Icons.check_circle, color: Colors.green, size: 20)
            : const Icon(Icons.error, color: Colors.red, size: 20),
      ),
    );
  }

  Widget _buildEmptySlot() {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white.withOpacity(0.1),
      child: const ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.grey,
          child: Icon(Icons.person_add, color: Colors.white54),
        ),
        title: Text(
          'Đang chờ...',
          style: TextStyle(
            color: Colors.white54,
            fontStyle: FontStyle.italic,
          ),
        ),
      ),
    );
  }
}