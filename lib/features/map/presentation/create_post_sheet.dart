import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geoflutterfire_plus/geoflutterfire_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/map_constants.dart';
import '../../../core/utils/hash_utils.dart';
import '../../../core/utils/location_utils.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/word_filter.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/sticky_note_card.dart';
import '../../auth/domain/auth_providers.dart';
import '../domain/map_providers.dart';
import '../domain/post.dart';

class CreatePostSheet extends ConsumerStatefulWidget {
  const CreatePostSheet({super.key});

  @override
  ConsumerState<CreatePostSheet> createState() => _CreatePostSheetState();
}

class _CreatePostSheetState extends ConsumerState<CreatePostSheet> {
  int _step = 0;
  final _formKey = GlobalKey<FormState>();

  // Step 1: Location
  LatLng? _selectedLocation;
  String _locationName = '';

  // Step 2: Note content
  final _descriptionController = TextEditingController();
  final _storyController = TextEditingController();

  // Step 3: Verification
  final _questionController = TextEditingController();
  final _answerController = TextEditingController();

  bool _isSubmitting = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    _storyController.dispose();
    _questionController.dispose();
    _answerController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_step == 0) {
      if (_selectedLocation == null) {
        AppSnackbar.error(context, 'Please select a location on the map.');
        return;
      }
    } else if (_step == 1 || _step == 2) {
      if (!_formKey.currentState!.validate()) return;

      // Client-side word filter check
      if (_step == 1) {
        if (WordFilter.containsBannedContent(_descriptionController.text) ||
            WordFilter.containsBannedContent(_storyController.text)) {
          AppSnackbar.error(
              context, 'Please remove inappropriate language from your note.');
          return;
        }
      }
    }

    if (_step < 3) {
      setState(() => _step++);
    } else {
      _submitPost();
    }
  }

  Future<void> _submitPost() async {
    final uid = ref.read(authStateProvider).valueOrNull?.uid;
    if (uid == null) return;

    setState(() => _isSubmitting = true);

    // Fuzz the location for privacy
    final fuzzedLocation = LocationUtils.fuzzLocation(_selectedLocation!);
    final geoPoint =
        GeoPoint(fuzzedLocation.latitude, fuzzedLocation.longitude);
    final geoFirePoint = GeoFirePoint(geoPoint);

    final post = Post(
      id: '', // Will be set by repository
      authorId: uid,
      location: geoPoint,
      geohash: geoFirePoint.geohash,
      locationName: _locationName,
      description: _descriptionController.text.trim(),
      story: _storyController.text.trim(),
      verificationQuestion: _questionController.text.trim(),
      verificationAnswerHash:
          HashUtils.hashAnswer(_answerController.text),
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(days: 30)),
    );

    final result = await ref.read(postRepositoryProvider).createPost(post);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    result.fold(
      (failure) => AppSnackbar.error(context, failure.message),
      (createdPost) {
        Navigator.pop(context);
        AppSnackbar.success(context, 'Your note has been posted!');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: AppColors.parchment,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            decoration: BoxDecoration(
              color: AppColors.coffeeBrown.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Step indicator
          _StepIndicator(currentStep: _step),
          const SizedBox(height: 8),

          // Step content
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _buildStepContent(),
            ),
          ),

          // Bottom buttons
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
                        : Text(
                            _step < 3 ? 'Next' : 'Post Note',
                          ),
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
        return _buildLocationStep();
      case 1:
        return _buildNoteStep();
      case 2:
        return _buildVerificationStep();
      case 3:
        return _buildPreviewStep();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildLocationStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.pinLocation,
          style: GoogleFonts.caveat(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: AppColors.warmBrown,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Long-press on the map to drop a pin where it happened.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 250,
            child: GoogleMap(
              initialCameraPosition: const CameraPosition(
                target: MapConstants.nycCenter,
                zoom: 13,
              ),
              cameraTargetBounds:
                  CameraTargetBounds(MapConstants.nycBounds),
              onLongPress: (latLng) {
                if (LocationUtils.isInNYC(latLng)) {
                  setState(() {
                    _selectedLocation = latLng;
                    _locationName =
                        'NYC (${latLng.latitude.toStringAsFixed(4)}, ${latLng.longitude.toStringAsFixed(4)})';
                  });
                } else {
                  AppSnackbar.error(
                      context, 'Please select a location in NYC.');
                }
              },
              markers: _selectedLocation != null
                  ? {
                      Marker(
                        markerId: const MarkerId('selected'),
                        position: _selectedLocation!,
                      ),
                    }
                  : {},
              zoomControlsEnabled: false,
              myLocationEnabled: true,
            ),
          ),
        ),
        if (_selectedLocation != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Location name (optional)',
                hintText: 'e.g., Think Coffee on Mercer St',
                prefixIcon: Icon(Icons.place_outlined),
              ),
              onChanged: (value) => _locationName = value,
            ),
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildNoteStep() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.writeNote,
            style: GoogleFonts.caveat(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.warmBrown,
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _descriptionController,
            maxLength: 200,
            validator: Validators.description,
            decoration: const InputDecoration(
              labelText: AppStrings.description,
              hintText: AppStrings.descriptionHint,
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _storyController,
            maxLength: 500,
            maxLines: 5,
            validator: Validators.story,
            decoration: const InputDecoration(
              labelText: AppStrings.story,
              hintText: AppStrings.storyHint,
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildVerificationStep() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.setVerification,
            style: GoogleFonts.caveat(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.warmBrown,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ask a question only the person you met would know the answer to.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _questionController,
            maxLength: 150,
            validator: Validators.verificationQuestion,
            decoration: const InputDecoration(
              labelText: AppStrings.verificationQuestion,
              hintText: AppStrings.questionHint,
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _answerController,
            maxLength: 100,
            validator: Validators.verificationAnswer,
            decoration: const InputDecoration(
              labelText: AppStrings.verificationAnswer,
              hintText: AppStrings.answerHint,
              helperText: 'The answer is hashed for privacy and never stored in plain text.',
              helperMaxLines: 2,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildPreviewStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.previewNote,
          style: GoogleFonts.caveat(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: AppColors.warmBrown,
          ),
        ),
        const SizedBox(height: 16),
        StickyNoteCard(
          title: _descriptionController.text,
          body: _storyController.text,
          subtitle: _locationName,
          colorSeed: _descriptionController.text.hashCode,
          width: double.infinity,
          padding: const EdgeInsets.all(24),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Verification Question:',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 4),
              Text(
                _questionController.text,
                style: GoogleFonts.lora(
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _StepIndicator extends StatelessWidget {
  final int currentStep;

  const _StepIndicator({required this.currentStep});

  static const _labels = ['Location', 'Note', 'Verify', 'Preview'];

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
                  style: GoogleFonts.nunito(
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
