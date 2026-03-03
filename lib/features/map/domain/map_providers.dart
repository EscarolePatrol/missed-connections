import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../data/post_repository.dart';
import 'post.dart';

final postRepositoryProvider = Provider<PostRepository>((ref) {
  return PostRepository();
});

final nearbyPostsProvider =
    StreamProvider.family<List<Post>, LatLng>((ref, center) {
  return ref.watch(postRepositoryProvider).getPostsNearLocation(
        latitude: center.latitude,
        longitude: center.longitude,
      );
});

final postDetailProvider = FutureProvider.family<Post?, String>((ref, postId) {
  return ref.watch(postRepositoryProvider).getPost(postId);
});
