---
title: Yields and crop prices
parent: Dev journal
nav_order: 10
---

# Yields and crop prices
{: .no_toc }

1. TOC
{:toc}

## How far off the base game was

Land on Manvel was already priced from real soil and real county sales ([Soil map and land prices]({{ site.baseurl }}/journal/soil-and-land/)). Crops were still the base game's, so we lined them up against North Dakota numbers.

**Prices.** Converting the game's per-liter prices to bushels with each crop's in-game weight, in late 2026 on Normal:

| Crop | Base game, Normal | Real local cash bid, late Oct 2026 |
|---|---:|---:|
| Spring wheat | ~$17–26/bu | ~$5.84–5.92 |
| Soybeans | ~$35–87/bu | ~$11.60–11.80 |
| Corn | ~$13–29/bu | ~$3.55–3.80 |

Three to five times real, with seasonal swings of up to 2.5× (soybeans, February to July) where real seasonal moves are more like 10–20%. We confirmed the Normal multiplier on the in-game price screen: every price shown is the base price × that month's factor × 1.8.

**Yields.** With Precision Farming, a well-managed field harvests twice the crop file's base yield. At that, the base game's wheat came out at 3.7 times the Grand Forks County average, canola 3.4 and soybeans 2.7; oats, corn and sunflowers were the closest, at 1.5 to 1.6.

**Inputs.** Seed, fertilizer and herbicide for a wheat acre cost about four times NDSU's budget, corn about 1.7 times; diesel was $1.50 a liter, about $5.70 a gallon.

## Two passes

Version 0.9.1.1 got the *ratios* right and kept the base game's income: yields at 1.17 times the county, prices at about 5.4 times real on Normal. Crops ranked the way they do here, but everything else was still base game, so it was a reshuffle of base-game money.

Version 0.9.2.0 drops the scaling. Yields, prices and inputs are real, and only the base game's own difficulty multiplier sits on top. Machinery and wages stay base game, which by late 2026 is close to real for most equipment, so a farm now pays for itself on something like a real timescale.

## Yields

