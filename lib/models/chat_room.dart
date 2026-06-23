class ChatRoom {
  final String id;
  final String name;
  final bool isGroup;
  final Map<String, dynamic> members;
  final Map<String, dynamic> memberEmails;
  final String lastMessage;
  final int lastMessageTime;

  ChatRoom({
    required this.id,
    required this.name,
    required this.isGroup,
    required this.members,
    required this.memberEmails,
    required this.lastMessage,
    required this.lastMessageTime,
  });

  factory ChatRoom.fromMap(String id, Map data) {
    return ChatRoom(
      id: id,
      name: data['name'] ?? '',
      isGroup: data['isGroup'] ?? false,
      members: Map<String, dynamic>.from(data['members'] ?? {}),
      memberEmails: Map<String, dynamic>.from(data['memberEmails'] ?? {}),
      lastMessage: data['lastMessage'] ?? '',
      lastMessageTime: data['lastMessageTime'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'isGroup': isGroup,
      'members': members,
      'memberEmails': memberEmails,
      'lastMessage': lastMessage,
      'lastMessageTime': lastMessageTime,
    };
  }
}
