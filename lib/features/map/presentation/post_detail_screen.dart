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
import '../domain/pin.dart';

class PinDetailScreen extends ConsumerWidget {
  final String pinId;

  const PinDetailScreen({super.key, required this.pinId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pinAsync = ref.watch(pinDetailProvider(pinId));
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
            onPressed: () => _showReportDialog(context, ref),
          ),
        ],
      ),
      body: pinAsync.when(
        data: (pin) {
          if (pin == null) {
            return Center(
              child: Text(
                'Trace not found',
                style: GoogleFonts.lora(
                  fontSize: 24,
                  color: AppColors.textSecondary,
                ),
              ),
            );
          }

          final isAuthor = currentUserId == pin.authorId;
          final dateFormat = DateFormat('MMMM d, yyyy');

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StickyNoteCard(
                  title: pin.pinType.label,
                  body: pin.memoryText,
                  subtitle: pin.locationTag ?? '',
                  colorSeed: pin.id.hashCode,
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                ),
                const SizedBox(height: 24),

                if (pin.locationTag != null)
                  Row(
                    children: [
                      Icon(Icons.place_outlined,
                          size: 16, color: AppColors.textHint),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          pin.locationTag!,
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
                      dateFormat.format(pin.createdAt),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),

                if (isAuthor) ...[
                  const SizedBox(height: 32),
                  Center(
                    child: Text(
                      'This is your trace',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        color: AppColors.textHint,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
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
              const Icon(Icons.error_outline, size: 48, color: AppColors.error),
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
        title: const Text('Report this trace?'),
        content: const Text(
            'This will flag the trace for review by our moderation team.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final uid = ref.read(authStateProvider).valueOrNull?.uid;
              if (uid != null) {
                ref.read(pinRepositoryProvider).flagPin(
                      pinId: pinId,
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
