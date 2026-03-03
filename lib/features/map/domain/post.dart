import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum PostStatus { active, claimed, flagged, expired, hidden, deleted }

class Post extends Equatable {
  final String id;
  final String authorId;
  final GeoPoint location;
  final String geohash;
  final String locationName;
  final String description;
  final String story;
  final String verificationQuestion;
  final String verificationAnswerHash;
  final PostStatus status;
  final DateTime createdAt;
  final DateTime expiresAt;

  const Post({
    required this.id,
    required this.authorId,
    required this.location,
    required this.geohash,
    required this.locationName,
    required this.description,
    required this.story,
    required this.verificationQuestion,
    required this.verificationAnswerHash,
    this.status = PostStatus.active,
    required this.createdAt,
    required this.expiresAt,
  });

  factory Post.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data()! as Map<String, dynamic>;
    final geo = data['geo'] as Map<String, dynamic>?;
    return Post(
      id: doc.id,
      authorId: data['authorId'] as String,
      location: geo?['geopoint'] as GeoPoint? ?? const GeoPoint(0, 0),
      geohash: geo?['geohash'] as String? ?? '',
      locationName: data['locationName'] as String? ?? '',
      description: data['description'] as String,
      story: data['story'] as String,
      verificationQuestion: data['verificationQuestion'] as String,
      verificationAnswerHash: data['verificationAnswerHash'] as String,
      status: PostStatus.values.firstWhere(
        (s) => s.name == (data['status'] as String?),
        orElse: () => PostStatus.active,
      ),
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expiresAt:
          (data['expiresAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'authorId': authorId,
      'geo': {
        'geopoint': location,
        'geohash': geohash,
      },
      'locationName': locationName,
      'description': description,
      'story': story,
      'verificationQuestion': verificationQuestion,
      'verificationAnswerHash': verificationAnswerHash,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
    };
  }

  bool get isActive => status == PostStatus.active;
  bool get isExpired => DateTime.now().isAfter(expiresAt);

  @override
  List<Object?> get props => [
        id,
        authorId,
        location,
        geohash,
        locationName,
        description,
        story,
        verificationQuestion,
        verificationAnswerHash,
        status,
        createdAt,
        expiresAt,
      ];
}
