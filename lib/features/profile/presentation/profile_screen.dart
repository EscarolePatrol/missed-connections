import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../auth/domain/auth_providers.dart';
import '../../social/domain/social_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          TextButton(
            onPressed: () async {
              await ref.read(authRepositoryProvider).signOut();
            },
            child: Text(
              'Sign Out',
              style: GoogleFonts.plusJakartaSans(color: AppColors.terracotta),
            ),
          ),
        ],
      ),
      body: userAsync.when(
        data: (user) {
          if (user == null) {
            return const Center(child: Text('No profile found.'));
          }

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              // Avatar
              Center(
                child: CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.terracotta.withValues(alpha: 0.15),
                  child: Text(
                    user.displayName.isNotEmpty
                        ? user.displayName[0].toUpperCase()
                        : '?',
                    style: GoogleFonts.lora(
                      fontSize: 40,
                      fontWeight: FontWeight.w700,
                      color: AppColors.terracotta,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Name
              Center(
                child: Text(
                  user.displayName,
                  style: GoogleFonts.lora(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: AppColors.warmBrown,
                  ),
                ),
              ),

              // Email
              Center(
                child: Text(
                  user.email,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Stats row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _StatCell(
                    label: 'Traces',
                    value: user.pinCount.toString(),
                  ),
                  _StatDivider(),
                  _StatCell(
                    label: 'Following',
                    value: user.followingIds.length.toString(),
                  ),
                  _StatDivider(),
                  _StatCell(
                    label: 'Followers',
                    value: user.followerIds.length.toString(),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Divider
              Divider(color: AppColors.coffeeBrown.withValues(alpha: 0.15)),
              const SizedBox(height: 16),

              // Just Me hint
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lock_outline,
                        color: AppColors.warmBrown, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Switch to "Just Me" on the map to see all your traces including private ones.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () =>
            const Center(child: CircularProgressIndicator(color: AppColors.terracotta)),
        error: (error, stack) => const Center(child: Text('Failed to load profile.')),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;

  const _StatCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.lora(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: AppColors.warmBrown,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _StatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      width: 1,
      color: AppColors.coffeeBrown.withValues(alpha: 0.15),
    );
  }
}
