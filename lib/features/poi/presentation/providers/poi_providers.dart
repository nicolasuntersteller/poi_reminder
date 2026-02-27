// lib/features/poi/presentation/providers/poi_providers.dart — Riverpod providers.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/poi.dart';
import '../../domain/poi_repository.dart';
import '../../data/poi_repository_impl.dart';
import '../../../../rust_bridge/rust_ffi.dart';

// ---------------------------------------------------------------------------
// Bridge & repository
// ---------------------------------------------------------------------------

/// Provides the singleton RustBridge instance.
final rustBridgeProvider = Provider<RustBridge>((ref) {
  return RustBridge();
});

/// Provides the POI repository backed by Rust.
final poiRepositoryProvider = Provider<PoiRepository>((ref) {
  return PoiRepositoryImpl(ref.watch(rustBridgeProvider));
});

// ---------------------------------------------------------------------------
// POI list
// ---------------------------------------------------------------------------

/// Async provider that loads all POIs from storage.
final poiListProvider = FutureProvider<List<Poi>>((ref) async {
  final repo = ref.watch(poiRepositoryProvider);
  return repo.loadAll();
});

// ---------------------------------------------------------------------------
// Single POI
// ---------------------------------------------------------------------------

/// Family provider — fetch a single POI by id.
final poiProvider = FutureProvider.family<Poi?, String>((ref, id) async {
  final pois = await ref.watch(poiListProvider.future);
  return pois.where((p) => p.id == id).firstOrNull;
});

// ---------------------------------------------------------------------------
// Create / delete mutations
// ---------------------------------------------------------------------------

/// Provider to create (save) a POI and refresh the list.
final createPoiProvider = FutureProvider.family<void, Poi>((ref, poi) async {
  final repo = ref.read(poiRepositoryProvider);
  await repo.save(poi);
  ref.invalidate(poiListProvider);
});

/// Provider to delete a POI by id and refresh the list.
final deletePoiProvider = FutureProvider.family<void, String>((ref, id) async {
  final repo = ref.read(poiRepositoryProvider);
  await repo.delete(id);
  ref.invalidate(poiListProvider);
});
