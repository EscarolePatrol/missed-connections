import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/claim_repository.dart';

final claimRepositoryProvider = Provider<ClaimRepository>((ref) {
  return ClaimRepository();
});
