# Changelog

All notable changes to Manvel 4X are documented here, newest first. Format is
based on [Keep a Changelog](https://keepachangelog.com/), adapted to the
4-part version number GIANTS itself uses (`major.minor.patch.build`, e.g.
`1.5.0.1`) instead of semver's 3-part scheme — see `BUILD.md` for the release
process this file feeds into.

## Version number convention

Bump whichever is the *highest* one a change qualifies for; reset everything
below it to `0`.

**Before 1.0 (now).** Major stays `0` until the map is called finished, so
everything shifts down one place. The 0.9 line is the run-up to 1.0.0.0.
Applies from 0.9.1.0; earlier releases followed the table further down,
loosely.

| Part  | Bump when (pre-1.0)...                                               |
|-------|----------------------------------------------------------------------|
| major | Stays `0`. The next step is 1.0.0.0, when the map is called finished |
| minor | A change breaks existing saves (removed/renumbered farmland, deleted field, moved a placeable's uniqueId) |
| patch | New content, save-compatible (new building, new field, new equipment) |
| build | Bug fixes, balance/pricing tweaks, texture/mesh fixes, docs, dependency changes, cleanup |

A save-breaking change before 1.0 either waits for 1.0.0.0 or goes out as
0.10.0.0; decide when it comes up.

**From 1.0 on.**

| Part  | Bump when...                                                        |
|-------|----------------------------------------------------------------------|
| major | A change breaks existing saves (removed/renumbered farmland, deleted field, moved a placeable's uniqueId) |
| minor | New content, save-compatible (new building, new field, new equipment) |
| patch | Bug fixes, balance/pricing tweaks, texture/mesh fixes — no new content |
| build | Anything else worth a tag: doc updates, dependency bumps, internal cleanup |

The number in this file's version headings must always match
`<version>` in `modDesc.xml` exactly — that's the field ModHub and the
in-game mod manager read to detect an update, and it only recognizes a
*higher* number as newer.

**Save compatibility** matters enough for a map mod that every entry below
should say, in plain language, whether an existing save is safe to continue
on the new version or needs a fresh start. Don't assume — call it out.

## [Unreleased]

Changes since `0.9.4.0` that haven't shipped in a tagged release yet. Move
this section's contents under a new version heading (and bump
`modDesc.xml`) when you cut the next release — see `BUILD.md`.

### Fixed
- **Cotton, rice, long grain rice and sugarcane: growth stages removed so
  the crop calendar stops listing them.** They were already unplantable in
  every period, but still showed on the calendar until it was scrolled,
  presumably drawn from their harvest-ready stages. Those stages are now
  gone (`disable_planting` in `tools/manvelCrops/build_manvel_crops.py`,
  applied to the four foliage files directly, without rerunning the full
  script). **Save compatibility:** nothing on the map uses these crops, so
  existing saves are unaffected. **Unverified:** not yet checked in the game.
- **The same four crops are off the in-game map** (`shownOnMap="false"`,
  set by `disable_planting` too). The map screen builds its crop legend
  and filters only from crops with `shownOnMap` set, so they no longer show
  up there. **Save compatibility:** crop definitions load from the map, so
  existing saves get it.

## [0.9.4.0] - 2026-12-13

### Added
- **GE script to trim a field to an edited edge spline**
  (`tools/geScripts/Manvel_TrimFieldToSpline.lua`). After a field's edge
  spline is pulled in, it clears the field soil left between the old
  outline and the new edge, repaints that area's texture, and rewrites the
  field's `polygonPoints` from the spline. **Save compatibility:** a tool,
  nothing in the map changes until it's run.
- **Market and Stockyard: an animal dealer at the Farmers Market.** The
  market was reorganized with a brandless cow barn and pig barn,
  imported into `map.i3d` as scenery (not working husbandries) with
  their solar panels removed. The dealer (`isDealer`, cows, pigs, sheep
  and horses, the same list as the base maps) sits on the cow barn's own
  trailer loading trigger, with the animal marker. Built like mapUS's
  dealer from base-game parts; no new mod. Map node, not a placeable, so
  it should also appear in existing saves.
- **A second truck scale at the barge and another floodlight at the
  dealership** (`map/map.i3d`, `map/config/placeables.xml`), each a working
  preplaced placeable with its own `uniqueId`. **New careers only:** an
  existing save deletes preplaced placeables it doesn't already know.
- **Dev journal: "Which field is field 21?"** (`docs/journal/field-numbers.md`):
  field node names against farmland numbers, the one-pass field-edge
  script, and the land-price misalignment. Also on the website: the tools
  page lists `geScripts` and the corrected pricing source, the gotchas page
  says field numbers are farmland numbers, and the public-sites entry has
  the co-op tank yard. Website only.
- **GE script to fix a field's edge in one pass**
  (`tools/geScripts/Manvel_FixFieldEdgeBySpline.lua`): per field, clears
  field soil that leaks past the edge spline, fills the field's own soil
  (ground type from `fields.xml`) up to the edge, then paints a grass
  texture band and a meadow strip outside, stopping at neighbouring fields
  and leaving roads alone. Dry run. Tool only; nothing in the map changes
  until it's run in GE. **Save-safe.** (Edits made with it reach new
  careers only; each save keeps its own field soil and foliage.)
- **Three dev journal entries** (`docs/journal/`): "Past the field"
  (livestock, factories, straw and contracts, moved out of the crop-prices
  entry), "What map XML can't reach" (the economy script and the onion
  bug) and "The soil map nobody saw" (Precision Farming without the
  configurator). The soil entry is linked from "Soil map and land prices".
  Website only; nothing in the mod changes.
- **Animal prices and DLC crops scaled to the map economy** (new
  `scripts/ManvelEconomy.lua`, loaded from `modDesc.xml` `extraSourceFiles`,
  reading the generated `map/config/manvelEconomy.xml`). Map XML can't reach
  these: animal prices live on the animal system's age curves, and DLC fill
  and fruit types load after the map's files and overwrite them. At load,
  after all types exist and before placeables, the script multiplies:
  every animal's buy and sell curve by 0.177, the crop-value scale milk and
  eggs already use (transport fees unchanged); Highlands Fishing onions like
  potatoes (yield x0.696, price x0.909); salmon and trout, young and grown,
  by 0.177 and fish food like pig food; Straw Harvest hay and straw pellets
  like hay and straw; any other crop a DLC or mod adds by the grain and
  oilseed average; and outputs of DLC productions (fried onions, onion soup,
  onion salt, bagged onions) by the production rule. A missing DLC is
  skipped. Each change is logged with a `[ManvelEconomy]` line. Factors come
  from `tools/cropEconomy/build_crop_economy.py`. **Save note:** prices only,
  applied on every load and never stored, so removing the script restores
  base prices. Animals you own keep their animals; their value drops with
  the new curves. Saves stay compatible both ways.
- **Economy page on the website** (`docs/play/economy.md`, under Playing
  Manvel): every price, yield, input, contract and land number side by side
  with the base game and another popular US map, with a gross-per-acre chart.
  Drawn from `docs/_data/economy.json`, regenerated from the game files after
  each economy change. Website only; nothing in the mod changes.
- **Sell grain straight from co-op storage.** A walk-up prompt by the co-op
  office ("Sell from co-op storage", wrench marker on the ground) sells what
  your farm has stored at the elevator without loading it out: pick a crop
  (skipped when only one is stored, shown with the co-op's price today), then
  the liters to sell, pre-filled with everything you hold. The sale goes through the
  co-op sell pit's own selling station, so price, price drop, income statistic
  and money popup match tipping the same grain at the pit. Stored grain does
  not count toward delivery contracts. First script in the map
  (`scripts/ManvelStorageSale.lua`, a placeable specialization on the
  elevator storage, new placeable type `manvelElevatorStorage`); no second
  mod. **Save note:** needs the co-op storage, which only exists in careers
  started on 0.9.3.0 or later (older saves deleted it when they loaded
  0.9.3.0); in those saves nothing changes. Saves stay compatible both ways.

### Changed

- **Website hero is the new loading-screen shot**
  (`docs/assets/images/hero-farmstead.jpg`): the autumn farmstead aerial at
  sunrise, the same shot as the new map preview, at full 1920 x 1080. Same
  filename, so no page changes. **Save compatibility:** website only.
- **Website: photos of the co-op, the Market and Stockyard and the biogas
  yard** on the map page (`docs/assets/images/coop-yard.jpg`,
  `market-stockyard.jpg`, `biogas-yard.jpg`). **Save compatibility:**
  website only.
- **New map preview and loading screen** (`preview.dds`). The loading screen
  is the bottom 16:9 strip of the square preview, so it's now an aerial of a
  farmstead in autumn at sunrise, the barn and bins in the trees with the
  flat fields running to the horizon. The sky above it is a smooth gradient
  for the map-select tile. Same format as before (2048 square, DXT1, 12
  mipmaps). **Save compatibility:** no effect on saves.
- **Website: Market and Stockyard, AutoDrive coverage.** The map page,
  How real is it and the public-sites journal describe the animal dealer and
  the scenery barns, and the install page lists what the bigger AutoDrive
  network reaches. **Save compatibility:** website only.

- **The biogas farmyard comes with its land** (`map/map.i3d`,
  `map/config/placeables.xml`, `map/config/farmlands.xml`,
  `tools/farmlandPricing/build_farmland_prices.py`). Buying farmland 52 now
  gets you the bunker silo, the machine hall and the manure tank
  (`boughtWithFarmlandOverwrite`, the pattern mapUS uses for its own biogas
  site), plus the site office (the mapUS trailer house), four floodlights and
  three garbage containers, which were scenery and are now preplaced
  placeables. All of it can be sold once owned. The plant itself stays
  standalone and bought on its own, so selling silage and manure to it
  before purchase still works. The trailer house is a farmhouse-type
  placeable, so owning it adds a farm icon and a sleep spot. The road lamp
  and electrical box are off the parcel or have no placeable XML and stay
  scenery. Farmland 52 is priced for what comes with it: about $635,000
  (priceScale 18.651) instead of $34,000 for 2.1 ha, so buying the land and
  selling the buildings isn't free money. The pricing tool gained an
  `IMPROVEMENTS` table so a rerun keeps that. **Save note: new careers
  only.** An existing save deletes preplaced placeables it doesn't already
  know, so the office, lights and bins won't appear there, and the
  bought-with-land change may not apply to the three buildings already in
  it.
- **Much bigger AutoDrive starter network** (`AutoDrive_init_config.xml`):
  5,652 waypoints and 84 markers, up from 3,864 and 17. Routes now reach
  fields across the map (markers named by field and side, grouped by tens),
  the empty farmyards, every co-op bay (lime/fertilizer/seed, TMR/pig food,
  Manvel Storage, the crop pit and both scales), the barge with its own
  scales, the Market and Stockyard, the biogas plant (plant, bunker silo
  and manure pit) and the dealer and workshop. Starting field 34 is
  covered. AutoDrive driver wages ship at 0% (was 100%). **New
  saves only:** AutoDrive loads it into a save that has no network yet.
- **Starting farm reworked: fields 21, 32 and 34.** Field 25, across the
  river, is no longer part of the starting farm; field 34 takes its place.
  Field 32 is corn instead of wheat and field 34 corn instead of soybeans,
  both at the same stage as the map's other corn; field 21 stays soybeans.
  The starting fleet gets a corn head (Capello Diamant 8, 8-row, 6 m,
  parked in the yard). Field 31, beside the farm, is wheat instead of corn.
  `farmlands.xml`, `fields.xml` and the crop tool's `field_states` changed;
  the starting-farm, working-the-ground and home pages say so. **New
  careers only;** existing saves keep their land, crops and fleet.
- **Field edges repainted on every field** with the new field-edge script:
  each field's soil now matches its start state in `fields.xml` right up to
  the edge (in GE most fields showed another field's state, and field 5,
  GE node `field27`, had no soil at all), soil leaking past the edge is
  cleared, and a grass texture band and meadow strip run around the
  outside. Also the co-op tank yard's concrete pad. **New careers only;**
  each save keeps its own soil and foliage, and a new career sets every
  field from `fields.xml` anyway.
- **Field 14 starts as corn instead of hay** (`map/config/fields.xml`
  and the crop tool's `field_states`). Field 14 is the one with the forest
  island (GE node `field21`). Fields 8 and 9 stay hay. **New careers
  only;** existing saves keep whatever is growing.
- **Co-op storage raised to 2,000,000 L per farm** (`assets/manvelCoop/elevatorStorage.xml`),
  about 56,800 bushels, from the base game's 500,000 L (about 14,200). The
  old cap was GIANTS' default, not sized for Manvel. 2,000,000 L is a
  believable share of a country elevator for a grown farm's overflow; the
  real storage fee (4 cents a bushel a month) still makes home bins pay off.
  Map page and public-sites journal updated. **Save note:** capacity is
  read from the map on load, so existing saves get the bigger storage.
- **Co-op storage and feed swap bays** (`assets/manvelCoop/elevatorStorage.xml`,
  `elevatorInputsBuyPoint.xml`, new `elevatorTriggersManvel.i3d` + `.shapes`;
  storage grate moved in `map/map.i3d` in GE). Storage now dumps and
  loads at the hopper spout next to the sell shed (bay 3), and TMR and
  pig food load from the middle spout (bay 2). Grain is now on the east
  side by the bins, inputs on the west by the big fertilizer bin, and
  harvest trucks no longer cross the feed bay to store grain. GIANTS'
  trigger set has no nodes at those positions, so storage and inputs use a
  local copy with three node groups added (storage load and unload at bay
  3, feed loading at bay 2); the sell pit keeps the vanilla file. Map page
  and public-sites journal updated. **Save note:** same placeables and
  uniqueIds, so stored grain carries over. Saves stay compatible.
- **Less traffic, and a parking lot that isn't full** (`map/config/trafficSystem.xml`,
  `map/map.i3d`, `tools/traffic/build_parked_cars.py`). `maxNumVehicles`
  10 -> 4, after a local said 10 still felt like too much for these roads.
  The Farmers Market lot had a parked car on all seven of its spots every
  load: FS25 fills every `parkedCar` node and has no occupancy setting, so
  the lot is now five cars in five stalls, and the generator gained
  `OCCUPIED` for choosing which stalls get a car. The lot also moved to the
  gravel between the cow barn and the pig barn: the old row ran across the
  cow barn's loading bays, with a car on the animal dealer's trigger. Map
  page, How real is it and the traffic journal updated. **Save note:**
  traffic lives in the map, so saves stay compatible.
- **Traffic lanes centred and 1.5 m wider apart** (`tools/traffic/build_traffic_network.py`,
  imported into `map/map.i3d`). Lanes sat 1.5 m either side of the road
  centreline, sized for a 6 m road; the painted roads measure about 9 m
  (secondary 8 m), so they're now 2.25 m either side, 4.5 m apart. The
  traffic group also carried a -0.5 m X/Z nudge from Giants Editor that
  lined it up with the off-centre fine-gravel strip and left every lane
  about 0.7 m off the road splines; the regenerated group sits at zero.
  Same 133 curves, same names, network still closed (0 dead ends).
  Right turns branch 6.75 m back instead of 4.5. Two bend corners (the
  primaryRoad05/01 and 06/07 junctions) get slightly tighter inside turns,
  about 1.8 m radius against 2.4. GE script comments and the traffic
  journal entry updated to the new offset. **Save note:** traffic splines
  live in the map, so saves stay compatible.
- **Smoothwall bins replace the two hopper bins by the barn** (`map/map.i3d`,
  `map/config/placeables.xml`). Same spots, same spacing; the base-game AGI
  smoothwall bin is smaller (5.2 m across against the hopper bin's 6 m pad,
  76,000 L against 125,000) and holds the same grains, seed, fertilizer and
  feed. New preplaced names and uniqueIds (`preplaced_smoothwallBin1`-`2`).
  Starting farm page updated. **Save note:** the old hopper bins' uniqueIds
  are gone from the map, so existing saves drop them (both were empty in the
  test saves); whether the new bins appear in an existing save still needs a
  check in game. New careers get them.
- **Docs: Precision Farming needs the PF Configurator on Manvel.** Tested in
  a new career with Precision Farming alone: PF rejects the map's 2048 soil
  map ("Found soil map with wrong size... needs to be 1024"), falls back to
  a generic one, and buying soil samples floods the log with `Error in
  allocReg` / `TiledBitmapOperationCompiler failed` and applies nothing.
  Adding the configurator to that career later loads the configurator's
  `generic.png`, not Manvel's map. `modDesc.xml`, README, the Install page
  (new note and two troubleshooting entries) and Working the ground now say
  to run both, ticked before a career's first load, and how to move an
  existing career onto Manvel's soils (remove `precisionFarming_soilMap.grle`
  from the save, load with both mods, save; tested). **Save note:**
  documentation and mod description only.
- **Pig food priced from its ration.** Was base game, $1.40/L. Now $0.50/L:
  the base price moved by how much its crops moved (GIANTS' pig ration: 50%
  corn, 25% wheat and barley, 20% soybeans, 5% root crops), so a bag keeps
  its base-game premium over feeding your own grain. Generated by
  `build_crop_economy.py`. **Save note:** price changes on load. Saves stay
  compatible.
- **Farmers Market dressed up** (`map/map.i3d`, Giants Editor): a decorative
  glass greenhouse, an old hand water pump, a second flower stand and two
  garbage containers added; one farmer's kiosk moved and turned; the traffic
  cones rearranged; the sunflower entry sign removed. Decoration only.
  **Save note:** scene objects, not placeables, so saves stay compatible.
- **Propane priced from a source.** It was a $1.00/L placeholder since the
  map took propane over from the silo mod. Now $0.490/L: EIA's North Dakota
  residential propane price, $1.855/gal for the week of 23 November 2026
  (heating-season pricing; North Dakota propane is cheapest April-June).
  Set by hand in `map/config/fillTypes.xml`. Anhydrous was checked against
  DTN's latest retail survey and stays at $1,011/ton ($0.691/L). **Save
  note:** price changes on load. Saves stay compatible.
- **Straw priced from auction sales.** Straw was tied to hay, which put it
  near $58 a ton on Hard. It's now $77.45 a ton, year average on Hard: wheat
  straw rounds at the Dakota Hay Auction, Corsica SD, 2025-08-11 (USDA AMS).
  STRAW $0.00384 -> $0.00449/L. A 5,000 L round bale sells for about $26 on
  Hard and $46 on Normal across the year. Generated by `STRAW` in
  `tools/cropEconomy/build_crop_economy.py`. **Save note:** price changes on
  load, including bales already made. Saves stay compatible.
- **Livestock, greenhouses, production chains and biogas scaled to the
  map's economy.** With hay and silage at real prices and everything they
  turn into still at base, animals and factories were the new money
  machines (a cow's feed fell from about a third of its milk to 3%).
  FS25's animals don't produce real amounts, so real per-liter prices
  wouldn't fix it. Instead milk, goat and buffalo milk, eggs, wool, honey,
  greenhouse products and rice saplings take the field crops' own scale,
  base x 0.177 (milk $0.12/L on Hard). Manure, slurry and digestate keep
  their base ratio to solid fertilizer (x0.34). Every production output
  (flour, bread, sugar, oils, dairy, canned goods, cereal, fabric and the
  rest, 35 in all) moves by how much its cheapest recipe's inputs moved, so
  no recipe beats its base-game margin; milling wheat or barley now earns
  less than selling the grain, since flour follows oats. Wood products
  don't move. The preplaced biogas plant keeps base electricity and methane
  prices (they're also vehicle fuels) and makes less electricity per cycle
  by the same input rule: silage 1,273 -> 119, manure and slurry 303 -> 103,
  cut beets 152 -> 49 (`assets/bga250kwStandalone/bga250kw.xml`). Shop-bought
  biogas plants, DLC and mod productions keep base numbers. Generated by
  `tools/cropEconomy/build_crop_economy.py`. **Save note:** prices change on
  load, including pallets and stored products; the biogas plant from its
  next cycle. Saves stay compatible.
- **Mowing, tedding, baling and wrapping contracts scaled to grass**
  (`map/map.xml`): mowing $60/ha, tedding $35, baling $55, wrapping $28 a
  bale, the defaults x grass's value against base (about 2.5%), the same way
  the field contracts follow their crop. **Save note:** contracts already
  accepted keep their reward; new ones use the new rates. Saves stay
  compatible.
- **Co-op storage fee at a real rate**
  (`assets/manvelCoop/elevatorStorage.xml`): 4 cents a bushel a month on
  Hard (North Dakota elevators charge 3.5-5.5 cents), down from the base
  game's 0.005 a liter a day, about 13 times that. Set for 3
  in-game days a month; more days a month charge proportionally more.
  **Save note:** applies on load to grain already stored. Saves stay
  compatible.
- **Grass and hay at North Dakota numbers.** Grass was still base game, so
  one cut of hay grossed about five times a season of wheat, three cuts a
  season. A typically managed grass field's three cuts now make North
  Dakota's 2025 average, 1.85 tons of hay an acre, at $68 a ton on Hard
  (NASS, hay other than alfalfa): grass base yield 4.37 -> 1.162 L/m2 (27%
  of base), hay $0.056 -> $0.00525/L. Fresh grass, silage, chaff and straw
  keep their base-game price ratio to hay, so they drop by the same 9.4%
  factor. Hay now earns about 0.4 times a wheat acre, as it really does.
  Assumes tedding turns windrow into hay liter for liter. Meadow keeps its
  yield. Side effect: animal feed is now cheap while livestock products
  still pay base-game prices. Generated by `HAY` and `FORAGE_LINKED` in
  `tools/cropEconomy/build_crop_economy.py`. **Save note:** prices change
  on load, including bales and silage already stored; grass yields from the
  next cut. Saves stay compatible.
- **Crops nobody grows here scaled like the ones that are.** Sorghum, green
  beans, peas, red beet, carrots, parsnips, spinach, grapes, olives and
  poplar were still on base-game yields and prices, so any of them paid six
  to twenty-four times a wheat acre (peas, carrots, grapes over twenty). With no real data for them, each now copies
  the yield and price ratios (Manvel / base game) of its nearest real crop:
  sorghum like corn, green beans and peas like soybeans, red beet like sugar
  beets, carrots and parsnips like potatoes, and spinach, grapes, olives
  and poplar like the acre-weighted grain and oilseed average. Sorghum's
  silage converter keeps base-game silage, as for the grains; poplar's
  chips follow its yield, so the woodchip price forestry uses is
  unchanged. Seasonal curves follow each crop's Manvel harvest months.
  Generated by `ANALOGS` in `tools/cropEconomy/build_crop_economy.py`.
  Grass, hay, straw and silage are still base game. **Save note:** prices
  change on load, including for anything in storage; yields from the next
  harvest. Saves stay compatible.
- **Yields calibrated to typical management, up 18%.** The county average
  was what a *perfectly* managed sandy-loam field grew (100% on the PF
  yield map); it's now what a *typically* managed field grows (85%), which
  is what a county average actually measures. Manvel's cropland soil mix
  averages out to PF potential 1.00, so only management is corrected for:
  two fertilizer passes, weeds controlled, the plow bonus and lime now and
  then come to about 85% of the full +100% bonus. Every crop's base yield
  (`litersPerSqm`) is up 1.18x, e.g. wheat 0.241 -> 0.283; a perfect
  sandy-loam field now harvests 118% of the county average, prime loam
  147%. Forage-harvester and mower converters rescaled so silage and straw
  stay at base-game amounts. Prices and inputs unchanged. Set by
  `TYPICAL_MANAGEMENT` in `tools/cropEconomy/build_crop_economy.py`;
  website Prices and yields, Working the ground, Realism and the crop-price
  journal updated. **Save note:** new yields apply from the next harvest in
  any save; nothing else changes. Saves stay compatible.
- **Co-op outbound scale moved** about 11 m east and turned square to the lane (rotation -90°, was -45°), with a
  street lamp moved alongside it and the gravel and grass ground paint
  touched up around the co-op. **Save note:** saves that have the outbound
  scale (careers from 0.9.3.0 on) take the new position, since the map's
  position wins for preplaced placeables; ground paint is map data, so every
  save shows it. Saves stay compatible.
- **Field contract pay rebalanced to the map's economy** (`map/map.xml`
  `<missions>`). GIANTS' flat per-hectare rates were tuned to base-game yields
  and prices, so on Manvel a harvest contract paid four to six times what the
  crop itself was worth. Harvest is now set per crop to 2500 x (Manvel crop
  value / base crop value), e.g. wheat $395/ha, barley $450, corn $570,
  soybeans $350; plowing, cultivating, sowing, fertilizing, spraying,
  weeding, hoeing and stone picking are 0.17 x the game default (the grain
  and oilseed average), as is irrigation when the optional
  FS25_RealisticWeather mod supplies those contracts. Rates use the
  typical-management yields above. Mowing, tedding and baling are unchanged
  (grass, hay and straw prices are base). **Save note:**
  the game works rewards out from these rates when it shows them, so contracts
  already offered or accepted in an existing save pay the new rates too. Saves
  stay compatible.

### Fixed
- **Field 34 no longer runs into the brush by the river** (`map/map.i3d`,
  `map/data/`). Its outline (GE `field6`) cut a corner of about 650 m2 through a
  strip of brush and trees, so field soil lay under the bushes. The edge
  spline was pulled in along the field side of the brush, the soil there
  cleared and grassed with the new trim script, the field's outline
  rewritten to match (62 points, 24.5 ha), and the edge redone with the
  fix script. It was the only place on the map with brush on field soil.
  **Save compatibility:** new careers only; an existing save keeps its own
  field soil and outline.
- **Land prices now follow the soil under each parcel.** The pricing tool
  (`tools/farmlandPricing/build_farmland_prices.py`) laid the soil survey
  for the whole 8 km source area over the 4 km farmland map, so every
  parcel was priced on soil from about twice as far from the map centre.
  It now prices from Precision Farming's own `soilMap.png`, so a parcel's
  price and its yields come from the same ground. 27 of 57 parcels moved by
  more than 10%; starting field 34 drops from about $570,000 to $443,000.
  Yields were never affected: PF's soil map was aligned correctly all along.
  **New careers only;** a save keeps its own land prices.

## [0.9.3.0] - 2026-12-06

### Added
- **Field-edge splines** (`tools/fieldEdges/build_edge_splines.py`): one
  closed spline exactly on every field edge (41 loops on 40 fields, including
  field21's forest island), written to an import file for GIANTS Editor as
  the base for automated meadow/edge cleanup along fields. Splines are
  editor reference only, with no gameplay effect. **Save-safe:** existing
  saves continue fine.
- **GE script to paint field edges** (`tools/geScripts/Manvel_PaintFieldEdgeFoliageBySpline.lua`):
  paints meadow outward from the crop edge along those splines to a set
  width, only on grass ground by default, stopping at the neighbouring
  field's edge, then clears ground cover 0.5 m inside the edge (crops are
  never touched). Tool only; nothing in the map changes until it's run in
  GE. **Save-safe.**
- **GE script to check traffic splines** (`tools/geScripts/Manvel_CheckTrafficSplineEnds.lua`):
  read-only; lists every traffic spline end that doesn't meet another
  spline's start (FS25's "dead-end found" rule) with the nearest candidate
  and the gap, so broken joins show up in the editor instead of only in
  the game log. Tool only. **Save-safe.**
- **GE script to snap splines to terrain** (`tools/geScripts/Manvel_SnapSplinesToTerrain.lua`):
  sets every control point of the selected splines to terrain height plus
  a lift, so traffic splines that meet in x/z also meet in height after
  terrain edits. Tool only. **Save-safe.**
- **Anhydrous ammonia at the co-op**, from its own bulk tank beside the
  propane tank (relabelled ANHYDROUS AMMONIA with UN 1005 placards, its own
  texture in `assets/manvelCoop/`), loaded from the yard side of the
  bollards. The
  map defines the `ANHYDROUS` fill and spray types itself
  (`map/config/fillTypes.xml`, `map/config/sprayTypes.xml`), so anhydrous
  equipment mods (nurse tanks, toolbars) work without a separate anhydrous
  add-on, and nothing new is required. Priced from DTN's November 2026
  retail average ($1,011/ton, $0.62/lb N), cheaper per pound of N than the
  map's other fertilizers. With Precision Farming and the [TR] PF
  Configurator it counts as 82% nitrogen fertilizer; the Configurator also
  offers it at the liquid fertilizer tank and in liquid fertilizer
  sprayers. If a player also runs an anhydrous add-on, FS25 merges the two
  definitions. **New careers only:** existing saves delete preplaced
  placeables they don't already have (`No entry defined for map preplaced
  placeable ... Deleting preplaced placeable!` in the log), so a save started
  on 0.9.2 or earlier won't get the anhydrous trigger. Everything else in the
  save is unaffected.
- **Grain storage at the co-op elevator.** Dump into the grate under the
  elevator's middle spout and load it back out from that spout; 500,000 L
  per farm, with a small daily storage fee. Takes FS25's bulk category
  (grain, root crops, seed, fertilizer, lime, feed and the rest) except
  forage and woodchips. **New careers only**, for the same
  reason as the anhydrous trigger; existing saves continue fine without it.
- **Bulk seed at the co-op**, from the elevator's lime and fertilizer
  spout at base price, cheaper than the warehouse's big bags (1.15).
  Reaches existing saves (same placeable as lime and fertilizer).
- **TMR and pig food at the co-op**, loaded in bulk from the elevator's
  truck spout over the concrete, at base price. Part of the same placeable
  as lime and fertilizer, so it reaches existing saves too.

### Changed
- **The co-op is now the base-game mapUS grain elevator, and Manvel has no
  required mods.** Grain Silo System only furnished the co-op's silo model,
  so it's gone. The elevator runs on GIANTS' own trigger set for that model
  (`grainElevatorTriggers.i3d`), split into four placeables by spot along the
  drive-through: grain sells into the pit in the shed (same prices and
  price-drop behaviour as before), lime and fertilizer load from the west
  spout (replacing the co-op lime station, still 0.8 price), storage sits at
  the middle spout, and TMR and pig food at the truck spout. **Save-safe**
  (tested in an existing save): the selling point and the inputs point
  (lime, fertilizer, TMR, pig food) reuse the old co-op silo's and lime
  station's placeable uniqueIds, so existing saves keep them, and they load
  at the new spots, not where the old silo and lime station stood. Storage
  is new careers only (see Added).
- **Clean meadow edges on every field**: meadow repainted along all field
  edges with the new script, starting exactly at the crop edge, so the old
  stair-stepped meadow along field borders is gone, including around
  field21's forest island. **Save-safe:** existing saves continue fine but keep their
  old edges, since foliage is stored in the savegame; the new edges show in
  new careers.
- **Liquidstorage is no longer required.** The co-op's herbicide tank is now
  the base-game Meridian liquid flat-bottom tank, the same model
  Liquidstorage's herbicide tank was built on and the one the liquid
  fertilizer buy point already uses. It still sells herbicide exactly as
  before. Grain Silo System was then the only required mod (now none, see above). **Save-safe:** the
  tank keeps its placeable uniqueId, so existing saves continue fine and
  Liquidstorage can be removed from the mods folder.
- **Website and docs updated** for the rebuilt co-op (selling, storage,
  spouts, tanks, scales), the starting fleet, anhydrous pricing and the
  public-sites design notes. The modding gotchas gained three entries:
  existing saves deleting preplaced placeables they don't know, splitting
  one GIANTS trigger set across placeables, and `../` paths in `map.i3d`.
  Docs only.
- **Starting farm fleet updated** (`map/config/vehicles.xml`, rebuilt from
  the staged savegame): adds a Bredal K105 spreader, a Case IH RB456 round
  baler and a Farmtech DPW 1800 trailer, and repositions the loader set,
  front weight, snow blade, sprayer and auger. The combine now starts
  hitched to the header trailer with the header loaded on it.
  Equipment, spec, positions and hitches only; machines start new, with no
  wear, dirt or fill levels. **Save-safe:** the file is only read when a new
  career starts with the existing farm.
- **Co-op propane rebuilt and the yard reworked**: propane and anhydrous
  each have a single bulk tank in its own bollarded bay,
  with the fill trigger on the yard side; the diesel tank moved; the
  single large scale is replaced by two small ones, inbound on the entry
  and outbound on the exit leg of the one-way loop through the elevator.
  **Save-safe** except the outbound scale, which is new careers only: the
  propane, anhydrous and inbound-scale placeables keep their uniqueIds.
- **Co-op tank row moved toward the road**: the herbicide and liquid
  fertilizer tanks now sit 11-17 m further east at the
  north edge of the yard, opening up the middle of the yard. **Save-safe:**
  preplaced placeables load at the map's positions, so existing saves get
  the new layout too (seen with the co-op elevator conversion).

### Fixed
- **Log cleanup toward a clean ModHub log.** The co-op, dealer and home
  workshop trigger placeables no longer log "Missing clear / indoor / ai
  update / leveling areas" (empty sections added, as GIANTS does in its
  own trigger placeables). Co-op storage no longer logs missing bale
  triggers: it now excludes woodchips, beet pieces, silage, grass, hay,
  straw, chaff and TMR, which aren't elevator material. The two main-farm
  hopper bins no longer log "more than one root node", and the dealer
  building (`vehicleTrader.i3d`) is resaved in binary form, so it no longer
  logs "non-binary indexed triangle sets". **Save-safe.**
- **Traffic dead-end at the map edge** (`primaryRoad09_seg0_laneA` into
  its U-turn): the primaryRoad08/09 lanes had been snapped onto the
  flattened roadbed in 0.9.2 while their U-turns and connectors kept the
  old terrain + 0.2 m height, leaving vertical gaps up to 0.275 m, past the
  engine's join tolerance. All 133 traffic splines are now re-snapped to
  terrain + 0.2 m (bridges at their ends only); the check script reports 0
  unmatched ends. **Save-safe:** traffic splines live in the map, not the
  savegame, so existing saves pick up the fix.

## [0.9.2.0] - 2026-12-06

### Added
- **GIANTS Editor scripts for road cleanup** in `tools/geScripts/`:
  `Manvel_FlattenRoadBySpline.lua` levels the terrain across a road along
  its centerline spline (smoothed profile, blended shoulders), and
  `Manvel_CleanRoadFoliageBySpline.lua` clears foliage off the road with a
  natural edge and can refill a grass band beside it, and
  `Manvel_PaintRoadTextureBySpline.lua` paints a terrain texture along it by
  width, optionally only over one kind of ground (grass to gravel, say),
  with a scattered edge. Authoring tools only;
  nothing ships in the mod.

  **Save compatibility:** n/a, tools only.

### Changed
- **Road visual overhaul.** Roadbeds flattened across their width with
  blended shoulders, roadside grass and meadow cleared off the gravel with a
  natural edge, and road textures repainted, all done along the road
  splines with the new `tools/geScripts` scripts. Touches `dem.png`, the
  terrain weight maps, `densityMap_fruits.gdm`,
  `densityMap_groundFoliage.gdm`, `map.i3d` and the terrain caches.

  **Save compatibility:** safe to continue, but an existing save only picks
  up the new road textures. A save keeps its own copy of the terrain and of
  the foliage (crops included), so the flattened roadbeds and cleaned verges
  appear in new careers only.

- **Website: "How real is it?" page** under Playing Manvel, sorting what's
  real, what's translated to fit FS25, what's plausible but invented (the
  public sites, the river bridge, the starting farm) and what still isn't
  real. "Working the ground" now tells players that Precision Farming starts
  prime and moderately limited ground below target pH, so soil-sample and
  lime before the first crop.

  **Save compatibility:** website only, nothing in the mod changed.

- **AutoDrive network updated from playtesting.** `AutoDrive_init_config.xml`
  replaced with the network from the test save: 3,864 waypoints (was 3,897),
  and the "Farm Silo" marker renamed "Farm Grain Bins".

  **Save compatibility:** safe to continue. AutoDrive only loads this file
  into a new save; existing saves keep their own network.

- **Field crops at real numbers, calibrated for Precision Farming.**
  `tools/cropEconomy/build_crop_economy.py` now drops the 0.9.1.1 scaling:
  - Base yields are half the real average, so 100% on the PF yield map is
    the Grand Forks County average (PF 100% = 2x base). Sugar beets
    (American Crystal 2020-24, 28.8 t/ac) and potatoes (ND 2021-25,
    327 cwt/ac) are included now. Forage and mower conversions are
    rescaled so silage and straw per field stay at base-game amounts.
  - Sell prices are real on Hard (NDSU 2026 North Valley for grain and
    oilseeds, American Crystal's 2020-24 mean final payment of
    $71.47/t for beets, ND average $12.20/cwt for potatoes); Normal pays
    1.8x. Seasonal curves unchanged (+/-7%, lowest at harvest), beets
    flat. Cut sugar beets keep the base game's ratio to beets.
  - Input prices overridden in `fillTypes.xml`, set so the county's
    acre-weighted crop mix costs what NDSU budgets: seed $0.70/L (was
    0.90), fertilizer $0.54/L (1.60), liquid fertilizer $0.78/L (1.20,
    same $ per kg N as solid under PF), herbicide $0.27/L (1.20), lime
    $0.053/L (0.225, $40/t), diesel $0.67/L (1.50, $2.55/gal).
  - Net effect on Normal: grain grosses an eighth to a fifth of the base
    game per acre (wheat about $585/ac at PF 100%, corn $990); a wheat
    acre's seed, fertilizer and herbicide drop from about $640 to $250.
    Machinery and wages stay base game, so equipment pays off over years.
  Specialty crops, livestock products, production chains and contract
  rewards are still base game and now pay several times more than field
  crops; the website says so. Pages rewritten: Prices and yields, Yields
  and crop prices.

  **Save compatibility:** safe to continue. Sell and input prices change
  as soon as the save loads, including for crops already in storage; new
  yields apply from the next harvest. The price screen's history graph
  shows the old prices for each month until that month comes round
  again.

- **Precision Farming soil classes for wet and moderately limited ground
  swapped.** Wet or flood-prone ground is now PF loamy sand (yield
  potential 0.8) and moderately limited ground silty clay (0.9), so the
  four zones rank by yield the way they rank by quality (previously the
  wet spots out-yielded moderately limited ground). `soilMap.png` values
  0 and 3 swapped; `tools/soilMap`, `tools/farmlandPricing` and
  `tools/docsImages` updated to match. Land prices are per zone, not per
  PF label, so `farmlands.xml` is unchanged, and so are the website's
  soil images. Soil tables on "Working the ground" and "Soil map and land
  prices" updated.

  **Save compatibility:** safe to continue, but an existing save keeps
  the old classes: PF copies the soil map into the save
  (`precisionFarming_soilMap.grle`) when a career starts. Only a new
  career gets the swap.

## [0.9.1.1] - 2026-12-05

### Changed
- **Grain and oilseed yields and prices follow Grand Forks County.** For
  wheat, barley, oats, canola, corn, soybeans and sunflowers:
  - Yields are the county's recent averages (USDA NASS county estimates
    2021-2025, NDSU North Valley budget where NASS doesn't publish), all
    times 1.17 so total output matches the base game. Wheat -37%, barley
    -28%, canola -31%, soybeans -14%, corn +46%, sunflowers +46%,
    oats +58%. Forage-harvester and mower conversions are scaled back so
    silage and straw from a field are unchanged.
  - Prices are priced against each other the way northern Red River Valley
    elevators price them (NDSU 2026 North Valley budget), times one scale
    factor that keeps average income per acre at the base game's: 5.4x
    real per bushel on Normal. Seasonal swings are now about +/-7%, lowest
    at Manvel's harvest, instead of up to 2.5x.
  - Net effect on Normal, per acre: corn +36%, barley +8%, sunflowers +7%,
    wheat -6%, canola -9%, soybeans -16%, oats -22%, the same order these
    crops gross in the county.
  Sugar beets, potatoes and specialty crops are unchanged. Set by the new
  `tools/cropEconomy/build_crop_economy.py` (rerun it after
  `tools/manvelCrops`). New website pages: Prices and yields (player) and
  Yields and crop prices (dev journal).

  **Save compatibility:** safe to continue. Prices change as soon as the
  save loads, including for grain already in storage; new yields apply
  from the next harvest.

- **Website soil map shows the fields.** "Working the ground" now uses
  the in-game overview map with each field tinted by its Precision
  Farming soil zone and labeled with its field number, in place of the
  bare soil raster. The page also gives the PF name for each zone (PF
  shows "silty clay" for the wet zone, for example) and corrects the
  claim that most fields are a mix: west of the river most are one zone.
  New script `tools/docsImages/build_yield_zone_map.py` rebuilds the
  image; `overview.dds` and the soil map are unchanged.

  **Save compatibility:** website only, nothing in the mod changed.

- **New screenshots on the website.** The starting farm page shows the
  combine unloading into the new grain cart and the cart emptying into
  the bin auger; "Around the map" gets a flat-horizon shot and "Crops
  and calendar" a winter one.

  **Save compatibility:** website only.

### Fixed
- **Cotton, rice, long grain rice and sugarcane in the crop calendar.**
  These have no planting window on Manvel, but the calendar drew planting
  and harvest bars across the whole year for them until the list was
  scrolled. Their crop files now mark every month as not plantable
  (instead of just leaving the setting out) and switch seeding off, so no
  seeder offers them either. `tools/manvelCrops` writes it the same way.

  **Save compatibility:** safe to continue. No field on the map grows
  these crops.

- **Hand cleanup of road and grass edges in GIANTS Editor.** Terrain paint
  (grass, gravel, small gravel and patchy mud layers) and meadow touched up
  by hand along road edges, starting east of the bridge, where the
  generated paint and meadow stair-stepped. Terrain caches resaved in GE.

  **Save compatibility:** safe to continue. Existing saves get the terrain
  paint; meadow is stored in each save, so the meadow touch-ups only show
  in new games.

## [0.9.1.0] - 2026-12-03

### Added
- **Grain cart in the starting fleet.** A Demco 850 single-auger cart
  (`grainCart1`, about 30,000 L, needs 175 hp, base game). Filling the bins
  straight from the semi meant threading one 0.5 m hopper gate over the
  auger's small catch area every load; the cart's spout reaches over the
  swing hopper from above, and with all three starting fields within about
  700 m of the yard it can run combine to bins directly. The semi stays
  for hauling to the co-op and the barge. Fleet relaid from a fresh New
  Farmer save, which also confirmed the 0.9.0.0 template spawns: the
  Challenger now starts parked in the yard and the auger sits unhitched at
  the bin row. Starting-farm page updated (the "no grain cart" story is
  gone; the first upgrade is now a bigger cart, a corn head or more land).

  **Save compatibility:** existing saves are unaffected; `vehicles.xml` is
  only read when a new game starts with the starting farm.

- **More scenery.** Utility boxes and connection cabinets
  (`electricalBoxSet`, `electricConnection01`/`02` from mapUS), a canoe on
  the river, a life buoy at the barge and one more street light. All
  references to `$data`, nothing new to install.

  **Save compatibility:** safe, scenery only.

### Fixed
- **Barge lime station trigger lines up with the chute.** The trigger-only
  Lime Station under the barge chute (`preplaced_limeStation`) is turned
  about 9.6 degrees so its loading spot sits under the chute.

  **Save compatibility:** the station is a preplaced placeable; existing
  saves keep its old angle from their own placeables list.

## [0.9.0.0] - 2026-12-03

### Added
- **Project website in `docs/`.** A GitHub Pages site (Jekyll, Just the
  Docs theme) with player pages (install, map tour, starting farm, crop
  calendar, land and soil), a dev journal written up from the build notes
  (soil map and pricing, crop calendar, RCS conversion, farmland parcels,
  traffic, overview map, the biogas ownership bug, the load-time
  investigation, public-site design) and a modding reference of GIANTS
  gotchas and the `tools/` pipelines. Published from `main` `/docs`.
  `tools/build_release.py` excludes `docs/` and `.github/` from the zip;
  `.gitattributes` keeps `docs/` out of LFS, because Pages doesn't fetch
  LFS objects and would serve images as pointer files.

  The site has its own look: colors taken from the in-game overview map,
  Barlow / Barlow Condensed type, and a landing page (`_layouts/landing.html`,
  content in `index.md` front matter) with a "Big equipment, big fields"
  section on why the map exists. Its images are in-game screenshots of
  Manvel (a farmstead at sunrise for the hero, a NEXAT cutting wheat).

  **Save compatibility:** n/a — nothing in the mod changes.

- **Grain bin row and hopper bins at the main farm.**
  The AGI dryer (commBin48, 5.4M L) and the two 173,500 L liquid tanks next
  to the diesel tanks are gone; both were far too big for a 175-acre farm.
  In their place: a row of five base-game AGI 3605 flat-bottom bins south
  of the yard (`preplaced_binRow1`-`5`, 13 m apart, 5 x 501,500 L =
  2,507,500 L) and two base-game AGI 1805 hopper bins where the tanks stood
  (`preplaced_hopperBin1`-`2`, 125,000 L each, for seed or fertilizer).
  Every bin is its own storage, filled by auger and emptied from its own
  outlet, the way a farm this size actually runs. The old herbicide tank
  (`herbicideTank1630`) is unregistered and its files removed. All the bins
  are owned with farmland 59.

  **Save compatibility:** meant for new games. Existing saves keep the dryer
  and tanks from their own placeables list; whether the new bins show up in
  an existing save is untested.

- **Dealership lot: chain-link fence and more yard lights.** Galvanized
  chain-link (base game US fence 08) runs along the field edge beside
  Manvel Implement, placed in GIANTS Editor with the SplineToolkit script;
  the front of the lot stays open to the road. Three more base-game
  floodlights light the lot (`preplaced_floodLight1_*`, each with its own
  `placeables.xml` entry).

  **Save compatibility:** the fence is scenery and shows up in existing
  saves. The new floodlights are placeables, so like the bins they are
  meant for new games; existing saves keep their own placeables list.

- **Beehives at the Farmers Market.** Five base-game wooden hives
  (`beehiveGeneric01`, referenced from `$data`) along the tree line beside
  the market, a local touch: North Dakota leads the US in honey. They're
  scenery, not working hives.

  **Save compatibility:** safe, scenery only.

- **Lime and fertilizer silo at the Manvel Cooperative.** A full base-game
  Lime Station (`preplaced_limeStationCoop`, vanilla `limeStation.xml`,
  registered in `storeItems.xml`) in line with the co-op's liquid
  fertilizer and herbicide tanks, so the west side of the map has its own
  bulk lime and dry fertilizer at the same 80% price as the barge. Unlike
  the barge chute, nothing hangs over the loading spot, so spreaders with
  hinged covers fit. Some pallets and crates by the road for decoration.

  **Save compatibility:** the silo is a placeable, so like the other new
  placeables it's meant for new games.

- **Street lights and more fencing.** Base-game street lights
  (`streetLamp02`, `streetLight01`) at intersections, and more base-game
  US fence runs (fence 07 and chain-link fence 08). All scenery references
  to `$data`; the lights switch on at night by themselves.

  **Save compatibility:** safe, scenery only.

### Changed
- **US Mailboxes is no longer required.** It was a hard dependency for a
  single decorative mailbox at the main farm. That mailbox is now the base
  game's own rural letterbox (`letterBox06` from mapUS, a scenery
  reference), and `FS25_US_Mailboxes` is gone from `modDesc.xml`, the
  README and the install page. Required mods are down to two: Grain Silo
  System and Liquidstorage, both for the co-op. `assets/mainFarm/mailboxWrapper.xml`
  and its `storeItems.xml` / `placeables.xml` entries are removed.

  **Save compatibility:** existing saves still list the old mailbox
  placeable; it fails to load with a warning in the log and drops out.
  Nothing else is affected.

- **Smaller starting fleet.** The old one was sized for a couple thousand
  acres and the starting farm is about 175 cropped acres, so there was
  nothing to grow into. `map/config/vehicles.xml` now starts you with:
  Case IH Puma 185 (was a Puma 260) and a Challenger MT645 in place of the
  Magnum; a Massey Ferguson 8570 with its 6 m header and header trailer in
  place of the Axial-Flow 7160, TerraFlex 28 ft and Nardi cart; a John Deere
  980 field cultivator (new, so the Maestro has worked ground to plant into);
  the Maestro 9.75 RX without the fertilizer unit and without the Partner
  1600 FT front tank; a Hardi MEGA 1200L (24 m) in place of the AEON 5200;
  and an International Transtar II in place of the Mack Anthem, still pulling
  the Lode-King triple-hopper. The J&M grain cart is gone. The no-till drill
  and the pickup stay. All base game except the drill. New vehicles reuse
  the old parking spots in the yard; the Transtar is placed so its fifth
  wheel lines up with the hopper trailer, which spawns hitched as before.
  Component offsets for the Challenger, 980 and MF 8570 come from Riverbend
  Springs' own starting fleet. The website's starting-farm page lists the
  new fleet.

  Then laid out in a real save: positions, rotations and configurations now
  come straight from a fresh game with the fleet parked by hand, and the
  start adds a Quicke Q4M loader with pallet fork (fits the Puma), a Case IH
  1,000 kg weight and two big bags of seed. Runtime state (fuel, dirt, wear,
  AutoDrive/Courseplay settings) is stripped, as before.

  Relaid again from the test save (savegame3): the Challenger now starts
  at the bin row, hitched to a new AGI Westfield MKX 13-94 swing-hopper
  auger (`auger1`) that fills the bins, and an AGI Westfield UTX 44
  conveyor (`conveyor1`) is added for loading out of them. Both base game.
  Yard attachments added from the same save: an Albutt loader bucket
  (`bucket1`), a Quicke dual big-bag lifter (`bagLifter1`, so the starting
  seed bags can actually fill the drill and planter) and a Samasz Jump 320
  snow blade (`snowBlade1`). All base game.

  **Save compatibility:** existing saves are unaffected; `vehicles.xml` is
  only read when a new game starts with the starting farm. Not yet tested
  from the template itself: start a fresh New Farmer game and check that
  everything spawns where it was parked and the truck and trailer come in
  hitched.

- **New map preview, and a better loading screen.** FS25 has no separate
  loading-screen image for mod maps: it fills the loading screen with the
  map's `preview.dds`, cropped to a wide strip from the bottom of the square.
  The old preview had the combine and grain cart in the middle, so the
  loading screen only showed bean stubble and the front of a tractor.
  `preview.dds` is now the farmstead-at-sunrise shot from the website, set
  at the bottom of the square so the strip shows the horizon, the barn and
  the bins, with the sky extended above it for the map-select tile. Same
  format as before (2048 square, DXT1, 12 mipmaps).

  **Save compatibility:** no effect on saves.

- **The dealership has a real Case IH sign.** The building still carried
  the base game's made-up "Axle's Tractor Center" branding. The dealer is
  now Manvel Implement. The old name was modelled as raised 3D letters, so a
  new texture can't change what it says; that lettering (`logo_lod` in
  `vehicleTrader.i3d`) is now hidden and replaced by flat white sign boards:
  the IH mark, "Manvel Implement" and the Case IH wordmark on the two
  lettered walls, and an IH badge on the back wall. The new texture keeps
  the vanilla atlas layout, so the painted wall decals (door labels, the
  "Sales - Service - Parts" strips, the logos on the garage walls) pick up
  the new name too. The Case IH art comes from the game's own
  `store/brands/brand_caseIH.dds`. New files in
  `assets/vehicleDealer/textures/`; the website's map page names the
  dealer.

  **Save compatibility:** safe, visual only. The dealership is a preplaced
  placeable, so existing saves pick up the change on load.

### Fixed
- **No more mud strip around the fields.** maps4fs painted `mudDark` 1-7 m
  past every field polygon (about 52 ha map-wide). The inner 1-3 m was bare
  mud, and the meadow on the outer part showed up brown because FS25 tints
  grass foliage by the terrain under it. That apron is now the `grass`
  texture, with meadow (18.6 ha, same growth state as the existing roadside
  meadow) planted on the bare part right up to the field edge. Field soil
  that leaked more than 0.5 m past a polygon is cleared (1.4 ha). Nothing
  inside a field changes. New `tools/fieldEdges/` (script, README and a
  small GDM codec that round-trips the density maps byte for byte).

  Also filled the bare grass elsewhere: 1.15 ha of grass-textured ground
  with no foliage at all (road edges, river bank lines, the co-op yard, the
  farmHouse04 yard, plus many specks) now has greenMiddle meadow too
  (`tools/fieldEdges/fill_bare_grass.py`). Yards may need a hand tidy in GE
  where meadow pokes through placeables.

  **Save compatibility:** safe. Existing saves pick up the grass texture
  but keep their own density maps, so the new meadow only appears on a
  new save. A save's bare strip can be filled in by mowing/sowing grass,
  or just left as it is.

- **Farmlands 41 and 42 touch now.** A strip of about 30 m between them
  (in-game x 2232-2267, z 3121-3567) was left unowned in
  `manvel_parcels.osm`; the parcels now meet, and the strip (about
  0.63 ha) is split between them, with slivers taken from lots 61 and 65
  at its ends.

  **Save compatibility:** safe. No farmland ids change; owned farmlands
  away from 41/42/61/65 are untouched, and owning 41 or 42 now includes
  its share of the strip.

## [0.8.2.0] - 2026-12-01

### Added
- **AutoDrive network ships with the map.** `AutoDrive_init_config.xml` in
  the mod root, which AutoDrive loads into any new save: 3,897 waypoints
  and 17 markers covering the starting farm and its fields (F21, F25, F32),
  the dealership, the barge, the Farmers Market and the co-op. It's the
  hand-built network from August, which no release actually shipped (it
  was excluded from the zip, then dropped from the repo). It has none of
  the map-spanning links reported in #1, which come from AutoDrive's own
  generated network. The README tells players to answer No when
  AutoDrive offers to generate one on a new save.

  **Save compatibility:** safe. AutoDrive only loads it into saves that
  have no AutoDrive network yet.

### Changed
- **Precision Farming, [TR] PF Configurator and [TH] Row Crop System are
  now optional.** They're no longer `<dependency>` entries in
  `modDesc.xml`; the README and mod description list them as recommended.
  Tested both ways on 2026-12-01: with all three off the map loads and
  plays as a regular FS25 map, and the game quietly skips the soil-map,
  `thPFConfig` and row-crop data. With them on, the Configurator still
  loads Manvel's own soil map. Asked for in #1, for lower-end PCs.

  **Save compatibility:** safe. A save started with the mods should keep
  running with them; switching them on or off mid-save is untested.

- **Farmland (property) boundaries redrawn from hand-drawn parcels.** The
  farmland layer is now built from `manvel_parcels.osm`, parcels drawn in
  JOSM, placed into game coordinates with the same rotation maps4fs used
  (`tools/farmlandParcels/`). Parcels run out to the map edges, every field
  sits wholly inside its own farmland, and farmland no longer spills across
  public roads (36 and 43 deliberately span a private drive). The vehicle
  dealer, Farmers Market and barge terminal are unowned public land; the
  co-op (64) is hidden from the farmland screen; the BGA (52) stays
  buyable. Farmlands 66, 67 and 70 are gone; new meadow farmlands 72, 73
  and 74 line the east edge. Prices regenerated from soil data.

  **Save compatibility:** not fully safe. Owned farmlands keep their id
  but their boundaries move, and anything owned in 66, 67 or 70 is lost.
  Start a new save, or re-check owned land after loading an old one.

### Fixed
- **Release download is named `FS25_Manvel_4X.zip`.** Releases used to
  attach the version-tagged build (`FS25_Manvel_4X_0.8.0.3.zip`). FS25 only
  accepts mod zip names made of letters, digits and underscores, so players
  had to rename it before the map would work (reported in #1). `BUILD.md` now uploads the unversioned zip;
  the README tells holders of older downloads to rename theirs.

  **Save compatibility:** safe — packaging only.

- **Field numbers sit inside their fields, and every field teleport lands
  on the field.** maps4fs left each field's `nameIndicator` and
  `teleportIndicator` at the field origin, which is the first vertex of
  its outline, so map labels sat on field corners and 12 of 40 landed
  outside their field. `field32`'s label and teleport were 651 m off the
  west edge of the map (reported in #1 as "Field ID 10 is entirely off the
  map"). Labels now sit at each field's most interior point; the 9
  teleports that were outside their field moved 3 m inside it. New
  `tools/fieldLabels/fix_field_labels.py` does this and can be re-run
  after adding or regenerating fields.

  **Save compatibility:** safe — label/teleport positions only.

## [0.8.1.0] - 2026-11-30

### Fixed
- **Meadow grass is now a real crop, so plows clear it and mowers cut it.**
  Merging fields left the meadow strip standing on freshly plowed ground,
  and no amount of re-plowing or cultivating removed it. Cause: the game
  log showed `MEADOW` was never loaded as a fruit type on Manvel
  (`Invalid fruit type 'meadow'` from Precision Farming), while other
  maps load it fine. `map.xml` points `<fruitTypes filename=...>` at
  `map/config/fruitTypes.xml`, and when that attribute is set the game
  ignores inline children, so the meadow entry copied from base `mapUS`
  (which has no filename attribute) never took effect. And
  `fruitTypes.xml` itself is generated from the base game's
  `maps_fruitTypes.xml`, which leaves meadow out because `mapUS` adds it
  separately. The painted meadow rendered, but as foliage the game didn't
  know was a crop. `MEADOW` is now in `fruitTypes.xml` (plus the `MOWER`
  category), the dead inline block is gone from `map.xml`, and
  `tools/manvelCrops/build_manvel_crops.py` re-adds both so a rerun keeps
  them.

  **Save compatibility:** safe — no density-map, field or farmland data
  changes; existing saves' meadow becomes plowable/mowable on next load.

- **Tippable material limit raised from 63 to 127 height types.** With a
  typical mod list the map's 63 slots filled up before
  `pdlc_strawHarvestPack` loaded, so Straw Harvest refused to load and
  closed the save (`addDensityMapHeightType ... maximum number (63)`); the
  same overflow silently dropped `OAT_DRY`, `CORN_DRY`, `HAY_PELLETS` etc.
  from other mods. `map.xml` now sets `<densityMapHeightTypes
  numChannels="7"/>` and `map.i3d`'s `terrainDetailHeight` layer matches
  (14 channels, `combinedValuesChannels="0 7 0"`, `heightFirstChannel="7"`)
  — the same values ThundR's Riverbend RCS uses. The map ships no
  pre-placed heaps, so `densityMap_height` was regenerated empty in the
  new layout.

  **Save compatibility:** existing saves store tipped heaps in the old
  12-channel layout; expect heaps already on the ground to be lost.
  Everything else is unaffected.

### Changed
- **Docs.** README gains a "Working the ground" section (how to merge
  fields, where to buy solid lime, the 127-material limit) and a note on
  why Liquid Lime is no longer required. BUILD.md documents the
  one-release-branch / one-PR workflow and moving `[Unreleased]` at bump
  time. CLAUDE.md records the fruit-type, height-type and `.gdm`
  channel-count traps hit while fixing this release.

  **Save compatibility:** n/a — documentation only.

### Removed
- **Liquid Lime integration and dependency.** `FS25_Liquid_Lime` is no
  longer required. Removed: the co-op's liquid lime buy point
  (`assets/manvelCoop/liquidLimeBuyPoint.xml`, its `storeItems.xml` and
  `placeables.xml` entries, and its preplaced node in `map.i3d`), the
  `LIQUIDLIME` `<sprayTypeMapping>` in `map.xml`'s `<thPFConfig>`, and the
  README/modDesc listings. Reason: Liquid Lime 1.3.x now does its own
  Precision Farming lime mapping, and it collides with the [TR] PF
  Configurator's — both temporarily swap `FillType.LIME` inside the same
  sprayer update, the log floods with `invalid argument "constantKey"
  (LIME)` and solid lime stops being selectable until restart (issue #2,
  items 1 and 2). The configurator registers LIQUIDLIME on its own from
  the spray type's `type="LIME"`, so dropping the map-side mapping alone
  doesn't stop it (tested). Solid lime is still sold at the lime station
  by the barge terminal and as pallets at the co-op warehouse.

  **Save compatibility:** existing saves lose the co-op liquid lime tank
  (its saved placeable entry no longer matches anything on the map).
  Liquid lime already in vehicles needs the Liquid Lime mod to stay
  installed; it still works as a standalone mod with its own silo, it's
  just no longer part of the map — and running it alongside the PF
  Configurator will still hit the conflict above.

## [0.8.0.3] - 2026-09-01

### Fixed
- **The map now ships its three GIANTS Editor terrain caches**
  (`map/map.i3d.terrain.lod.type.cache`, `.nmap.cache`, `.occluders.cache`,
  ~71MB together). This is the fix for the "map takes forever to load" /
  apparent-hang reports. GIANTS ships these caches with every base map;
  Manvel's were gitignored and stripped from the release zip on the theory
  that the engine regenerates them on load. It does — but for a 4096
  terrain that means rebuilding a full-resolution normal map, LOD-type map
  and occluder set from the heightmap on every single load, and on an Apple
  M3 Pro that took 10–15 minutes. Confirmed by timestamp correlation: in
  every logged stall the freeze began within 40ms of the
  `Warning: Missing terrain occluder cache` line, and the base game's
  Riverbend Springs — which found its shipped caches, no warning — loaded on
  the same Mac, in the same process, in 42 seconds.
  Every player downloading the release was paying this cost on every load,
  not just the Mac; fast desktops just absorbed it in seconds.
  `.gitignore`, `.gitattributes` (now LFS-tracked) and
  `tools/build_release.py` all updated; `CLAUDE.md` documents the
  edit-in-GE → save → commit-the-caches workflow.

  **Save compatibility:** safe — no scene graph, config or terrain data
  changes; the caches are derived from terrain that hasn't changed.

- `background_terrain.i3d`'s blend mask now loads as a DXT1-compressed DDS
  with a baked 12-level mip chain (`background_terrain_mask.dds`, 2.8MB)
  instead of a raw PNG. This supersedes an earlier attempt in this same
  unreleased window that produced an *uncompressed* DDS — that was wrong:
  GIANTS' `Texture ... raw format.` performance warning fires on
  uncompressed textures specifically, so the uncompressed version kept the
  warning firing (confirmed three times in the GIANTS Editor console) while
  inflating a 23KB PNG into a 16.8MB raw texture. DXT1 (RGB, no alpha) is
  the correct variant here: the mask carries the two projected-grass blend
  weights in R and G and leaves B unused.
  `tools/backgroundForest/build_background_terrain_mask.py` packs it
  automatically as its last step.

  Note the earlier entry also credited this texture as the likely cause of
  a multi-minute load hang on an Apple M3 Pro. That was wrong and is
  retracted — see "Load time investigation" below.

  **Save compatibility:** safe — texture format change only.

- Procedural placement rule `gen_river_ground` had `frequency="0.000000"`
  on its `scatterInPerlinNoise.lua` script. A Perlin scatter sampled at
  `position * 0` returns one constant value for the whole map, so the noise
  gate wasn't gating anything — the SAND scatter along `PG_river` was
  uniform rather than varying. Now `0.400000`, matching the sibling
  `gen_forest_foilage` rule.

  **Save compatibility:** safe — no scene graph, farmland, field or
  placeable changes. Riverbank sand distribution may look different.

### Changed
- Reverted the temporary diagnostic edits that were committed during the
  load-time investigation (commits `b38d805`, `fc321d9`, `925caa1`): both
  forest groups and the traffic system's `onCreate` UserAttribute are
  active again, the two river procedural placement rules are re-enabled,
  and `background_terrain` is back to its decimated mesh plus grass-blend
  custom shader. Map content is functionally back to its `0.8.0.2` state.

  **Save compatibility:** safe — restores previously shipped content.

### Load time investigation

A long load / apparent hang reproduced on an Apple M3 Pro (18GB unified
memory) but never on a Ryzen 9800X3D / RTX 5070 Ti desktop. Recorded here
because eliminating these cost a great deal of testing and none of them
should be re-tested without new evidence.

Ruled out, each by direct measurement:

- **Trees.** The map's 31,353 trees are not the cause. A run with both
  forest groups commented out (`NumTrees 0`) still took ~19 minutes, while
  the base game's Riverbend Springs — 13,174 trees — loaded on the same
  Mac, in the same process, ten minutes later, in 42 seconds.
- **Traffic system, background terrain mesh, background terrain shader,
  procedural placement.** Each disabled or reverted independently; no
  effect. Procedural placement in particular runs *inside* the `map.i3d`
  load, which completes in ~5s when the stall doesn't fire.
- **Row Crop System.** RCS creates all five of its 16384x16384 info layers
  in 14ms on the Mac — faster than the desktop's 77ms.
- **Rolling back weeks of commits.** No effect, which is itself the
  strongest evidence the cause was never in map content.
- **Lowering the Mac's graphics settings** (`game.xml` quality preset and
  view distance coefficients). No effect.

What the evidence showed: one large stall that landed at a *different*
point in asset loading each run — 895s between two tree files in one run,
703s between two placeable files in another — on identical content, with
the `map.i3d` parse itself at 5,051ms on the Mac when it didn't fire,
versus 5,157ms for the base game map. The stall location moved because it
wasn't tied to the file being loaded; it was tied to the terrain cache
regeneration running alongside the load. Resolution: the missing terrain
caches, above. The lesson worth keeping is the diagnostic one — the base
game map as a control on the same machine in the same process was what
separated "this machine" from "this map" in one run, after a full day of
content bisection couldn't.

## [0.8.0.2] - 2026-09-01

### Fixed
- Added the missing `FS25_0_THRowCropSystem` ("[TH] Row Crop System")
  dependency to `modDesc.xml`. Manvel is built on and advertises the Row
  Crop System, but the mod itself was never declared as a dependency — it
  overwrites core sowing/harvest functions (`FSDensityMapUtil.updateSowingArea`,
  `getFruitArea`, `SowMission.getPartitionCompletion`, etc., confirmed by
  reading its actual source) to make row-crop planting behave like row-crop
  planting at all. Without it, the map's row-crop foliage/density-map data
  just sits there unused and planting behaves like a normal, non-row-crop
  map — silently, with no error, same failure mode as the earlier missing
  Precision Farming dependency.
- `modDesc.xml`'s dependency on `FS25_0_THPFConfigurator` updated to
  `FS25_0_TRPFConfigurator`. ThundR renamed the mod itself (now
  "[TR] Precision Farming Configurator") in v1.2.0.5 (August 2026) — the
  filename changed, XML config syntax didn't. Confirmed via a player's own
  `log.txt`: their mods folder had `FS25_0_TRPFConfigurator` (the current
  official download) available, but our old dependency string still
  demanded the retired `FS25_0_THPFConfigurator` name, so the game reported
  it missing even though the correct mod was installed. This was the real
  cause behind the "requires FS25_0_THPFConfigurator.zip" reports — not a
  filename mismatch on the player's end.

### Changed
- `README.md`'s "You'll also need" section and `modDesc.xml`'s in-game
  description both updated: now list seven required mods instead of six
  (adding Row Crop System), both pointing at ThundR's actual FS25 Downloads
  collection on Patreon, with a callout explaining the
  THPFConfigurator→TRPFConfigurator rename so anyone still holding an
  older download knows to delete it and grab the current
  `FS25_0_TRPFConfigurator.zip` instead.

**Save compatibility:** safe for existing saves once the correct mod files
are installed — these changes only affect which filenames `modDesc.xml`
looks for, nothing in the map itself. Players need
`FS25_0_TRPFConfigurator.zip` (not the old `THPFConfigurator` name) and
`FS25_0_THRowCropSystem.zip` both present in their mods folder before
loading.

## [0.8.0.1] - 2026-09-01

### Added
- Map-owned `PROPANE` fill type (`map/config/fillTypes.xml`), so the map no
  longer relies on a third-party mod to register it.
- `assets/manvelCoop/propaneBuyPoint.i3d` — a new propane buy point built
  entirely on the vanilla GIANTS `gasTankSet` prop that ships with the base
  game, replacing the one bundled with the `FS25_WesteelSiloSystem`
  dependency. It now shows two tanks (scaled 1.5x) instead of one, ringed
  by a safety-post perimeter built from the vanilla `fence10` post prop —
  matching the twin-tank-plus-fence layout the original mod's own asset
  used, just built on first-party geometry instead.

### Changed
- `assets/manvelCoop/propaneBuyPoint.xml` now points at the new local
  `.i3d`, uses a vanilla store icon, and updates its `i3dMappings` node
  paths to match the new scene hierarchy.
- `map/map.i3d`'s propane station reference now points at the new local
  asset instead of `FS25_WesteelSiloSystem/propaneBuyPoint.i3d`.

### Removed
- `FS25_WesteelSiloSystem` ("AGI Westeel Silo System") dependency from
  `modDesc.xml` and `README.md` — its ModHub listing is currently
  unreachable, which blocked new players from getting the map running at
  all ([#1](https://github.com/smokewaterdev/FS25_Manvel_4X/issues/1)).

**Save compatibility:** safe. The propane placeable's `uniqueId` in
`placeables.xml` is unchanged, so existing saves should pick up the new
asset in place without needing a fresh start.

### Fixed
- Added `FS25_precisionFarming` and `FS25_0_THPFConfigurator` to `modDesc.xml`'s
  `<dependencies>` (and updated the in-game description/README to match).
  Both were already wired up correctly in `map/map.xml`
  (`<thPFConfig>`/`<precisionFarming>`), but without the `modDesc.xml`
  entries, players who didn't happen to already have them installed got no
  prompt to grab them - Precision Farming and RCS silently didn't work for
  them. Manvel now requires six dependencies instead of four.

## [0.8.0.0]

Starting point — first version tracked in this changelog. Never published,
so no prior version history to reconcile against. When you cut the first
GitHub Release/tag, add the date to this heading (`[0.8.0.0] - YYYY-MM-DD`)
and move on to a fresh `[Unreleased]` section for whatever comes next.
