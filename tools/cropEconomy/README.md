# Crop economy

`build_crop_economy.py` puts Manvel's field crops on real Grand Forks
County / northern Red River Valley numbers: yields, sell prices, seasonal
price curves, and the price of seed, fertilizer, liquid fertilizer,
herbicide, lime and diesel. Crops covered: wheat, barley, oats, canola,
corn, soybeans, sunflowers, sugar beets and potatoes.

Crops nobody grows here but a player still can (sorghum, green beans,
peas, red beet, carrots, parsnips, spinach, grapes, olives, poplar) have no
real data, so each copies the yield and price ratios (Manvel / base game)
of its nearest real relative: sorghum like corn, green beans and peas like
soybeans, red beet like sugar beets, carrots and parsnips like potatoes,
the rest like the acre-weighted grain and oilseed average. That keeps them
from out-earning the real crops. `ANALOGS` in the script lists them.
Poplar's forage converter is left alone, so chips per hectare follow its
yield and the `WOODCHIPS` price, which forestry also uses, stays base.
Cotton, sugarcane and both rices can't be planted here and are untouched.

Grass and hay use North Dakota's hay average (NASS 2025, hay other than
alfalfa: 1.85 t/ac at $68/t). Grass base yield is set so a typically
managed field's three cuts (`HAY["cuts"]`) make that tonnage, assuming
tedding turns windrow into hay liter for liter; the hay price is real on
Hard. Fresh grass, silage, chaff and mixed ration keep their base-game price ratio
to hay (`FORAGE_LINKED`). Grass converters aren't rescaled, so mowing makes
less windrow. Meadow keeps its base-game yield and takes the new prices.

Straw (`STRAW`) is priced from auction sales, not from hay: $77.45 a ton,
wheat straw rounds at the Dakota Hay Auction, Corsica SD, 2025-08-11. The
price is divided by the average of the base game's monthly factors
(`mean_factor`), so the year-average sale price is the auction price.

```
python tools/cropEconomy/build_crop_economy.py --game "C:/Farming Simulator 2025"
python tools/cropEconomy/build_crop_economy.py --game "C:/Farming Simulator 2025" --dry-run
```

`--game` is the FS25 install folder. Pure Python 3, no packages. Every
number is computed from the base game's own values, so reruns don't
compound. The script prints a table of yields, prices and input costs.

**Rerun it after `tools/manvelCrops/build_manvel_crops.py`**, which
regenerates the foliage files and `fruitTypes.xml` from the base game.

## What it writes

| File | What changes |
|---|---|
| `map/foliage/<crop>/<crop>.xml` | `<harvest litersPerSqm>`: the crop's base yield |
| `map/config/fruitTypes.xml` | `FORAGEHARVESTER` and `MOWER` converter factors for these crops |
| `map/config/fillTypes.xml` | `<fillType>` overrides for the crops, `SUGARBEET_CUT`, forage, the six inputs, animal and greenhouse products, manure and production outputs, between the `cropEconomy` marker comments |
| `assets/bga250kwStandalone/bga250kw.xml` | `ELECTRICCHARGE` output amounts of the preplaced biogas plant |

FS25 lets a map's fillTypes file replace a base-game fill type of the
same name. Several published maps do it.

## How the numbers are made

It's calibrated for Precision Farming. PF's yield map runs 50–125%, and
100% is twice the crop file's base yield.

**Yields.** Base yield = half the real average ÷ `TYPICAL_MANAGEMENT`
(0.85), so a typically managed field, 85% on the PF yield map, grows the
real average: a county average is ordinary farmers on every kind of
ground. Manvel's cropland soil averages to PF potential 1.00, so only
management is corrected for. A perfectly managed sandy-loam field reaches
118% of the real average, loam 147%. Before 0.9.4.0 the base yield was
half the real average, so only a perfectly managed sandy-loam field
reached it.

| Crop | Real yield | Source |
|---|---:|---|
| Spring wheat | 55.8 bu | NASS Grand Forks, 2021–23 and 2025 (2024 not published) |
| Barley | 75 bu | NDSU North Valley (malting) |
| Oats | 107 bu | NDSU North Valley |
| Canola | 18.45 cwt | NASS Grand Forks, 2021–24 (2025 not published) |
| Corn | 146.2 bu | NASS Grand Forks, 2021–25 |
| Soybeans | 34.6 bu | NASS Grand Forks, 2021–25 |
| Sunflowers (oil) | 20.2 cwt | NDSU North Valley |
| Sugar beets | 28.8 t | American Crystal, 2020–24 crops |
| Potatoes | 327 cwt | NASS North Dakota, 2021–25 |

NDSU North Valley = the 2026 budget for Grand Forks, Pembina and Walsh
counties (EC1656), 2018–2024 with the high and low years dropped.
Conversion to liters is by weight, with the game's density for each crop.

**Converters.** Chopping a crop for silage or mowing it for straw goes
through a fixed factor on the grain yield. Those factors are scaled the
other way so silage and straw output stay where the base game has them.

**Sell prices.** Real on Hard; Normal's 1.8× sits on top. Grain and
oilseeds use NDSU's 2026 North Valley market prices. Sugar beets use
American Crystal's mean final payment for 2020–24 ($71.47/t), potatoes the
North Dakota average ($12.20/cwt). `SUGARBEET_CUT` keeps the base game's
ratio to `SUGARBEET`.

