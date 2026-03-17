import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/domain/app_user.dart';
import '../../auth/domain/auth_providers.dart';
import '../data/social_repository.dart';

final socialRepositoryProvider = Provider<SocialRepository>(
  (ref) => SocialRepository(),
);

/// Stream of the currently logged-in user's full Firestore profile.
final currentUserStreamProvider = StreamProvider<AppUser?>((ref) {
  final uid = ref.watch(authStateProvider).valueOrNull?.uid;
  if (uid == null) return Stream.value(null);
  return ref.watch(socialRepositoryProvider).userStream(uid);
});

/// Stream of any user's Firestore profile by UID.
final userProfileProvider =
    StreamProvider.family<AppUser?, String>((ref, uid) {
  return ref.watch(socialRepositoryProvider).userStream(uid);
});

/// Whether the current user follows a given user.
/// Family key: target user's UID.
final isFollowingProvider =
    StreamProvider.family<bool, String>((ref, targetUid) {
  final currentUid = ref.watch(authStateProvider).valueOrNull?.uid;
  if (currentUid == null) return Stream.value(false);
  return ref
      .watch(socialRepositoryProvider)
      .isFollowingStream(currentUid, targetUid);
});

/// User search results.
final userSearchResultsProvider =
    FutureProvider.family<List<AppUser>, String>((ref, query) {
  final currentUid = ref.watch(authStateProvider).valueOrNull?.uid;
  return ref
      .watch(socialRepositoryProvider)
      .searchUsers(query, excludeUid: currentUid);
});

/// Users that the current user is following (up to 30).
final followingUsersProvider = FutureProvider<List<AppUser>>((ref) async {
  final currentUser = ref.watch(currentUserStreamProvider).valueOrNull;
  if (currentUser == null || currentUser.followingIds.isEmpty) return [];
  final repo = ref.watch(socialRepositoryProvider);
  final futures = currentUser.followingIds
      .take(30)
      .map((uid) => repo.getUser(uid))
      .toList();
  final results = await Future.wait(futures);
  return results.whereType<AppUser>().toList();
});
