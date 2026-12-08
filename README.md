# Manvel, ND — a Red River Valley farm map for Farming Simulator 25

Flat as a pancake, black dirt for days, and just enough sugar beet dust in the air to make your eyes water. Welcome to Manvel — named for, and modeled on the real farmland just northeast of, the actual town of Manvel, ND, up in Grand Forks County.

We built Manvel because we wanted a map that *feels* like the Upper Midwest instead of just looking like it: real soil under your tires, a crop rotation a Grand Forks County FSA office wouldn't laugh you out of the room for, and land prices we actually checked against county auction results instead of guessing. It's still a video game — your combine won't get stuck in gumbo mud at 2am like the real thing — but we sweated the details that make a place feel lived-in.

## Where in the world is Manvel?

This isn't a made-up place dressed in a fake name — Manvel, ND is a real town, and this map picks up right on its doorstep, just to the northeast (close enough that a local would recognize the neighborhood). That puts us in the Red River Valley of the North, on old glacial Lake Agassiz lakebed — dead flat, and absurdly good for growing things. If you want to go look up the exact spot, the map's centered on 48.09429, -97.111094. The playable farm covers roughly 6.5 square miles of fields, shelterbelts, gravel section roads, and the kind of small-town infrastructure that makes a farming community run.

## What you'll be growing

The crop lineup is straight off a real Red River Valley rotation: wheat, barley, oats, canola, corn, sunflowers, soybeans, potatoes, and sugar beets — the crops that actually pay the bills out here. Sorghum and a few specialty vegetables are in the game too, for players who want to get creative, but they won't show up on your contract board; around here, that's a hobby crop, not a cash crop.

## Realism, but make it fun

We didn't just eyeball this stuff:

- **The dirt is real dirt.** The Precision Farming soil map is built from actual USDA soil survey data for this exact area — the wet, poorly-drained silty clay bottomland behaves differently than the well-drained silt loam up on the levees, because that's how it actually works here. If your yield map looks patchy in the low spots, that's not a bug, that's the Red River Valley.
- **Land isn't priced by vibes.** We pulled real 2026 land sale numbers from Grand Forks County auctions and built farmland pricing around them, field by field, based on each parcel's actual soil quality — so the good ground costs more than the marginal ground, same as it would if you were bidding at a real auction. Fair warning: this means land is a lot cheaper here than in a lot of Farming Simulator maps. That's on purpose, not a bug.
- **The trees belong here.** Every tree species on the map stands in for something that actually grows in this part of North Dakota/Minnesota — American elm, boxelder, bur oak, cottonwood, green ash, basswood. No palm trees hiding in a shelterbelt.
- **Row crops run like row crops.** Manvel is built on the Row Crop System, so planting, spacing, and precision seeding behave like a real row-crop operation instead of a generic "spray green paint on the field" simulator.
- **The dealership matches the neighborhood.** There's no real dealership on this corner — we made it up — but we gave it a Case IH badge because that's who's actually covering this part of the state. We're slowly filling out the equipment lineup with a mix of brands that would genuinely show up in a Dakota farm yard — American iron for the day-to-day work, with a few honest European imports where the real market actually uses them (looking at you, no-till drills).
- **The biogas plant is honest about where the manure comes from.** There's no real digester sitting out on this corner of the county — we invented the site — but it's wearing a genuine PlanET badge (a real German biogas manufacturer) and it's plumbed to run on hog manure and silage, not some made-up fuel. That tracks with the real county: Grand Forks County runs real hog numbers through a handful of big confinement barns, and Grand Forks itself already has a working biorefinery turning ag byproducts into fuel. We just figured a corner of your own farm should get in on it too — feed it silage or manure, and it'll hand you back electricity, methane, and digestate to spread on your fields.
- **Some homesteads are real, some are blank canvas.** We pulled actual existing homestead locations from the real land and set several of Manvel's farmyards down exactly where a real one has stood for generations. The rest of the homestead sites were left deliberately open — no buildings, no backstory, just a foundation waiting for you to decide what your operation looks like.

## Getting started

You'll start with a modest home quarter and a starter fleet — nothing extravagant, just enough to get seed in the ground and start building equity, the way most real operations actually start. The Manvel Cooperative buys and stores grain at its elevator in town and the Farmers Market will take your specialty crops off your hands — neither one is a real business, we built them from scratch to give the map a proper small-town economy to sell into. Same story with the grain barge down at the river: nobody's shipping wheat by barge out of this stretch of the Red River in real life, we just thought it was a fun way to give your harvest logistics a little extra flair.

## Working the ground

