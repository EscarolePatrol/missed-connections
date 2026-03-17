import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/domain/auth_providers.dart';
import '../../social/domain/social_providers.dart';

class FriendsScreen extends ConsumerStatefulWidget {
  const FriendsScreen({super.key});

  @override
  ConsumerState<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends ConsumerState<FriendsScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  Timer? _debounce;

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Friends')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search people by name...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: AppColors.surfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: _query.isEmpty
                ? _EmptySearch()
                : _SearchResults(query: _query),
          ),
        ],
      ),
    );
  }
}

class _EmptySearch extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'Search for people to follow\nand see their traces.',
        style: GoogleFonts.lora(
          fontSize: 20,
          color: AppColors.textSecondary,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _SearchResults extends ConsumerWidget {
  final String query;
  const _SearchResults({required this.query});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultsAsync = ref.watch(userSearchResultsProvider(query));

    return resultsAsync.when(
      data: (users) {
        if (users.isEmpty) {
          return Center(
            child: Text(
              'No people found for "$query"',
              style: GoogleFonts.plusJakartaSans(color: AppColors.textHint),
            ),
          );
        }
        return ListView.separated(
          itemCount: users.length,
          separatorBuilder: (context, index) => const Divider(height: 1),
          itemBuilder: (context, index) =>
              _UserTile(user: users[index]),
        );
      },
      loading: () =>
          const Center(child: CircularProgressIndicator(color: AppColors.terracotta)),
      error: (error, stack) => Center(
        child: Text('Something went wrong.',
            style: GoogleFonts.plusJakartaSans(color: AppColors.textHint)),
      ),
    );
  }
}

class _UserTile extends ConsumerWidget {
  final AppUser user;
  const _UserTile({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFollowingAsync = ref.watch(isFollowingProvider(user.id));
    final currentUid =
        ref.watch(authStateProvider).valueOrNull?.uid ?? '';

    final isFollowing = isFollowingAsync.valueOrNull ?? false;

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppColors.terracotta.withValues(alpha: 0.15),
        child: Text(
          user.displayName.isNotEmpty
              ? user.displayName[0].toUpperCase()
              : '?',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            color: AppColors.terracotta,
          ),
        ),
      ),
      title: Text(
        user.displayName,
        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${user.followerIds.length} followers',
        style: GoogleFonts.plusJakartaSans(
            fontSize: 12, color: AppColors.textSecondary),
      ),
      trailing: _FollowButton(
        isFollowing: isFollowing,
        onTap: () async {
          final repo = ref.read(socialRepositoryProvider);
          final result = isFollowing
              ? await repo.unfollowUser(
                  followerId: currentUid, followingId: user.id)
              : await repo.followUser(
                  followerId: currentUid, followingId: user.id);
          result.fold(
            (failure) => AppSnackbar.error(context, failure.message),
            (_) {},
          );
        },
      ),
    );
  }
}

class _FollowButton extends StatelessWidget {
  final bool isFollowing;
  final VoidCallback onTap;

  const _FollowButton({required this.isFollowing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isFollowing ? Colors.transparent : AppColors.terracotta,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isFollowing
                ? AppColors.coffeeBrown.withValues(alpha: 0.3)
                : AppColors.terracotta,
          ),
        ),
        child: Text(
          isFollowing ? 'Following' : 'Follow',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: isFollowing ? AppColors.textSecondary : AppColors.parchment,
          ),
        ),
      ),
    );
  }
}
