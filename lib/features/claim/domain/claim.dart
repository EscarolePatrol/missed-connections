import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum ClaimStatus { pending, verified, rejected }

class Claim extends Equatable {
  final String id;
  final String postId;
  final String claimerId;
  final ClaimStatus status;
  final int attempts;
  final DateTime createdAt;
  final String? conversationId;

  const Claim({
    required this.id,
    required this.postId,
    required this.claimerId,
    this.status = ClaimStatus.pending,
    this.attempts = 0,
    required this.createdAt,
    this.conversationId,
  });

  factory Claim.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data()! as Map<String, dynamic>;
    return Claim(
      id: doc.id,
      postId: data['postId'] as String,
      claimerId: data['claimerId'] as String,
      status: ClaimStatus.values.firstWhere(
        (s) => s.name == (data['status'] as String?),
        orElse: () => ClaimStatus.pending,
      ),
      attempts: data['attempts'] as int? ?? 0,
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      conversationId: data['conversationId'] as String?,
    );
  }

  @override
  List<Object?> get props =>
      [id, postId, claimerId, status, attempts, createdAt, conversationId];
}
