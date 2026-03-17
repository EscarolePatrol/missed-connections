import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum TagRequestStatus { pending, accepted, hidden }

class TagRequest extends Equatable {
  final String id;
  final String pinId;
  final String authorId;
  final String authorDisplayName;
  final String taggedUserId;
  final String? locationTag;
  final String memoryExcerpt;
  final TagRequestStatus status;
  final DateTime createdAt;

  const TagRequest({
    required this.id,
    required this.pinId,
    required this.authorId,
    required this.authorDisplayName,
    required this.taggedUserId,
    this.locationTag,
    required this.memoryExcerpt,
    required this.status,
    required this.createdAt,
  });

  factory TagRequest.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data()! as Map<String, dynamic>;
    return TagRequest(
      id: doc.id,
      pinId: data['pinId'] as String? ?? '',
      authorId: data['authorId'] as String? ?? '',
      authorDisplayName: data['authorDisplayName'] as String? ?? 'Someone',
      taggedUserId: data['taggedUserId'] as String? ?? '',
      locationTag: data['locationTag'] as String?,
      memoryExcerpt: data['memoryExcerpt'] as String? ?? '',
      status: TagRequestStatus.values.firstWhere(
        (s) => s.name == (data['status'] as String?),
        orElse: () => TagRequestStatus.pending,
      ),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'pinId': pinId,
      'authorId': authorId,
      'authorDisplayName': authorDisplayName,
      'taggedUserId': taggedUserId,
      if (locationTag != null) 'locationTag': locationTag,
      'memoryExcerpt': memoryExcerpt,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  @override
  List<Object?> get props =>
      [id, pinId, authorId, taggedUserId, status, createdAt];
}
