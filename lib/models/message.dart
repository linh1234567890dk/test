class Message {
  final String id;
  final String senderId;
  final String senderEmail;
  final String senderName;
  final String text;
  final int timestamp;
  final bool isDeleted;
  final String? replyToId;

  Message({
    required this.id,
    required this.senderId,
    required this.senderEmail,
    required this.senderName,
    required this.text,
    required this.timestamp,
    this.isDeleted = false,
    this.replyToId,
  });

  factory Message.fromMap(String id, Map data) {
    return Message(
      id: id,
      senderId: data['senderId'] ?? '',
      senderEmail: data['senderEmail'] ?? '',
      senderName: data['senderName'] ?? '',
      text: data['text'] ?? '',
      timestamp: data['timestamp'] ?? 0,
      isDeleted: data['isDeleted'] ?? false,
      replyToId: data['replyToId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'senderEmail': senderEmail,
      'senderName': senderName,
      'text': text,
      'timestamp': timestamp,
      'isDeleted': isDeleted,
      if (replyToId != null) 'replyToId': replyToId,
    };
  }
}