import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/domain/auth_providers.dart';
import '../data/alerts_repository.dart';
import 'tag_request.dart';

final alertsRepositoryProvider = Provider<AlertsRepository>(
  (ref) => AlertsRepository(),
);

/// Stream of pending tag requests for the current user.
final tagRequestsProvider = StreamProvider<List<TagRequest>>((ref) {
  final uid = ref.watch(authStateProvider).valueOrNull?.uid;
  if (uid == null) return Stream.value([]);
  return ref.watch(alertsRepositoryProvider).tagRequestsStream(uid);
});
