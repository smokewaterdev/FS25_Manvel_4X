---
title: Prices and yields
parent: Playing Manvel
nav_order: 6
---

# Prices and yields
{: .no_toc }

1. TOC
{:toc}

Manvel runs field crops at real North Dakota numbers: yields, sell prices, and the seed, fertilizer, herbicide, lime and diesel that go into them. It's calibrated for Precision Farming, which is optional but the way this map is meant to be played. Here's what's real, what isn't, and what that does to the pace of the game. Every number side by side with the base game and another popular map is on [Economy]({{ site.baseurl }}/play/economy/).

## The short version

| | On Manvel |
|---|---|
| **Land** | Real. Priced from each parcel's soil, anchored to 2026 Grand Forks County auction results. |
| **Yields** | Real. A typically managed field grows the Grand Forks County average: 85% on the Precision Farming yield map. Manage better or farm better ground and you beat it. |
| **Crop prices** | Real on Hard. Normal pays 1.8× real, the game's own difficulty multiplier. |
| **Seasonal price swings** | Lowest at harvest, about 6% above average by spring or early summer. Sugar beets pay one contract price all year. |
| **Seed, fertilizer, herbicide, lime, diesel** | Real on every difficulty, set so an average acre costs what NDSU budgets for this area. |
| **Equipment, wages** | Base game. Close to real for small and mid-size machines. |
| **Specialty crops** (sorghum, peas, green beans, red beet, carrots, parsnips, spinach, grapes, olives, poplar) | Not grown here, so no real numbers. Each is scaled like its nearest real crop, so none out-earns the Valley's own. |
| **Livestock, greenhouse crops** | Scaled with the field crops, not real: products and the animals themselves at base × 0.18. See [what's still not real](#whats-still-not-real). |
| **DLC crops** (onions) | Scaled like their nearest real crop when the map loads. Onions follow potatoes. |

The result: income per acre is a fraction of the base game's, and machinery takes years to pay off instead of a season. That's the point.

## Land

Every parcel is priced from the USDA soil survey ground under it, from $3,000 an acre for wet river-bottom ground to $9,000 for prime levee ground, with ordinary ground at $6,500. The anchors are real: a March 2026 Grand Forks County auction sold a top tract at $9,500 an acre and a poor one at $3,000. The base game charges a flat $24,000.

The table is in [Working the ground]({{ site.baseurl }}/play/working-the-ground/#land-prices), and how it was built is in [Soil map and land prices]({{ site.baseurl }}/journal/soil-and-land/).

## Yields

Precision Farming's yield map runs from 50% to 125%. At 100% a field harvests twice its crop's base yield: the base plus the full bonus for nitrogen, pH and the rest. A county average is what ordinary farmers get on ordinary ground, not perfect ones, so Manvel sets each base yield so that **85% on the yield map, typical management, is a real Grand Forks County crop**. Two fertilizer passes, weeds controlled and lime now and then gets you there. Perfect management beats the county.

How high you can get depends on the soil zone. PF gives each soil type its own potential:

| Soil zone | PF calls it | Best possible, perfectly managed |
|---|---|---:|
| Prime | Loam | 147% of the county average |
| Normal | Sandy loam | 118% |
| Moderately limited | Silty clay | 106% |
| Wet or flood-prone | Loamy sand | 94% |

Manvel's cropland averages out to normal ground (nearly half of it is silty clay, a fifth prime loam), so across the map the soil zones even out.

Short on nitrogen or off on pH, you land below that. Per acre:

| Crop | Grand Forks average (PF 85%) | Manvel base yield | Base game base yield |
|---|---:|---:|---:|
| Spring wheat | 55.8 bu | 32.8 bu | 103 bu |
| Barley | 75 bu | 44.1 bu | 121 bu |
| Oats | 107 bu | 62.9 bu | 80 bu |
| Canola | 1,845 lb | 1,085 lb | 3,100 lb |
| Corn | 146 bu | 86 bu | 117 bu |
| Soybeans | 34.6 bu | 20.4 bu | 46.8 bu |
| Sunflowers | 2,020 lb | 1,188 lb | 1,620 lb |
| Sugar beets | 28.8 t | 17 t | 18 t |
| Potatoes | 327 cwt | 192 cwt | 276 cwt |

Fully managed, the base game's wheat and canola yielded three and a half to nearly four times the county. Chopping a crop for silage or mowing it for straw gives the same amount as in the base game; those conversions were adjusted to match.

Without Precision Farming, the base game's own bonuses for fertilizer, lime, plowing and the rest lift yields the same way, up to twice base: the same typical management lands on the county average there too, minus the soil zones.

## Crop prices

On Hard you get what a northern Red River Valley elevator pays; Normal multiplies every sell price by 1.8. Year-round averages, before the game's day-to-day fluctuations:

| Crop | Real price (Hard) | Normal | Per 1,000 L, Normal | Base game, per 1,000 L | Lowest months |
|---|---:|---:|---:|---:|---|
| Spring wheat | $5.81/bu | $10.46/bu | $300 | $607 | Aug–Sep |
| Barley | $4.97/bu | $8.95/bu | $279 | $564 | Jul–Aug |
| Oats | $2.53/bu | $4.55/bu | $157 | $958 | Aug–Sep |
| Canola | $19.70/cwt | $35.46/cwt | $469 | $1,086 | Aug–Sep |
| Corn | $3.75/bu | $6.75/bu | $213 | $690 | Oct–Nov |
| Soybeans | $9.77/bu | $17.59/bu | $452 | $1,405 | Sep–Oct |
| Sunflowers (oil) | $21.20/cwt | $38.16/cwt | $294 | $1,211 | Oct–Nov |
| Sugar beets | $71.47/t | $128.65/t | $99 | $316 | flat all year |
| Potatoes | $12.20/cwt | $21.96/cwt | $363 | $408 | Sep–Oct |

Grain prices are NDSU Extension's 2026 planning prices for the North Valley. Sugar beets are American Crystal's average final payment for the 2020–2024 crops; potatoes are the North Dakota average.

Storing grain pays a little: each crop is lowest in its harvest months and its best month pays about 13% more. The base game moved some crops by half or more through the year.

## Inputs

Buy prices aren't scaled by difficulty, so these are real on Normal too:

| Input | Manvel | Base game | Set from |
|---|---:|---:|---|
| Seed | $0.70/L | $0.90/L | NDSU seed cost per acre, averaged over the county's crop mix |
| Fertilizer (solid) | $0.54/L | $1.60/L | NDSU fertilizer cost per acre ÷ the nitrogen PF says each crop removes |
| Liquid fertilizer | $0.78/L | $1.20/L | Same cost per kg of nitrogen as solid |
| Anhydrous ammonia | $0.69/L | not in base game | DTN retail, November 2026: $1,011 a ton, $0.62 a pound of N |
| Herbicide | $0.27/L | $1.20/L | NDSU herbicide cost per acre, one pass |
| Lime | $0.053/L | $0.225/L | $40 a ton |
| Diesel | $0.67/L | $1.50/L | $2.55 a gallon (NDSU 2026) |
| Propane | $0.49/L | not in base game | EIA North Dakota residential propane, late November 2026: $1.855 a gallon |
| Pig food | $0.50/L | $1.40/L | Base price moved by its ration's crops: 50% corn, 25% wheat and barley, 20% soybeans, 5% root crops |

FS25 has one seed for every crop, so one price has to cover all of them. It's set so the county's crop mix costs what it really does. Small grains pay too much for seed, corn and canola too little:

| Crop | Seed, Manvel | Seed, NDSU | Fertilizer, Manvel | Fertilizer, NDSU | Herbicide, Manvel | Herbicide, NDSU |
|---|---:|---:|---:|---:|---:|---:|
| Spring wheat | $88 | $26 | $130 | $112 | $32 | $24 |
| Barley | $75 | $20 | $98 | $76 | $32 | $23 |
| Oats | $97 | $16 | $65 | $98 | $32 | $6 |
| Canola | $14 | $75 | $130 | $107 | $32 | $16 |
| Corn | $15 | $95 | $98 | $131 | $32 | $36 |
| Soybeans | $61 | $66 | $8 | $4 | $32 | $35 |
| Sunflowers | $41 | $41 | $41 | $64 | $32 | $29 |

Per acre. Manvel's fertilizer column is what PF needs to put back the nitrogen a sandy-loam crop removes. Its price carries the phosphorus and potassium NDSU budgets too, since FS25 doesn't track them. Under PF, liquid costs the same per kg of nitrogen as solid. Without PF the base game spreads a fixed rate per pass, and a pass of liquid costs about twice a pass of solid.

## Which crop pays

On Normal, an acre at the county average (85% on the yield map, typical management), average price:

| Crop | Gross | After seed, fertilizer, herbicide | Base game gross, same acre |
|---|---:|---:|---:|
| Potatoes | $7,180 | see below | $13,640 |
| Sugar beets | $3,710 | ~$3,570 | $14,790 |
| Corn | $990 | ~$845 | $5,140 |
| Sunflowers | $770 | ~$660 | $5,100 |
| Barley | $670 | ~$470 | $4,380 |
| Canola | $650 | ~$480 | $5,100 |
| Soybeans | $610 | ~$510 | $5,120 |
| Spring wheat | $585 | ~$335 | $4,370 |
| Oats | $490 | ~$295 | $4,420 |

Grain earns an eighth to a fifth of what it did in the base game. A perfectly managed sandy-loam acre (100%) grosses 18% more, prime loam nearly half again. Diesel, wages and machinery still come out of what's left.

Corn leads soybeans by more than it really does, because the game doesn't charge for corn's expensive seed or for drying. Sugar beets and potatoes lead everything by far more than on a real farm: most of their real costs (seed potatoes, fungicide programs, storage, the co-op's processing share) aren't in the game, though both need expensive equipment to get into. Potatoes are planted from potatoes, so their seed is bought at the potato price.

## Equipment and wages

Machinery and wages are base game. As of late 2026, base-game machinery sits close to real dealer prices for small and mid-size equipment and roughly 25–40% under real list for the biggest four-wheel drives and combines. Older models like the starting Massey combine are priced as if new.

With real crop income, that makes equipment a long-term decision. A combine that a few fields used to pay for in one season now takes years, as it does here.

## What's still not real

- **Specialty crops** aren't real numbers either, since nobody grows them here. Each copies the yield and price scaling of its nearest real crop: sorghum like corn, peas and green beans like soybeans, red beet like sugar beets, carrots and parsnips like potatoes, spinach, grapes, olives and poplar like the grain and oilseed average.
- **Livestock products and greenhouse crops** earn at the same scale as field crops, not at real prices: base price × 0.18, the grain and oilseed average's value against base. GIANTS' animals don't produce real amounts (a cow gives about a sixth of a real cow's milk, a sheep far more wool than a real one), so a real price per liter would have made some of them a gold mine. Milk is $0.12 a liter on Hard, about a quarter of the real price; per cow it pays roughly what it does in the base game, relative to a field of wheat. The animals' buy and sell prices take the same 0.18, so a cow costs and sells for about a sixth of its base-game price: a grown Holstein tops out at $265 instead of $1,500, an Angus at $619 to sell instead of $3,500. Transport fees are unchanged. Pig food is priced from its ration's crops, so a bag keeps its base-game premium over your own grain.
- **Hay is real, with two assumptions.** A grass field's three cuts a season add up to North Dakota's average, 1.85 tons of hay an acre, at $68 a ton on Hard (NASS 2025, hay other than alfalfa). The base game's seasonal curve for hay averages 10% above that, so over a year hay sells for about $75 a ton. Fresh grass, silage, chaff and mixed ration keep the base game's price ratio to hay, so they drop with it.
- **Straw is priced from auction sales:** $77 a ton on Hard averaged over the year, what wheat straw rounds brought at the Dakota Hay Auction in Corsica, SD in August 2025. A 5,000 L round bale weighs about 660 lb in the game, so it sells for around $26 on Hard and $46 on Normal, less at harvest and more in spring. The combine leaves the base game's straw, about a ton an acre.
- **Contracts** are scaled to the map's crop values, not to real custom rates. A harvest contract pays per hectare about what GIANTS pays next to a base-game crop, relative to the crop's value: wheat $395/ha before the difficulty bonus, roughly four times NDSU's custom combining rate. Field work is the game default × 0.17. Mowing, tedding and baling are scaled to grass the same way.
- **Production chains** (flour, bakery, oil mill and the rest) sell at base-game prices moved by how much their inputs moved, using the cheapest recipe, so no recipe pays a better margin than in the base game. Some pay much less: flour is priced off oats, which fell furthest, so milling wheat or barley no longer beats selling the grain. Manure, slurry and digestate are priced as fertilizer. Wood products (logs, boards, planks, furniture) are unchanged, so timber pays relatively better than in the base game.
- **The biogas plant** makes less electricity per load instead of paying less for it, since electricity and methane are also what EVs and methane tractors buy. A bunker of silage makes about a tenth of the base game's power, manure about a third. A biogas plant bought from the shop keeps base-game output.
- **DLC crops and products** are scaled by the map's script when it loads, since a map file can't set them; a DLC you don't own is skipped. Onions (Highlands Fishing) take potatoes' yield and price scaling: yield 70% of the base game's, price 91%. North Dakota doesn't grow onions commercially, so there's no local number. Salmon and trout are scaled like livestock, fish food like pig food, Straw Harvest's pellets like hay and straw, and DLC products (fried onions, onion soup, onion salt, bagged onions) follow their inputs. Any other crop a DLC or mod adds gets the grain and oilseed average. The factors are on the [Economy]({{ site.baseurl }}/play/economy/#scaled-at-load) page.
- **One seed price** for every crop, as above.
- **Inputs added by other mods** (urea, starter fertilizer, seed treatment and the like) keep their own prices, which may now be several times the map's.

## Existing saves and economy mods

Prices change as soon as you load the new version, including for grain already in your bins. Yields change from your next harvest. Soil zones on an existing save stay as they were; see [Working the ground]({{ site.baseurl }}/play/working-the-ground/#the-soil-under-you).

Economy mods that rebalance prices (Farm Economy, Volatile Economy and the like) replace these prices with their own.

The method and sources are in [Yields and crop prices]({{ site.baseurl }}/journal/crop-prices/).
