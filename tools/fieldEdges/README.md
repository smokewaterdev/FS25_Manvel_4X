# Field edges

`build_field_edges.py` gets rid of the mud strip around every field. It swaps
the strip's terrain texture to grass and plants meadow on its bare part, so
grass runs right up to the field edge.

    python tools/fieldEdges/build_field_edges.py           # dry run: report only
    python tools/fieldEdges/build_field_edges.py --apply   # edit map/data in place

Close GIANTS Editor before running it. Afterwards, open `map.i3d` in GE and
save: weight-map edits change the derived terrain data, and GE rebuilds the
three `map.i3d.terrain.*.cache` files on save. Commit those caches along with
the edited files (see CLAUDE.md). Needs numpy, scipy, Pillow and shapely, plus
about 6 GB of RAM for the 16K density maps.

## Why

maps4fs paints `mudDark` under each field and pads it 1–7 m past the field
polygon, which leaves about 52 ha of mud apron map-wide. The outer 3–6 m of
that apron already had meadow on it, but FS25 tints grass foliage by the
terrain underneath, so it looked like a dark brown band. The inner 1–3 m next
to the field was bare mud. Most of the apron (75%) borders the `grass`
layer; the rest borders forest.

## What it does

| Layer | Change |
|---|---|
| `mudDark01/02_weight.png` → `grass01/02_weight.png` | On the apron: 1 m cells painted `mudDark` whose centre is outside every field polygon and within 8 m of one. The 01/02 variant pattern carries over. Mud under the fields themselves is untouched. |
| `densityMap_ground.gdm` | Field soil that leaks onto the apron more than 0.5 m past the polygon is cleared (1.4 ha). Leaks within 0.5 m are left alone because that's normal raster edge fuzz. |
| `densityMap_fruits.gdm` | Empty cells on the apron with no ground type get meadow at state 3, the state used by all existing roadside meadow on the map (18.6 ha). Existing foliage is never replaced. |

Nothing inside a field polygon changes. If you run it again after `--apply`,
nothing happens, because the apron has no mud left on it.

## `fill_bare_grass.py`

    python tools/fieldEdges/fill_bare_grass.py           # dry run
    python tools/fieldEdges/fill_bare_grass.py --apply

Plants greenMiddle meadow on every 0.25 m fruit cell that sits on `grass01`/`grass02`
texture, has no foliage and no ground type, and is outside every field
polygon (field21's forest hole counts as outside). On 2026-12-02 that was
1.15 ha, mostly specks plus a few larger spots: a line along the road at
x 1355 / z -1529, the lime station / co-op yard, thin lines along the river
bank, and the yard by farmHouse04. Placeables are not excluded, so tidy
yards by hand in GE where meadow shows through. Running it again does
nothing once everything is filled.

## `build_edge_splines.py`

    python tools/fieldEdges/build_edge_splines.py

Writes `tools/fieldEdges/fieldEdgeSplines.i3d`: a `fieldEdgeSplines` group
with one closed spline exactly on the edge of every field polygon in
`map.i3d`, for spline-based edge tools in GE (clear/paint foliage along a
spline). It doesn't touch `map.i3d`. In GE, use File > Import on the file,
then save, and the curves land in `map.i3d.shapes` like any other spline.
The output file is gitignored, like the traffic staging files.

- No offset. The splines sit right on the edge because some fields are only
  ~10 m apart (fields 32/34, 30/31 and others) and the map is built for
  merging fields, so an outward offset would push into the neighbour.
- Linear, not cubic, so corners and utility-pole notches stay sharp. Every
  original polygon vertex is kept; straight sides get extra points every 2 m
  so the curve follows the terrain (heights from `dem.png`).
- Field21's forest island becomes a second loop, `field21EdgeHole1`. The
  zero-width keyhole slit that joins it to the outside gets no spline.

On 2026-12-06: 41 splines on 40 fields, 105.9 km of edge, 54,616 control
points. Each loop matches its polygon to under 0.001 m^2. When fields
change, delete the `fieldEdgeSplines` group in GE, rerun, and import again.

## `gdm.py`

A small numpy GDM codec written from the format notes in
[Paint-a-Farm/grleconvert](https://github.com/Paint-a-Farm/grleconvert)
(`docs/GDM_FORMAT.md`). The editor needs two GIANTS-specific details the notes
don't cover: palettes are stored in order of first appearance, and blocks with
more than four values are always written raw at the compression range's full
bit width. With those two rules, it round-trips Manvel's
`densityMap_fruits.gdm` and `densityMap_ground.gdm` byte for byte. Only chunks
that actually change come out different. That's safer than moving a `.gdm`
aside so GE rebuilds it from the `.png`, because the density-map PNGs here are
older than their GDMs.

Fruit values: the low 7 bits are the FoliageType index in the fruits
`FoliageMultiLayer` (meadow = 3), and the high 7 bits are the growth state.
Ground value 12 is "Harvest-Ready", which is what every field is painted with.
