---
title: Install
parent: Playing Manvel
nav_order: 1
---

# Install
{: .no_toc }

1. TOC
{:toc}

## Get the zip

Download **`FS25_Manvel_4X.zip`** from the [latest release](https://github.com/smokewaterdev/FS25_Manvel_4X/releases/latest) and drop it into your mods folder exactly as downloaded:

```
Documents/My Games/FarmingSimulator2025/mods
```

Don't unzip it, and don't clone the repo. The repo is the back shed, with the editing tools and source data still lying around; the release zip is the map.

{: .important }
The file has to be named exactly `FS25_Manvel_4X.zip`. FS25 rejects mod zips with dots or dashes in the name, and your saves remember the mod by that name. Downloads of 0.8.1.0 and earlier were named like `FS25_Manvel_4X_0.8.0.3.zip`. If you have one of those, rename it.

## Required mods

None. Since 0.9.3 Manvel loads with nothing but the base game.

## Recommended mods

Manvel is built for Precision Farming and the Row Crop System, and that's how we play it. Since 0.8.2.0 they're optional, because they're extra scripts running every frame and not every PC wants that. Without them the map plays like a regular FS25 map: same fields, crops and prices.

| Mod | What it adds on Manvel | Where |
|---|---|---|
| Precision Farming (GIANTS) | Reads Manvel's soil map. Soil sampling, pH and nitrogen, yield maps. | [ModHub](https://www.farming-simulator.com/mod.php?mod_id=318936&title=fs2025) |
| [TR] Precision Farming Configurator (ThundR) | Lets PF use the map's full-size soil map and turns off tramlines. **Needed whenever you run PF.** | ThundR's [FS25 Downloads collection](https://www.patreon.com/collection/1845723?view=condensed) on Patreon (free account) |
| [TH] Row Crop System (ThundR) | Row crops plant and grow in actual rows. | Same collection |

{: .warning }
All three are only read when the game starts. If you add them while FS25 is running, exit to desktop and relaunch before loading your save.

{: .important }
Precision Farming needs the PF Configurator on Manvel. Manvel is a 4X map, and its crop map is too large for Precision Farming's own 1024 × 1024 soil map. Without the configurator, PF rejects Manvel's soil map, uses a generic one, and soil sampling fails. Tick both before a new career's first load: a career started without the configurator keeps the generic soil even after you add it.

### AutoDrive

Not required, but Manvel ships a starter AutoDrive network: routes from the home farm to the starting fields and most of the others, the empty farmyards, the co-op, the Market and Stockyard, the barge, the biogas plant and the dealership. When you start a new save, AutoDrive asks whether to generate a network. **Say no** and ours loads. Say yes and AutoDrive builds its own from the road splines, shortcuts across half the county included.

## Troubleshooting

**"Requires FS25_0_TRPFConfigurator.zip" (or `THPFConfigurator`) even though I downloaded it.**
ThundR renamed the mod in v1.2.0.5 (August 2026), from `THPFConfigurator` to `[TR] Precision Farming Configurator`. The file is now `FS25_0_TRPFConfigurator.zip`. Delete any old copy and make sure the current one has exactly that name. Manvel no longer requires it at all, so if you don't run Precision Farming you can remove it.

**Buying soil samples does nothing, and the log fills with `Error in allocReg`.**
Precision Farming is running without the PF Configurator. Add the configurator, exit to desktop and relaunch. If the career was started without it, its soil map is a generic one, not Manvel's: start a new career with both mods on, or see the next item.

**My career was started without the PF Configurator.**
After you add the configurator, the career loads the configurator's generic soil map in place of the one it saved, still not Manvel's. To switch it to Manvel's soils: quit to desktop, move `precisionFarming_soilMap.grle` out of the savegame folder (keep a copy), load the save with both mods on and save once. With no soil map in the save, Precision Farming reads Manvel's. pH and nitrogen on fields it had already set up keep their old starting values; soil sampling and liming correct them as you play.

**Liquid Lime spams `constantKey (LIME)` errors and solid lime disappears.**
Liquid Lime 1.3 and later does its own Precision Farming lime handling, and it collides with the PF Configurator's. Manvel dropped Liquid Lime in 0.8.1.0 for that reason. You can still run it, but you'll get the conflict until the two authors sort it out. Solid lime is sold loose at the co-op's lime silo and the barge terminal's lime station, and on pallets at the co-op.

**The first load takes forever.**
On 0.8.0.3 and later it shouldn't. Earlier releases left out the terrain caches, so every load rebuilt about 71 MB of terrain data, which took 10–15 minutes on some machines. If you see `Missing terrain occluder cache` in your log, you're on an old zip or the caches got stripped; re-download the release. The full story is in [The 15-minute load]({{ site.baseurl }}/journal/load-times/).

**Straw Harvest closes my save.**
Fixed in 0.8.1.0. The map now has room for 127 tippable materials instead of FS25's default 63, so big mod lists with extra pellets and dried crops fit.

**Something else.**
Open an [issue on GitHub](https://github.com/smokewaterdev/FS25_Manvel_4X/issues) and attach your `log.txt` from `Documents/My Games/FarmingSimulator2025/`.
