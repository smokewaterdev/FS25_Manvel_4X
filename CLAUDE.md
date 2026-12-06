# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repository is

A Farming Simulator 25 map mod (Manvel, ND — Row Crop System). `modDesc.xml`
is the entry point GIANTS reads. Most of the "code" here is data GIANTS
Editor (GE) authored — XML configs and `.i3d` scene files — not hand-written
logic. There is no application to run and no automated test suite; the only
way to validate a change is to open the relevant `.i3d` in GIANTS Editor (or
load the map in-game) and check the log/behavior directly.

The mod has no required mods since 0.9.3 (no `<dependencies>` block in
`modDesc.xml`). US Mailboxes was dropped in 0.8.2.1 for a base-game
letterbox; Liquidstorage in 0.9.3 (the co-op's herbicide tank is now the
base-game Meridian tank its model was built on); Grain Silo System in 0.9.3
(the co-op is now the mapUS grain elevator on GIANTS' own trigger set). Precision Farming, ThundR's [TR] Precision
Farming Configurator and [TH] Row Crop System are optional since 0.8.2.0 (the
last two are Patreon-only, not ModHub). Don't preplace anything that would
add a dependency back.

## Building a release

```
python tools/build_release.py           # writes releases/FS25_Manvel_4X.zip
python tools/build_release.py --version # + a version-tagged copy
python tools/build_release.py --list-only  # dry run, just prints what's included
```

Pure stdlib, run with any Python 3. `releases/` is gitignored — never commit
its output. Full release checklist (version bump, tag, GitHub Release,
push) is in `BUILD.md`. Update `CHANGELOG.md`'s `[Unreleased]` section as
changes are made, not batched right before a release — see the file's own
header for the Added/Changed/Fixed convention and why save-compatibility
gets called out explicitly for every entry (map mods can break existing
saves in ways typical software changes don't).

`modDesc.xml`'s `<version>` uses GIANTS' own 4-part `major.minor.patch.build`
scheme, not semver — `CHANGELOG.md` explains what each part means for this
project.

## Repository layout

- `map/` — the actual playable map: `map.i3d` (scene graph), `map.xml`
  (top-level config pointing at everything below), `config/*.xml`
  (placeables, farmlands, fields, fruitTypes, vehicles, storeItems,
  trafficSystem, etc.), `data/` (heightmap, density maps, terrain weight
  textures), `foliage/` (per-crop growth-stage textures).
- `assets/` — standalone `.i3d` props referenced by `map.i3d`
  (background terrain drape, farm buildings, dealership, co-op, lime
  station).
- `vehicles/` — custom vehicle XML variants (currently one: a no-till
  Great Plains seeder).
- `tools/` — one subfolder per data-generation pipeline (soil map, farmland
  pricing, PDA/overview image, background forest fill, traffic network,
  crop calendar). Each has its own README with the exact regenerate
  command and an explanation of what's cached vs. what's authoritative
  source. These scripts write into `map/` or `assets/`; they are not run
  automatically and nothing here ships in the release zip.

## i3d / GIANTS Editor conventions

- `.i3d` files can store geometry two ways: `<Shapes externalShapesFile="...">`
  pointing at a companion binary `.shapes` file (GE's normal save format), or
  inline `<IndexedTriangleSet>` XML directly in the `.i3d` (schema at
  `Farming Simulator 2025/shared/xml/schema/i3d-1.6.xsd`). GE silently
  converts inline geometry back to the compact external-binary form on its
  next save — useful when a shape needs to be written by a script instead
  of through GE's own import (GE's importer only accepts `.i3d`/`.fbx`, not
  `.obj`).
- **Static shape physics-mesh cooking has a hard ceiling around 65,536
  vertices** (16-bit index limit) — this applies regardless of
  `collision="false"`, since GE cooks static shapes' geometry either way.
  Exceeding it fails the whole shape with
  `Error: Physics Mesh Cooking failed, due to too many polygons in '<name>'.`
  If a mesh needs decimating to get under this, **recompute any UV that's a
  known function of vertex position analytically from the decimated
  vertex** rather than carrying it through a simplification library's
  collapse history — collapse-history UV carry-through is fine for smooth
  blend masks but visibly warps a photo-realistic texture.
- **`visibility="false"` on a node is a real, persisted, in-game-effective
  attribute** (set via the Attributes > Transform tab's "Visibility"
  control in GE). The scenegraph "eye" icon toggle is editor-preview-only
  and does **not** save to the i3d file — don't confuse the two.
- **A "preplaced placeable" is different from a plain scene-graph
  reference.** A real, functional placeable (income generation,
  specializations, shows up as owned/purchasable) needs an entry in
  `map/config/placeables.xml` (`<placeable isPreplaced="true"
  uniqueId="..." xmlFilename="..."/>`) *and* a matching `map.i3d` node:
  a `<TransformGroup name="preplaced_<name>" lockedgroup="true">` wrapping
  the reference, carrying `userAttributes` with `uniqueId`/`xmlFilename`
  that match the placeables.xml entry exactly. A `<ReferenceNode>` dropped
  into the scene without that wrapper and without a placeables.xml entry is
  purely decorative — no specializations, no income, nothing to configure.

- **Existing saves delete preplaced placeables they don't know.** A new
  preplaced uniqueId only appears in new careers; old saves log
  `No entry defined for map preplaced placeable ... Deleting preplaced
  placeable!` and then store it as `isDeleted="true"`. To change something
  existing saves already have, keep its uniqueId and change the
  `xmlFilename`, reference and position (tested: the map's position wins).
- **`<File>` paths in `map.i3d` to mod files are relative to `map/`**:
  `../assets/...`, not `assets/...`.
- **The co-op elevator** is three placeables on GIANTS'
  `grainElevatorTriggers.i3d`, each deleting the nodes it doesn't use: sell
  pit (`manvelCoop.xml`), inputs at two spouts (`elevatorInputsBuyPoint.xml`),
  storage (`elevatorStorage.xml`, shifted 6.7 m along the lane). The
  comment block at the top of each XML has the spot map.

## Map config traps (all fail silently or crash without a useful message)

- **`<fruitTypes filename="...">` in `map.xml` makes the game ignore any
  inline `<fruitType>` children.** Base `mapUS` adds meadow inline with no
  `filename` attribute; copying that pattern here meant `MEADOW` was never
  registered, so painted meadow couldn't be plowed or mowed (no error —
  only a Precision Farming `Invalid fruit type 'meadow'` warning). Every
  fruit type, meadow included, must be listed in `map/config/fruitTypes.xml`
  itself; `tools/manvelCrops/build_manvel_crops.py` re-adds meadow and the
  `MOWER` category entry when it regenerates that file. Confirm in the
  game log: `Loaded fruit type 'MEADOW'`.
- **Height-type (tippable material) limit is set by two things that must
  match:** `map.xml` `<densityMapHeightTypes firstChannel="0"
  numChannels="7"/>` and `map.i3d`'s `terrainDetailHeight` DetailLayer
  (`numDensityMapChannels="14" compressionChannels="7"
  combinedValuesChannels="0 7 0" heightFirstChannel="7"
  heightNumChannels="7"`). 7 channels = 127 types; the default 6 = 63 fills
  up with a normal mod list and Straw Harvest then closes the save.
- **Changing any density map's channel count in `map.i3d` crashes GIANTS
  Editor on open if the old `.gdm` is still there.** Move the `.gdm` aside
  so GE rebuilds from the companion `.png`, then save. Verify a `.gdm`'s
  layout from its header: byte 11 is the channel count
  (`xxd -l 16 file.gdm`), followed by the compression split.
- **Liquid Lime was removed on purpose (0.8.1.0).** Liquid Lime 1.3+ does
  its own Precision Farming lime mapping that collides with the [TR] PF
  Configurator's (both swap `FillType.LIME` in the same sprayer update →
  `invalid argument "constantKey" (LIME)` floods the log and solid lime
  disappears). The configurator registers `LIQUIDLIME` from the spray
  type's `type="LIME"` on its own, so no map-side setting avoids it. Don't
  re-add it as a dependency.

## Traffic system (`map/config/trafficSystem.xml`, generated by `tools/traffic/`)

Four FS25 rules that all fail **completely silently** — a clean log does not
mean correct setup:

1. Splines must form closed loops. A lane that just stops logs
   `Error: Traffic system road spline '<name>' dead-end found at <x> <z>`
   and gets silently dropped — roads that run off the playable area need
   U-turn connectors joining the arriving lane back to the departing one.
2. Connectors may only meet lanes at endpoints. A turn connector attaching
   part-way along a lane counts as a dead end; the lane has to be actually
   cut into stub + body pieces at the branch point, not overlapped.
3. `parkedCars` must be the **last** child of its registered group. First or
   mid-list, nothing spawns and nothing logs it.
4. `probabilityParked` is eligibility (0 or 1 only), **not** a relative
   weight, even though the neighboring `probability` field is a weight.

Also: the registered group's name doesn't matter (base `mapUS` calls it
`trafficSplines`, not `trafficSystem`) — what matters is the
`onCreate=TrafficSystem.onCreate` UserAttribute, and exactly one node may
carry it. In-game position readouts run 0..4096 while the i3d world space
runs -2048..+2048 — subtract 2048 from both X and Z when converting
on-screen coordinates. XML comments in `trafficSystem.xml` must not contain
`--`, or the file becomes unparseable and the error points at the comment,
not at the vehicles.

## Git / release packaging

`.gitattributes` routes `*.dds *.png *.grle *.gdm *.shapes *.cache` through
Git LFS. `map/map.i3d` is **deliberately excluded** from LFS — kept as plain
diffable text specifically so node/UserAttribute regressions show up in
`git diff` (currently ~5.9MB).

**The three `map/map.i3d.terrain.*.cache` files are tracked and shipped.**
GIANTS ships them with every base map. They used to be gitignored and
stripped from the release zip on the theory that the engine regenerates
them on load — it does, but for this 4096 terrain that means rebuilding
~71MB of derived data (full-res normal map, LOD-type map, occluders) from
the heightmap on every load, which took 10–15 minutes on an Apple M3 Pro
and is the cause of "map takes forever to load" reports. A missing cache is
announced by `Warning: Missing terrain occluder cache ...` in the log; a
stall beginning within milliseconds of that line is this. GE rewrites all
three on save whenever the terrain changes, so the workflow is simply:
edit terrain in GE → save → commit the updated caches alongside `map.i3d`.
If `dem.png` is ever regenerated by a script instead, open and resave in GE
before committing or the caches will be stale.
Release zips are distributed as GitHub Release assets (see `BUILD.md`), not
committed to the repo — don't add anything under `releases/` to git.

All work for the next version goes on one `release/<version>` branch with a
single PR into `main` (see `BUILD.md` step 0) — don't open a PR per fix.
