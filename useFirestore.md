# Kế hoạch Migrate: Realtime Database → Firestore + Realtime Database

## Mục tiêu

Chia tách rõ ràng 2 loại database:
- **Firestore**: Lưu trữ dữ liệu chính (messages, rooms, users, notes)
- **Realtime Database**: Real-time features (typing indicator, presence, online status)

---

## 1. Kiến trúc mới

```
Firebase Project
│
├── Firestore (dữ liệu chính)
│   ├── users/{uid}
│   │   ├── email, displayName, fcmToken
│   │   └── createdAt
│   ├── rooms/{roomId}
│   │   ├── name, isGroup, members[], memberEmails[]
│   │   ├── lastMessage, lastMessageTime
│   │   └── createdAt
│   ├── messages/{roomId}/messages/{messageId}  ← subcollection
│   │   ├── senderId, senderName, senderEmail
│   │   ├── text, timestamp
│   │   ├── isDeleted, replyToId
│   │   └── createdAt
│   └── notes/{noteId}
│       ├── userId, date, title, content
│       └── createdAt
│
└── Realtime Database (real-time features)
    ├── typing/{roomId}/{uid}: true/false
    └── presence/{uid}: "online"/"offline"/lastSeen
```

---

## 2. Dependencies cần thêm

### pubspec.yaml

```yaml
dependencies:
  cloud_firestore: ^5.4.4      # Thêm mới
  firebase_core: ^3.6.0         # Đã có
  firebase_auth: ^5.3.1         # Đã có
  firebase_database: ^11.1.4    # Đã có (giữ lại cho typing/presence)
  firebase_messaging: ^15.1.3   # Thêm mới (cho push notification sau)
```

### android/app/build.gradle

```gradle
defaultConfig {
    minSdk = 23  // Đã có, không cần sửa
}
// Không cần thêm gì, google-services plugin đã có
```

### ios/Runner/Info.plist

```xml
<!-- Thêm nếu cần push notification sau này -->
<key>UIBackgroundModes</key>
<array>
    <string>remote-notification</string>
</array>
```

---

## 3. Firestore Rules

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users: chỉ user đó mới đọc/ghi được
    match /users/{uid} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
      allow read: if request.auth != null; // Cho phép tìm kiếm user
    }

    // Rooms
    match /rooms/{roomId} {
      allow read: if request.auth != null && 
        resource.data.members[request.auth.uid] == true;
      allow create: if request.auth != null;
      allow write: if request.auth != null && 
        resource.data.members[request.auth.uid] == true;
    }

    // Messages (subcollection của rooms)
    match /rooms/{roomId}/messages/{messageId} {
      allow read: if request.auth != null && 
        get(/databases/$(database)/documents/rooms/$(roomId)).data.members[request.auth.uid] == true;
      allow create: if request.auth != null;
      allow update: if request.auth != null && 
        resource.data.senderId == request.auth.uid;
      allow delete: if false; // Không cho xoá cứng
    }

    // Notes
    match /notes/{noteId} {
      allow read, write: if request.auth != null && 
        resource.data.userId == request.auth.uid;
      allow create: if request.auth != null;
    }
  }
}
```
(Rule này khiến không có đoạn chat, đang sử dụng:
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```
)

## 4. Realtime Database Rules

```json
{
  "rules": {
    "typing": {
      "$roomId": {
        "$uid": {
          ".read": "auth !== null",
          ".write": "$uid === auth.uid"
        }
      }
    },
    "presence": {
      "$uid": {
        ".read": "auth !== null",
        ".write": "$uid === auth.uid"
      }
    }
  }
}
```

---

## 5. Models cần thêm/sửa

### lib/models/message.dart (sửa - thêm createdAt cho Firestore)

```dart
class Message {
  final String id;
  final String senderId;
  final String senderEmail;
  final String senderName;
  final String text;
  final int timestamp;
  final bool isDeleted;
  final String? replyToId;
  final DateTime createdAt; // Thêm

  // toMap() cho Firestore: dùng Map<String, dynamic>
  // fromMap() cho Firestore
}
```

### lib/models/chat_room.dart (sửa - members thành List)

```dart
class ChatRoom {
  final String id;
  final String name;
  final bool isGroup;
  final List<String> members;       // List thay vì Map
  final Map<String, String> memberEmails;
  final String lastMessage;
  final int lastMessageTime;
  final DateTime createdAt;         // Thêm
}
```

