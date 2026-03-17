import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fpdart/fpdart.dart';
import 'package:geoflutterfire_plus/geoflutterfire_plus.dart';

import '../../../core/constants/firestore_paths.dart';
import '../../../core/constants/map_constants.dart';
import '../../../core/errors/failures.dart';
import '../domain/pin.dart';

class PinRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _pinsRef =>
      _firestore.collection(FirestorePaths.pins);

  /// Stream pins near a location, filtered by the active map view.
  Stream<List<Pin>> getPinsNearLocation({
    required double latitude,
    required double longitude,
    required MapView view,
    required String currentUserId,
    List<String> followingIds = const [],
    double radiusKm = MapConstants.geoQueryRadiusKm,
  }) {
    final center = GeoFirePoint(GeoPoint(latitude, longitude));

    Query<Map<String, dynamic>> Function(Query<Map<String, dynamic>>)?
        queryBuilder;
    bool Function(Pin)? clientFilter;

    switch (view) {
      case MapView.everyone:
        queryBuilder = (q) => q.where('privacy', isEqualTo: 'public');
        break;

      case MapView.friends:
        if (followingIds.isEmpty) return Stream.value([]);
        // whereIn is capped at 30 — Phase 7 will handle larger lists
        final ids = followingIds.take(30).toList();
        queryBuilder = (q) => q.where('authorId', whereIn: ids);
        // Client-side: exclude private pins from friends
        clientFilter = (pin) => pin.privacy != PinPrivacy.private;
        break;

      case MapView.justMe:
        queryBuilder = (q) => q.where('authorId', isEqualTo: currentUserId);
        break;
    }

    return GeoCollectionReference<Map<String, dynamic>>(_pinsRef)
        .subscribeWithin(
          center: center,
          radiusInKm: radiusKm,
          field: 'geo',
          geopointFrom: (data) =>
              (data['geo'] as Map<String, dynamic>)['geopoint'] as GeoPoint,
          queryBuilder: queryBuilder,
        )
        .map((snapshots) {
          final pins =
              snapshots.map((snap) => Pin.fromFirestore(snap)).toList();
          final filtered =
              clientFilter != null ? pins.where(clientFilter).toList() : pins;
          return filtered.take(MapConstants.maxMarkersPerQuery).toList();
        });
  }

  /// Get a single pin by ID.
  Future<Pin?> getPin(String pinId) async {
    final doc = await _pinsRef.doc(pinId).get();
    if (!doc.exists) return null;
    return Pin.fromFirestore(doc);
  }

  /// Create a new pin.
  Future<Either<Failure, Pin>> createPin(Pin pin) async {
    try {
      final docRef = _pinsRef.doc();
      final newPin = Pin(
        id: docRef.id,
        authorId: pin.authorId,
        pinType: pin.pinType,
        privacy: pin.privacy,
        memoryText: pin.memoryText,
        location: pin.location,
        geohash: pin.geohash,
        locationTag: pin.locationTag,
        locationTagId: pin.locationTagId,
        taggedFriendIds: pin.taggedFriendIds,
        createdAt: DateTime.now(),
      );

      await docRef.set(newPin.toFirestore());

      // Best-effort pinCount increment — doesn't block pin creation
      _firestore.doc(FirestorePaths.user(newPin.authorId)).update({
        'pinCount': FieldValue.increment(1),
      });

      return Right(newPin);
    } catch (e) {
      return Left(FirestoreFailure('Failed to create pin: $e'));
    }
  }

  /// Flag a pin.
  Future<Either<Failure, void>> flagPin({
    required String pinId,
    required String flaggedBy,
    required String reason,
  }) async {
    try {
      await _firestore
          .collection(FirestorePaths.pinFlags(pinId))
          .doc(flaggedBy)
          .set({
        'flaggedBy': flaggedBy,
        'reason': reason,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return const Right(null);
    } catch (e) {
      return Left(FirestoreFailure('Failed to flag pin: $e'));
    }
  }
}
