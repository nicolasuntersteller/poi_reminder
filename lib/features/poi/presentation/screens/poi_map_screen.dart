// lib/features/poi/presentation/screens/poi_map_screen.dart — Main map screen.
//
// Long-press or right-click on the map:
//   • If a POI exists nearby → navigate to the edit screen.
//   • Otherwise → navigate to the create screen with lat/lon pre-filled.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/poi.dart';
import '../providers/poi_providers.dart';
import '../widgets/app_drawer.dart';

/// Full-screen OpenStreetMap view with POI markers.
class PoiMapScreen extends ConsumerStatefulWidget {
  final double? focusLatitude;
  final double? focusLongitude;
  final double? focusRadiusMeters;

  const PoiMapScreen({
    super.key,
    this.focusLatitude,
    this.focusLongitude,
    this.focusRadiusMeters,
  });

  @override
  ConsumerState<PoiMapScreen> createState() => _PoiMapScreenState();
}

class _PoiMapScreenState extends ConsumerState<PoiMapScreen> {
  final MapController _mapController = MapController();
  String? _selectedPoiId;
  bool _deselected = false;

  /// Compute the zoom level so that `radiusMeters × 5` fits the screen width.
  ///
  /// At zoom z, one pixel ≈ 156543.03392 × cos(lat) / 2^z  meters.
  /// We want the visible half-width (~400 px) ≈ radius × 5.
  static double _zoomForRadius(double radiusMeters, double latDeg) {
    const halfScreenPx = 400.0;
    final cosLat = cos(latDeg * pi / 180.0);
    final desired = 156543.03392 * cosLat * halfScreenPx / (radiusMeters * 5);
    if (desired <= 0) return 16.0;
    return (log(desired) / ln2).clamp(2.0, 18.0);
  }

  /// Initial center — either the focus point or Paris.
  LatLng get _initialCenter {
    final lat = widget.focusLatitude;
    final lon = widget.focusLongitude;
    if (lat != null && lon != null) return LatLng(lat, lon);
    return const LatLng(48.8566, 2.3522);
  }

  /// Initial zoom — computed from radius when focusing, else 13.
  double get _initialZoom {
    final lat = widget.focusLatitude;
    final radius = widget.focusRadiusMeters;
    if (lat != null && radius != null) return _zoomForRadius(radius, lat);
    return 13.0;
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  /// Whether the given POI is currently selected.
  bool _isFocused(Poi poi) {
    // Selected via tap.
    if (_selectedPoiId != null) return poi.id == _selectedPoiId;
    // User explicitly deselected → nothing highlighted.
    if (_deselected) return false;
    // Selected via route query params ("see on map" from list).
    final lat = widget.focusLatitude;
    final lon = widget.focusLongitude;
    if (lat == null || lon == null) return false;
    return (poi.latitude - lat).abs() < 1e-5 &&
           (poi.longitude - lon).abs() < 1e-5;
  }

  /// Helper to find a POI by id from the current provider.
  Poi? _selectedPoi(List<Poi> pois) {
    if (_selectedPoiId != null) {
      try {
        return pois.firstWhere((p) => p.id == _selectedPoiId);
      } catch (_) {
        return null;
      }
    }
    // Fall back to route-based focus (unless explicitly deselected).
    if (_deselected) return null;
    try {
      return pois.firstWhere((p) => _isFocused(p));
    } catch (_) {
      return null;
    }
  }

  /// Delete the selected POI with confirmation.
  Future<void> _confirmDelete(Poi poi) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce POI ?'),
        content: Text('Voulez-vous vraiment supprimer « ${poi.name} » ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final repo = ref.read(poiRepositoryProvider);
      await repo.delete(poi.id);
      ref.invalidate(poiListProvider);
      setState(() => _selectedPoiId = null);
    }
  }

  /// Threshold in meters — if the user taps within this distance of a POI,
  /// we consider it a hit.  Adapts to zoom level for a natural feel.
  double _hitRadiusMeters() {
    final zoom = _mapController.camera.zoom;
    // ~40 px worth of meters at the current zoom (rough approximation).
    return 40 * 156543.03392 * cos(_mapController.camera.center.latitudeInRad) / pow(2, zoom);
  }

  /// Find the nearest POI within the hit radius, or `null`.
  Poi? _findNearestPoi(LatLng point, List<Poi> pois) {
    const distance = Distance();
    final threshold = _hitRadiusMeters();

    Poi? nearest;
    double nearestDist = double.infinity;

    for (final poi in pois) {
      final d = distance.as(
        LengthUnit.Meter,
        point,
        LatLng(poi.latitude, poi.longitude),
      );
      if (d < threshold && d < nearestDist) {
        nearest = poi;
        nearestDist = d;
      }
    }
    return nearest;
  }

