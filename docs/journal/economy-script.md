---
title: What map XML can't reach
parent: Dev journal
nav_order: 12
---

# What map XML can't reach
{: .no_toc }

1. TOC
{:toc}

## Two holes in the economy

Everything in [Yields and crop prices]({{ site.baseurl }}/journal/crop-prices/) and [Past the field]({{ site.baseurl }}/journal/past-the-field/) is plain map data: prices in `map/config/fillTypes.xml`, yields in the foliage files, both written by `tools/cropEconomy/build_crop_economy.py`. Two things wouldn't go that way.

**Animals.** Milk, eggs and wool were scaled with the field crops, but the animals themselves still cost base-game money. A cow's buy and sell prices aren't fill-type prices. They're curves by age on the animal system's subtypes, and the only map-side way to change them is to replace the whole animals file, every animal's definition with it. The base game's copy sits in an encrypted archive, so we couldn't even read the numbers we'd be replacing.

**DLC crops.** Highlands Fishing brings onions; Straw Harvest brings hay and straw pellets. A DLC's fill types load after the map's, and a later definition of an existing type updates it in place, so a price in Manvel's `fillTypes.xml` would be overwritten. Defining a DLC type in the map would also create it for players who don't own the DLC. And the DLC files are encrypted on disk, so their prices can't be read ahead of time either.

## Multiply what loaded

The answer was the map's second Lua script, `scripts/ManvelEconomy.lua` (the first sells grain from co-op storage). It doesn't set prices. It multiplies whatever the game loaded, by factors the economy tool writes to `map/config/manvelEconomy.xml`:

- every animal's buy and sell curve × 0.177, the factor their products already use;
- onions like potatoes (yield × 0.70, price × 0.91), since North Dakota doesn't grow onions commercially and potatoes are the nearest real root crop;
- salmon and trout × 0.177, like livestock; fish food like pig food; the pellets like hay and straw;
- outputs of DLC productions (fried onions, onion soup, onion salt, bagged onions) by the same cheapest-recipe rule as the base game's factories. The script reads those recipes through the game, which can open the encrypted files;
- any other crop a DLC or mod adds by the grain and oilseed average.

Timing is what makes it work. A mod's `loadMap` runs after every fill, fruit and animal type exists and before any placeable loads. In the log, the script's lines land at 23:40:05 and the first selling station at 23:40:34. So selling stations, factories and barns read the scaled prices exactly as they'd read prices from XML. Each mission load starts from freshly loaded data, so the multiplying never compounds. If a DLC isn't installed, its types don't exist and the script skips them.

## The first test missed the onions

The script logs every change, so the first load was easy to check. All 24 animal types scaled, and the log gave us the base prices we'd never been able to read: a grown Holstein tops out at $1,500 (now $265), an Angus sells for up to $3,500 (now $619), a horse $5,000 (now $884). Fish and pellets scaled too.

Onions didn't appear at all. Fried onions moved only through their non-onion ingredients, to 0.80 of their base price, and the other onion products didn't move.

The script decides what counts as DLC by position: fill types registered after the map's own are DLC or mod. It took that count just before the game loads mods' fill-type files. The log had the clue:

```
Loaded fruit type 'ONION' from 'data/foliage/onion/onion.xml'
Loaded 13 fill types from mod: pdlc_highlandsFishingPack
```

Thirteen, but the save's economy lists fifteen Highlands Fishing types. The other two, `ONION` and `ONION_DIRTY`, are defined inside the onion crop's own file, and they register when the crop loads, a moment before the DLC's fill-type file. By the time the script counted, onions already looked like part of the map.

The fix moved the count earlier, to right after the map's own fill types finish loading. Second load:

```
[ManvelEconomy] ONION yield 3.500 -> 2.436 l/m2 (x0.696, like POTATO)
[ManvelEconomy] ONION price 0.2500 -> 0.2271 $/l (x0.909, like POTATO)
[ManvelEconomy] FRIEDONION price 1.7200 -> 1.2625 $/l (x0.734, ...)
```

## What it leaves alone

Animal transport fees (a service, not a commodity), mineral feed, and anything from mods that ship their own productions; only DLC productions are read. Coffee from Beans & Alpacas would fall under "any other crop", untested, since we don't own that DLC.

The lesson: when a log reports a count, check it against another source. "13 fill types" sat in every log we'd read that week, and it only mattered once the save said fifteen.
