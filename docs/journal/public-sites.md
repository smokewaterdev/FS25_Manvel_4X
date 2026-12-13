---
title: Designing the public sites
parent: Dev journal
nav_order: 9
---

# Designing the public sites
{: .no_toc }

1. TOC
{:toc}

## One farm, and room for more

Manvel starts you with one established grain farm, but it's a sandbox: players build second yards, replacement yards, whole operations elsewhere. The public sites have to serve both kinds of player without making private infrastructure pointless. If the co-op sold everything and fixed everything, nobody would build a fuel tank, a shop or a seed shed. So each site does a few jobs well and leaves the rest to the farm.

| Site | Main job | Side job |
|---|---|---|
| Grain barge | Bulk grain export | Cheap bulk lime and dry fertilizer |
| Manvel Cooperative | Grain, grain storage and farm inputs | Fuel, propane, anhydrous, chemicals, seed, feed, bulk lime |
| Market and Stockyard | Specialty crops and products | Pallets and bales, buying and selling animals |
| Vehicle dealer | Buying and selling machinery | Repair, customizing, paint |

All four are invented businesses. The realism is in the choices around them, like a Case IH dealer because Case IH covers this part of the state, not in pretending they exist.

## Decisions along the way

- **The barge stays focused.** It sells grain and loads loose lime and fertilizer at a 20% discount, and nothing else. No seed, chemicals, fuel or workshop.
- **The co-op got the seed.** Seed was the clearest gap in the map's inputs. The co-op warehouse now sells big-bag pallets of seed, fertilizer, lime, silage additive, mineral feed and road salt. FS25's pallet shop can only offer one pallet type per product, so single bags went into the regular shop instead.
- **Diesel stayed at the co-op.** Reserving fuel for player-built tanks was on the table; the co-op kept its pump.
- **The Farmers Market lost its storage shed.** It used to have a multi-crop storage shed with augers, which made it look like another elevator. That's gone; the market is about pallets, bales and specialty crops.
- **No second workshop.** The dealer already owns repair and customizing.
- **A second lime silo, at the co-op** (since replaced, below). The barge's chute hangs low enough that spreaders with fold-up covers can't fit under it, and the west side of the map had no loose lime at all. The co-op got a base-game Lime Station next to its liquid tanks, at the same price as the barge, with nothing overhead. A real co-op's agronomy side is where bulk lime and fertilizer come from anyway.
- **The dealer got a name.** The base building still said "Axle's Tractor Center" in raised 3D letters, which no texture can change. Those are hidden now, and flat sign boards say Manvel Implement with the Case IH badge.
- **The Farmers Market got hives, not another trigger.** North Dakota leads the country in honey, so a row of hives along the tree line says where you are. They're scenery; a public hive would make honey nobody could collect.
- **Liquid lime left the co-op** in 0.8.1.0, along with the Liquid Lime mod, after it started colliding with the PF Configurator. The liquid fertilizer tank moved into its spot.
- **The co-op became a real elevator, and the last required mod went with it** (0.9.3). Grain Silo System only furnished the co-op's silo model, which isn't much of a reason to stop the map loading without it. The co-op is now the base game's mapUS grain elevator, run on GIANTS' own trigger set for that model, split by spot along the drive-through: a sell pit in the shed, storage at the hopper spout beside it, and inputs off the other two spouts. (Until 0.9.4 storage had the middle spout and feed the hopper spout. Swapping them put both grain jobs side by side at the shed end, by the grain bins, and all the farm inputs at the west end by the big fertilizer bin. GIANTS' trigger set has no nodes at those two bays, so the co-op now runs storage and inputs on a local copy of it with two node groups added.)
- **Storage at the elevator.** Real co-ops store grain for their members, so the co-op does too: 2,000,000 L per farm (about 56,800 bushels; it was the base game's 500,000 until 0.9.4), for anything bulk except forage and woodchips. It's the one co-op service that only appears in new careers; existing saves drop preplaced placeables they've never seen.
- **The lime silo moved under a spout.** The Lime Station building at the co-op is gone. Lime and fertilizer, and now bulk seed, load from the elevator's west spout, which sits high enough for spreaders with tall covers.
- **Feed, not livestock.** TMR and pig food load from the middle spout, because a co-op's feed side is believable. Buying and selling animals isn't: in the Valley that happens at sale barns and on contract, not at the elevator. The animal dealer went to the market instead (below).
- **Anhydrous got its own tank.** It started as a second trigger on the propane tanks; now it's a separate bulk tank beside propane, relabelled for NH3, in its own bollarded bay.
- **Two scales for a one-way yard.** Every truck weighs twice, loaded and empty. Trucks loop through the yard in one direction, so there's a scale on the way in and another on the way out.
- **The market became the Market and Stockyard** (0.9.4). Players asked for an animal dealer, and a sale barn fits beside a market better than at an elevator. The base game's dealer lots are huge (the one on Riverbend Springs would swallow a Manvel yard), so this one is built from base-game parts: a brandless cow barn and pig barn as scenery, solar panels removed, with the dealer on the cow barn's own trailer loading trigger. GIANTS sized that trigger for livestock trailers, so it fits a trailer without guesswork. The market's parking lot used to run across the cow barn's loading bays, with one car parked on the dealer's trigger; it moved to the gravel between the barns.
- **A tank yard you'd pass an inspection with.** The herbicide and liquid fertilizer tanks, plus a third tank for looks, stand inside a low concrete containment wall, with a curbed load pad in front where the sprayer or tender parks, draining to a sump. That's how real retailers keep a spill out of the ditch: tanks in a diked area, loading on a pad that drains to a sump. The co-op still sells only the two products; the third tank is scenery.

## Still on the list

Ideas, not promises:

- Barge terminal: a truck scale and probe, a proper one-way truck lane, waterfront detail.
- Co-op: a small office.
- Market and Stockyard: a packing shed with a loading dock, vendor stalls, sale-day pens by the barns.
- Dealer: display rows, a delivery apron, a wash bay, a small test plot.
