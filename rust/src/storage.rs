// storage.rs — SQLite-backed persistence for POIs.
//
// Uses rusqlite with the "bundled" feature so the native SQLite
// library is compiled in — no system dependency required.

use anyhow::Result;
use rusqlite::Connection;

use crate::poi_model::Poi;

/// Manages a SQLite database for POI persistence.
pub struct PoiStorage {
    conn: Connection,
}

impl PoiStorage {
    /// Open (or create) the database at the given `path`.
    pub fn open(path: &str) -> Result<Self> {
        let conn = Connection::open(path)?;
        let storage = Self { conn };
        storage.ensure_schema()?;
        Ok(storage)
    }

    /// Create the `pois` table if it doesn't exist yet.
    fn ensure_schema(&self) -> Result<()> {
        self.conn.execute_batch(
            "CREATE TABLE IF NOT EXISTS pois (
                id            TEXT PRIMARY KEY,
                name          TEXT NOT NULL,
                latitude      REAL NOT NULL,
                longitude     REAL NOT NULL,
                radius_meters REAL NOT NULL,
                note          TEXT,
                active        INTEGER NOT NULL DEFAULT 1
            );",
        )?;
        Ok(())
    }

    /// Load every POI from the database.
    pub fn load_all(&self) -> Result<Vec<Poi>> {
        let mut stmt = self.conn.prepare(
            "SELECT id, name, latitude, longitude, radius_meters, note, active FROM pois",
        )?;

        let rows = stmt.query_map([], |row| {
            Ok(Poi {
                id: row.get(0)?,
                name: row.get(1)?,
                latitude: row.get(2)?,
                longitude: row.get(3)?,
                radius_meters: row.get(4)?,
                note: row.get(5)?,
                active: row.get::<_, i32>(6)? != 0,
            })
        })?;

        let mut pois = Vec::new();
        for row in rows {
            pois.push(row?);
        }
        Ok(pois)
    }

    /// Insert or replace a single POI.
    pub fn save(&self, poi: &Poi) -> Result<()> {
        self.conn.execute(
            "INSERT OR REPLACE INTO pois (id, name, latitude, longitude, radius_meters, note, active)
             VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7)",
            (
                &poi.id,
                &poi.name,
                poi.latitude,
                poi.longitude,
                poi.radius_meters,
                &poi.note,
                poi.active as i32,
            ),
        )?;
        Ok(())
    }

    /// Delete a POI by its id.
    pub fn delete(&self, id: &str) -> Result<()> {
        self.conn.execute("DELETE FROM pois WHERE id = ?1", [id])?;
        Ok(())
    }
}
