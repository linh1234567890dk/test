class Note {
  final String? id; // Firestore document ID
  final String date; // format: yyyy-MM-dd
  final String title;
  final String content;
  final DateTime createdAt;
  final String userId;

  Note({
    this.id,
    required this.date,
    required this.title,
    required this.content,
    required this.userId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'date': date,
      'title': title,
      'content': content,
      'userId': userId,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  factory Note.fromMap(String? id, Map<String, dynamic> map) {
    return Note(
      id: id,
      date: map['date'] as String? ?? '',
      title: map['title'] as String? ?? '',
      content: map['content'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(
              (map['createdAt'] as int?) ?? DateTime.now().millisecondsSinceEpoch)
          : DateTime.now(),
    );
  }
}