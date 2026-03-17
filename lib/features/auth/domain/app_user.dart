import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class AppUser extends Equatable {
  final String id;
  final String displayName;
  final String email;
  final String username;
  final List<String> followingIds;
  final List<String> followerIds;
  final int pinCount;
  final bool isPaid;
  final DateTime createdAt;
  final String? fcmToken;

  const AppUser({
    required this.id,
    required this.displayName,
    required this.email,
    required this.username,
    this.followingIds = const [],
    this.followerIds = const [],
    this.pinCount = 0,
    this.isPaid = false,
    required this.createdAt,
    this.fcmToken,
  });

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data()! as Map<String, dynamic>;
    final displayName = data['displayName'] as String? ?? '';
    return AppUser(
      id: doc.id,
      displayName: displayName,
      email: data['email'] as String? ?? '',
      username: data['username'] as String? ??
          displayName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), ''),
      followingIds: List<String>.from(data['followingIds'] ?? []),
      followerIds: List<String>.from(data['followerIds'] ?? []),
      pinCount: (data['pinCount'] as num?)?.toInt() ?? 0,
      isPaid: data['isPaid'] as bool? ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      fcmToken: data['fcmToken'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'displayName': displayName,
      'displayNameLower': displayName.toLowerCase(),
      'email': email,
      'username': username,
      'followingIds': followingIds,
      'followerIds': followerIds,
      'pinCount': pinCount,
      'isPaid': isPaid,
      'createdAt': Timestamp.fromDate(createdAt),
      if (fcmToken != null) 'fcmToken': fcmToken,
    };
  }

  AppUser copyWith({
    String? displayName,
    String? email,
    String? username,
    List<String>? followingIds,
    List<String>? followerIds,
    int? pinCount,
    bool? isPaid,
    String? fcmToken,
  }) {
    return AppUser(
      id: id,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      username: username ?? this.username,
      followingIds: followingIds ?? this.followingIds,
      followerIds: followerIds ?? this.followerIds,
      pinCount: pinCount ?? this.pinCount,
      isPaid: isPaid ?? this.isPaid,
      createdAt: createdAt,
      fcmToken: fcmToken ?? this.fcmToken,
    );
  }

  @override
  List<Object?> get props => [
        id,
        displayName,
        email,
        username,
        followingIds,
        followerIds,
        pinCount,
        isPaid,
        createdAt,
        fcmToken,
      ];
}
