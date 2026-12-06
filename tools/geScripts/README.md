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

Both take every selected spline at once; select all the roads you want and
run once, so junctions are handled in one pass. Use the road centerline
splines (hidden, under `roadSystem` in the scenegraph: `primaryRoadNN`,
`secondaryRoadNN`) with offset 0. Traffic lane splines work too with
"Offset from spline" at -1.5: both lanes are right-hand lanes 1.5 m off the
centreline (`tools/traffic`, `LANE_OFFSET_M`), so -1.5 puts either one back
on the centre.

Neither has an undo. Commit first; to discard a run, close GE without
saving, or `git checkout -- map/data/` afterwards. After saving a terrain
change in GE, commit the three `map.i3d.terrain.*.cache` files with it.
