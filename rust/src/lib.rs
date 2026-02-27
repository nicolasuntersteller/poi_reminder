// lib.rs — FFI entry points for the poi_reminder Rust engine.
//
// Every public function here is `extern "C"` and `#[no_mangle]`
// so that Flutter can call it through dart:ffi.
//
// Strings are exchanged as `*const c_char` (JSON encoded via serde_json).
// The caller must free returned strings with `free_rust_string`.

pub mod distance;
pub mod geofencing;
pub mod poi_model;
pub mod storage;

use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::sync::Mutex;

use once_cell::sync::Lazy; // we avoid once_cell to keep deps minimal — use std Mutex + Option instead

// ---------------------------------------------------------------------------
// Global storage handle (lazily initialised)
// ---------------------------------------------------------------------------

static STORAGE: Lazy<Mutex<Option<storage::PoiStorage>>> = Lazy::new(|| Mutex::new(None));

/// Initialise the storage engine. Must be called once at app startup.
/// `db_path` is a null-terminated UTF-8 C string with the SQLite file path.
#[no_mangle]
pub extern "C" fn init_storage(db_path: *const c_char) -> i32 {
    let path = unsafe {
        if db_path.is_null() {
            return -1;
        }
        match CStr::from_ptr(db_path).to_str() {
            Ok(s) => s.to_owned(),
            Err(_) => return -1,
        }
    };

    match storage::PoiStorage::open(&path) {
        Ok(s) => {
            *STORAGE.lock().unwrap() = Some(s);
            0 // success
        }
        Err(_) => -1,
    }
}

// ---------------------------------------------------------------------------
// Distance
// ---------------------------------------------------------------------------

/// Compute the Haversine distance in meters between two geographic points.
#[no_mangle]
pub extern "C" fn distance_meters(lat1: f64, lon1: f64, lat2: f64, lon2: f64) -> f64 {
    distance::haversine_distance(lat1, lon1, lat2, lon2)
}

// ---------------------------------------------------------------------------
// Geofence tick
// ---------------------------------------------------------------------------

/// Evaluate geofences for the user's current position.
///
/// Returns a JSON-encoded `GeofenceResult` as a C string.
/// The caller **must** free the result with `free_rust_string`.
#[no_mangle]
pub extern "C" fn geofence_tick(lat: f64, lon: f64) -> *const c_char {
    let pois = match &*STORAGE.lock().unwrap() {
        Some(s) => s.load_all().unwrap_or_default(),
        None => Vec::new(),
    };

    let result = geofencing::evaluate(lat, lon, &pois);
    let json = serde_json::to_string(&result).unwrap_or_else(|_| "{}".into());
    CString::new(json).unwrap().into_raw()
}

// ---------------------------------------------------------------------------
// POI CRUD
// ---------------------------------------------------------------------------

/// Load all POIs from storage. Returns a JSON array as a C string.
/// The caller **must** free the result with `free_rust_string`.
#[no_mangle]
pub extern "C" fn load_pois() -> *const c_char {
    let pois = match &*STORAGE.lock().unwrap() {
        Some(s) => s.load_all().unwrap_or_default(),
        None => Vec::new(),
    };

    let json = serde_json::to_string(&pois).unwrap_or_else(|_| "[]".into());
    CString::new(json).unwrap().into_raw()
}

/// Save a POI. `json_ptr` must be a null-terminated UTF-8 JSON string
/// representing a single `Poi` object.
#[no_mangle]
pub extern "C" fn save_poi(json_ptr: *const c_char) {
    let json = unsafe {
        if json_ptr.is_null() {
            return;
        }
        match CStr::from_ptr(json_ptr).to_str() {
            Ok(s) => s,
            Err(_) => return,
        }
    };

    let poi: poi_model::Poi = match serde_json::from_str(json) {
        Ok(p) => p,
        Err(_) => return,
    };

    if let Some(s) = &*STORAGE.lock().unwrap() {
        let _ = s.save(&poi);
    }
}

/// Delete a POI by its id. `id_ptr` must be a null-terminated UTF-8 string.
#[no_mangle]
pub extern "C" fn delete_poi(id_ptr: *const c_char) {
    let id = unsafe {
        if id_ptr.is_null() {
            return;
        }
        match CStr::from_ptr(id_ptr).to_str() {
            Ok(s) => s,
            Err(_) => return,
        }
    };

    if let Some(s) = &*STORAGE.lock().unwrap() {
        let _ = s.delete(id);
    }
}

// ---------------------------------------------------------------------------
// Memory management
// ---------------------------------------------------------------------------

/// Free a string previously returned by one of the FFI functions.
#[no_mangle]
pub extern "C" fn free_rust_string(ptr: *mut c_char) {
    if !ptr.is_null() {
        unsafe {
            let _ = CString::from_raw(ptr);
        }
    }
}
