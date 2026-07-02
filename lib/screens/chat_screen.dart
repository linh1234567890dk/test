import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/message.dart';

class ChatScreen extends StatefulWidget {
  final String roomId;
  final String roomName;

  const ChatScreen({
    super.key,
    required this.roomId,
    required this.roomName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  late final CollectionReference _messagesRef;
  late final DocumentReference _roomRef;
  late final DatabaseReference _typingRef;
  final _scrollController = ScrollController();

  // Reply state
  Message? _replyToMessage;

  // Typing indicator
  Timer? _typingTimer;

  @override
  void initState() {
    super.initState();
    _messagesRef = _firestore
        .collection('rooms')
        .doc(widget.roomId)
        .collection('messages');
    _roomRef = _firestore.collection('rooms').doc(widget.roomId);
    _typingRef = FirebaseDatabase.instance.ref('typing/${widget.roomId}');
  }

  @override
  void dispose() {
    _removeTypingIndicator();
    _typingTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<String> _getUserDisplayName(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        final data = doc.data() as Map;
        return data['displayName'] ?? 'User';
      }
    } catch (e) {
      debugPrint('Error fetching user name: $e');
    }
    return 'User';
  }

  void _onTyping() {
    final user = _auth.currentUser;
    if (user == null) return;

    _typingRef.child(user.uid).set(true);

    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(seconds: 2), () {
      _typingRef.child(user.uid).set(false);
    });
  }

  Future<void> _removeTypingIndicator() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _typingRef.child(user.uid).set(false);
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final user = _auth.currentUser;
    if (user == null) return;

    _messageController.clear();

    final senderName = await _getUserDisplayName(user.uid);

    // Xoá typing indicator
    await _typingRef.child(user.uid).set(false);
    _typingTimer?.cancel();

    final message = Message(
      id: '',
      senderId: user.uid,
      senderEmail: user.email ?? 'unknown',
      senderName: senderName,
      text: text,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      replyToId: _replyToMessage?.id,
    );

    // Clear reply state
    setState(() {
      _replyToMessage = null;
    });

