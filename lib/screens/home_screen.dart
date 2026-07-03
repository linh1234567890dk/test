import 'dart:async';
import 'package:flutter/material.dart';
import '../game/game_logic.dart';
import '../models/game_state.dart';
import '../models/player.dart';
import '../network/websocket_client.dart';
import '../network/websocket_server.dart';
import 'lobby_screen.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _nameController = TextEditingController();
  final _hostController = TextEditingController();
  final _portController = TextEditingController(text: '8080');
  bool _isCreatingServer = false;
  bool _isConnecting = false;
  String? _errorMessage;
  GameServer? _gameServer;

  @override
  void dispose() {
    _nameController.dispose();
    _hostController.dispose();
    _portController.dispose();
    _gameServer?.stop();
    super.dispose();
  }

  void _showError(String message) {
    setState(() => _errorMessage = message);
    _clearErrorAfterDelay();
  }

  void _clearErrorAfterDelay() {
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _errorMessage = null);
    });
  }

  Future<void> _createOfflineGame() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showError('Vui lòng nhập tên của bạn');
      return;
    }

    // Tạo game offline với AI
    final players = [
      Player(id: 'player_0', name: name, type: PlayerType.human, isHost: true),
      Player(id: 'player_1', name: 'AI 1', type: PlayerType.ai),
      Player(id: 'player_2', name: 'AI 2', type: PlayerType.ai),
      Player(id: 'player_3', name: 'AI 3', type: PlayerType.ai),
    ];

    var gameState = GameState(
      gameId: 'offline_${DateTime.now().millisecondsSinceEpoch}',
      players: players,
    );

    gameState = GameLogic.dealCards(gameState);

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GameScreen(
          gameState: gameState,
          playerId: 'player_0',
          isHost: true,
          isOnline: false,
        ),
      ),
    );
  }

  Future<void> _createOnlineGame() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showError('Vui lòng nhập tên của bạn');
      return;
    }

    final port = int.tryParse(_portController.text.trim()) ?? 8080;

    setState(() {
      _isCreatingServer = true;
      _errorMessage = null;
    });

    try {
      final server = GameServer(port: port, hostName: name);
      final success = await server.start();

      if (!success) {
        _showError('Không thể tạo server');
        setState(() => _isCreatingServer = false);
        return;
      }

      _gameServer = server;

      // Kết nối host đến server
      final client = GameClient();
      final connected = await client.connect('127.0.0.1', port, name);

      if (!connected) {
        server.stop();
        _showError('Không thể kết nối đến server');
        setState(() => _isCreatingServer = false);
        return;
      }

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => LobbyScreen(
            server: server,
            client: client,
            isHost: true,
          ),
        ),
      );

      setState(() => _isCreatingServer = false);
    } catch (e) {
      _showError('Lỗi: ${e.toString()}');
      setState(() => _isCreatingServer = false);
    }
  }

  Future<void> _joinOnlineGame() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showError('Vui lòng nhập tên của bạn');
      return;
    }

    final host = _hostController.text.trim();
    if (host.isEmpty) {
      _showError('Vui lòng nhập địa chỉ IP của host');
      return;
    }

    final port = int.tryParse(_portController.text.trim()) ?? 8080;

    setState(() {
      _isConnecting = true;
      _errorMessage = null;
    });

    try {
      final client = GameClient();
      final connected = await client.connect(host, port, name);

      if (!connected) {
        _showError('Không thể kết nối đến server');
        setState(() => _isConnecting = false);
        return;
      }

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => LobbyScreen(
            server: null,
            client: client,
            isHost: false,
          ),
        ),
      );

      setState(() => _isConnecting = false);
    } catch (e) {
      _showError('Lỗi: ${e.toString()}');
      setState(() => _isConnecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.green.shade900,
              Colors.green.shade700,
              Colors.green.shade500,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Title
                  const Text(
                    'TIẾN LÊN',
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 4,
                      shadows: [
                        Shadow(
                          color: Colors.black54,
                          blurRadius: 10,
                          offset: Offset(3, 3),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '♠ ♥ ♣ ♦',
                    style: TextStyle(
                      fontSize: 24,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                  const SizedBox(height: 48),

                  // Error message
                  if (_errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.red.shade100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade300),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(color: Colors.red.shade800),
                      ),
                    ),

                  // Name input
                  _buildTextField(
                    controller: _nameController,
                    label: 'Tên của bạn',
                    icon: Icons.person,
                  ),
                  const SizedBox(height: 16),

                  // Port input
                  _buildTextField(
                    controller: _portController,
                    label: 'Port',
                    icon: Icons.settings_ethernet,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),

                  // Host input (for joining)
                  _buildTextField(
                    controller: _hostController,
                    label: 'Địa chỉ IP (khi join)',
                    icon: Icons.language,
                    keyboardType: TextInputType.url,
                  ),
                  const SizedBox(height: 32),

                  // Offline button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: _createOfflineGame,
                      icon: const Icon(Icons.offline_bolt, size: 28),
                      label: const Text(
                        'CHƠI OFFLINE (VS AI)',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Create online game
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: _isCreatingServer ? null : _createOnlineGame,
                      icon: _isCreatingServer
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.wifi_tethering, size: 28),
                      label: Text(
                        _isCreatingServer ? 'ĐANG TẠO...' : 'TẠO PHÒNG (HOST)',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Join online game
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: _isConnecting ? null : _joinOnlineGame,
                      icon: _isConnecting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.wifi_find, size: 28),
                      label: Text(
                        _isConnecting ? 'ĐANG KẾT NỐI...' : 'THAM GIA PHÒNG',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 5,
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),
                  Text(
                    'Chế độ online: 1 người host, 1-3 người join\nMỗi người chơi trên thiết bị riêng',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white, fontSize: 16),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
        prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.7)),
        filled: true,
        fillColor: Colors.white.withOpacity(0.15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.5)),
        ),
      ),
    );
  }
}