import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/loading_overlay.dart';
import '../../map/domain/map_providers.dart';
import '../domain/claim_providers.dart';

class ClaimScreen extends ConsumerStatefulWidget {
  final String postId;

  const ClaimScreen({super.key, required this.postId});

  @override
  ConsumerState<ClaimScreen> createState() => _ClaimScreenState();
}

class _ClaimScreenState extends ConsumerState<ClaimScreen> {
  final _answerController = TextEditingController();
  bool _isLoading = false;
  int _attemptsRemaining = 3;
  bool _claimSuccess = false;
  String? _conversationId;

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  Future<void> _submitClaim() async {
    final answer = _answerController.text.trim();
    if (answer.isEmpty) {
      AppSnackbar.error(context, 'Please enter your answer.');
      return;
    }

    setState(() => _isLoading = true);

    final result = await ref.read(claimRepositoryProvider).submitClaim(
          postId: widget.postId,
          answer: answer,
        );

    if (!mounted) return;
    setState(() => _isLoading = false);

    result.fold(
      (failure) => AppSnackbar.error(context, failure.message),
      (claimResult) {
        if (claimResult.success) {
          setState(() {
            _claimSuccess = true;
            _conversationId = claimResult.conversationId;
          });
        } else {
          setState(() {
            _attemptsRemaining = claimResult.attemptsRemaining;
          });
          if (claimResult.attemptsRemaining > 0) {
            AppSnackbar.error(
              context,
              '${AppStrings.claimFailed}. ${claimResult.attemptsRemaining} ${AppStrings.attemptsRemaining}.',
            );
          } else {
            AppSnackbar.error(
              context,
              'No more attempts remaining for this note.',
            );
          }
          _answerController.clear();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final postAsync = ref.watch(postDetailProvider(widget.postId));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
        title: Text(
          _claimSuccess ? AppStrings.claimSuccess : AppStrings.answerQuestion,
        ),
      ),
      body: LoadingOverlay(
        isLoading: _isLoading,
        child: _claimSuccess
            ? _buildSuccessView()
            : _buildClaimForm(postAsync),
      ),
    );
  }

  Widget _buildSuccessView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.favorite,
              size: 80,
              color: AppColors.terracotta,
            ),
            const SizedBox(height: 24),
            Text(
              AppStrings.claimSuccess,
              style: GoogleFonts.caveat(
                fontSize: 36,
                fontWeight: FontWeight.w700,
                color: AppColors.warmBrown,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'You can now message each other.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () {
                if (_conversationId != null) {
                  context.go('/conversation/$_conversationId');
                } else {
                  context.go('/conversations');
                }
              },
              icon: const Icon(Icons.chat),
              label: const Text('Start Chatting'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClaimForm(AsyncValue postAsync) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Think this note is about you?',
            style: GoogleFonts.caveat(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.warmBrown,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Answer the verification question to prove it.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 24),

          // Show the question
          postAsync.when(
            data: (post) {
              if (post == null) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.stickyYellow,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.cardShadow,
                      blurRadius: 6,
                      offset: const Offset(2, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Question:',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textHint,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      post.verificationQuestion,
                      style: GoogleFonts.caveat(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              );
            },
            loading: () => const Center(
              child:
                  CircularProgressIndicator(color: AppColors.warmBrown),
            ),
            error: (_, _) => Text(
              AppStrings.genericError,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),

          const SizedBox(height: 24),

          // Answer input
          TextField(
            controller: _answerController,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submitClaim(),
            decoration: const InputDecoration(
              labelText: 'Your answer',
              hintText: 'Type your answer here...',
              prefixIcon: Icon(Icons.key_outlined),
            ),
          ),

          const SizedBox(height: 8),
          Text(
            '$_attemptsRemaining ${AppStrings.attemptsRemaining}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: _attemptsRemaining <= 1
                      ? AppColors.error
                      : AppColors.textHint,
                ),
          ),

          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _attemptsRemaining > 0 ? _submitClaim : null,
              icon: const Icon(Icons.favorite_outline),
              label: const Text(AppStrings.claimConnection),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.terracotta,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
