import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../auth/domain/auth_providers.dart';
import '../../social/domain/social_providers.dart';
import '../data/pin_repository.dart';
import 'pin.dart';

final pinRepositoryProvider = Provider<PinRepository>((ref) {
  return PinRepository();
});

/// The active map view toggle (Everyone / Friends / Just Me).
final currentMapViewProvider =
    StateProvider<MapView>((ref) => MapView.everyone);

/// Nearby pins stream — reacts to map center, active view, and followingIds.
final nearbyPinsProvider =
    StreamProvider.family<List<Pin>, LatLng>((ref, center) {
  final view = ref.watch(currentMapViewProvider);
  final uid = ref.watch(authStateProvider).valueOrNull?.uid ?? '';

  // Only load followingIds when on Friends view (avoids unnecessary reads)
  final followingIds = view == MapView.friends
      ? (ref.watch(currentUserStreamProvider).valueOrNull?.followingIds ?? [])
      : <String>[];

  return ref.watch(pinRepositoryProvider).getPinsNearLocation(
        latitude: center.latitude,
        longitude: center.longitude,
        view: view,
        currentUserId: uid,
        followingIds: followingIds,
      );
});

final pinDetailProvider = FutureProvider.family<Pin?, String>((ref, pinId) {
  return ref.watch(pinRepositoryProvider).getPin(pinId);
});
