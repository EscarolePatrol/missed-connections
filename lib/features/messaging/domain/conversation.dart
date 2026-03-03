import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum ConversationStatus { active, dismissed }

class Conversation extends Equatable {
  final String id;
  final String postId;
  final List<String> participantIds;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final DateTime createdAt;
  final ConversationStatus status;

  const Conversation({
    required this.id,
    required this.postId,
    required this.participantIds,
    this.lastMessage,
    this.lastMessageAt,
    required this.createdAt,
    this.status = ConversationStatus.active,
  });

  factory Conversation.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data()! as Map<String, dynamic>;
    return Conversation(
      id: doc.id,
      postId: data['postId'] as String,
      participantIds: List<String>.from(data['participantIds'] as List),
      lastMessage: data['lastMessage'] as String?,
      lastMessageAt: (data['lastMessageAt'] as Timestamp?)?.toDate(),
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: ConversationStatus.values.firstWhere(
        (s) => s.name == (data['status'] as String?),
        orElse: () => ConversationStatus.active,
      ),
    );
  }

  bool get isDismissed => status == ConversationStatus.dismissed;

  @override
  List<Object?> get props =>
      [id, postId, participantIds, lastMessage, lastMessageAt, createdAt, status];
}
