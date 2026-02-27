// lib/features/poi/data/poi_repository_impl.dart — Repository backed by Rust FFI.

import '../domain/poi.dart';
import '../domain/poi_repository.dart';
import '../../../rust_bridge/rust_ffi.dart';

/// Concrete implementation that delegates persistence to the Rust engine
/// through the FFI bridge.
class PoiRepositoryImpl implements PoiRepository {
  final RustBridge _bridge;

  PoiRepositoryImpl(this._bridge);

  @override
  Future<List<Poi>> loadAll() async {
    return _bridge.loadPois();
  }

  @override
  Future<void> save(Poi poi) async {
    return _bridge.savePoi(poi);
  }

  @override
  Future<void> delete(String id) async {
    return _bridge.deletePoi(id);
  }
}
