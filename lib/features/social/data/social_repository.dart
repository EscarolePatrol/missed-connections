import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/constants/firestore_paths.dart';
import '../../../core/errors/failures.dart';
import '../../auth/domain/app_user.dart';

class SocialRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Stream a user's Firestore document.
  Stream<AppUser?> userStream(String uid) {
    return _firestore.doc(FirestorePaths.user(uid)).snapshots().map((snap) {
      if (!snap.exists) return null;
      return AppUser.fromFirestore(snap);
    });
  }

  /// One-time fetch of a user.
  Future<AppUser?> getUser(String uid) async {
    final doc = await _firestore.doc(FirestorePaths.user(uid)).get();
    if (!doc.exists) return null;
    return AppUser.fromFirestore(doc);
  }

  /// Search users by displayName prefix (case-insensitive via displayNameLower).
  Future<List<AppUser>> searchUsers(String query, {String? excludeUid}) async {
    if (query.trim().isEmpty) return [];
    final lower = query.trim().toLowerCase();
    final snap = await _firestore
        .collection(FirestorePaths.users)
        .where('displayNameLower', isGreaterThanOrEqualTo: lower)
        .where('displayNameLower', isLessThanOrEqualTo: '$lower\uf8ff')
        .limit(20)
        .get();
    return snap.docs
        .map((d) => AppUser.fromFirestore(d))
        .where((u) => u.id != excludeUid)
        .toList();
  }

  /// Stream whether [followerId] follows [followingId].
  Stream<bool> isFollowingStream(String followerId, String followingId) {
    return _firestore
        .doc(FirestorePaths.follow(followerId, followingId))
        .snapshots()
        .map((snap) => snap.exists);
  }

  /// Follow a user. Updates both users' arrays atomically.
  Future<Either<Failure, void>> followUser({
    required String followerId,
    required String followingId,
  }) async {
    try {
      final batch = _firestore.batch();

      batch.set(
        _firestore.doc(FirestorePaths.follow(followerId, followingId)),
        {
          'followerId': followerId,
          'followingId': followingId,
          'createdAt': FieldValue.serverTimestamp(),
        },
      );

      batch.update(_firestore.doc(FirestorePaths.user(followerId)), {
        'followingIds': FieldValue.arrayUnion([followingId]),
      });

      batch.update(_firestore.doc(FirestorePaths.user(followingId)), {
        'followerIds': FieldValue.arrayUnion([followerId]),
      });

      await batch.commit();
      return const Right(null);
    } catch (e) {
      return Left(FirestoreFailure('Failed to follow user: $e'));
    }
  }

  /// Unfollow a user.
  Future<Either<Failure, void>> unfollowUser({
    required String followerId,
    required String followingId,
  }) async {
    try {
      final batch = _firestore.batch();

      batch.delete(
        _firestore.doc(FirestorePaths.follow(followerId, followingId)),
      );

      batch.update(_firestore.doc(FirestorePaths.user(followerId)), {
        'followingIds': FieldValue.arrayRemove([followingId]),
      });

      batch.update(_firestore.doc(FirestorePaths.user(followingId)), {
        'followerIds': FieldValue.arrayRemove([followerId]),
      });

      await batch.commit();
      return const Right(null);
    } catch (e) {
      return Left(FirestoreFailure('Failed to unfollow user: $e'));
    }
  }
}
