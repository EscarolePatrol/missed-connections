import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/constants/firestore_paths.dart';
import '../../../core/errors/failures.dart';
import '../domain/conversation.dart';
import '../domain/message.dart';

class MessagingRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Stream active conversations for a user (excludes dismissed).
  Stream<List<Conversation>> getConversations(String userId) {
    return _firestore
        .collection(FirestorePaths.conversations)
        .where('participantIds', arrayContains: userId)
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => Conversation.fromFirestore(doc))
            .where((conv) => !conv.isDismissed)
            .toList());
  }

  /// Stream messages in a conversation.
  Stream<List<Message>> getMessages(String conversationId) {
    return _firestore
        .collection(FirestorePaths.messages)
        .where('conversationId', isEqualTo: conversationId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => Message.fromFirestore(doc)).toList());
  }

  /// Send a message.
  Future<Either<Failure, Message>> sendMessage({
    required String conversationId,
    required String senderId,
    required String text,
  }) async {
    try {
      final msgRef = _firestore.collection(FirestorePaths.messages).doc();
      final message = Message(
        id: msgRef.id,
        conversationId: conversationId,
        senderId: senderId,
        text: text,
        createdAt: DateTime.now(),
      );

      await msgRef.set(message.toFirestore());

      // Update conversation with last message
      await _firestore
          .doc(FirestorePaths.conversation(conversationId))
          .update({
        'lastMessage': text,
        'lastMessageAt': FieldValue.serverTimestamp(),
      });

      return Right(message);
    } catch (e) {
      return Left(FirestoreFailure('Failed to send message: $e'));
    }
  }

  /// Get a conversation by ID.
  Future<Conversation?> getConversation(String conversationId) async {
    final doc = await _firestore
        .doc(FirestorePaths.conversation(conversationId))
        .get();
    if (!doc.exists) return null;
    return Conversation.fromFirestore(doc);
  }

  /// Dismiss a connection — the post author decides this isn't their match.
  /// Closes the conversation and either reactivates or deletes the post.
  Future<Either<Failure, void>> dismissConnection({
    required String conversationId,
    required String postId,
    required bool deletePost,
  }) async {
    try {
      final batch = _firestore.batch();

      // Mark conversation as dismissed
      batch.update(
        _firestore.doc(FirestorePaths.conversation(conversationId)),
        {
          'status': 'dismissed',
          'dismissedAt': FieldValue.serverTimestamp(),
        },
      );

      if (deletePost) {
        // Author chose to delete the post entirely
        batch.update(
          _firestore.doc(FirestorePaths.post(postId)),
          {'status': 'deleted'},
        );
      } else {
        // Reactivate the post so others can try claiming
        batch.update(
          _firestore.doc(FirestorePaths.post(postId)),
          {'status': 'active'},
        );
      }

      await batch.commit();
      return const Right(null);
    } catch (e) {
      return Left(FirestoreFailure('Failed to dismiss connection: $e'));
    }
  }
}
