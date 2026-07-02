import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PresenceService {
  static final DatabaseReference _presenceRef =
      FirebaseDatabase.instance.ref('presence');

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

    _presenceRef
        .child(user.uid)
        .child('lastActive')
        .set(DateTime.now().millisecondsSinceEpoch);
  }

  static Stream<DatabaseEvent> getPresence(String uid) {
    return _presenceRef.child(uid).onValue;
  }
}