  /// Called on long-press *or* right-click on the map.
  void _onMapInteraction(LatLng point, List<Poi> pois) {
    final hit = _findNearestPoi(point, pois);

    if (hit != null) {
      // POI found → open edit screen.
      context.push('/edit/${hit.id}');
    } else {
      // No POI → open create screen with coordinates.
      final lat = point.latitude.toStringAsFixed(6);
      final lon = point.longitude.toStringAsFixed(6);
      context.push('/create?lat=$lat&lon=$lon');
    }
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final poisAsync = ref.watch(poiListProvider);

    final pois = poisAsync.valueOrNull ?? [];
    final selected = _selectedPoi(pois);

    return Scaffold(
      appBar: AppBar(
        title: Text(selected != null ? selected.name : 'POI Reminder — Carte'),
        actions: selected != null
            ? [
                IconButton(
                  icon: const Icon(Icons.edit),
                  tooltip: 'Modifier',
                  onPressed: () => context.push('/edit/${selected.id}'),
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Supprimer',
                  onPressed: () => _confirmDelete(selected),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Désélectionner',
                  onPressed: () => setState(() {
                    _selectedPoiId = null;
                    _deselected = true;
                  }),
                ),
              ]
            : null,
      ),
      drawer: const AppDrawer(),
      body: poisAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Erreur : $err')),
        data: (pois) {
          // Build markers from loaded POIs.
          final markers = pois.map((poi) {
            final selected = _isFocused(poi);
            return Marker(
              point: LatLng(poi.latitude, poi.longitude),
              width: 40,
              height: 40,
              child: GestureDetector(
                onTap: () => setState(() {
                  _selectedPoiId = poi.id;
                  _deselected = false;
                }),
                child: Icon(
                  Icons.location_on,
                  color: selected ? Colors.orange : Colors.red,
                  size: selected ? 44 : 36,
                ),
              ),
            );
          }).toList();

          return FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _initialCenter,
              initialZoom: _initialZoom,
              // Tap on empty area → deselect.
              onTap: (tapPosition, point) {
                if (_selectedPoiId != null || !_deselected) {
                  setState(() {
                    _selectedPoiId = null;
                    _deselected = true;
                  });
                }
              },
              // Long-press (mobile) → create or edit.
              onLongPress: (tapPosition, point) {
                _onMapInteraction(point, pois);
              },
              // Right-click (desktop) → create or edit.
              onSecondaryTap: (tapPosition, point) {
                _onMapInteraction(point, pois);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.poi_reminder',
              ),
              // Draw semi-transparent radius circles.
              CircleLayer(
                circles: pois
                    .where((p) => p.active)
                    .map((poi) {
                      final selected = _isFocused(poi);
                      final base = selected ? Colors.orange : Colors.indigo;
                      return CircleMarker(
                        point: LatLng(poi.latitude, poi.longitude),
                        radius: poi.radiusMeters,
                        useRadiusInMeter: true,
                        color: base.withValues(alpha: 0.15),
                        borderColor: base.withValues(alpha: 0.5),
                        borderStrokeWidth: selected ? 2.5 : 1.5,
                      );
                    })
                    .toList(),
              ),
              MarkerLayer(markers: markers),
            ],
          );
        },
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Zoom in
            FloatingActionButton.small(
              heroTag: 'zoom_in',
              onPressed: () {
                final cam = _mapController.camera;
                _mapController.move(cam.center, cam.zoom + 1);
              },
              child: const Icon(Icons.add),
            ),
            const SizedBox(height: 8),
            // Zoom out
            FloatingActionButton.small(
              heroTag: 'zoom_out',
              onPressed: () {
                final cam = _mapController.camera;
                _mapController.move(cam.center, cam.zoom - 1);
              },
              child: const Icon(Icons.remove),
            ),
            const SizedBox(height: 8),
            // Reset rotation (north up)
            FloatingActionButton.small(
              heroTag: 'north',
              onPressed: () {
                final cam = _mapController.camera;
                _mapController.moveAndRotate(cam.center, cam.zoom, 0);
              },
              tooltip: 'Remettre au nord',
              child: const Icon(Icons.navigation),
            ),
            const SizedBox(height: 16),
            // Add POI
            FloatingActionButton(
              heroTag: 'add_poi',
              onPressed: () => context.push('/create'),
              child: const Icon(Icons.add_location_alt),
            ),
          ],
        ),
      ),
    );
  }

}
