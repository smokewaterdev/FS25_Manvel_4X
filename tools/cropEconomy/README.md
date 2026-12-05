# Crop economy

`build_crop_economy.py` sets yields, sell prices and seasonal price curves
for Manvel's seven grain and oilseed crops (wheat, barley, oats, canola,
corn, soybeans, sunflowers) from real Grand Forks County / northern Red
River Valley numbers.

```
python tools/cropEconomy/build_crop_economy.py --game "C:/Farming Simulator 2025"
python tools/cropEconomy/build_crop_economy.py --game "C:/Farming Simulator 2025" --dry-run
```

`--game` is the FS25 install folder. Pure Python 3, no packages. Every
number is computed from the base game's own values, so reruns don't
compound. The script prints a before/after table.

**Rerun it after `tools/manvelCrops/build_manvel_crops.py`**, which
regenerates the foliage files and `fruitTypes.xml` from the base game.

## What it writes

| File | What changes |
|---|---|
| `map/foliage/<crop>/<crop>.xml` | `<harvest litersPerSqm>`: the crop's base yield |
| `map/config/fruitTypes.xml` | `FORAGEHARVESTER` and `MOWER` converter factors for these crops |
| `map/config/fillTypes.xml` | `<fillType>` overrides with new prices and seasonal factors, between the `cropEconomy` marker comments |

FS25 lets a map's fillTypes file replace a base-game fill type of the
same name. Several published maps do it.

## How the numbers are made

**Yields.** Real yields, from USDA NASS county estimates for Grand Forks
County (average of the published years 2021–2025) where NASS still
publishes them, and from NDSU's North Valley budget (Grand Forks, Pembina
and Walsh counties, 2018–2024 with the high and low years dropped) where
it doesn't:

| Crop | Real yield | Source |
|---|---:|---|
| Spring wheat | 55.8 bu | NASS Grand Forks, 2021–23 and 2025 (2024 not published) |
| Barley | 75 bu | NDSU North Valley (malting) |
| Oats | 107 bu | NDSU North Valley |
| Canola | 1,845 lb | NASS Grand Forks, 2021–24 (2025 not published) |
| Corn | 146.2 bu | NASS Grand Forks, 2021–25 |
| Soybeans | 34.6 bu | NASS Grand Forks, 2021–25 |
| Sunflowers (oil) | 2,020 lb | NDSU North Valley |

Every crop gets the same game-to-real ratio, 1.17, so the game's yields
rank like the county's. The ratio keeps total output across the seven
crops equal to the base game's, so overall harvest workload doesn't
change; individual crops move a lot (wheat −37%, corn +46%).

**Converters.** Chopping a crop for silage or mowing it for straw goes
through a fixed factor on the grain yield. Those factors are scaled the
other way so silage and straw output stay where the base game has them.

**Prices.** NDSU's 2026 North Valley market prices ($5.81 wheat, $4.97
barley, $2.53 oats, $19.70/cwt canola, $3.75 corn, $9.77 soybeans, $21.20/cwt
oil sunflowers), converted to per-liter with each crop's in-game density,
then scaled so the seven crops' average income per acre equals the base
game's. Income per acre is 3.53× real gross on Hard; since game yields
are 1.17× real, that's about 3.0× the real price per bushel on Hard and
5.4× on Normal (which multiplies sell prices by 1.8), the same for every
crop.

**Seasonal curve.** Lowest in the crop's Manvel harvest months, rising for
eight months, easing back over the four before the next harvest, ±7%.

## `--basis net`

An alternative that makes each crop's income per acre, net of what the game
charges for its seed and fertilizer, proportional to its real return over
direct costs (NDSU North Valley budget). It ranks crops like real farm
returns, but the game charges nearly the same costs whatever you grow, so
the only way to get there is to bend prices: on Normal, soybeans would
show about 3.3× wheat per bushel where real is 1.7×. Not used; kept for
comparison.

## Not touched

Sugar beets and potatoes (contract crops here, with growing costs the game
doesn't model), specialty crops, seeding rates, straw yields from the
combine, and input prices.

## Checking it in game

Changes apply to existing saves on load. On Normal the price screen should
show wheat around $850–960 per 1,000 L through the year, lowest in August
and September. A harvested wheat field should yield about a third less per
acre than before, and corn about half again more.