    try {
      await _messagesRef.add({
        ...message.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _roomRef.update({
        'lastMessage': text,
        'lastMessageTime': message.timestamp,
      });
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi gửi tin nhắn: $e')),
        );
      }
    }
  }

  Future<void> _deleteMessage(Message message) async {
    try {
      await _messagesRef.doc(message.id).update({
        'isDeleted': true,
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi xoá tin nhắn: $e')),
        );
      }
    }
  }

  void _showMessageActions(Message message) {
    final user = _auth.currentUser;
    final isOwner = message.senderId == user?.uid;

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.reply),
              title: const Text('Trả lời'),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _replyToMessage = message;
                });
                // Focus vào ô nhập
                FocusScope.of(context).requestFocus(FocusNode());
                Future.delayed(const Duration(milliseconds: 100), () {
                  FocusScope.of(context).requestFocus(
                    FocusNode(canRequestFocus: false),
                  );
                });
              },
            ),
            if (isOwner && !message.isDeleted)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text(
                  'Xoá',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _deleteMessage(message);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<Message?> _getRepliedMessage(String replyToId) async {
    try {
      final doc = await _messagesRef.doc(replyToId).get();
      if (doc.exists) {
        return Message.fromMap(doc.id, doc.data() as Map);
      }
    } catch (e) {
      debugPrint('Error fetching replied message: $e');
    }
    return null;
  }

  Widget _buildReplyPreview(Message message) {
    return FutureBuilder<Message?>(
      future: _getRepliedMessage(message.replyToId!),
      builder: (context, snapshot) {
        final repliedMsg = snapshot.data;
        if (repliedMsg == null || repliedMsg.isDeleted) {
          return const SizedBox.shrink();
        }
        return Container(
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(6),
            border: Border(
              left: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 3,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                repliedMsg.senderId == _auth.currentUser?.uid
                    ? 'Bạn'
                    : repliedMsg.senderName,
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                repliedMsg.text,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.roomName),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder(
              stream: _messagesRef
                  .orderBy('timestamp')
                  .snapshots(),
              builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Lỗi: ${snapshot.error}'));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text(
                        'Chưa có tin nhắn nào. Hãy gửi tin nhắn đầu tiên!\n\n'
                        'Lưu ý: Nếu đây là phòng chat cũ, cần tạo phòng mới vì dữ liệu đã chuyển từ Realtime Database sang Firestore.'),
                  );
                }

                final messages = <Message>[];
                for (var doc in snapshot.data!.docs) {
                  messages.add(
                      Message.fromMap(doc.id, doc.data() as Map));
                }

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_scrollController.hasClients) {
                    _scrollController.animateTo(
                      _scrollController.position.maxScrollExtent,
                      duration: const Duration(milliseconds: 100),
                      curve: Curves.easeOut,
                    );
                  }
                });

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMe = msg.senderId == user?.uid;

                    return GestureDetector(
                      onTap: () => _showMessageActions(msg),
                      child: Align(
                        alignment: isMe
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          constraints: BoxConstraints(
                            maxWidth:
                                MediaQuery.of(context).size.width * 0.75,
                          ),
                          decoration: BoxDecoration(
                            color: isMe
                                ? Theme.of(context)
                                    .colorScheme
                                    .primaryContainer
                                : Colors.grey[200],
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(16),
                              topRight: const Radius.circular(16),
                              bottomLeft: isMe
                                  ? const Radius.circular(16)
                                  : const Radius.circular(4),
                              bottomRight: isMe
                                  ? const Radius.circular(4)
                                  : const Radius.circular(16),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!isMe)
                                Text(
                                  msg.senderName,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              if (!isMe) const SizedBox(height: 4),
                              // Reply preview
                              if (msg.replyToId != null && !msg.isDeleted)
                                _buildReplyPreview(msg),
                              // Message content
                              if (msg.isDeleted)
                                Text(
                                  'Tin nhắn đã bị xoá',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontStyle: FontStyle.italic,
                                    color: Colors.grey[500],
                                  ),
                                )
                              else
                                Text(
                                  msg.text,
                                  style: const TextStyle(fontSize: 15),
                                ),
                              const SizedBox(height: 2),
                              Text(
                                _formatTime(msg.timestamp),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isMe
                                      ? Theme.of(context)
                                          .colorScheme
                                          .onPrimaryContainer
                                          .withOpacity(0.7)
                                      : Colors.grey[600],
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          // Reply banner
          if (_replyToMessage != null)
            Container(
              color: Colors.grey[100],
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Đang trả lời ${_replyToMessage!.senderId == _auth.currentUser?.uid ? "Bạn" : _replyToMessage!.senderName}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          _replyToMessage!.isDeleted
                              ? 'Tin nhắn đã bị xoá'
                              : _replyToMessage!.text,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () {
                      setState(() {
                        _replyToMessage = null;
                      });
                    },
                  ),
                ],
              ),
            ),
          // Typing indicator
          StreamBuilder(
            stream: _typingRef.onValue,
            builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
              if (!snapshot.hasData ||
                  snapshot.data!.snapshot.value == null) {
                return const SizedBox.shrink();
              }

              final typingData =
                  snapshot.data!.snapshot.value as Map? ?? {};
              final typingUsers = <String>[];
              typingData.forEach((key, value) {
                if (key != user?.uid && value == true) {
                  typingUsers.add(key.toString());
                }
              });

              if (typingUsers.isEmpty) {
                return const SizedBox.shrink();
              }

              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Text(
                  '${typingUsers.length} người đang nhập...',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              );
            },
          ),
          // Input field
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  blurRadius: 4,
                  offset: const Offset(0, -1),
                ),
              ],
            ),
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      hintText: 'Nhập tin nhắn...',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    textInputAction: TextInputAction.send,
                    onChanged: (_) => _onTyping(),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send),
                  color: Theme.of(context).colorScheme.primary,
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}