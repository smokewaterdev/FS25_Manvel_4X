---
title: The soil map nobody saw
parent: Dev journal
nav_order: 13
---

# The soil map nobody saw
{: .no_toc }

1. TOC
{:toc}

## What happened

A new career, started to test the economy work, with Precision Farming on and nothing else from the recommended list. Soil samples bought on fields 32, 25 and 21 did nothing. The log was full of this, about thirty times a second:

```
Error in allocReg
Error: TiledBitmapOperationCompiler failed
```

Some 36,000 lines in a few minutes, and it didn't stop. The same errors had already shown up, about 1,500 lines' worth, the moment the career was created.

## The configurator wasn't optional after all

Since 0.8.2.0 the PF Configurator has been "recommended": run it with Precision Farming. The careers we'd been playing all had it. This one didn't, and the first log of the new save said why that mattered:

```
Warning (.../PrecisionFarming.xml): Found soil map with wrong size 'nil'.
    Soil map needs to be 1024 ...
```

Manvel is a 4X map. Its crop map is 16,384 pixels across, and its soil map is 2,048, built from USDA survey units ([Soil map and land prices]({{ site.baseurl }}/journal/soil-and-land/)). Precision Farming on its own caps the soil map at 1,024. Handed Manvel's, it refuses it and falls back to a stock soil map of its own. Our best reading of the `allocReg` flood is that the engine can't build the operations that combine a 1,024 soil map with a 16,384 crop map. Either way, buying samples applied nothing.

The configurator exists for exactly this. On a save that has it, the log reads:

```
TRSoilMap :: found 16384 sized fruit map, minimum soil map size is: 2048
TRPFConfigurator :: bypassing soil map hard limit of 1024 x 1024
```

So on Manvel, "Precision Farming without the configurator" isn't a lighter setup. The soil map the whole PF side of the map is built on never loads, and soil sampling is broken.

## Adding it later wasn't enough

The obvious fix: tick the configurator and reload. The errors stopped, but the log showed a new problem:

```
reloading 2048 x 2048 SoilMap from location: .../soilMaps/generic.png
```

The save already held a 1,024 soil map from its first load. The configurator saw the wrong size, threw it out, and fell back, but to its own generic soil map, not Manvel's. Its code tries the map's soil map first in that fallback. Here it went straight to `generic`, which suggests it hadn't picked up Manvel's soil settings at that point. We didn't dig further. The game ran fine, sampling worked, and every field had the wrong dirt.

We briefly blamed Manvel's `map.xml`, which names the configurator's fallback as `<soilMap id="mapUS">` where the configurator's own example uses a `mapId` attribute. Reading the configurator's script cleared that: it accepts both.

## The fix for a save

With no soil map in the save at all, Precision Farming reads the map's own, the same as on a new career. So: quit to desktop, move `precisionFarming_soilMap.grle` out of the savegame folder, load with both mods on. The log then read

```
Load soil map '.../FS25_Manvel_4X/map/data/soilMap.png'
```

and one save wrote Manvel's soils back into the career. The other Precision Farming files stay. pH and nitrogen on fields PF had already set up keep the starting values they got from the generic soil; sampling and liming correct them as you play.

## What changed

The mod description, README and Install page now say Precision Farming needs the configurator on Manvel, ticked before a career's first load, and the Install page's troubleshooting covers both symptoms and the save fix. Row Crop System is still genuinely optional.

The lesson is the one from [the biogas plant]({{ site.baseurl }}/journal/biogas/), from a different direction: a clean in-game experience isn't proof. The game played normally on the generic soil, and only the log said otherwise.
