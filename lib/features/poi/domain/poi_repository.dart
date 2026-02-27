// lib/features/poi/domain/poi_repository.dart — Abstract repository contract.

import 'poi.dart';

/// Contract for POI persistence — implemented by the data layer.
abstract class PoiRepository {
  /// Load all persisted POIs.
  Future<List<Poi>> loadAll();

  /// Persist a single POI (create or update).
  Future<void> save(Poi poi);

  /// Delete a POI by its id.
  Future<void> delete(String id);
}
