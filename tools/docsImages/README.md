# Website images

`build_yield_zone_map.py` makes `docs/assets/images/yield-zones.jpg`, the
soil-zone field map on the website's "Working the ground" page: the in-game
overview map with every field tinted by its Precision Farming soil zone,
labeled with its field number, and a legend underneath.

```
python tools/docsImages/build_yield_zone_map.py
```

Needs Pillow and numpy. It only reads the map's files and writes the one
image; `overview.dds`, `soilMap.png` and `map.i3d` are never changed. Rerun
it when any of these change:

- `map/overview.dds` (the PDA)
- `map/data/soilMap.png` (the soil zones)
- field `nameIndicator` positions in `map/map.i3d` (`tools/fieldLabels`)
- `map/data/infoLayer_farmlands.png` (the field numbers)

## How it lines up

- `overview.dds` is 4096 px over the 8192 m MapToPlay box, 2 m a pixel.
  The playable square is its center 2048 px.
- `soilMap.png` is 2048 px over the playable square, also 2 m a pixel and
  north up, so it lays over that crop 1:1. (Checked: 96% of the PDA's river
  pixels land on the soil map's wet class.)
- Which pixels count as field comes from the PDA's own field browns, so the
  tint follows exactly what the in-game map draws as field.
- Labels go where the game puts them, at each field's `nameIndicator`. The
  number is the farmland under that point, which is what FS25 shows. The GE
  node name (`fieldN`) and the node order are both different numbers.

## Colors

Ordered by yield and centered on the "normal" baseline: teal for prime, a
neutral cream for normal, orange and brick red for the two limited zones.
Checked for colorblind separation, and kept clear of the PDA's own greens
and the river blue.
