import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/chat_room.dart';
import 'chat_screen.dart';
import 'create_chat_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final _auth = FirebaseAuth.instance;
  final _databaseRef = FirebaseDatabase.instance.ref();

  @override
  void initState() {
    super.initState();
    _initializePublicRoom();
  }

  Future<void> _initializePublicRoom() async {
    final publicRoomRef = _databaseRef.child('rooms/public');
    final snapshot = await publicRoomRef.get();
    if (!snapshot.exists) {
      await publicRoomRef.set({
        'name': 'Chat Tổng',
        'isGroup': true,
        'members': {},
        'memberEmails': {},
        'lastMessage': 'Chào mừng bạn đến với Chat Tổng!',
        'lastMessageTime': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  String _getRoomName(ChatRoom room, User? currentUser) {
    if (room.isGroup) {
      return room.name;
    }
    // Nếu là chat 1-1, tìm email của thành viên kia
    final otherEmail = room.memberEmails.entries
        .firstWhere(
          (entry) => entry.key != currentUser?.uid,
          orElse: () => const MapEntry('unknown', 'Người dùng'),
        )
        .value;
    return otherEmail;
  }

  String _formatTime(int timestamp) {
    if (timestamp == 0) return '';
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final now = DateTime.now();
    
    if (date.year == now.year && date.month == now.month && date.day == now.day) {
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    }
    return '${date.day}/${date.month}';
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Tin nhắn',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _auth.signOut(),
            tooltip: 'Đăng xuất',
          ),
        ],
      ),
      body: StreamBuilder(
        stream: _databaseRef.child('rooms').orderByChild('lastMessageTime').onValue,
        builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Lỗi: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final rooms = <ChatRoom>[];
          final data = snapshot.data!.snapshot.value as Map;
          
          data.forEach((key, value) {
            final room = ChatRoom.fromMap(key.toString(), value as Map);
            
            // Bộ lọc: hiển thị nếu là Chat Tổng (id == public)
            // Hoặc nếu user hiện tại là thành viên của phòng đó
            if (room.id == 'public' || (room.members.containsKey(currentUser?.uid))) {
              rooms.add(room);
            }
          });

          // Sắp xếp theo thời gian tin nhắn cuối cùng mới nhất lên trên
          rooms.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));

          if (rooms.isEmpty) {
            return const Center(
              child: Text('Chưa có cuộc trò chuyện nào.'),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: rooms.length,
            separatorBuilder: (context, index) => const Divider(height: 1, indent: 76),
            itemBuilder: (context, index) {
              final room = rooms[index];
              final roomName = _getRoomName(room, currentUser);
              final isPublic = room.id == 'public';

              return ListTile(
                leading: CircleAvatar(
                  radius: 26,
                  backgroundColor: isPublic
                      ? Colors.blue[100]
                      : room.isGroup
                          ? Colors.orange[100]
                          : Colors.green[100],
                  child: Icon(
                    isPublic
                        ? Icons.public
                        : room.isGroup
                            ? Icons.group
                            : Icons.person,
                    color: isPublic
                        ? Colors.blue[900]
                        : room.isGroup
                            ? Colors.orange[900]
                            : Colors.green[900],
                    size: 24,
                  ),
                ),
                title: Text(
                  roomName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  room.lastMessage.isNotEmpty
                      ? room.lastMessage
                      : 'Chưa có tin nhắn',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  _formatTime(room.lastMessageTime),
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 12,
                  ),
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatScreen(
                        roomId: room.id,
                        roomName: roomName,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateChatScreen(),
            ),
          );
        },
        child: const Icon(Icons.message_outlined),
      ),
    );
  }
}