`tools/cropEconomy/build_crop_economy.py` sets each crop's base yield from its real average. Precision Farming's yield map runs 50–125%, and 100% is twice the base yield: the base plus the full management bonus. The soil zones top out at 125%, 100%, 90% and 80% ([Soil map and land prices]({{ site.baseurl }}/journal/soil-and-land/#the-problem-with-four-soil-types)).

From 0.9.2.0 to 0.9.3.0 the base yield was half the real average, so 100%, a *perfectly* managed sandy-loam field, was the county average. That was the wrong reading of a county average, which is ordinary farmers on every kind of ground. Since 0.9.4.0 the base yield is half the real average divided by 0.85, so 85% on the yield map is the county average:

- **Soil needs no correction.** Sampled under the fields, Manvel's cropland is 46% silty clay (0.9), 26% sandy loam (1.0), 22% loam (1.25) and 7% loamy sand (0.8), which averages to 1.00.
- **Management does.** In the game's own bonus split (FS22 values: fertilizer 45%, weeds 20%, plowing 15%, lime 15%, mulching and rolling 2.5% each), two fertilizer passes, weed control, the plow bonus and lime half the time come to about +87% of the possible +100%; one pass and no lime about +79%. 85% sits between them.

A perfectly managed sandy-loam field now harvests 118% of the county average, prime loam 147%. Yields are up 18% on 0.9.3.0; prices and inputs are unchanged.

We checked that reading against a real harvest: a soybean field on a 0.9.1.1 save showed 78% on the yield map and 4.3 t/ha in the combine, and 78% × 2 × that version's 2.72 t/ha base comes to 4.25.

The averages:

| Crop | Real yield | From |
|---|---:|---|
| Spring wheat | 55.8 bu | NASS, Grand Forks County, 2021–23 and 2025 (2024 not published) |
| Barley | 75 bu | NDSU North Valley budget (malting) |
| Oats | 107 bu | NDSU North Valley budget |
| Canola | 1,845 lb | NASS, Grand Forks County, 2021–24 (2025 not published) |
| Corn | 146.2 bu | NASS, Grand Forks County, 2021–25 |
| Soybeans | 34.6 bu | NASS, Grand Forks County, 2021–25 |
| Sunflowers (oil) | 2,020 lb | NDSU North Valley budget |
| Sugar beets | 28.8 t | American Crystal, 2020–24 crops |
| Potatoes | 327 cwt | NASS, North Dakota, 2021–25 |

NDSU's North Valley budget covers Grand Forks, Pembina and Walsh counties and uses 2018–2024 averages with the best and worst years dropped. NASS doesn't publish beets or potatoes for Grand Forks County; American Crystal's whole-co-op average is the closest local beet number, and potatoes use the state average.

Yields convert to liters by weight, with the game's own density for each crop. Chopping or mowing goes through a fixed conversion from grain yield, so those were scaled the opposite way: silage and straw from a field come out the same as in the base game.

## Sell prices

The same script writes the crops' price entries into the map's own `fillTypes.xml`. FS25 lets a map replace a base-game fill type of the same name; other published maps do the same.

- **Grain and oilseeds:** NDSU Extension's 2026 market prices for the North Valley: spring wheat $5.81/bu, barley $4.97, oats $2.53, corn $3.75, soybeans $9.77, canola $19.70/cwt, oil sunflowers $21.20/cwt.
- **Sugar beets:** $71.47 a ton, the mean of American Crystal's final net payments for the 2020–2024 crops ($60.58, $64.98, $70.63, $83.18, $78.00). The 2025 crop is forecast at $43.85, so a bad year is a real possibility, but a forecast isn't a payment.
- **Potatoes:** $12.20/cwt, North Dakota's average price received in the years NASS published one we could find (2021, 2022, 2025).
- **Cut sugar beets** keep the base game's ratio to whole beets.

Prices are real on Hard. Each crop gets a seasonal curve, lowest in its Manvel harvest months, rising for eight months and easing back over four, ±7%, scaled so the year averages to the real price. That's a stylized storage carry, not fitted to a price series. Sugar beets get a flat price: growers are paid on the co-op's schedule, not by when they deliver.

## Input prices

Inputs are the hard part, because FS25 has one product where a real farm has dozens. The script sets each price so the county's typical acre costs what NDSU's North Valley budget says, weighting crops by Grand Forks County acres (2022 Census of Agriculture: soybeans 166,000, wheat 121,000, corn 92,000, barley about 11,000, sunflowers and oats under a thousand). Canola, beets and potatoes aren't published for the county and are left out of the weighting.

- **Seed.** One price for every crop: total seed dollars over total seed liters, using each crop's in-game seeding rate. It comes to $0.70 a liter. Per acre it overcharges small grains (wheat $88 against NDSU's $26) and undercharges corn ($15 against $95) and canola. Making each crop right would mean changing the game's seeding rates, which changes how often a seeder needs filling; we didn't.
- **Fertilizer.** Precision Farming says how much nitrogen each crop removes per harvest (wheat 160 kg/ha on sandy loam, corn 120, soybeans 10) and how much nitrogen a liter of fertilizer carries (0.27 kg solid, 0.39 kg liquid). NDSU's fertilizer dollars over PF's nitrogen removal, acre-weighted, comes to $2.01 per kg of nitrogen, which includes the phosphorus and potassium NDSU budgets alongside it. That gives $0.54 a liter solid and $0.78 liquid. The nitrogen alone, at NDSU's $0.58 a pound, would be $1.28 a kg.
- **Herbicide.** The game sprays 292 L/ha of herbicide mix per pass. NDSU's acre-weighted herbicide cost, $31.50 an acre, over that comes to $0.27 a liter.
- **Lime.** $40 a ton, the middle of 2025 extension and custom-rate ranges for bulk ag lime, at the game's 1.2 kg per liter: $0.053 a liter. Valley soils rarely need it.
- **Diesel.** NDSU's 2026 farm diesel price, $2.55 a gallon: $0.67 a liter.

## What changed for players

On Normal, a sandy-loam acre at 100% on the yield map:

| Crop | Base game | 0.9.1.1 | 0.9.2.0 | 0.9.4.0 |
|---|---:|---:|---:|---:|
| Corn | $5,140 | $6,960 | $990 | $1,160 |
| Sunflowers | $5,100 | $5,440 | $770 | $910 |
| Barley | $4,380 | $4,740 | $670 | $790 |
| Canola | $5,100 | $4,620 | $650 | $760 |
| Soybeans | $5,120 | $4,300 | $610 | $720 |
| Spring wheat | $4,370 | $4,120 | $585 | $690 |
| Oats | $4,420 | $3,440 | $490 | $580 |

Gross income from grain drops to an eighth to a fifth of the base game's. 0.9.4.0 lifts a perfectly managed acre 18% by calibrating to typical management (see Yields); an acre at the county average grosses what 0.9.2.0's 100% acre did. Inputs drop too, though less: a wheat acre's seed, fertilizer and herbicide went from about $640 to $250.

## The net-return option we didn't use

0.9.1.1 considered ranking crops by real return over direct costs instead of gross, since that's how farmers actually choose. It would have meant bending prices away from real (soybeans at 3.3 times wheat per bushel, against 1.7 in reality), so we chose a price screen that matches the elevator. With real inputs in 0.9.2.0 the question mostly answers itself: what you pay for seed and fertilizer now differs by crop, so net returns differ too, if not exactly as they do here.

## What's still not real

- **One seed price.** As above. Corn and canola are cheap to plant and small grains expensive.
- **Missing costs.** No drying charge for corn or sunflowers, no fungicide or insecticide, no crop insurance. The co-op charges real storage, 4¢ a bushel a month (North Dakota elevators run 3.5–5.5¢); farm bins are free. Corn gains the most from that.
- **Sugar beets and potatoes** carry real yields and prices but almost none of their real costs: seed potatoes, fungicide programs, storage, and for beets the co-op's processing share. They out-earn grain by far more than in reality.
- **Contracts**: field contracts are set in `map/map.xml`'s `<missions>` block. GIANTS' default per-hectare rates were sized against its own crop values (a $2,500/ha harvest contract next to a roughly $3,000/ha wheat crop), so each harvest rate is 2,500 × that crop's Manvel-to-base value ratio (wheat $395, corn $570, soybeans $350) and other field work is the default × 0.17, the grain and oilseed average. That keeps contracts in proportion to farming, not at real custom rates: NDSU's 2024 survey has straight-combining small grains at $36.49 an acre, about $90/ha. Mowing, tedding and baling are scaled to grass's value against base (about 2.5%) the same way: mowing $60/ha, tedding $35, baling $55, wrapping $28 a bale.
- **Crops nobody grows here**: sorghum, green beans, peas, red beet, carrots, parsnips, spinach, grapes, olives and poplar have no Grand Forks data, but left at base they paid six to twenty-four times a wheat acre (peas, carrots and grapes over twenty). Each now copies its nearest real relative's yield and price ratios (`ANALOGS` in the script): sorghum like corn, green beans and peas like soybeans, red beet like sugar beets, carrots and parsnips like potatoes, and the rest like the acre-weighted grain and oilseed average (0.47 yield, 0.38 price). Poplar's chips follow its yield, so the woodchip price forestry uses stays base. Cotton, sugarcane and the rices can't be planted here.
- **Grass and hay**: left at base, one cut of hay grossed about 5 times a season of wheat, and grass cuts three times a season. Now a typically managed field's three cuts make North Dakota's average, 1.85 tons of hay an acre, at $68 a ton on Hard (NASS 2025, hay other than alfalfa; alfalfa was 1.9 t at $92, and FS25 has none). Grass base yield is 1.162 L/m² (27% of base), assuming tedding turns windrow into hay liter for liter; hay is $0.00525/L (9.4% of base). Fresh grass, silage, chaff and mixed ration keep their base-game price ratio to hay. Hay now earns about 0.4 times a wheat acre, as it really does. Meadow on the field edges keeps its yield and takes the new prices.
- **Straw**: tied to hay at first, which put it near $58 a ton on Hard against real auction prices around $75-80. It's now priced on its own: wheat straw rounds averaged $77.45 a ton at the Dakota Hay Auction, Corsica SD, on 11 August 2025 (barley and oat straw $75). Pipestone, MN sold wheat straw rounds the same year at $35-38 a bale, which fits that price for a bale of about 900 lb. The price is divided by the average of the base game's monthly factors, so the year-average sale price on Hard is $77.45 a ton.
- **Livestock and greenhouses**: with hay and silage at real prices and milk at base, a cow's feed fell from about a third of its milk to 3%. Pricing milk, eggs and wool at real per-liter prices doesn't fix it, because FS25's animals don't make real amounts: a game cow gives about 150 L of milk a month against roughly 900 for a real one, while a sheep makes about 60 L of wool a month. So animal and greenhouse products take the same factor as the field crops, base × 0.177 (the acre-weighted grain and oilseed yield ratio 0.468 × price ratio 0.378). That keeps the base game's balance between a barn and a field. Milk ends up $0.12/L on Hard against a real $0.48.
- **Animals and DLC types**: the animals' own buy and sell prices, and anything a DLC adds, can't be set from map XML. Animal prices are age curves on the animal system, replaceable only by swapping the whole animals file, and DLC fill and fruit types load after the map's files and overwrite them. So a small script (`scripts/ManvelEconomy.lua`) multiplies them at load from factors the same tool writes: animals × 0.177, like their products; onions (Highlands Fishing) like potatoes, yield ×0.70 and price ×0.91; salmon and trout × 0.177; Straw Harvest pellets like hay and straw; products of DLC productions by the cheapest-recipe rule; any other added crop by the grain and oilseed average. Pig food, a base-game type, is in the XML: its price moves with its ration (GIANTS' 50% corn, 25% wheat and barley, 20% soybeans, 5% roots), ×0.36, and fish food takes the same factor.
- **Production chains**: every recipe in the base game's placeables is read. Each output moves by how much its cheapest recipe's inputs moved, so no recipe beats its base-game margin. The cost is that routes through crops that fell less now lose money: flour follows oats (×0.16), so milling wheat (×0.49) sells for less than the wheat. Sugar ×0.32, canola oil ×0.43, sunflower oil ×0.24, dairy ×0.18. Manure, slurry and digestate keep the base game's ratio to solid fertilizer (×0.34). Wood products don't move, since wood doesn't.
- **Biogas**: electricity and methane are also vehicle fuels, so their prices stay base. The preplaced plant's own XML makes less electricity instead, by the same input rule: silage 1,273 → 119 per cycle, manure and slurry 303 → 103, cut beets 152 → 49. A plant bought from the shop keeps base output.

