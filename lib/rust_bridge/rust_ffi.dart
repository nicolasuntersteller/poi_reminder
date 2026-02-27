// lib/rust_bridge/rust_ffi.dart — FFI bridge between Flutter and the Rust engine.
//
// Loads the compiled Rust dynamic library and exposes Dart-friendly wrappers
// around the raw C functions defined in rust/src/lib.rs.

import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

import '../features/poi/domain/poi.dart';

// ---------------------------------------------------------------------------
// FFI typedefs — native signatures
// ---------------------------------------------------------------------------

/// double distance_meters(double, double, double, double)
typedef DistanceMetersNative = Double Function(
    Double lat1, Double lon1, Double lat2, Double lon2);
typedef DistanceMeters = double Function(
    double lat1, double lon1, double lat2, double lon2);

/// const char* geofence_tick(double, double)
typedef GeofenceTickNative = Pointer<Utf8> Function(Double lat, Double lon);
typedef GeofenceTick = Pointer<Utf8> Function(double lat, double lon);

/// const char* load_pois()
typedef LoadPoisNative = Pointer<Utf8> Function();
typedef LoadPois = Pointer<Utf8> Function();

/// void save_poi(const char*)
typedef SavePoiNative = Void Function(Pointer<Utf8> json);
typedef SavePoi = void Function(Pointer<Utf8> json);

/// void delete_poi(const char*)
typedef DeletePoiNative = Void Function(Pointer<Utf8> id);
typedef DeletePoi = void Function(Pointer<Utf8> id);

/// int32 init_storage(const char*)
typedef InitStorageNative = Int32 Function(Pointer<Utf8> dbPath);
typedef InitStorage = int Function(Pointer<Utf8> dbPath);

/// void free_rust_string(char*)
typedef FreeRustStringNative = Void Function(Pointer<Utf8> ptr);
typedef FreeRustString = void Function(Pointer<Utf8> ptr);

// ---------------------------------------------------------------------------
// RustBridge
// ---------------------------------------------------------------------------

/// High-level Dart wrapper around the Rust FFI functions.
///
/// Usage:
/// ```dart
/// final bridge = RustBridge();
/// bridge.initStorage('/path/to/db.sqlite');
/// final pois = await bridge.loadPois();
/// ```
class RustBridge {
  late final DynamicLibrary _lib;

  // Bound functions
  late final DistanceMeters _distanceMeters;
  late final GeofenceTick _geofenceTick;
  late final LoadPois _loadPois;
  late final SavePoi _savePoi;
  late final DeletePoi _deletePoi;
  late final InitStorage _initStorage;
  late final FreeRustString _freeRustString;

  RustBridge() {
    _lib = _openLibrary();
    _bindFunctions();
  }

  /// Open the compiled Rust shared library for the current platform.
  static DynamicLibrary _openLibrary() {
    if (Platform.isAndroid) {
      return DynamicLibrary.open('libpoi_reminder_core.so');
    } else if (Platform.isIOS) {
      // iOS links statically — use process.
      return DynamicLibrary.process();
    } else if (Platform.isWindows) {
      return DynamicLibrary.open('poi_reminder_core.dll');
    } else if (Platform.isMacOS) {
      return DynamicLibrary.open('libpoi_reminder_core.dylib');
    } else if (Platform.isLinux) {
      return DynamicLibrary.open('libpoi_reminder_core.so');
    } else {
      throw UnsupportedError('Unsupported platform for Rust FFI.');
    }
  }

  /// Bind every FFI function from the dynamic library.
  void _bindFunctions() {
    _distanceMeters = _lib
        .lookupFunction<DistanceMetersNative, DistanceMeters>('distance_meters');
    _geofenceTick = _lib
        .lookupFunction<GeofenceTickNative, GeofenceTick>('geofence_tick');
    _loadPois =
        _lib.lookupFunction<LoadPoisNative, LoadPois>('load_pois');
    _savePoi =
        _lib.lookupFunction<SavePoiNative, SavePoi>('save_poi');
    _deletePoi =
        _lib.lookupFunction<DeletePoiNative, DeletePoi>('delete_poi');
    _initStorage =
        _lib.lookupFunction<InitStorageNative, InitStorage>('init_storage');
    _freeRustString = _lib
        .lookupFunction<FreeRustStringNative, FreeRustString>('free_rust_string');
  }

  // -------------------------------------------------------------------------
  // Public API
  // -------------------------------------------------------------------------

  /// Initialise the Rust-side SQLite storage.
  /// Returns 0 on success, -1 on failure.
  int initStorage(String dbPath) {
    final pathPtr = dbPath.toNativeUtf8();
    try {
      return _initStorage(pathPtr);
    } finally {
      calloc.free(pathPtr);
    }
  }

  /// Compute the Haversine distance in meters between two points.
  ///
  /// Example — Flutter → Rust → Flutter round-trip:
  /// ```dart
  /// final d = bridge.distance(48.8566, 2.3522, 51.5074, -0.1278);
  /// print('Paris → London: ${d.round()} m');
  /// ```
  double distance(double lat1, double lon1, double lat2, double lon2) {
    return _distanceMeters(lat1, lon1, lat2, lon2);
  }

  /// Run a geofence tick and return POIs within range.
  ///
  /// Example — Rust returns JSON, Flutter deserialises:
  /// ```dart
  /// final triggered = await bridge.geofenceTick(48.8566, 2.3522);
  /// for (final poi in triggered) {
  ///   print('Triggered: ${poi.name}');
  /// }
  /// ```
  Future<List<Poi>> geofenceTick(double lat, double lon) async {
    final ptr = _geofenceTick(lat, lon);
    final json = ptr.toDartString();
    _freeRustString(ptr);

    final Map<String, dynamic> decoded = jsonDecode(json);
    final List<dynamic> list = decoded['triggered'] ?? [];
    return list.map((e) => Poi.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Load all POIs from Rust storage.
  Future<List<Poi>> loadPois() async {
    final ptr = _loadPois();
    final json = ptr.toDartString();
    _freeRustString(ptr);

    final List<dynamic> list = jsonDecode(json);
    return list.map((e) => Poi.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Save a POI to Rust storage.
  Future<void> savePoi(Poi poi) async {
    final json = jsonEncode(poi.toJson());
    final ptr = json.toNativeUtf8();
    try {
      _savePoi(ptr);
    } finally {
      calloc.free(ptr);
    }
  }

  /// Delete a POI by id.
  Future<void> deletePoi(String id) async {
    final ptr = id.toNativeUtf8();
    try {
      _deletePoi(ptr);
    } finally {
      calloc.free(ptr);
    }
  }
}
