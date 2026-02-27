// distance.rs — Haversine distance calculation.
//
// Pure function, no side effects. Used by the geofencing module
// to determine whether the user is within a POI's radius.

use std::f64::consts::PI;

/// Earth's mean radius in meters (WGS-84).
const EARTH_RADIUS_M: f64 = 6_371_008.8;

/// Compute the great-circle distance in **meters** between two
/// geographic points using the Haversine formula.
///
/// # Arguments
/// * `lat1`, `lon1` — first point (decimal degrees)
/// * `lat2`, `lon2` — second point (decimal degrees)
pub fn haversine_distance(lat1: f64, lon1: f64, lat2: f64, lon2: f64) -> f64 {
    let to_rad = |deg: f64| deg * PI / 180.0;

    let d_lat = to_rad(lat2 - lat1);
    let d_lon = to_rad(lon2 - lon1);

    let a = (d_lat / 2.0).sin().powi(2)
        + to_rad(lat1).cos() * to_rad(lat2).cos() * (d_lon / 2.0).sin().powi(2);

    let c = 2.0 * a.sqrt().asin();

    EARTH_RADIUS_M * c
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn paris_to_london() {
        // ~343 km
        let d = haversine_distance(48.8566, 2.3522, 51.5074, -0.1278);
        assert!((d - 343_560.0).abs() < 1_000.0, "distance was {d}");
    }

    #[test]
    fn same_point() {
        let d = haversine_distance(45.0, 7.0, 45.0, 7.0);
        assert!(d.abs() < 1e-6);
    }
}
