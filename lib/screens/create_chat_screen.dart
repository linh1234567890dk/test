import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/chat_room.dart';
import 'chat_screen.dart';

class CreateChatScreen extends StatefulWidget {
  const CreateChatScreen({super.key});

  @override
  State<CreateChatScreen> createState() => _CreateChatScreenState();
}

class _CreateChatScreenState extends State<CreateChatScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _groupNameController = TextEditingController();
  
  bool _isGroupMode = false;
  final Set<String> _selectedUserIds = {};
  final Map<String, String> _selectedUserEmails = {};
  String _searchQuery = '';

  @override
  void dispose() {
    _groupNameController.dispose();
    super.dispose();
  }

  Future<void> _startOneToOneChat(UserModel targetUser) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    final myUid = currentUser.uid;
    final targetUid = targetUser.uid;
    
    // Tạo ID phòng 1-1 mang tính xác định (deterministic) để tránh trùng lặp phòng
    final sortedUids = [myUid, targetUid]..sort();
    final roomId = 'one_to_one_${sortedUids.join('_')}';

    final roomRef = _firestore.collection('rooms').doc(roomId);
    
    final roomSnapshot = await roomRef.get();
    if (!roomSnapshot.exists) {
      // Ghi thông tin phòng lên Firestore
      final room = ChatRoom(
        id: roomId,
        name: '',
        isGroup: false,
        members: {
          myUid: true,
          targetUid: true,
        },
        memberEmails: {
          myUid: currentUser.email ?? 'unknown',
          targetUid: targetUser.email,
        },
        lastMessage: 'Cuộc trò chuyện mới được tạo',
        lastMessageTime: DateTime.now().millisecondsSinceEpoch,
      );

      await roomRef.set({
        ...room.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          roomId: roomId,
          roomName: targetUser.email,
        ),
      ),
    );
  }

  Future<void> _createGroupChat() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    final groupName = _groupNameController.text.trim();
    if (groupName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập tên nhóm')),
      );
      return;
    }

    if (_selectedUserIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ít nhất 1 thành viên')),
      );
      return;
    }

    final members = <String, bool>{
      currentUser.uid: true,
    };
    final memberEmails = <String, String>{
      currentUser.uid: currentUser.email ?? 'unknown',
    };

    for (var uid in _selectedUserIds) {
      members[uid] = true;
      memberEmails[uid] = _selectedUserEmails[uid] ?? '';
    }

    final docRef = await _firestore.collection('rooms').add({
      'name': groupName,
      'isGroup': true,
      'members': members,
      'memberEmails': memberEmails,
      'lastMessage': 'Nhóm chat được tạo',
      'lastMessageTime': DateTime.now().millisecondsSinceEpoch,
      'createdAt': FieldValue.serverTimestamp(),
    });
    final roomId = docRef.id;

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          roomId: roomId,
          roomName: groupName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isGroupMode ? 'Tạo nhóm chat' : 'Chọn người trò chuyện'),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _isGroupMode = !_isGroupMode;
                _selectedUserIds.clear();
                _selectedUserEmails.clear();
              });
            },
            child: Text(
              _isGroupMode ? 'Chat 1-1' : 'Chat Nhóm',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          )
        ],
      ),
      body: Column(
        children: [
          if (_isGroupMode)
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: TextField(
                controller: _groupNameController,
                decoration: const InputDecoration(
                  labelText: 'Tên nhóm chat',
                  prefixIcon: Icon(Icons.group_add_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Tìm kiếm email...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (val) {
                setState(() {
                  _searchQuery = val.trim().toLowerCase();
                });
              },
            ),
          ),
          Expanded(
            child: StreamBuilder(
              stream: _firestore.collection('users').snapshots(),
              builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Lỗi: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final users = <UserModel>[];
                for (var doc in snapshot.data!.docs) {
                  final user = UserModel.fromMap(doc.data() as Map);
                  // Không hiển thị chính bản thân trong danh sách
                  if (user.uid != currentUser?.uid) {
                    if (_searchQuery.isEmpty ||
                        user.email.toLowerCase().contains(_searchQuery)) {
                      users.add(user);
                    }
                  }
                }

                if (users.isEmpty) {
                  return const Center(
                    child: Text('Không tìm thấy người dùng nào'),
                  );
                }

                return ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];
                    final isSelected = _selectedUserIds.contains(user.uid);

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                        child: Text(
                          user.email.substring(0, 1).toUpperCase(),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(user.email),
                      subtitle: Text(user.displayName),
                      trailing: _isGroupMode
                          ? Checkbox(
                              value: isSelected,
                              onChanged: (bool? val) {
                                setState(() {
                                  if (val == true) {
                                    _selectedUserIds.add(user.uid);
                                    _selectedUserEmails[user.uid] = user.email;
                                  } else {
                                    _selectedUserIds.remove(user.uid);
                                    _selectedUserEmails.remove(user.uid);
                                  }
                                });
                              },
                            )
                          : const Icon(Icons.chevron_right),
                      onTap: () {
                        if (_isGroupMode) {
                          setState(() {
                            if (isSelected) {
                              _selectedUserIds.remove(user.uid);
                              _selectedUserEmails.remove(user.uid);
                            } else {
                              _selectedUserIds.add(user.uid);
                              _selectedUserEmails[user.uid] = user.email;
                            }
                          });
                        } else {
                          _startOneToOneChat(user);
                        }
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: _isGroupMode && _selectedUserIds.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _createGroupChat,
              icon: const Icon(Icons.check),
              label: const Text('Tạo nhóm'),
            )
          : null,
    );
  }
}