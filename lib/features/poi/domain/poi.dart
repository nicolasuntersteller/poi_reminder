// lib/features/poi/domain/poi.dart — Domain model for a Point of Interest.
//
// This is the Flutter-side representation. It mirrors the Rust `Poi` struct
// so JSON serialisation is compatible across the FFI boundary.

class Poi {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final String? note;
  final bool active;

  const Poi({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    this.note,
    this.active = true,
  });

  /// Deserialise from a JSON map (e.g. returned by Rust FFI).
  factory Poi.fromJson(Map<String, dynamic> json) {
    return Poi(
      id: json['id'] as String,
      name: json['name'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      radiusMeters: (json['radius_meters'] as num).toDouble(),
      note: json['note'] as String?,
      active: json['active'] as bool? ?? true,
    );
  }

  /// Serialise to a JSON map (e.g. to send to Rust FFI).
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'radius_meters': radiusMeters,
      'note': note,
      'active': active,
    };
  }

  /// Create a copy with some fields changed.
  Poi copyWith({
    String? id,
    String? name,
    double? latitude,
    double? longitude,
    double? radiusMeters,
    String? note,
    bool? active,
  }) {
    return Poi(
      id: id ?? this.id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      note: note ?? this.note,
      active: active ?? this.active,
    );
  }

  @override
  String toString() => 'Poi($id, $name, $latitude, $longitude)';
}