## Sources

- USDA NASS, [Quick Stats county estimates](https://quickstats.nass.usda.gov/): Grand Forks County yields, 2021–2025; 2022 Census of Agriculture acres.
- NDSU Extension, [Projected 2026 Crop Budgets, North Valley](https://www.ndsu.edu/agriculture/sites/default/files/2026-02/ec1656.pdf) (EC1656): market prices, North Valley yields, seed, fertilizer and herbicide costs per acre, input prices.
- USDA AMS, [North Dakota Daily Grain Bids](https://www.ams.usda.gov/mnreports/ams_3878.pdf): local cash bids used for the comparison.
- USDA NASS North Dakota, [potato summaries](https://www.nass.usda.gov/Statistics_by_State/North_Dakota/Publications/Crop_Releases/Potato_Summary/2023/ND-potsum2309.pdf) and [state overview](https://www.nass.usda.gov/Quick_Stats/Ag_Overview/stateOverview.php?state=North+Dakota): potato yields and prices.
- American Crystal Sugar Company [news releases](https://www.crystalsugar.com/about-our-cooperative/news-media/news/) and annual meeting reports: beet yields and final payments per ton, 2020–2024 crops.
- Precision Farming's `precisionFarming.xml`: nitrogen removal per crop and soil type, nitrogen per liter of fertilizer, yield potential per soil type.
