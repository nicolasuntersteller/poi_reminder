// geofencing.rs — Geofence evaluation logic.
//
// Given the user's current position and the list of POIs,
// returns every POI whose radius the user has entered.

use crate::distance::haversine_distance;
use crate::poi_model::Poi;

/// Result of a single geofence tick: the list of triggered POIs.
#[derive(Debug, serde::Serialize)]
pub struct GeofenceResult {
    /// POIs whose radius contains the user's current position.
    pub triggered: Vec<Poi>,
}

/// Evaluate all active POIs against the user's current position.
///
/// Returns a `GeofenceResult` containing every POI within range.
pub fn evaluate(user_lat: f64, user_lon: f64, pois: &[Poi]) -> GeofenceResult {
    let triggered: Vec<Poi> = pois
        .iter()
        .filter(|poi| poi.active)
        .filter(|poi| {
            let dist = haversine_distance(user_lat, user_lon, poi.latitude, poi.longitude);
            dist <= poi.radius_meters
        })
        .cloned()
        .collect();

    GeofenceResult { triggered }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn sample_poi(lat: f64, lon: f64, radius: f64) -> Poi {
        Poi::new("test-id".into(), "Test".into(), lat, lon, radius)
    }

    #[test]
    fn user_inside_radius() {
        let pois = vec![sample_poi(48.8566, 2.3522, 1_000.0)];
        let result = evaluate(48.8566, 2.3522, &pois);
        assert_eq!(result.triggered.len(), 1);
    }

    #[test]
    fn user_outside_radius() {
        let pois = vec![sample_poi(48.8566, 2.3522, 10.0)];
        // ~343 km away
        let result = evaluate(51.5074, -0.1278, &pois);
        assert!(result.triggered.is_empty());
    }
}
