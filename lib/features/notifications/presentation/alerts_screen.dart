import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../domain/alerts_providers.dart';
import '../domain/tag_request.dart';

class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(tagRequestsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Alerts')),
      body: requestsAsync.when(
        data: (requests) {
          if (requests.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(48),
                child: Text(
                  'No alerts yet.\nYou\'ll see tag notifications here.',
                  style: GoogleFonts.lora(
                    fontSize: 20,
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              return _TagRequestCard(request: requests[index]);
            },
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.warmBrown),
        ),
        error: (_, _) => Center(
          child: Text(
            'Could not load alerts.',
            style: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary),
          ),
        ),
      ),
    );
  }
}

class _TagRequestCard extends ConsumerWidget {
  final TagRequest request;

  const _TagRequestCard({required this.request});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.warmBrown,
                  child: Text(
                    request.authorDisplayName.isNotEmpty
                        ? request.authorDisplayName[0].toUpperCase()
                        : '?',
                    style: GoogleFonts.lora(
                      color: AppColors.parchment,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichText(
                        text: TextSpan(
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                          children: [
                            TextSpan(
                              text: request.authorDisplayName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700),
                            ),
                            const TextSpan(text: ' tagged you in a memory'),
                          ],
                        ),
                      ),
                      if (request.locationTag != null) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.location_on,
                                size: 12,
                                color: AppColors.textHint),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                request.locationTag!,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  color: AppColors.textHint,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),

            // Memory excerpt
            if (request.memoryExcerpt.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.stickyYellow.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.softYellow.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  '"${request.memoryExcerpt}"',
                  style: GoogleFonts.lora(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _accept(context, ref),
                    child: const Text('View Memory'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _hide(context, ref),
                    child: const Text('Dismiss'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _accept(BuildContext context, WidgetRef ref) async {
    final result = await ref
        .read(alertsRepositoryProvider)
        .updateTagRequestStatus(request.id, TagRequestStatus.accepted);

    result.fold(
      (_) {},
      (_) {
        if (context.mounted) context.push('/pin/${request.pinId}');
      },
    );
  }

  Future<void> _hide(BuildContext context, WidgetRef ref) async {
    final result = await ref
        .read(alertsRepositoryProvider)
        .updateTagRequestStatus(request.id, TagRequestStatus.hidden);

    result.fold(
      (failure) {
        if (context.mounted) AppSnackbar.error(context, failure.message);
      },
      (_) {},
    );
  }
}
