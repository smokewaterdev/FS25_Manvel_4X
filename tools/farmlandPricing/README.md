# Manvel farmland pricing source

`build_farmland_prices.py` derives `map/config/farmlands.xml`'s `pricePerHa`
and per-farmland `priceScale` from the live Precision Farming soil map
(`map/data/soilMap.png`, made by `tools/soilMap/build_soil_map.py`) and from
real 2026 Grand Forks County, ND land-sale comps (see the script's docstring
for the sources and math). Because it prices from the same soil map PF reads
for yields, land prices and yields can't disagree about a parcel's ground.

It only reads `soilMap.png`, `infoLayer_farmlands.png` and the SSURGO source
(for a coverage report), and only writes `farmlands.xml`. It keeps every other
attribute on each `<farmland>` line, including `defaultFarmProperty`.

Rerun with `python3 build_farmland_prices.py` (needs Pillow + numpy) whenever:

- `soilMap.png` changes (a rerun of `build_soil_map.py`, or hand painting), or
- the real-world comp prices baked into `CLASS_ACRE_PRICE` should be updated, or
- buildings that come with a parcel change (`IMPROVEMENTS`).

`IMPROVEMENTS` adds the value of buildings bought with a parcel
(`boughtWithFarmlandOverwrite="true"` in `map/config/placeables.xml`) on top of
its soil price. FS25 prices land by area alone, so without it free buildings
are free money. Currently only farmland 52, the biogas yard.

Price changes reach new careers only: a save keeps its own land prices.

Until 0.9.4.0 the script rasterized SSURGO over the full 8192 m source extent
and compared it pixel for pixel with the 4096 m farmland map, so parcels were
priced on soil from about twice as far from the map centre. Rerunning it then
reproduced the same wrong prices; the 0.9.4.0 run moved 27 of 57 parcels by
more than 10%.
