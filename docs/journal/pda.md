---
title: The in-game map
parent: Dev journal
nav_order: 6
---

# The in-game map
{: .no_toc }

1. TOC
{:toc}

![Manvel's overview map]({{ site.baseurl }}/assets/images/overview.jpg)

The overview map you see on the PDA and the map screen is `map/overview.dds`, rendered by `tools/pda/build_pda_v2.py` from the map's own data.

## Draw from the map, not from the source

The first version drew everything from OpenStreetMap, which is where the map came from. That drifted: anywhere the finished game map differs from OSM (a road nudged in GE, a field reshaped), the overview lied. The current pipeline reads each layer from the live map wherever it can:

| Layer | Source |
|---|---|
| Water | The river channel carved into the heightmap |
| Forest | The terrain's forest ground textures |
| Fields | Field outlines from `map.i3d` |
| Roads | The terrain's gravel texture, which every road on the map is painted with |
| Context outside the playable area | OpenStreetMap |

The road mask replaced both the OSM road trace and the spline drawing with one source that can't drift out of line with what's painted on the ground.

## The "twice as big" bug

The first in-game render had every feature at exactly double size. Decoding the stock `overview.dds` showed why: the texture doesn't cover the 4096 m playable square. It covers the full 8192 m export box at 2 m per pixel, with the playable area inset in the middle half. The renderer now draws the whole context canvas first, then composites the playable area into the center at the same scale.

The final DDS has to match the stock file's format: DXT1, 4096 × 4096, 13 mip levels.
