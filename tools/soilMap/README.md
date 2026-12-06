# Manvel Precision Farming soil-map source

The first-pass `map/data/soilMap.png` is a 2048 x 2048, 8-bit USDA SSURGO raster for the playable Manvel footprint.

- Map center: 48.09429, -97.111094
- Playable WGS84 bounds: -97.1386705, 48.0758681 to -97.0835174, 48.1127053
- Spatial source: USDA NRCS `cg_soils` MUPolygon ArcGIS service, downloaded 2026-08-21
- Attribute source: USDA Soil Data Access `Tabular/post.rest`, downloaded 2026-08-21
- Source survey areas: ND035 and MN119

PF values are management classes rather than literal texture labels:

- `0` (PF loamy sand, yield potential 0.8): strong wet, hydric, channeled, frequently flooded, or water unit
- `1` (PF sandy loam, 1.0): normal productive ground
- `2` (PF loam, 1.25): prime well/moderately drained silt-loam and levee ground
- `3` (PF silty clay, 0.9): moderate limitation (mixed poor drainage, salinity inclusion, or steep/flood-prone unit)

The order follows PF's yield potentials, so the worst ground gets the lowest one. Before 0.9.2.0, `0` and `3` were swapped, which left wet ground (silty clay, 0.9) out-yielding moderately limited ground (loamy sand, 0.8). Saves started before that keep the old classes: PF bakes the soil map into `precisionFarming_soilMap.grle` when a career starts.

Run `build_soil_map.py` with Python and Pillow to rebuild the game raster and `tools/soilMap/soilMap_preview.png`. Adjust the `CLASSES` dictionary to tune whole SSURGO map units. Microtopographic and hand-painted refinements are intentionally deferred until the first in-game PF review.