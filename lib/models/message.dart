class Message {
  final String id;
  final String senderId;
  final String senderEmail;
  final String senderName;
  final String text;
  final int timestamp;

  Message({
    required this.id,
    required this.senderId,
    required this.senderEmail,
    required this.senderName,
    required this.text,
    required this.timestamp,
  });

  factory Message.fromMap(String id, Map data) {
    return Message(
      id: id,
      senderId: data['senderId'] ?? '',
      senderEmail: data['senderEmail'] ?? '',
      senderName: data['senderName'] ?? '',
      text: data['text'] ?? '',
      timestamp: data['timestamp'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'senderEmail': senderEmail,
      'senderName': senderName,
      'text': text,
      'timestamp': timestamp,
    };
  }
}
