import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_cluster_manager/google_maps_cluster_manager.dart';
// Hide conflicting types that google_maps_flutter re-exports from its platform interface
import 'package:google_maps_flutter/google_maps_flutter.dart'
    hide ClusterManager, Cluster;

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/map_constants.dart';
import '../../../core/widgets/sticky_note_card.dart';
import '../domain/map_providers.dart';
import '../domain/pin.dart';
import 'create_post_sheet.dart';
import 'location_search_sheet.dart';
import 'pin_type_marker.dart';

// ── Cluster item wrapper ──────────────────────────────────────────────────────

class _PinItem implements ClusterItem {
  final Pin pin;
  _PinItem(this.pin);

  @override
  LatLng get location =>
      LatLng(pin.location.latitude, pin.location.longitude);

  @override
  String get geohash => pin.geohash;
}

// ── Map screen ───────────────────────────────────────────────────────────────

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  GoogleMapController? _mapController;
  LatLng _currentCenter = MapConstants.defaultCenter;

  /// Markers owned by the ClusterManager — updated via callback.
  Set<Marker> _markers = {};
  bool _hasPins = false;

  late final ClusterManager<_PinItem> _clusterManager;

  @override
  void initState() {
    super.initState();
    _clusterManager = ClusterManager<_PinItem>(
      const [],
      _onMarkersUpdated,
      markerBuilder: _buildMarker,
    );
    // Prime the cluster manager with the default zoom so it renders
    // correctly before the first camera-idle event.
    _clusterManager.onCameraMove(const CameraPosition(
      target: MapConstants.defaultCenter,
      zoom: MapConstants.defaultZoom,
    ));
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  void _onMarkersUpdated(Set<Marker> markers) {
    if (mounted) setState(() => _markers = markers);
  }

  // ── Marker builder (called by ClusterManager) ─────────────────────────────

  Future<Marker> _buildMarker(dynamic rawCluster) async {
    final cluster = rawCluster as Cluster;
    if (cluster.count == 1) {
      final pin = (cluster.items.first as _PinItem).pin;
      final icon = await PinTypeMarker.forType(pin.pinType);
      return Marker(
        markerId: MarkerId(cluster.getId()),
        position: cluster.location,
        icon: icon,
        anchor: const Offset(0.5, 1.0),
        onTap: () => _showPinPreview(pin),
      );
    }

    // Multiple pins — cluster badge
    final icon = await PinTypeMarker.forCluster(cluster.count);
    return Marker(
      markerId: MarkerId(cluster.getId()),
      position: cluster.location,
      icon: icon,
      anchor: const Offset(0.5, 0.5),
      onTap: () async {
        final zoom = await _mapController?.getZoomLevel() ?? 14.0;
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(cluster.location, (zoom + 2).clamp(0, 20)),
        );
      },
    );
  }

  // ── UI helpers ────────────────────────────────────────────────────────────

  void _showPinPreview(Pin pin) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _PinPreviewSheet(pin: pin),
    );
  }

  void _showCreatePin(LatLng location) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: true,
      builder: (context) => CreatePostSheet(initialLocation: location),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentView = ref.watch(currentMapViewProvider);

    // Feed new pins into the cluster manager whenever the provider emits.
    ref.listen(nearbyPinsProvider(_currentCenter), (_, next) {
      next.whenData((pins) {
        _hasPins = pins.isNotEmpty;
        _clusterManager.setItems(pins.map(_PinItem.new).toList());
        _clusterManager.updateMap();
      });
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.appName),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Search location',
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const LocationSearchSheet(),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: MapConstants.defaultCenter,
              zoom: MapConstants.defaultZoom,
            ),
            minMaxZoomPreference: const MinMaxZoomPreference(
              MapConstants.minZoom,
              MapConstants.maxZoom,
            ),
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            zoomControlsEnabled: true,
            zoomGesturesEnabled: true,
            scrollGesturesEnabled: true,
            rotateGesturesEnabled: true,
            tiltGesturesEnabled: true,
            mapToolbarEnabled: false,
            markers: _markers,
            onMapCreated: (controller) {
              _mapController = controller;
              _clusterManager.updateMap();
            },
            onLongPress: _showCreatePin,
            onCameraMove: (position) => _clusterManager.onCameraMove(position),
            onCameraIdle: () async {
              _clusterManager.updateMap();
              final bounds = await _mapController?.getVisibleRegion();
              if (bounds != null && mounted) {
                setState(() {
                  _currentCenter = LatLng(
                    (bounds.southwest.latitude + bounds.northeast.latitude) / 2,
                    (bounds.southwest.longitude +
                            bounds.northeast.longitude) /
                        2,
                  );
                });
              }
            },
          ),

          // Map view toggle
          Positioned(
            top: 16,
            left: 0,
            right: 0,
            child: Center(
              child: _MapViewToggle(
                currentView: currentView,
                onChanged: (view) =>
                    ref.read(currentMapViewProvider.notifier).state = view,
              ),
            ),
          ),

          // Zoom controls (left side)
          Positioned(
            left: 16,
            bottom: 100,
            child: Column(
              children: [
                _ZoomButton(
                  icon: Icons.add,
                  onTap: () =>
                      _mapController?.animateCamera(CameraUpdate.zoomIn()),
                ),
                const SizedBox(height: 8),
                _ZoomButton(
                  icon: Icons.remove,
                  onTap: () =>
                      _mapController?.animateCamera(CameraUpdate.zoomOut()),
                ),
              ],
            ),
          ),

          // Empty state
          if (!_hasPins)
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 48),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.parchment.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  currentView == MapView.justMe
                      ? "You haven't dropped any traces yet.\nLong press the map to start."
                      : currentView == MapView.friends
                          ? 'No traces from friends nearby.\nFollow people to see their memories.'
                          : AppStrings.emptyMap,
                  style: GoogleFonts.lora(
                    fontSize: 22,
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Supporting widgets ────────────────────────────────────────────────────────

class _MapViewToggle extends StatelessWidget {
  final MapView currentView;
  final ValueChanged<MapView> onChanged;

  const _MapViewToggle({
    required this.currentView,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: MapView.values.map((view) {
          final isSelected = currentView == view;
          return GestureDetector(
            onTap: () => onChanged(view),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color:
                    isSelected ? AppColors.terracotta : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                view.label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? AppColors.parchment
                      : AppColors.textSecondary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ZoomButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _ZoomButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 26, color: AppColors.warmBrown),
      ),
    );
  }
}

class _PinPreviewSheet extends StatelessWidget {
  final Pin pin;
  const _PinPreviewSheet({required this.pin});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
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
            title: pin.pinType.label,
            body: pin.memoryText,
            subtitle: pin.locationTag ?? '',
            colorSeed: pin.id.hashCode,
            onTap: () {
              Navigator.pop(context);
              context.push('/pin/${pin.id}');
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