- **Merge fields the way you would in real life.** The grass strips between neighbouring fields belong to the farmland on either side, so once you own both parcels, hook up a plow, turn on "Allow create field", and plow the strip under. Gravel roads and ditches stay public — you'll have to farm around those, same as everybody else.
- **Lime comes in bulk or by the bag.** Loose solid lime and fertilizer load straight into your spreader from the co-op elevator's spout or the lime station down by the barge terminal; the co-op's seed & input warehouse sells them on pallets. Bulk seed, TMR and pig food come off the elevator's spouts too, and liquid fertilizer, herbicide, anhydrous ammonia, diesel and propane are all at the co-op.
- **Room for your mod list.** The map has space for 127 kinds of material you can dump on the ground (the FS25 default is 63), so packs like Straw Harvest that add their own pellets and dried crops have somewhere to go.
- **AutoDrive comes with a starter network.** We laid out routes from the home farm and your starting fields to everywhere you'll sell or shop — the co-op, the Farmers Market, the barge, and the dealership. It's not the whole map, just the trips you'll make your first season. When you start a new save, AutoDrive asks if you want it to generate a network: say no, and ours loads in. Say yes and AutoDrive builds its own from the map's roads instead, shortcuts across half the county included. From there, add your own routes like you would on any map.

## Getting it onto your farm

Grab the zip from the [Releases page](https://github.com/smokewaterdev/FS25_Manvel_4X/releases) — don't clone the repo, that's the messy back-shed version with all the tools and false starts still lying around. Drop the zip straight into your `mods` folder (`Documents/My Games/FarmingSimulator2025/mods`) exactly as downloaded, no unzipping — FS25 wants it zipped up, same as every other mod on your shelf. The zip has to be named exactly `FS25_Manvel_4X.zip`; downloads of 0.8.1.0 and earlier carried the version in the name (`FS25_Manvel_4X_0.8.0.3.zip`), so if you have one of those, rename it first.

## You'll also need

Nothing. Since 0.9.3 Manvel has no required mods.

## Recommended, not required

Manvel is built for Precision Farming and the Row Crop System, and that's the way we play it. But they're extra scripts running every frame, and not every rig wants that, so since 0.8.2.0 they're optional. Leave them off and the map plays like a regular FS25 map: same fields, same crops, same prices.

- [Precision Farming](https://www.farming-simulator.com/mod.php?mod_id=318936&title=fs2025) (ModHub, free, by GIANTS Software) — reads Manvel's soil map, built from real USDA soil survey data. Without it, there's no soil map, no pH or nitrogen tracking, no yield maps.
- [TR] Precision Farming Configurator (by ThundR, via his [FS25 Downloads collection](https://www.patreon.com/collection/1845723?view=condensed) on Patreon — needs a free Patreon account) — lets Precision Farming use the map's full-size soil map and switches off tramlines. **If you run Precision Farming on Manvel, you need this too.** Manvel is a 4X map, and its crop map is too large for Precision Farming's own 1024 × 1024 soil map, so without the configurator PF rejects the map's soil map and uses a generic one, and buying soil samples fails (the log fills with `Error in allocReg`). Tick it before a career's first load: a career that started without it keeps the wrong soil map even after you add it.
- [TH] Row Crop System (by ThundR, same [FS25 Downloads collection](https://www.patreon.com/collection/1845723?view=condensed)) — makes row crops actually plant and grow in rows. Without it, the map's row-crop data just sits there unused and planting works the normal FS25 way.

These three only get read once at game launch, so if you add them to an already-running game, exit fully to desktop and relaunch before your save picks them up.

> **Getting a "requires FS25_0_TRPFConfigurator.zip" (or the older `THPFConfigurator`) error even after downloading it?** Manvel no longer requires it, but if you have it, it's one of the two recommended mods above that *aren't* on the official ModHub, so they're the most likely to trip you up:
> - ThundR renamed this mod in v1.2.0.5 (August 2026) from `THPFConfigurator` to **`[TR] Precision Farming Configurator`** — the file itself is now `FS25_0_TRPFConfigurator.zip`. If you have an older download, or grabbed it from a page that hasn't caught up to the rename, you may end up with the wrong filename (`FS25_0_THPFConfigurator.zip`) — that no longer matches what Manvel expects and the game will report it missing even though "something PF-Configurator-shaped" is sitting right there. Delete any old copy and make sure the current one is named **exactly** `FS25_0_TRPFConfigurator.zip`.

> **What about Liquid Lime?** Manvel used to require it, and doesn't anymore. Newer versions of Liquid Lime (1.3 and up) handle Precision Farming on their own, and that collides with the [TR] Precision Farming Configurator: spray liquid lime and your log fills with `constantKey (LIME)` errors, and solid lime quits showing up as a fill option until you restart. You're welcome to run Liquid Lime anyway — just know that's the trade until the two mod authors sort it out.

## A note on AI

We had some help. Claude (Anthropic) rode along for a good chunk of Manvel's build — drafting and debugging XML/Lua, wrestling GIANTS Editor into behaving, standing up the traffic network and the precision farming system, and yes, taking a pass at parts of this README. Think of it as hiring extra hands for planting season: does the work, doesn't know the ground the way you do, so nothing left the shop without a human walking it first. Every change got reviewed, tested in-game, and signed off on before it shipped. We're not hiding it — we just also wouldn't trust it to find the gumbo mud on its own.

## A friendly heads-up

This map is a living thing — we're still out here mending fence, so to speak. If you hit something odd (a field that plows funny, a pole standing where it shouldn't), we want to know about it. Report issues over on [GitHub](https://github.com/smokewaterdev/FS25_Manvel_4X/issues), and thanks for farming with us.

Welcome to Manvel. Try not to get stuck.
