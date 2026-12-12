---
title: The tools folder
parent: Modding notes
nav_order: 2
---

# The tools folder

Everything in Manvel that came from data is rebuilt by a script in [`tools/`](https://github.com/smokewaterdev/FS25_Manvel_4X/tree/main/tools). They're plain Python 3 (mostly Pillow, numpy and shapely), they write into `map/` or `assets/`, and nothing in `tools/` ships in the release zip. Each folder's README has the exact command and explains what's cached and what's the real source.

They're written for Manvel, with its paths and coordinates baked in, but most of the ideas carry over to any maps4fs-based map.

| Folder | Builds | From |
|---|---|---|
| [`soilMap`](https://github.com/smokewaterdev/FS25_Manvel_4X/tree/main/tools/soilMap) | PF soil map (`map/data/soilMap.png`) | USDA SSURGO polygons and attributes |
| [`farmlandPricing`](https://github.com/smokewaterdev/FS25_Manvel_4X/tree/main/tools/farmlandPricing) | Per-parcel prices in `farmlands.xml` | The PF soil map (`soilMap.png`), plus real county land sales |
| [`farmlandParcels`](https://github.com/smokewaterdev/FS25_Manvel_4X/tree/main/tools/farmlandParcels) | Farmland layer (`infoLayer_farmlands.png`) | Hand-drawn JOSM parcels (`manvel_parcels.osm`) |
| [`manvelCrops`](https://github.com/smokewaterdev/FS25_Manvel_4X/tree/main/tools/manvelCrops) | Crop calendars in `map/foliage/`, `fruitTypes.xml`, starting field states | Base-game foliage XML |
| [`cropEconomy`](https://github.com/smokewaterdev/FS25_Manvel_4X/tree/main/tools/cropEconomy) | Field-crop yields (`map/foliage/`), forage and mower conversions (`fruitTypes.xml`), crop prices, seasonal curves and input prices (`fillTypes.xml`) | NASS Grand Forks County yields, NDSU North Valley budget prices and costs, American Crystal beet payments, Precision Farming's nitrogen figures, the base game's own values |
| [`fieldLabels`](https://github.com/smokewaterdev/FS25_Manvel_4X/tree/main/tools/fieldLabels) | Field number and teleport positions in `map.i3d` | Field outlines in `map.i3d` |
| [`fieldEdges`](https://github.com/smokewaterdev/FS25_Manvel_4X/tree/main/tools/fieldEdges) | Grass texture and meadow up to the field edges, meadow on bare grass (`densityMap_fruits.gdm`, terrain weights); a closed spline on every field edge, for import into GE | Field outlines in `map.i3d`, the existing `.gdm` files |
| [`traffic`](https://github.com/smokewaterdev/FS25_Manvel_4X/tree/main/tools/traffic) | Traffic network and parked cars, for import into GE | Road spline centerlines exported from GE |
| [`pda`](https://github.com/smokewaterdev/FS25_Manvel_4X/tree/main/tools/pda) | The overview map (`overview.dds`) | Live terrain textures, heightmap, field outlines, OSM |
| [`backgroundForest`](https://github.com/smokewaterdev/FS25_Manvel_4X/tree/main/tools/backgroundForest) | Extra trees outside the playable area, background terrain blend mask | OSM forest polygons |
| [`docsImages`](https://github.com/smokewaterdev/FS25_Manvel_4X/tree/main/tools/docsImages) | The website's soil-zone field map (`docs/assets/images/yield-zones.jpg`) | `overview.dds`, `soilMap.png`, field labels in `map.i3d`, the farmland layer |
| [`geScripts`](https://github.com/smokewaterdev/FS25_Manvel_4X/tree/main/tools/geScripts) | Lua scripts for GE's Scripts menu: fix a field's edge in one pass (its own soil inside, grass and meadow outside), paint or clean along road splines, flatten roads, snap splines to terrain, check traffic splines for dead ends | Splines in the open map |
| `build_release.py` | The release zip | The repo, minus dev files |

## Read before you rerun

- **Run `cropEconomy` after `manvelCrops`.** `manvelCrops` regenerates the crop files and `fruitTypes.xml` from the base game, which puts base-game yields and conversions back.
- **`manvelCrops` resets the starting fields.** Besides crop calendars, it writes every field's opening crop and growth stage. Rerunning it to tweak one crop wipes any field states you've set since.
- **Rerun `farmlandPricing` after `soilMap`.** Prices come from `soilMap.png`, so a new or hand-painted soil map means new prices. Until 0.9.4.0 the pricing script read the soil survey over the wrong extent and priced most parcels on the wrong ground; it now reads the soil map PF uses.
- **Close GIANTS Editor** before running anything that edits `map.i3d` (`fieldLabels`, and any splice from `backgroundForest`). GE overwrites external edits on its next save.
- **Compiled layers need a GE resave.** `farmlandParcels` and `soilMap` write PNGs. The game reads the compiled `.grle`, which GE only rebuilds when it's missing. Delete it, open the map in GE, save.
- **`fieldEdges` edits the `.gdm` files directly** with its own codec (`gdm.py`), so there's no delete-and-resave dance. It does change terrain weights, though, so open the map in GE and save afterwards to rebuild the terrain caches, then commit them.
- **The traffic and forest scripts produce something to import**, not a finished map edit. Their READMEs cover the GE steps.
- **The GE scripts run inside GE, on the open map.** Copy them into GE's own scripts folder. Density-map and texture edits made by script have no undo: save or commit first, and use each script's dry run.

Releasing is its own checklist: [`BUILD.md`](https://github.com/smokewaterdev/FS25_Manvel_4X/blob/main/BUILD.md).
