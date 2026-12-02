---
title: Building the crop calendar
parent: Dev journal
nav_order: 2
---

# Building the crop calendar
{: .no_toc }

1. TOC
{:toc}

## Timing only, not new crops

FS25 keeps each crop's growth schedule in its foliage XML: which months it can be planted, how many stages it grows through, when it's harvestable and when it dies. Manvel needed different timing for most crops and nothing else changed. Copying the whole crop package for that would have meant shipping about 1.4 GB of base-game textures.

So `tools/manvelCrops/build_manvel_crops.py` copies only the XML. For each of the 25 crops it takes the base game's foliage definition, points every texture, model and sound path back at the base game's own files, and rewrites the growth calendar. The map ships small XML files, and the crops look exactly like vanilla.

Each crop gets one of four rules:

- **Annual:** a planting window, a harvest window, then decay. Most field crops.
- **Planting window only**, with no forced decay: spinach, grass, poplar.
- **Disabled:** present but unplantable: cotton, sugarcane, both rices.
- **Cover crop:** oilseed radish's special case.

The same script rebuilds `map/config/fruitTypes.xml` to point at the local copies, and fails loudly if a game update adds a crop it has no rule for.

## Checking it against reality

Once it was built, we went back over the calendar against NDSU Extension and Red River Valley practice:

- Small grains and canola planted April–May and cut July–September: right.
- Corn in May, harvested October–November: right.
- Sugar beets April–May, harvested September–November: right, and it matches the real pre-pile-then-main-harvest pattern.
- Soybeans and potatoes: right.

One thing was wrong. Sunflowers had the same September–October harvest as soybeans. In North Dakota sunflowers are the last crop out, often combined in November. The window became September–November.

Two things were kept as deliberate simplifications. April planting is broadly open, even though real valley planting often slips into May on wet clay. And sorghum stays in as a player-only specialty, though it isn't a real Red River Valley crop.

## Who grows what

The NPC crop pool, which decides contracts and what neighbors plant, is limited to the nine crops that pay the bills here: wheat, barley, oats, canola, corn, sunflowers, soybeans, potatoes and sugar beets. Everything else is player-only. FS25's "pea" is a vegetable pea, not the dry field pea North Dakota rotates, so it's on the player-only list.

## Two traps we hit

**The script resets starting fields.** It also writes the opening crop and growth stage for every field. That's useful when setting up a release and destructive any other time. The sunflower fix was applied to that one crop by hand instead of rerunning the whole thing.

**Meadow wasn't a crop.** `map.xml` points `<fruitTypes>` at `fruitTypes.xml` with a `filename` attribute, and when that attribute is set the game ignores any inline fruit types. The meadow definition we'd copied from base `mapUS` sat inline and was never loaded, so painted meadow couldn't be plowed or mowed. Nothing errored; Precision Farming logged one warning about an invalid fruit type. The script now adds meadow to `fruitTypes.xml` itself. More traps like this on [GIANTS gotchas]({{ site.baseurl }}/modding/gotchas/).
