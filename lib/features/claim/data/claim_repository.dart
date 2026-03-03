import 'package:cloud_functions/cloud_functions.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failures.dart';

class ClaimResult {
  final bool success;
  final int attemptsRemaining;
  final String? conversationId;

  const ClaimResult({
    required this.success,
    required this.attemptsRemaining,
    this.conversationId,
  });
}

class ClaimRepository {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  /// Submit a claim attempt by calling the verifyClaim Cloud Function.
  Future<Either<Failure, ClaimResult>> submitClaim({
    required String postId,
    required String answer,
  }) async {
    try {
      final callable = _functions.httpsCallable('verifyClaim');
      final result = await callable.call<Map<String, dynamic>>({
        'postId': postId,
        'answer': answer,
      });

      final data = result.data;
      return Right(ClaimResult(
        success: data['success'] as bool,
        attemptsRemaining: data['attemptsRemaining'] as int,
        conversationId: data['conversationId'] as String?,
      ));
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'resource-exhausted') {
        return const Left(
            ClaimFailure('Maximum attempts reached for this note.'));
      }
      return Left(ClaimFailure(e.message ?? 'Claim verification failed.'));
    } catch (e) {
      return Left(ClaimFailure('Failed to verify: $e'));
    }
  }
}
