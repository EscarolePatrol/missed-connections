import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/map_constants.dart';
import '../../../core/widgets/sticky_note_card.dart';
import '../../auth/domain/auth_providers.dart';
import '../domain/map_providers.dart';
import '../domain/post.dart';
import 'sticky_note_marker.dart';
import 'create_post_sheet.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  GoogleMapController? _mapController;
  LatLng _currentCenter = MapConstants.nycCenter;
  final Map<String, BitmapDescriptor> _markerIcons = {};

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<BitmapDescriptor> _getMarkerIcon(int seed) async {
    final key = (seed.abs() % AppColors.stickyNoteColors.length).toString();
    if (!_markerIcons.containsKey(key)) {
      _markerIcons[key] = await StickyNoteMarker.create(colorSeed: seed);
    }
    return _markerIcons[key]!;
  }

  void _showPostPreview(Post post) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _PostPreviewSheet(post: post),
    );
  }

  void _showCreatePost() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: true,
      builder: (context) => const CreatePostSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final postsAsync = ref.watch(nearbyPostsProvider(_currentCenter));

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.appName),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline),
            onPressed: () => context.push('/conversations'),
            tooltip: AppStrings.conversations,
          ),
          PopupMenuButton(
            icon: const Icon(Icons.more_vert),
            itemBuilder: (context) => [
              PopupMenuItem(
                onTap: () async {
                  await ref.read(authRepositoryProvider).signOut();
                },
                child: const Text(AppStrings.signOut),
              ),
            ],
          ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: MapConstants.nycCenter,
              zoom: MapConstants.defaultZoom,
            ),
            minMaxZoomPreference: const MinMaxZoomPreference(
              MapConstants.minZoom,
              MapConstants.maxZoom,
            ),
            cameraTargetBounds: CameraTargetBounds(MapConstants.nycBounds),
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            zoomControlsEnabled: true,
            zoomGesturesEnabled: true,
            scrollGesturesEnabled: true,
            rotateGesturesEnabled: true,
            tiltGesturesEnabled: true,
            mapToolbarEnabled: false,
            onMapCreated: (controller) {
              _mapController = controller;
            },
            onCameraIdle: () async {
              final bounds = await _mapController?.getVisibleRegion();
              if (bounds != null) {
                final center = LatLng(
                  (bounds.southwest.latitude + bounds.northeast.latitude) / 2,
                  (bounds.southwest.longitude + bounds.northeast.longitude) / 2,
                );
                if (mounted) {
                  setState(() => _currentCenter = center);
                }
              }
            },
            markers: postsAsync.when(
              data: (posts) => _buildMarkers(posts),
              loading: () => {},
              error: (_, _) => {},
            ),
          ),
          // Empty state overlay
          postsAsync.when(
            data: (posts) {
              if (posts.isEmpty) {
                return Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 48),
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.parchment.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      AppStrings.emptyMap,
                      style: GoogleFonts.caveat(
                        fontSize: 22,
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreatePost,
        icon: const Icon(Icons.edit_note),
        label: const Text('Drop a Note'),
      ),
    );
  }

  Set<Marker> _buildMarkers(List<Post> posts) {
    final markers = <Marker>{};
    for (final post in posts) {
      final colorKey = (post.id.hashCode.abs() %
              AppColors.stickyNoteColors.length)
          .toString();
      final cachedIcon = _markerIcons[colorKey];

      markers.add(
        Marker(
          markerId: MarkerId(post.id),
          position: LatLng(
            post.location.latitude,
            post.location.longitude,
          ),
          icon: cachedIcon ?? BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueOrange,
          ),
          anchor: const Offset(0.5, 1.0),
          onTap: () => _showPostPreview(post),
        ),
      );

      // Load custom icon async if not cached
      if (cachedIcon == null) {
        _getMarkerIcon(post.id.hashCode).then((_) {
          if (mounted) setState(() {});
        });
      }
    }
    return markers;
  }
}

class _PostPreviewSheet extends StatelessWidget {
  final Post post;
  const _PostPreviewSheet({required this.post});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.coffeeBrown.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          StickyNoteCard(
            title: post.description,
            body: post.story,
            subtitle: post.locationName,
            colorSeed: post.id.hashCode,
            onTap: () {
              Navigator.pop(context);
              context.push('/post/${post.id}');
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
