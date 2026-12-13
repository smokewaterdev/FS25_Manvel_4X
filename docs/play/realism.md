---
title: How real is it?
parent: Playing Manvel
nav_order: 8
---

# How real is it?
{: .no_toc }

1. TOC
{:toc}

Manvel tries to be the real ground northeast of Manvel, North Dakota, as far as FS25 allows. Where the game needs something the real place doesn't have, like a grain barge, we built something that could plausibly be there and said so. Here's which is which. Every number behind it, next to the base game's, is on the [Economy]({{ site.baseurl }}/play/economy/) page.

## Real

Built from real data for this exact area.

| | Where it comes from | More |
|---|---|---|
| **The place** | The farmland just northeast of Manvel, Grand Forks County, ND, and across the Red River in Polk County, MN. The map started from real-world elevation and OpenStreetMap data. | [Around the map]({{ site.baseurl }}/play/map/) |
| **Soil** | USDA soil survey map units, sorted into Precision Farming's four soil zones by how the ground actually performs | [Soil map and land prices]({{ site.baseurl }}/journal/soil-and-land/) |
| **Land prices** | 2026 Grand Forks County auction results, priced parcel by parcel from the soil under it | [Working the ground]({{ site.baseurl }}/play/working-the-ground/#land-prices) |
| **Crop calendar** | NDSU Extension guidance and Red River Valley practice, month by month | [Crops and calendar]({{ site.baseurl }}/play/crops/) |
| **Yields** | Grand Forks County averages (USDA, NDSU, American Crystal for beets). A typically managed field, 85% on the Precision Farming yield map, grows the county average. | [Prices and yields]({{ site.baseurl }}/play/prices/#yields) |
| **Crop prices** | NDSU's 2026 North Valley prices, American Crystal beet payments, North Dakota potato prices. Real on Hard, averaged over the year. | [Prices and yields]({{ site.baseurl }}/play/prices/#crop-prices) |
| **Seed, fertilizer, herbicide, lime, diesel** | Set so a typical acre costs what NDSU budgets for this area | [Prices and yields]({{ site.baseurl }}/play/prices/#inputs) |
| **Anhydrous and propane** | Anhydrous at DTN's November 2026 retail average, $1,011 a ton. Propane at EIA's North Dakota residential price, $1.86 a gallon. | [Prices and yields]({{ site.baseurl }}/play/prices/#inputs) |
| **Hay and straw** | Hay at North Dakota's average yield and price (USDA, 2025). Straw at what wheat straw rounds brought at the Dakota Hay Auction in August 2025, $77 a ton. | [Prices and yields]({{ site.baseurl }}/play/prices/#whats-still-not-real) |
| **Trees** | Species that grow here: American elm, boxelder, bur oak, cottonwood, green ash, basswood | [Around the map]({{ site.baseurl }}/play/map/#where-this-is) |
| **Homesteads** | Several farmyards sit exactly where real homesteads stand | [Around the map]({{ site.baseurl }}/play/map/#homesteads) |
| **Traffic** | At most four vehicles on the gravel at once, at the speeds people actually drive it. Tuned down after feedback from a local | [Around the map]({{ site.baseurl }}/play/map/#traffic) |

## Real, translated into the game

Real numbers, but FS25 can't take them as they are.

- **Soil zone names.** Precision Farming names its soils by texture: loam, sandy loam, silty clay, loamy sand. Read a literal map of the Valley and most of it would be silty clay, PF's poor class, on some of the best farmland in the country. So the four classes stand for how the ground performs, prime down to wet, not for what it's made of.
- **The calendar runs in whole months.** Real planting slips week to week with the weather; the game plants by month.
- **Liters, not bushels.** FS25 measures grain in liters, with its own density for each crop. Conversions go by weight, so bushels, tonnes and dollars are right; a trailer of soybeans holds about 10% more liters than real beans would fill.
- **One seed for every crop.** The game has a single seed fill type, so one price covers all of them. Small grains pay too much for seed, corn and canola too little.
- **Difficulty sets the price level.** Hard pays real prices. Normal pays 1.8× real for everything you sell, the game's own multiplier, and Easy 3×. Contracts get much less of a bump, 1.1× on Normal and 1.2× on Easy; the game fixes those, and a map can't change them. What you buy costs the same on every setting.
- **Hay's year average runs a little high.** Hay is priced at $68 a ton, North Dakota's average, but the base game's seasonal curve for hay averages 10% above its base price, so it sells for about $75 averaged over twelve months. Straw is corrected for its curve; hay isn't yet.

## Plausible, but made up

The game needs places to sell, buy and fix things. The real Manvel area doesn't have all of them where the map needs them, so these are invented. The realism is in the choices: what each one sells, which brand, where it sits.

| | What's real about it |
|---|---|
| **Manvel Cooperative** | Valley towns have a co-op elevator with an agronomy side for seed, chemicals, bulk lime, anhydrous and propane. This one is invented. |
| **Grain barge terminal** | Nobody ships grain by barge from this stretch of the Red River. It's there because it's fun. |
| **Market and Stockyard** | The base-game market, with an animal dealer at a scenery cow barn. In the Valley, animals change hands at sale barns, not the elevator. The hives along the tree line are a nod to North Dakota leading the country in honey. |
| **Manvel Implement** | Invented dealer, real choice of brand: Case IH covers this part of the state. |
| **Biogas plant** | The site is invented. The idea isn't: Grand Forks County raises about 30,000 hogs in a few big barns, and Grand Forks runs a biorefinery on ag byproducts. |
| **River bridge** | Fictional, so the two halves of the map connect. |
| **Starting farm** | Made up, with the machines and bins a farm this size here would plausibly run. |

More on why the sites are laid out the way they are: [Designing the public sites]({{ site.baseurl }}/journal/public-sites/).

## Not real

Where the game or its mods still don't match the Valley.

- **Starting soil pH.** Precision Farming starts prime and moderately limited ground acidic. Real Valley soils are naturally alkaline and rarely need lime. Soil-sample and lime those zones before your first crop. [Working the ground]({{ site.baseurl }}/play/working-the-ground/#lime-fertilizer-and-bags)
- **Missing costs.** No grain drying charge, fungicide or insurance. Storage only costs at the co-op (4¢ a bushel a month on Hard); bins on the farm are free. Corn gains the most from that, and sugar beets and potatoes earn far more than they would on a real farm.
- **Specialty crops.** Sorghum, peas, green beans, red beet, carrots, parsnips, spinach, grapes, olives and poplar aren't grown here, so they're scaled like their nearest real crop rather than measured.
- **Livestock.** Scaled to the field crops, not real. FS25's animals don't produce real amounts (a cow gives about a sixth of a real cow's milk), so real prices per liter wouldn't mean a real income. Instead milk, eggs, wool and honey sell at the base-game price × 0.18, the same factor grain and oilseeds sit at against the base game, and the animals themselves cost and sell for that same 0.18 of their base-game price. Livestock keeps the base game's balance with a field of wheat; the dollar amounts aren't what a real cow or hog costs. Animal transport fees are unchanged.
- **Feed.** Pig food is priced from what's in it: its base price moved by how much corn, wheat, barley, soybeans and root crops moved, so a bag still costs more than feeding your own grain, as in the base game. Mineral feed keeps its base price.
- **Greenhouses and production chains.** Greenhouse crops sell at base × 0.18 like livestock products. Production outputs follow their inputs, using the cheapest recipe, so no chain pays a better margin than in the base game, and some pay much less. The preplaced biogas plant makes less power instead; one bought from the shop keeps base-game output.
- **Crops and products from DLCs.** A map file can't set these, so a script scales them when the map loads, and skips any DLC you don't own. Onions (Highlands Fishing) are scaled like potatoes. North Dakota doesn't grow onions commercially, so there's no local number to use. Salmon and trout, young and grown, are scaled like livestock, and fish food like pig food. Straw Harvest's hay and straw pellets follow hay and straw. Products made from DLC crops (fried onions, onion soup and the rest) follow their inputs like any production. Any other crop a DLC or mod adds gets the grain and oilseed average.
- **Forestry.** Logs, boards, planks and furniture keep base-game prices. They haven't been checked against real timber prices and likely sit above them. Either way, with crops at real prices, timber pays relatively better here than in the base game. Manvel has little timber to cut: shelterbelts and the river woods.
- **Contracts.** Scaled to Manvel's crop values the way GIANTS scales them to its own, not to real custom rates. A harvest contract pays about four times NDSU's custom combining rate, other field work 7 to 15 times its custom rate. Mowing, tedding and baling are scaled to grass and come closer to real, 1.2 to 1.9 times.
- **Machinery and wages.** Base game. Close to real for small and mid-size equipment, roughly 25–40% under real list for the biggest four-wheel drives and combines.
- **Inputs from other mods.** Urea, starter, seed treatment and the like keep their own prices, which may now be several times the map's.

## Playing it real

- **Economy: Hard.** That's real crop prices. Normal is real farming with a price cushion.
- **Precision Farming and the [TR] PF Configurator.** Optional, but the soil zones, yield map and pH are where most of Manvel's realism lives.
- **Lime first.** Soil-sample, then lime the prime and moderately limited ground before the first crop.
- **Grow slowly.** A combine that pays for itself in a season in the base game takes years here, as it does in the Valley. Buy land, run older iron, expand when the numbers say so.
