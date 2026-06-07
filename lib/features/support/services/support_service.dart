import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final firestoreProvider = Provider((ref) => FirebaseFirestore.instance);

// 1. Service Layer
class SupportService {
  final FirebaseFirestore _firestore;
  SupportService(this._firestore);

  Future<void> sendMessage(
    String ticketId,
    String senderId,
    String text,
  ) async {
    final messageRef = _firestore
        .collection('support_tickets')
        .doc(ticketId)
        .collection('messages')
        .doc();

    final ticketRef = _firestore.collection('support_tickets').doc(ticketId);

    // Use a batch write to update message and ticket metadata cleanly together
    final batch = _firestore.batch();

    batch.set(messageRef, {
      'senderId': senderId,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
    });

    batch.update(ticketRef, {
      'lastMessage': text,
      'updatedAt': FieldValue.serverTimestamp(),
      'status': 'in_progress', // auto bump status
    });

    await batch.commit();
  }
}

final supportServiceProvider = Provider(
  (ref) => SupportService(ref.watch(firestoreProvider)),
);

// 2. Real-Time Chat Stream Data mapping
final chatStreamProvider =
    StreamProvider.family<List<Map<String, dynamic>>, String>((ref, ticketId) {
      return ref
          .watch(firestoreProvider)
          .collection('support_tickets')
          .doc(ticketId)
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .snapshots()
          .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
    });
