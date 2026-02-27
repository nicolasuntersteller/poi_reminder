// poi_model.rs — Data model for a Point of Interest.
//
// Shared between storage, geofencing, and the FFI boundary.
// Serialized to/from JSON when crossing the Rust ↔ Flutter bridge.

use serde::{Deserialize, Serialize};

/// A Point of Interest with geographic coordinates and a reminder radius.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Poi {
    /// Unique identifier (UUID string).
    pub id: String,
    /// Human-readable name.
    pub name: String,
    /// Latitude in decimal degrees.
    pub latitude: f64,
    /// Longitude in decimal degrees.
    pub longitude: f64,
    /// Radius in meters — triggers a reminder when the user enters this zone.
    pub radius_meters: f64,
    /// Optional note attached to the reminder.
    pub note: Option<String>,
    /// Whether the reminder is currently active.
    pub active: bool,
}

impl Poi {
    /// Create a new POI with default active = true and no note.
    pub fn new(id: String, name: String, latitude: f64, longitude: f64, radius_meters: f64) -> Self {
        Self {
            id,
            name,
            latitude,
            longitude,
            radius_meters,
            note: None,
            active: true,
        }
    }
}
