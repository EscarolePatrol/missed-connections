import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/sticky_note_card.dart';
import '../../auth/domain/auth_providers.dart';
import '../domain/map_providers.dart';

class PostDetailScreen extends ConsumerWidget {
  final String postId;

  const PostDetailScreen({super.key, required this.postId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postAsync = ref.watch(postDetailProvider(postId));
    final authState = ref.watch(authStateProvider);
    final currentUserId = authState.valueOrNull?.uid;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.flag_outlined),
            tooltip: AppStrings.reportContent,
            onPressed: () {
              _showReportDialog(context, ref);
            },
          ),
        ],
      ),
      body: postAsync.when(
        data: (post) {
          if (post == null) {
            return Center(
              child: Text(
                'Note not found',
                style: GoogleFonts.caveat(
                  fontSize: 24,
                  color: AppColors.textSecondary,
                ),
              ),
            );
          }

          final isAuthor = currentUserId == post.authorId;
          final dateFormat = DateFormat('MMMM d, yyyy');

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Sticky note card
                StickyNoteCard(
                  title: post.description,
                  body: post.story,
                  subtitle: post.locationName,
                  colorSeed: post.id.hashCode,
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                ),
                const SizedBox(height: 24),

                // Metadata
                Row(
                  children: [
                    Icon(Icons.place_outlined,
                        size: 16, color: AppColors.textHint),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        post.locationName,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.calendar_today_outlined,
                        size: 16, color: AppColors.textHint),
                    const SizedBox(width: 4),
                    Text(
                      dateFormat.format(post.createdAt),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.timer_outlined,
                        size: 16, color: AppColors.textHint),
                    const SizedBox(width: 4),
                    Text(
                      'Expires ${dateFormat.format(post.expiresAt)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Verification question preview
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.coffeeBrown.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verification Question',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        post.verificationQuestion,
                        style: GoogleFonts.lora(
                          fontSize: 15,
                          fontStyle: FontStyle.italic,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Claim button (not shown to author)
                if (!isAuthor && post.isActive)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => context.push('/post/$postId/claim'),
                      icon: const Icon(Icons.favorite_outline),
                      label: const Text(AppStrings.claimConnection),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.terracotta,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),

                if (isAuthor)
                  Center(
                    child: Text(
                      'This is your note',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        color: AppColors.textHint,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),

                if (!post.isActive)
                  Center(
                    child: Text(
                      post.status.name == 'claimed'
                          ? 'This note has been claimed!'
                          : 'This note is no longer active',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        color: AppColors.textHint,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.warmBrown),
        ),
        error: (error, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline,
                  size: 48, color: AppColors.error),
              const SizedBox(height: 16),
              Text(AppStrings.genericError,
                  style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }

  void _showReportDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report this note?'),
        content: const Text(
            'This will flag the note for review by our moderation team.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final uid = ref.read(authStateProvider).valueOrNull?.uid;
              if (uid != null) {
                ref.read(postRepositoryProvider).flagPost(
                      postId: postId,
                      flaggedBy: uid,
                      reason: 'user_report',
                    );
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Report submitted. Thank you.')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            child: const Text('Report'),
          ),
        ],
      ),
    );
  }
}
