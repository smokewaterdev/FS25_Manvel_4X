---
title: The 15-minute load
parent: Dev journal
nav_order: 8
---

# The 15-minute load
{: .no_toc }

1. TOC
{:toc}

## The symptom

On an Apple M3 Pro with 18 GB of memory, Manvel took 10–15 minutes to load, sometimes more, and looked hung. On a Ryzen 9800X3D desktop with an RTX 5070 Ti it loaded normally. That made it look like a weak-machine problem, which sent us looking in the wrong place for a full day.

## What it wasn't

Every one of these was ruled out by direct measurement, so none of them needs re-testing without new evidence:

- **Trees.** The map has 31,353. With both forest groups removed, the load still took about 19 minutes. The base game's Riverbend Springs, with 13,174 trees, loaded on the same Mac, in the same session, in 42 seconds.
- **The traffic system, the background terrain mesh and its shader, procedural placement.** Each one disabled or reverted on its own, with no effect.
- **The Row Crop System.** It creates its five 16K layers in 14 ms on the Mac, faster than on the desktop.
- **Rolling back weeks of commits.** No effect. That was the strongest hint that the cause wasn't in the map content at all.
- **Lower graphics settings.** No effect.

## What the logs showed

One big stall per load, landing at a *different* point each time: 895 seconds between two tree files in one run, 703 seconds between two placeables in another, on identical content. A stall that moves around isn't caused by the file it happens next to. Something was running alongside the load.

Every stall began within 40 ms of one log line:

```
Warning: Missing terrain occluder cache
```

## The cause

GIANTS Editor writes three terrain cache files next to `map.i3d`: a LOD-type map, a normal map and an occluder set. Every base map ships them. Manvel's were excluded from git and the release zip, on the theory that the engine regenerates them. It does, on every load. For a 4096 terrain that's about 71 MB of derived data rebuilt from the heightmap. A fast desktop absorbed it in seconds. The Mac took a quarter of an hour.

Since 0.8.0.3 the caches are tracked (through Git LFS) and shipped. The workflow is simple: edit terrain in GE, save, commit the updated caches alongside `map.i3d`.

## The lesson

The base game map as a control, on the same machine, in the same process, separated "this machine is slow" from "this map is broken" in one run. A day of bisecting map content couldn't do that. If a load problem only shows up on some hardware, load a base map in the same session before touching your own content.
