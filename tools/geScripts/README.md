# GIANTS Editor scripts

Lua scripts for GIANTS Editor's Scripts menu, written for Manvel. Copy them
into GE's user scripts folder (`%LOCALAPPDATA%\GIANTS Editor 64bit <version>\scripts\`,
any subfolder) and they show up in the Scripts menu.

| Script | What it does |
|---|---|
| `Manvel_FlattenRoadBySpline.lua` | Levels the terrain across a road along the selected centerline spline(s): one height per cross-section from the terrain average across the road, smoothed along the road (or the spline's own height), with an S-curve shoulder back to the original ground. |
| `Manvel_PaintRoadTextureBySpline.lua` | Paints a terrain texture (e.g. GRAVEL) along the selected spline(s) by width, optionally only where the ground is currently a given kind (grass, mud, gravel...), with a scattered edge. "Probe" prints what it reads under the spline. |
| `Manvel_CleanRoadFoliageBySpline.lua` | Clears foliage from the road strip along the selected spline(s) with a slightly wavy edge, and can refill a narrow band of grass just outside it to cover blocky gaps. |
| `Manvel_PaintFieldEdgeFoliageBySpline.lua` | Paints a foliage band (meadow, state 3) outward from the crop edge along the field-edge splines from `tools/fieldEdges/build_edge_splines.py`, only on grass/forest-floor ground by default, stopping at the next field's edge so narrow gaps fill edge to edge. Then clears ground cover 0.5 m inside the edge (crops untouched). Select the `fieldEdgeSplines` group; "Dry run" counts without writing. |
| `Manvel_FixFieldEdgeBySpline.lua` | One pass per field on the `fieldEdgeSplines`: clears field soil that leaks past the edge, fills the field's own soil (ground type from `map/config/fields.xml`) row by row up to the edge from the spline's control points, then paints a grass texture band (3 m) and a meadow strip (2 m) outside, with a wandering outer edge, stopping at neighbouring fields and leaving roads alone. Selecting any spline fixes its whole field. Dry run. Changes new careers only. |
| `Manvel_TrimFieldToSpline.lua` | After pulling a field's edge spline in (to take a corner of brush out of the field, say): clears the field soil left between the old outline and the new edge, repaints that area's texture (GRASS by default), and rewrites the field's `polygonPoints` from the spline, so a new career doesn't paint the field back over the old shape. Select the edited spline (one field). Only trims; then run `Manvel_FixFieldEdgeBySpline.lua` on the field to finish the edge. Dry run. |
| `Manvel_CheckTrafficSplineEnds.lua` | Read-only. Select the traffic group and it lists every spline end that doesn't meet another spline's start (and every start with no incoming end), with the nearest candidate and the gap. Same rule as FS25's "dead-end found" error, which drops the spline silently in game. |
| `Manvel_SnapSplinesToTerrain.lua` | Sets every control point of the selected splines to terrain height plus a lift (0.2 m by default, same as `tools/traffic`). Run it on the whole traffic group after terrain edits so joins match in height again; points just past the map edge sample the edge. Bridge connectors (`br*`) keep their deck height by default; only their two ends on the banks are snapped. Has a dry run. |

Both take every selected spline at once; select all the roads you want and
run once, so junctions are handled in one pass. Use the road centerline
splines (hidden, under `roadSystem` in the scenegraph: `primaryRoadNN`,
`secondaryRoadNN`) with offset 0. Traffic lane splines work too with
"Offset from spline" at -2.25: both lanes are right-hand lanes 2.25 m off the
centreline (`tools/traffic`, `LANE_OFFSET_M`), so -2.25 puts either one back
on the centre.

Neither has an undo. Commit first; to discard a run, close GE without
saving, or `git checkout -- map/data/` afterwards. After saving a terrain
change in GE, commit the three `map.i3d.terrain.*.cache` files with it.
