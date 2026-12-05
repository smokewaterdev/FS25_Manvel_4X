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

Three to five times real, with seasonal swings of up to 2.5× (soybeans, February to July) where real seasonal moves are more like 10–20%. The Normal multiplier we confirmed from the in-game price screen: every price shown is the base price × that month's factor × 1.8.

**Yields.** Against 2025 North Dakota averages, the game's wheat yielded about 1.9 times real, barley 1.6, canola 1.5, while corn came in around 0.75 and sunflowers 0.8.

**Together**, the base game pays nearly the same per acre for every grain: with base yields and average prices, all seven gross between about $2,200 and $2,600 an acre on Normal. In vanilla, crop choice barely matters to income.

## Why not just use real numbers

Because nothing else in the economy is real-scaled. Machinery is roughly at real prices, and seed, fertilizer and fuel are base game. With real crop prices, a farm would gross about a third of what it does now, and a field would take about ten years of wheat to pay for itself instead of three.

So we kept the base game's overall income and harvest volume, and made the parts players see behave like the Valley: which crop yields more than which, what each sells for against the others, and how prices move through the year.

## Yields

`tools/cropEconomy/build_crop_economy.py` sets each crop's base yield from Grand Forks County averages. USDA NASS county estimates were the first choice, averaged over 2021–2025. NASS no longer publishes every crop for the county every year, so:

| Crop | Real yield | From |
|---|---:|---|
| Spring wheat | 55.8 bu | NASS, Grand Forks County, 2021–23 and 2025 (2024 not published) |
| Barley | 75 bu | NDSU North Valley budget (malting) |
| Oats | 107 bu | NDSU North Valley budget |
| Canola | 1,845 lb | NASS, Grand Forks County, 2021–24 (2025 not published) |
| Corn | 146.2 bu | NASS, Grand Forks County, 2021–25 |
| Soybeans | 34.6 bu | NASS, Grand Forks County, 2021–25 |
| Sunflowers (oil) | 2,020 lb | NDSU North Valley budget |

NDSU's North Valley budget covers Grand Forks, Pembina and Walsh counties and uses 2018–2024 averages with the best and worst years dropped.

Every crop then gets the same multiplier, 1.17, chosen so the seven crops together produce as much as the base game's did. Wheat drops 37%, corn rises 46%, oats rise 58%, the rest fall in between. Chopping or mowing a crop goes through a fixed conversion from its grain yield, so those conversions were scaled the opposite way: silage and straw from a field come out the same as before.

## Prices

The same script writes the seven crops' price entries into the map's own `fillTypes.xml`. FS25 lets a map replace a base-game fill type of the same name; other published maps do the same.

1. **Real prices**: NDSU Extension's 2026 market prices for the North Valley: spring wheat $5.81/bu, barley $4.97, oats $2.53, corn $3.75, soybeans $9.77, canola $19.70/cwt, oil sunflowers $21.20/cwt.
2. **Into the game's units** with each crop's in-game density, so per-bushel ratios on the price screen match real ones.
3. **One scale factor for all seven**, so their average income per acre equals the base game's. It works out to about 3× the real price on Hard and 5.4× on Normal.
4. **New seasonal curves**: lowest in each crop's Manvel harvest months, rising for eight months, easing off over the four before the next harvest, ±7%. A stylized storage carry, not fitted to a price series, but the right shape and size.

## What changed for players

On Normal, at base yield and average prices, per acre:

| Crop | Before | After | Change |
|---|---:|---:|---:|
| Corn | $2,568 | $3,480 | +36% |
| Sunflowers | $2,549 | $2,720 | +7% |
| Barley | $2,191 | $2,371 | +8% |
| Canola | $2,550 | $2,310 | −9% |
| Soybeans | $2,559 | $2,148 | −16% |
| Spring wheat | $2,187 | $2,059 | −6% |
| Oats | $2,211 | $1,720 | −22% |

That's the same order these crops gross per acre in Grand Forks County. Holding grain changed too: soybeans used to be worth 2.5 times as much in July as in February; now the best month pays about 13% over the worst.

## The net-return option we didn't use

The first plan was to rank crops by real return over direct costs instead of gross, since that's how farmers actually choose. NDSU's North Valley budget has those costs, and after them soybeans and sunflowers lead, corn lands mid-pack, and wheat and oats trail.

It didn't survive contact with the game. FS25 charges almost the same per acre whatever you grow, so the only way to make in-game income follow real net returns is to bend prices: soybeans would have shown about 3.3 times wheat's price per bushel, against 1.7 in reality, and barley would have sold above wheat. We chose a price screen that matches real elevator ratios. The script keeps the net version as an option (`--basis net`).

## What's still not real

- **Costs.** Corn needs far more nitrogen and drying than wheat or soybeans, and the game charges the same fertilizer whatever you plant. Gross per acre is realistic; profit per acre favors corn more than it would here.
- **Sugar beets and potatoes** keep base-game prices and yields. Both are contract crops here (American Crystal's co-op payment has swung from about $83 to $44 a ton in recent years), and their real growing costs are far beyond anything the game charges.
- **The absolute level.** Everything grain-related is about 5.4× real on Normal, on purpose.

## Sources

- USDA NASS, [Quick Stats county estimates](https://quickstats.nass.usda.gov/): Grand Forks County yields, 2021–2025.
- NDSU Extension, [Projected 2026 Crop Budgets, North Valley](https://www.ndsu.edu/agriculture/sites/default/files/2026-02/ec1656.pdf) (EC1656): market prices, North Valley yields, direct costs.
- USDA AMS, [North Dakota Daily Grain Bids](https://www.ams.usda.gov/mnreports/ams_3878.pdf): local cash bids used for the comparison.
- USDA NASS, [2025 North Dakota state overview](https://www.nass.usda.gov/Quick_Stats/Ag_Overview/stateOverview.php?state=North+Dakota): 2025 statewide yields for the base-game comparison.
- American Crystal Sugar Company [news releases](https://www.crystalsugar.com/about-our-cooperative/news-media/news/): beet payments per ton.
