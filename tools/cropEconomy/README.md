# Crop economy

`build_crop_economy.py` puts Manvel's field crops on real Grand Forks
County / northern Red River Valley numbers: yields, sell prices, seasonal
price curves, and the price of seed, fertilizer, liquid fertilizer,
herbicide, lime and diesel. Crops covered: wheat, barley, oats, canola,
corn, soybeans, sunflowers, sugar beets and potatoes.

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
| `map/config/fillTypes.xml` | `<fillType>` overrides for the crops, `SUGARBEET_CUT` and the six inputs, between the `cropEconomy` marker comments |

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

## Not touched

Specialty crops and vegetables, livestock products, production chains,
seeding rates, straw yields from the combine, machinery and wages.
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
