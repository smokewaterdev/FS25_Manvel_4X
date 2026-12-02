---
title: Row Crop System on a 4X map
parent: Dev journal
nav_order: 3
---

# Row Crop System on a 4X map
{: .no_toc }

1. TOC
{:toc}

## Why bother

Corn, soybeans, sugar beets and sunflowers are row crops, and in the base game they grow like paint sprayed on the field. ThundR's [TH] Row Crop System (RCS) plants them in actual rows with real spacing, and changes how sowing and harvest work in the engine to match. For a map whose whole point is that it farms like the Red River Valley, that was worth the effort.

## The conversion

We used ThundR's current official setup prefab (v1.1.0.7), not files lifted from another RCS map. The prefab and its built-in validator are the authority on what the map needs. The conversion:

- Installed the 4X configuration with the 31-state foliage set, and converted wheat, barley, corn, soybeans, sorghum, sunflowers, sugar beets and cotton, keeping Manvel's own calendar and contract flags on each.
- Grew the terrain detail layer from 11 channels to 13 (ground angle from 3 channels to 5).
- Resampled the fruit and ground density maps from 4096 to 16384 pixels square with nearest-neighbor scaling, so no value got blended into a different one.
- Added RCS's five 16K information layers for lime, plowing, rolling, spraying and stubble shredding.
- Wired up ThundR's PF Configurator so Precision Farming reads the full 2048 soil map, with tramlines off.

GIANTS Editor regenerated the 16K density files with no validator errors, and RCS and the Configurator both started cleanly in-game.

## What the resize broke

The 4096 PNG density sources turned out to be *older* than the compiled `.gdm` files GE actually uses. Edits made after the PNGs were last written (utility-pole cutouts in fields, painted meadow) only existed in the `.gdm`s, so scaling the PNGs up lost them.

The fix was to go back to backed-up pre-RCS `.gdm` files, decode them losslessly (checked with zero-pixel-difference round trips), and recover what was missing: 14,831 ground cells and about 3.4 million fruit and foliage cells. The old 11-channel ground data then had to be remapped into the new 13-channel layout before scaling to 16K, leaving later terrain texture painting alone.

The lesson is in the [gotchas]({{ site.baseurl }}/modding/gotchas/#density-maps): GE's PNG next to a density map is not necessarily what the game is reading.

## 4X caveats

RCS was designed around 1X maps. On a 4X map each density pixel covers more ground, so rows can look blockier, especially early in growth and from the air, and diagonal passes stair-step more than north–south ones. That's the trade for running RCS on a map this size.

## Optional since 0.8.2.0

RCS, Precision Farming and the PF Configurator were all hard dependencies for a while. Players on lower-end PCs asked for a way to run without them (issue #1), so we tested the map with all three off. FS25 skips the soil map, the Configurator settings and the row-crop data without complaint, and the map plays as a normal FS25 map. They're now recommended rather than required.

One earlier lesson from making them dependencies at all: RCS has no wiring in `map.xml`. It just has to be loaded. When it wasn't declared as a dependency, players without it got a map whose row-crop data silently did nothing.