**Seasonal curve.** Lowest in the crop's Manvel harvest months, rising for
eight months, easing back over the four before the next harvest, ±7%,
normalized so the year averages to the real price. Sugar beets are flat.

**Inputs.** Buy prices aren't scaled by difficulty. Each is set so the
county's typical acre costs what NDSU budgets, weighting crops by Grand
Forks County acres (2022 Census of Agriculture; constants `ACRES`,
`NDSU_INPUTS`):

| Fill type | How |
|---|---|
| `SEEDS` | Acre-weighted NDSU seed $/ha ÷ acre-weighted game seed L/ha |
| `FERTILIZER` | Acre-weighted NDSU fertilizer $/ha ÷ acre-weighted PF N removal (kg/ha, sandy loam), × 0.27 kg N/L |
| `LIQUIDFERTILIZER` | Same $ per kg N, × 0.39 kg N/L |
| `HERBICIDE` | Acre-weighted NDSU herbicide $/ha ÷ the game's herbicide rate (sprayType litersPerSecond × 36,000 = 292 L/ha) |
| `LIME` | $40 per short ton at the game's 1.2 kg/L |
| `DIESEL` | NDSU 2026, $2.55/gal |

NDSU's fertilizer dollars include P and K, which FS25 doesn't track, so
the price per kg of N ($2.01) is above N alone ($1.28). FS25 has one seed
for every crop, so per acre small grains pay too much for seed and corn
and canola too little; the script prints the per-crop comparison.

## Downstream: animals, greenhouses, factories

FS25's animal and greenhouse output rates aren't real (a cow gives about a
sixth of a real cow's milk, a sheep far more wool than a real one), so a
real price per liter wouldn't give a real income. `CROP_VALUE_SCALED`
(milk, goat and buffalo milk, eggs, wool, honey, greenhouse products and
rice saplings) takes base price × the acre-weighted grain and oilseed value
ratio (`AVG` yield ratio × price ratio, about 0.177), the same scale the
field crops sit at. `FERTILIZER_LINKED` (manure, slurry, digestate) keeps
the base game's ratio to solid fertilizer.

Production outputs come from every `<production>` recipe in the base
game's `data/placeables`. An output's price is its base price × the
smallest input-value change among the recipes that make it (input value at
Manvel prices ÷ at base prices), iterated until chained products (flour →
bread → ...) settle. Using the smallest means no recipe pays a better
margin than in the base game; recipes through crops that fell less pay
worse. Outputs that don't move (the wood chain) aren't written.
Electricity, methane and wood chips are skipped: the first two are vehicle
fuels, so the preplaced biogas plant's electricity output is scaled by the
same input rule instead (`BIOGAS`), and chips are poplar's own crop. A
biogas plant bought from the shop keeps base output.

Pig food (`PIGFOOD_RATION`) is priced the same way, with GIANTS' pig ration
as its recipe: 50% corn, 25% wheat and barley, 20% soybeans, 5% potatoes
and sugar beets, by liter. Fish food follows the same factor.

## Load-time script: animals and DLC types

Two things map XML can't reach: animal buy and sell prices (age curves on
the animal system's subtypes; a map can only replace the whole animals
file), and fill and fruit types a DLC or mod adds (they load after the
map's files and their definition wins). `scripts/ManvelEconomy.lua` handles
both at load, from the factors this tool writes to
`map/config/manvelEconomy.xml` (`SCRIPT_XML`):

- `animals`: every subtype's buy and sell curve × the crop-value scale.
- `crops` (`DLC_CROPS`): a DLC crop's yield and its fill types' prices ×
  a real relative's ratios (onion like potato).
- `fillTypes` (`DLC_FILLS`): DLC fill types × a named factor: crop value
  (fish), feed (fish food, pig food's factor), hay, straw (Straw Harvest
  pellets).
- `newCrops`: any other crop a DLC or mod adds × the `AVG` ratios.
- `mapPrices`: every price this tool already set, as new/base. The script
  uses them to price outputs of DLC productions by the production rule
  above (it reads the DLC's own production XMLs through the game, since
  DLC files are encrypted on disk).

DLC names in `DLC_CROPS` and `DLC_FILLS` come from a savegame's
`economy.xml`, which lists every loaded fill type. The script multiplies
whatever the game loaded, so DLC prices are never copied here, and a type
that doesn't exist (DLC not installed) is skipped. Its log lines start with
`[ManvelEconomy]`.

## Not touched

Meadow yield, seeding rates, straw yields from the combine, mineral feed,
animal transport fees, the wood chain (logs, boards, furniture), machinery
and wages.
Contract rewards are set by hand in `map/map.xml`'s `<missions>` block from
the crop values this script produces; rerun that arithmetic if yields or
prices change.

## Checking it in game

Prices apply to existing saves on load; yields from the next harvest. On
Hard the price screen should show wheat around $5.81 a bushel ($166 per
1,000 L) averaged over the year, lowest in August and September; on
Normal, $300 per 1,000 L. A wheat field at 85% on the PF yield map should
harvest about 55.8 bu/ac, roughly 3.75 t/ha; a sandy-loam field at 100%
about 65.6 bu/ac.
