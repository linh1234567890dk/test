import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/note.dart';

class DatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? get _userId => FirebaseAuth.instance.currentUser?.uid;

  Future<void> insertNote(Note note) async {
    if (_userId == null) return;
    await _firestore.collection('notes').add(note.toMap());
  }

  Stream<List<Note>> getNotesByDate(String date) {
    if (_userId == null) return const Stream.empty();
    return _firestore
        .collection('notes')
        .where('userId', isEqualTo: _userId)
        .where('date', isEqualTo: date)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs
                .map((doc) => Note.fromMap(doc.id, doc.data()))
                .toList());
  }

  Future<List<String>> getDatesWithNotes() async {
    if (_userId == null) return [];
    final snapshot = await _firestore
        .collection('notes')
        .where('userId', isEqualTo: _userId)
        .get();
    final dates = <String>{};
    for (var doc in snapshot.docs) {
      final date = doc.data()['date'] as String?;
      if (date != null) {
        dates.add(date);
      }
    }
    return dates.toList();
  }

  Future<void> updateNote(Note note) async {
    if (_userId == null || note.id == null) return;
    await _firestore.collection('notes').doc(note.id).update({
      'title': note.title,
      'content': note.content,
    });
  }

  Future<void> deleteNote(String id) async {
    if (_userId == null) return;
    await _firestore.collection('notes').doc(id).delete();
  }
}