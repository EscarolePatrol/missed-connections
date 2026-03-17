import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/constants/firestore_paths.dart';
import '../../../core/errors/failures.dart';
import '../domain/tag_request.dart';

class AlertsRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _tagRequestsRef =>
      _firestore.collection(FirestorePaths.tagRequests);

  /// Stream of pending tag requests for a user, newest first.
  Stream<List<TagRequest>> tagRequestsStream(String userId) {
    return _tagRequestsRef
        .where('taggedUserId', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(TagRequest.fromFirestore).toList());
  }

  /// Write one tag request per tagged friend (batched).
  Future<Either<Failure, void>> createTagRequests({
    required String pinId,
    required String authorId,
    required String authorDisplayName,
    required List<String> taggedFriendIds,
    String? locationTag,
    required String memoryExcerpt,
  }) async {
    try {
      final batch = _firestore.batch();
      for (final taggedUserId in taggedFriendIds) {
        final docRef = _tagRequestsRef.doc();
        final request = TagRequest(
          id: docRef.id,
          pinId: pinId,
          authorId: authorId,
          authorDisplayName: authorDisplayName,
          taggedUserId: taggedUserId,
          locationTag: locationTag,
          memoryExcerpt: memoryExcerpt,
          status: TagRequestStatus.pending,
          createdAt: DateTime.now(),
        );
        batch.set(docRef, request.toFirestore());
      }
      await batch.commit();
      return const Right(null);
    } catch (e) {
      return Left(FirestoreFailure('Failed to create tag requests: $e'));
    }
  }

  /// Accept or hide a tag request.
  Future<Either<Failure, void>> updateTagRequestStatus(
    String tagRequestId,
    TagRequestStatus status,
  ) async {
    try {
      await _tagRequestsRef
          .doc(tagRequestId)
          .update({'status': status.name});
      return const Right(null);
    } catch (e) {
      return Left(FirestoreFailure('Failed to update tag request: $e'));
    }
  }
}