### Model mới: lib/models/presence.dart

```dart
class Presence {
  final String uid;
  final String status; // "online" / "offline"
  final int lastSeen;
  final int lastActive;
}
```

---

## 6. Code cần sửa

### 6.1. lib/services/database_service.dart

**Trạng thái hiện tại**: Dùng SQLite cho notes
**Sửa thành**: Dùng Firestore cho notes

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> insertNote(Note note) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await _firestore.collection('notes').add({
      ...note.toMap(),
      'userId': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Note>> getNotesByDate(String date) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.empty();
    return _firestore
        .collection('notes')
        .where('userId', isEqualTo: user.uid)
        .where('date', isEqualTo: date)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Note.fromMap(doc.id, doc.data())).toList());
  }

  Future<void> updateNote(Note note) async {
    await _firestore.collection('notes').doc(note.id).update({
      'title': note.title,
      'content': note.content,
    });
  }

  Future<void> deleteNote(String id) async {
    await _firestore.collection('notes').doc(id).delete();
  }
}
```

### 6.2. lib/screens/login_screen.dart

**Sửa**: Lưu user vào Firestore thay vì Realtime Database

```dart
// Thay:
final ref = FirebaseDatabase.instance.ref('users/${user.uid}');

// Thành:
final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
```

### 6.3. lib/screens/chat_list_screen.dart

**Sửa**: Đọc rooms từ Firestore thay vì Realtime Database

```dart
// Thay:
stream: _databaseRef.child('rooms').orderByChild('lastMessageTime').onValue,

// Thành:
stream: FirebaseFirestore.instance
    .collection('rooms')
    .where('members.${currentUser?.uid}', isEqualTo: true)
    .orderBy('lastMessageTime', descending: true)
    .snapshots(),
```

### 6.4. lib/screens/chat_screen.dart

**Sửa**: Đọc/ghi messages vào Firestore thay vì Realtime Database

```dart
// Khởi tạo
final _messagesRef = FirebaseFirestore.instance
    .collection('rooms')
    .doc(widget.roomId)
    .collection('messages');

// Đọc messages (real-time)
stream: _messagesRef
    .orderBy('timestamp', ascending: true)
    .snapshots(),

// Gửi message
await _messagesRef.add(message.toMap());
await FirebaseFirestore.instance
    .collection('rooms')
    .doc(widget.roomId)
    .update({
  'lastMessage': text,
  'lastMessageTime': message.timestamp,
});

// Xoá mềm
await _messagesRef.doc(message.id).update({'isDeleted': true});

// Lấy replied message
final doc = await _messagesRef.doc(replyToId).get();
```

### 6.5. lib/screens/create_chat_screen.dart

**Sửa**: Tạo room trên Firestore, tìm user từ Firestore

```dart
// Tạo room
final docRef = await FirebaseFirestore.instance.collection('rooms').add({
  'name': groupName,
  'isGroup': true,
  'members': {for (var uid in allUids) uid: true},
  'memberEmails': memberEmails,
  'lastMessage': 'Nhóm chat được tạo',
  'lastMessageTime': DateTime.now().millisecondsSinceEpoch,
  'createdAt': FieldValue.serverTimestamp(),
});

// Tìm user
stream: FirebaseFirestore.instance.collection('users').snapshots(),
```

### 6.6. lib/screens/chat_screen.dart (thêm typing indicator)

```dart
// Biến
final _typingRef = FirebaseDatabase.instance.ref('typing/${widget.roomId}');
bool _isSomeoneTyping = false;
String _whoIsTyping = '';
Timer? _typingTimer;

// Khi user bắt đầu gõ
void _onTyping() {
  final user = _auth.currentUser;
  if (user == null) return;
  
  _typingRef.child(user.uid).set(true);
  
  _typingTimer?.cancel();
  _typingTimer = Timer(const Duration(seconds: 2), () {
    _typingRef.child(user.uid).set(false);
  });
}

// Lắng nghe typing
StreamBuilder(
  stream: _typingRef.onValue,
  builder: (context, snapshot) {
    // Hiển thị "user đang nhập..." nếu có người khác typing
  },
)

// Khi gửi tin nhắn xong
_typingRef.child(user.uid).set(false);

