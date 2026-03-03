import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fpdart/fpdart.dart';
import 'package:geoflutterfire_plus/geoflutterfire_plus.dart';

import '../../../core/constants/firestore_paths.dart';
import '../../../core/constants/map_constants.dart';
import '../../../core/errors/failures.dart';
import '../domain/post.dart';

class PostRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _postsRef =>
      _firestore.collection(FirestorePaths.posts);

  /// Stream posts near a location using geo queries.
  Stream<List<Post>> getPostsNearLocation({
    required double latitude,
    required double longitude,
    double radiusKm = MapConstants.geoQueryRadiusKm,
  }) {
    final center = GeoFirePoint(GeoPoint(latitude, longitude));

    return GeoCollectionReference<Map<String, dynamic>>(_postsRef)
        .subscribeWithin(
          center: center,
          radiusInKm: radiusKm,
          field: 'geo',
          geopointFrom: (data) =>
              (data['geo'] as Map<String, dynamic>)['geopoint'] as GeoPoint,
        )
        .map((snapshots) => snapshots
            .map((snap) => Post.fromFirestore(snap))
            .where((post) => post.isActive && !post.isExpired)
            .take(MapConstants.maxMarkersPerQuery)
            .toList());
  }

  /// Get a single post by ID.
  Future<Post?> getPost(String postId) async {
    final doc = await _postsRef.doc(postId).get();
    if (!doc.exists) return null;
    return Post.fromFirestore(doc);
  }

  /// Create a new post.
  Future<Either<Failure, Post>> createPost(Post post) async {
    try {
      final docRef = _postsRef.doc();
      final newPost = Post(
        id: docRef.id,
        authorId: post.authorId,
        location: post.location,
        geohash: post.geohash,
        locationName: post.locationName,
        description: post.description,
        story: post.story,
        verificationQuestion: post.verificationQuestion,
        verificationAnswerHash: post.verificationAnswerHash,
        status: PostStatus.active,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(days: 30)),
      );

      await docRef.set(newPost.toFirestore());
      return Right(newPost);
    } catch (e) {
      return Left(FirestoreFailure('Failed to create post: $e'));
    }
  }

  /// Flag a post.
  Future<Either<Failure, void>> flagPost({
    required String postId,
    required String flaggedBy,
    required String reason,
  }) async {
    try {
      await _firestore
          .collection(FirestorePaths.postFlags(postId))
          .doc(flaggedBy)
          .set({
        'flaggedBy': flaggedBy,
        'reason': reason,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return const Right(null);
    } catch (e) {
      return Left(FirestoreFailure('Failed to flag post: $e'));
    }
  }
}
