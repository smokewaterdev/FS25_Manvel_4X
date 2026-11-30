# Field labels and teleports

`fix_field_labels.py` moves each field's `nameIndicator` (the field number
on the in-game map) and, where needed, its `teleportIndicator` to sensible
spots inside the field.

## Why

maps4fs puts every `fieldN` TransformGroup's origin on the first vertex of
its outline and leaves `nameIndicator` / `teleportIndicator` at local
`0 0 0`. So labels sit on a field corner, and when that vertex lies outside
the field's main body (or outside the playable area, as `field32`'s did —
651 m off the west edge) the label and teleport end up outside the field.
Base `mapUS` instead offsets `nameIndicator` to roughly the field centroid.

Moving the `Note` *inside* `nameIndicator` in GIANTS Editor does nothing in
game — Notes are editor-only. It's the `nameIndicator` node's own
translation that counts.

## What it does

- `nameIndicator` → the interior point farthest from any edge (pole of
  inaccessibility), which stays inside L-shaped fields and fields with
  holes (e.g. `field21`'s forest cutout).
- `teleportIndicator` → left alone if it's already on/inside the field;
  otherwise moved to the nearest point 3 m inside it.
- Any translated `Note` under `nameIndicator` → reset.

Edits only those attributes in `map/map.i3d`, in place, so the diff is one
line per moved node. Aborts if any node in the field chain is rotated or
scaled (offsets would be wrong) or if the edit count doesn't match.

## Usage

Close GIANTS Editor first, then:

```
python tools/fieldLabels/fix_field_labels.py          # dry run, prints the plan
python tools/fieldLabels/fix_field_labels.py --apply
```

Needs `shapely`. Safe to re-run; rerun after adding fields or regenerating
them with maps4fs.
