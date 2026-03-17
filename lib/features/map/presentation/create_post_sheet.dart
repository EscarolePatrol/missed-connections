import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geoflutterfire_plus/geoflutterfire_plus.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/location_utils.dart';
import '../../../core/utils/word_filter.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../auth/domain/auth_providers.dart';
import '../../notifications/domain/alerts_providers.dart';
import '../../social/domain/social_providers.dart';
import '../domain/map_providers.dart';
import '../domain/pin.dart';

class CreatePostSheet extends ConsumerStatefulWidget {
  final LatLng initialLocation;
  final String? initialLocationName;

  const CreatePostSheet({
    super.key,
    required this.initialLocation,
    this.initialLocationName,
  });

  @override
  ConsumerState<CreatePostSheet> createState() => _CreatePostSheetState();
}

class _CreatePostSheetState extends ConsumerState<CreatePostSheet> {
  int _step = 0;

  late LatLng _selectedLocation;
  String _locationName = '';

  @override
  void initState() {
    super.initState();
    {
      _selectedLocation = widget.initialLocation;
      _locationName = widget.initialLocationName ??
          '${widget.initialLocation.latitude.toStringAsFixed(4)}, ${widget.initialLocation.longitude.toStringAsFixed(4)}';
    }
  }

  PinType _selectedType = PinType.general;
  PinPrivacy? _selectedPrivacy;

  final _memoryController = TextEditingController();

  final Set<String> _taggedFriendIds = {};

  bool _isSubmitting = false;

  @override
  void dispose() {
    _memoryController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_step == 0) {
      // Check free-tier pin limit before advancing to memory step
      final currentUser = ref.read(currentUserStreamProvider).valueOrNull;
      if (currentUser != null &&
          currentUser.pinCount >= 25 &&
          !currentUser.isPaid) {
        // Capture the router before popping — context becomes deactivated after pop
        final router = GoRouter.of(context);
        Navigator.pop(context);
        Future.delayed(Duration.zero, () => router.push('/paywall'));
        return;
      }
    } else if (_step == 1) {
      if (_memoryController.text.trim().isEmpty) {
        AppSnackbar.error(context, 'Please write your memory.');
        return;
      }
      if (WordFilter.containsBannedContent(_memoryController.text)) {
        AppSnackbar.error(
            context, 'Please remove inappropriate language from your memory.');
        return;
      }
    }