// Dispose
@override
void dispose() {
  _typingRef.child(_auth.currentUser?.uid ?? '').set(false);
  _typingTimer?.cancel();
  super.dispose();
}
```

### 6.7. lib/screens/note_screen.dart

**Sửa**: Dùng Firestore service mới (không cần sửa nhiều, chỉ cần đổi import DatabaseService)

---

## 7. File mới cần tạo

### lib/services/presence_service.dart

```dart
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PresenceService {
  static final DatabaseReference _presenceRef = FirebaseDatabase.instance.ref('presence');

  static void goOnline() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    _presenceRef.child(user.uid).set({
      'status': 'online',
      'lastSeen': DateTime.now().millisecondsSinceEpoch,
      'lastActive': DateTime.now().millisecondsSinceEpoch,
    });

    // Tự động set offline khi app tắt
    _presenceRef.child(user.uid).onDisconnect().set({
      'status': 'offline',
      'lastSeen': DateTime.now().millisecondsSinceEpoch,
      'lastActive': DateTime.now().millisecondsSinceEpoch,
    });
  }

  static void goOffline() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    _presenceRef.child(user.uid).set({
      'status': 'offline',
      'lastSeen': DateTime.now().millisecondsSinceEpoch,
      'lastActive': DateTime.now().millisecondsSinceEpoch,
    });
  }

  static void updateLastActive() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    _presenceRef.child(user.uid).child('lastActive')
        .set(DateTime.now().millisecondsSinceEpoch);
  }

  static Stream<DatabaseEvent> getPresence(String uid) {
    return _presenceRef.child(uid).onValue;
  }
}
```

### lib/services/typing_service.dart (nếu muốn tách riêng)

Hoặc có thể gộp vào chat_screen.dart như ở mục 6.6

---

## 8. Thứ tự thực hiện

| Bước | File / Việc làm | Thời gian dự kiến |
|------|----------------|-------------------|
| 1 | Thêm `cloud_firestore` vào pubspec.yaml + chạy `flutter pub get` | 5 phút |
| 2 | Viết Firestore rules trên Console | 10 phút |
| 3 | Viết Realtime Database rules mới (chỉ typing/presence) | 5 phút |
| 4 | Sửa `login_screen.dart` - lưu user vào Firestore | 10 phút |
| 5 | Sửa `chat_list_screen.dart` - đọc rooms từ Firestore | 20 phút |
| 6 | Sửa `create_chat_screen.dart` - tạo room + tìm user từ Firestore | 20 phút |
| 7 | Sửa `chat_screen.dart` - messages từ RTDB → Firestore | 30 phút |
| 8 | Sửa `chat_screen.dart` - thêm typing indicator (RTDB) | 20 phút |
| 9 | Tạo `presence_service.dart` + gọi goOnline/goOffline | 15 phút |
| 10 | Sửa `database_service.dart` - notes từ SQLite → Firestore | 15 phút |
| 11 | Kiểm tra tổng thể, fix bug | 20 phút |

**Tổng thời gian dự kiến**: ~2.5 - 3 tiếng

---

## 9. Lưu ý khi migrate

### Dữ liệu cũ trên Realtime Database

Sau khi migrate, dữ liệu cũ trên RTDB sẽ không được dùng cho messages/rooms/users nữa. Có thể:
- **Xoá hẳn** các node `messages`, `rooms`, `users` trên RTDB (chỉ giữ `typing`, `presence`)
- **Giữ lại** để backup, sau này xoá

### google-services.json

**Không cần sửa**, file này đã config cho toàn bộ Firebase project (bao gồm cả Firestore + Realtime Database)

### Tính tương thích ngược

Sau khi migrate:
- App cũ (chưa update) sẽ không đọc được dữ liệu mới trên Firestore
- Cần đảm bảo tất cả user đều update app
- Hoặc có thể chạy song song cả 2 DB trong 1 thời gian (phức tạp)

---

## 10. Kết quả sau khi hoàn thành

### ✅ Firestore (dữ liệu chính)
- Messages, Rooms, Users, Notes
- Query mạnh mẽ, pagination, indexing
- Dễ dàng mở rộng tính năng sau này

### ✅ Realtime Database (real-time)
- Typing indicator
- Presence (online/offline)
- Độ trễ thấp nhất

### ✅ Notes sync lên cloud (không còn SQLite local)
- Không mất dữ liệu khi đổi máy
- Đồng bộ real-time
- Dùng chung Firebase Auth