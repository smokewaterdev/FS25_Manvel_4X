---
title: The biogas plant that wouldn't sell
parent: Dev journal
nav_order: 7
---

# The biogas plant that wouldn't sell
{: .no_toc }

1. TOC
{:toc}

## What we wanted

A biogas plant in the northeast corner (farmland 52), built from four base-game PlanET pieces: the 250 kW plant, a bunker silo, a machine hall and a manure tank. It needed to:

1. accept silage and manure for cash before the player owns it,
2. be buyable, and
3. once owned, take inputs for free and pay out electricity and methane on its own (FS25 never lets you sell to your own production point).

The manure tank worked right away. The plant itself refused deliveries and showed up as already owned, though nobody owned it.

## Four wrong answers

We tried, in order:

- **All four pieces plain and unowned.** The tank sold; the plant didn't.
- **Forcing "bought with farmland"** on every piece. That blocked selling before purchase entirely.
- **Mixing the flags and hiding farmland 52** from the purchase screen. That broke the tank too.
- **A theory that grouping the four pieces under one parent node broke the plant's trigger links.** A forum thread described exactly that failure on another map. But the co-op's buy points sit under a shared parent the same way and work fine, so that wasn't it.

The real clue was in the save file. The plant's entry had `farmId="15"`, and the save only had farm 1. A phantom owner. The first guess was save corruption. A brand-new save reproduced it immediately, so it was coming from the map. A map-level override forcing `farmId="0"` also failed: in the next fresh save the plant came back as farm 15, with a "cost to claim" that grew the longer the game ran. The engine was recomputing the state and ignoring the override.

## What it actually was

Reading the base game's own `bga250kw.xml` settled it. Its `<base>` section declares `<boughtWithFarmland>true</boughtWithFarmland>`. A production point flagged that way, sitting on land nobody owns, goes into an "unclaimed, producing for nobody" state, and that state is what showed up as farm 15 with costs piling up. The per-placement override attribute changes what happens when the land is bought. It doesn't switch that state machine off.

The counterexample was sitting on `mapUS`: production points there can be sold to and bought just fine. They're the sawmill and the cement factory, and their XML has no `boughtWithFarmland` element at all.

## The fix

A local copy of the plant's XML, identical to the base game's except for that one deleted line, still pointing at the base game's model and textures. The map's placement and store entry point at the copy. Farmland 52 is ordinary purchasable land, and the plant is bought on its own, the way the sawmill is on `mapUS`. Confirmed working in-game.

The general lesson: when a vanilla asset misbehaves in your map, read the asset's own XML before writing overrides around it. Four rounds of flag-flipping were each solving a problem we didn't have.

## Later: the yard comes with the land

In 0.9.4 the site got the treatment mapUS gives its own biogas plant. The bunker silo, the machine hall and the manure tank are bought with farmland 52, which is the flag that broke selling back when it was on the plant too. On just the companions it's harmless: the plant stays standalone and still takes deliveries before anyone owns it. The site office (a trailer house), the floodlights and the garbage bins went from scenery to real placeables, so a new owner can sell them.

That made the land price wrong. FS25 prices a farmland by its area alone, so 2.1 ha with half a million dollars of buildings on it cost $34,000, and buying it then selling the hall would have been free money. The parcel is now priced at roughly what's on it, about $635,000, and the pricing tool adds building value on top of the soil price so a rerun doesn't undo it.