    if (_step < 3) {
      setState(() => _step++);
    } else {
      _submitPin();
    }
  }

  Future<void> _submitPin() async {
    final uid = ref.read(authStateProvider).valueOrNull?.uid;
    if (uid == null) return;

    // Capture ScaffoldMessenger NOW — context becomes deactivated after Navigator.pop
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _isSubmitting = true);

    final fuzzedLocation = LocationUtils.fuzzLocation(_selectedLocation);
    final geoPoint = GeoPoint(fuzzedLocation.latitude, fuzzedLocation.longitude);
    final geoFirePoint = GeoFirePoint(geoPoint);

    final pin = Pin(
      id: '',
      authorId: uid,
      pinType: _selectedType,
      privacy: _selectedPrivacy ?? _selectedType.defaultPrivacy,
      memoryText: _memoryController.text.trim(),
      location: geoPoint,
      geohash: geoFirePoint.geohash,
      locationTag: _locationName.isNotEmpty ? _locationName : null,
      taggedFriendIds: _taggedFriendIds.toList(),
      createdAt: DateTime.now(),
    );

    final result = await ref.read(pinRepositoryProvider).createPin(pin);

    if (!mounted) return;

    Pin? createdPin;
    result.fold(
      (failure) {
        setState(() => _isSubmitting = false);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(failure.message),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ));
      },
      (p) => createdPin = p,
    );
    if (createdPin == null) return;

    // Create tag requests for tagged friends
    if (_taggedFriendIds.isNotEmpty) {
      final currentUser = ref.read(currentUserStreamProvider).valueOrNull;
      final rawText = _memoryController.text.trim();
      final excerpt =
          rawText.length > 80 ? '${rawText.substring(0, 80)}…' : rawText;

      await ref.read(alertsRepositoryProvider).createTagRequests(
            pinId: createdPin!.id,
            authorId: uid,
            authorDisplayName: currentUser?.displayName ?? 'Someone',
            taggedFriendIds: _taggedFriendIds.toList(),
            locationTag: _locationName.isNotEmpty ? _locationName : null,
            memoryExcerpt: excerpt,
          );
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    Navigator.pop(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text('Your trace has been dropped!'),
        backgroundColor: AppColors.warmBrown,
        behavior: SnackBarBehavior.floating,
      ));
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: AppColors.parchment,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            decoration: BoxDecoration(
              color: AppColors.coffeeBrown.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          _StepIndicator(currentStep: _step),
          const SizedBox(height: 8),

          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _buildStepContent(),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                if (_step > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _step--),
                      child: const Text('Back'),
                    ),
                  ),
                if (_step > 0) const SizedBox(width: 16),
                Expanded(
                  flex: _step > 0 ? 2 : 1,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _nextStep,
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.parchment,
                            ),
                          )
                        : Text(_step < 3 ? 'Next' : 'Drop Trace'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_step) {
      case 0:
        return _buildTypeStep();
      case 1:
        return _buildMemoryStep();
      case 2:
        return _buildCrowdStep();
      case 3:
        return _buildTagStep();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildTypeStep() {
    final types = PinType.values;
    final icons = {
      PinType.food: Icons.restaurant,
      PinType.funny: Icons.sentiment_very_satisfied,
      PinType.milestone: Icons.favorite,
      PinType.travel: Icons.flight,
      PinType.missedConnection: Icons.people_outline,
      PinType.hiddenGem: Icons.diamond_outlined,
      PinType.general: Icons.edit_note,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'What kind of memory?',
          style: GoogleFonts.lora(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: AppColors.warmBrown,
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 2.5,
          children: types.map((type) {
            final isSelected = _selectedType == type;
            return GestureDetector(
              onTap: () => setState(() => _selectedType = type),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.terracotta
                      : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.terracotta
                        : AppColors.coffeeBrown.withValues(alpha: 0.2),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Icon(
                      icons[type],
                      size: 18,
                      color: isSelected
                          ? AppColors.parchment
                          : AppColors.warmBrown,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        type.label,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? AppColors.parchment
                              : AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildMemoryStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.writeNote,
          style: GoogleFonts.lora(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: AppColors.warmBrown,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'No photos. No filters. Just your words.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _memoryController,
          maxLines: 8,
          maxLength: 1000,
          decoration: InputDecoration(
            hintText: AppStrings.memoryHint,
            alignLabelWithHint: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildCrowdStep() {
    final privacy = _selectedPrivacy ?? _selectedType.defaultPrivacy;

    final options = [
      (
        PinPrivacy.public,
        Icons.public,
        'Public',
        'Anyone on Trace can see this'
      ),
      (
        PinPrivacy.friends,
        Icons.group_outlined,
        'Friends',
        'Only people you follow and who follow you'
      ),
      (
        PinPrivacy.private,
        Icons.lock_outline,
        'Private',
        'Only visible to you'
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Crowd',
          style: GoogleFonts.lora(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: AppColors.warmBrown,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Default based on your memory type. You can change it.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
        const SizedBox(height: 16),
        ...options.map((opt) {
          final (value, icon, label, description) = opt;
          final isSelected = privacy == value;
          return GestureDetector(
            onTap: () => setState(() => _selectedPrivacy = value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.terracotta.withValues(alpha: 0.1)
                    : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? AppColors.terracotta
                      : AppColors.coffeeBrown.withValues(alpha: 0.2),
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(icon,
                      color: isSelected
                          ? AppColors.terracotta
                          : AppColors.warmBrown),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? AppColors.terracotta
                                : AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          description,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    const Icon(Icons.check_circle,
                        color: AppColors.terracotta, size: 20),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildTagStep() {
    final followingAsync = ref.watch(followingUsersProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Tag Friends',
                style: GoogleFonts.lora(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: AppColors.warmBrown,
                ),
              ),
            ),
            TextButton(
              onPressed: _submitPin,
              child: Text(
                'Skip',
                style: GoogleFonts.plusJakartaSans(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Let someone know they\'re in this memory.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
        const SizedBox(height: 16),
        followingAsync.when(
          data: (users) {
            if (users.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'Follow people to tag them in memories.',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppColors.textHint,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            return Column(
              children: users.map((user) {
                final isTagged = _taggedFriendIds.contains(user.id);
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      if (isTagged) {
                        _taggedFriendIds.remove(user.id);
                      } else {
                        _taggedFriendIds.add(user.id);
                      }
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isTagged
                          ? AppColors.terracotta.withValues(alpha: 0.1)
                          : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isTagged
                            ? AppColors.terracotta
                            : AppColors.coffeeBrown.withValues(alpha: 0.2),
                        width: isTagged ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.warmBrown,
                          child: Text(
                            user.displayName.isNotEmpty
                                ? user.displayName[0].toUpperCase()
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
                              Text(
                                user.displayName,
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              if (user.username.isNotEmpty)
                                Text(
                                  '@${user.username}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: AppColors.textHint),
                                ),
                            ],
                          ),
                        ),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: isTagged
                              ? const Icon(Icons.check_circle,
                                  key: ValueKey(true),
                                  color: AppColors.terracotta,
                                  size: 22)
                              : Icon(Icons.circle_outlined,
                                  key: const ValueKey(false),
                                  color: AppColors.coffeeBrown
                                      .withValues(alpha: 0.4),
                                  size: 22),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
                child:
                    CircularProgressIndicator(color: AppColors.warmBrown)),
          ),
          error: (_, _) => const SizedBox.shrink(),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _StepIndicator extends StatelessWidget {
  final int currentStep;

  const _StepIndicator({required this.currentStep});

  static const _labels = ['Type', 'Memory', 'Crowd', 'Tag'];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: List.generate(
          _labels.length,
          (index) => Expanded(
            child: Column(
              children: [
                Container(
                  height: 3,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: index <= currentStep
                        ? AppColors.terracotta
                        : AppColors.coffeeBrown.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _labels[index],
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: index <= currentStep
                        ? FontWeight.w700
                        : FontWeight.w400,
                    color: index <= currentStep
                        ? AppColors.warmBrown
                        : AppColors.textHint,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
