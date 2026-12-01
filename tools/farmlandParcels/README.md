# Farmland parcels (property boundaries)

The farmland layer, `map/data/infoLayer_farmlands.png`, is built from parcels
Kaleb drew by hand in JOSM: `manvel_parcels.osm` in the repo root. That file
is the source of truth. The build uses each parcel exactly as drawn. It
doesn't cut, fill or smooth anything; where a parcel disagrees with the game
it reports the problem and leaves the fix to you, in JOSM.

## Changing boundaries

1. Edit `manvel_parcels.osm` in JOSM and save. Never upload it.
2. `python tools/farmlandParcels/build_farmlands_from_osm.py`. This writes the
   layer and prints a report, also saved to `releases/parcels_conflicts.txt`.
   Use `--check` for the report alone.
3. If the report lists farmland ids missing from `map/config/farmlands.xml`,
   copy an existing `<farmland .../>` line for each one, then reprice:
   `python tools/farmlandPricing/build_farmland_prices.py`.
   That tool only updates lines that already exist.
4. Delete `map/data/infoLayer_farmlands.grle` (it's in git), then open
   `map/map.i3d` in GIANTS Editor, save and close GE. The game reads the
   `.grle`, not the PNG, and GE only builds it from the PNG when the `.grle`
   is missing. If one is there, GE loads it and saves it back unchanged, so
   the new layer never reaches the game.
5. Check in game, then commit `manvel_parcels.osm`, the PNG and `.grle`,
   `farmlands.xml`, `map.i3d` and the caches.

Optional:

- `python tools/farmlandParcels/render_overview.py` writes
  `releases/farmlands_overview.png`. It shows the layer over the in-game map,
  with game fields outlined in yellow.
- `python tools/farmlandParcels/game_reference_osm.py` writes
  `releases/manvel_game_reference.osm`. It holds the game's fields, roads,
  17 m road corridors, gravel roads, river edge and map edge, in OSM
  coordinates. Open it in JOSM as a second layer to draw against what's in the
  game rather than the real-world imagery.

These scripts need only numpy, Pillow, shapely 2.x, scipy and contourpy
(which comes with matplotlib). No GDAL or rasterio is needed.

## Farmland ids

`parcel_farmland.json` maps each parcel's OSM way id to its farmland id. A
`ref=<id>` tag on the way in JOSM overrides that file. The three ways under
`"public"` stay unowned: the vehicle dealer, the Farmers Market and the barge
terminal. A parcel with no id stops the build and is listed by size and
position.

- **Ids follow way ids.** Moving nodes or reshaping a parcel keeps its id.
  Deleting a way and redrawing it gives it a new way id, so it needs an id
  again: add it to the json or tag it `ref`. When you split a parcel, the
  piece JOSM creates is a new way and needs one too.
- **Two ways can share an id**, making one farmland in two pieces.
- **Farmyards are drawn on top** of the farmland parcel around them, so a yard
  inside a field's parcel becomes its own lot.
- **Don't reuse 66, 67 or 70.** Those farmlands existed in earlier versions;
  a save that owned one would suddenly own whatever the id now covers. New
  ids continue from the highest one in use.

## Decisions baked into the parcels

- **No public roads.** Farmland doesn't cross public roads. 36 and 43 span a
  road on purpose; it's treated as a private drive.
- **Public sites.** The co-op is farmland 64 but hidden from the farmland
  screen (`showOnFarmlandsScreen="false"` in `farmlands.xml`), so it can't be
  bought. The BGA (52) can be bought.
- **Edges.** 68, 69 and 71 are the strips along the south edge; 72, 73 and 74
  are meadows along the east edge, numbered north to south.
- **Map edges and fields.** Parcels reach the map edge wherever no road or the
  river is in the way. Every game field sits wholly inside its own farmland.
  Both were done once, on 2026-12-01, by editing the parcels themselves, so
  they're now just part of the drawing.

## Placement: `osm_to_game.json`

maps4fs placed the real-world map with `tools/pda/sources/calibration.json`.
The game map ended up rotated slightly against OSM. `osm_to_game.json` holds
the correction: a similarity transform of -1.32°, scale 1.0016 and a small
shift. It was fitted on 40 fields (OSM farmland vs the game's field
polygons) with a median residual of 4.3 m. `farmland_common.py` applies it,
together with its exact inverse, which the reference layer uses.

## Gotchas

- **JOSM overwrites outside edits.** JOSM doesn't notice when a script changes
  `manvel_parcels.osm`, and its next save writes back its own copy. Close the
  layer and reopen the file after any outside edit.
- **Comparing layers.** Pixels belong to a parcel when their centre is inside
  it, so two parcels sharing a border never both claim the pixels along it.
  The `.png` is the editable source; only GE's save turns it into the
  `.grle`. Compare layers by PNG, never by `.grle`.
- **Coordinates.** Layer pixels run 0..4096, while game world coordinates and
  in-game position readouts run -2048..+2048 (pixel = world + 2048). The
  report gives positions in game coordinates.
- **The release zip.** `manvel_parcels.osm` is a dev file and is excluded
  from the release zip in `tools/build_release.py`, like `manvel.osm`.
