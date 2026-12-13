"""Derive farmlands.xml pricePerHa / priceScale from real soil data and real
2026 Grand Forks County, ND land-sale comps.

Rerun this whenever tools/soilMap/build_soil_map.py's CLASSES mapping changes,
or after any "hand-painted refinement" pass mentioned in tools/soilMap/README.md,
to regenerate map/config/farmlands.xml's pricing.

Method
------
1. Read the live Precision Farming soil map, map/data/soilMap.png (2048 px over
   the 4096 m playable area, from tools/soilMap/build_soil_map.py, hand edits
   included), and scale it to 4096 px. Land prices and PF yields then come
   from one source and can't drift apart.
2. Cross-tabulate against map/data/infoLayer_farmlands.png (4096x4096, 1 m/px
   over the same playable area; pixel value == farmland id, 255 == none) to
   get each farmland's soil-class mix.
3. Convert class mix to a priceScale using a 4-tier $/acre ladder anchored to
   real March 2026 Grand Forks County, ND auction comps (DTN Progressive
   Farmer): PI 58.8 tract sold at $3,000/ac, PI 88.9 at $9,500/ac. "Normal"
   (class 1, sandy loam) is pinned near the $6,500-6,800/ac blended average
   from that sale and NDSU Extension's ND cropland survey.
4. Report SSURGO coverage per farmland: the SSURGO polygons are rasterized
   over the playable area with build_soil_map.py's own extent, and parcels
   below 50% real coverage are listed (the rest of their area is the soil
   map's default "normal" class).

Up to 0.9.4.0 this script rasterized SSURGO over the full 8192 m source extent
into 4096 px and compared it pixel for pixel with the 4096 m farmland map, so
every parcel was priced on soil from about twice as far from the map centre
(plus a ~150 m north-south shift from the different centre). Parcels near the
centre came out close by chance; outer ones did not.

Price ladder ($/acre), and multiplier relative to the class-1 baseline:
    class 0 (loamy sand/water, strong limit):    $3,000/ac -> 0.462
    class 1 (sandy loam,  normal):              $6,500/ac -> 1.000  (baseline)
    class 2 (loam,        prime):               $9,000/ac -> 1.385
    class 3 (silty clay,  moderate limitation): $4,500/ac -> 0.692
(0 and 3 swapped in 0.9.2.0 to follow PF's yield potentials; same prices
per zone, so farmlands.xml comes out unchanged.)

pricePerHa is set so priceScale=1.0 == $6,500/ac exactly:
    16062 $/ha = $6,500/ac x 2.47105 ac/ha

Coverage: as of 0.9.4.0 every farmland is backed by real SSURGO data over at
least half its area (the script lists any that aren't). The old "~64%
coverage" figure was an artifact of the misaligned extent described above.
"""
from pathlib import Path
import json
import math
import re

from PIL import Image, ImageDraw
import numpy as np

REPO = Path(__file__).resolve().parents[2]
SOURCE = REPO / "tools" / "soilMap" / "ssurgo_mapunits.geojson"
SOIL_PNG = REPO / "map" / "data" / "soilMap.png"
FARMLANDS_PNG = REPO / "map" / "data" / "infoLayer_farmlands.png"
FARMLANDS_XML = REPO / "map" / "config" / "farmlands.xml"
SIZE = 4096  # infoLayer_farmlands.png: 1 m/pixel over the 4096 m playable area

# Same extent as tools/soilMap/build_soil_map.py: the central half of the
# recorded 8192 m source extent, centred on the map's own centre.
FULL_WEST, FULL_SOUTH = -97.1662471, 48.0588228
FULL_EAST, FULL_NORTH = -97.0559409, 48.1324952
CENTER_LON, CENTER_LAT = -97.11109399999998, 48.09429

CLASS_ACRE_PRICE = {0: 3000, 1: 6500, 2: 9000, 3: 4500}
BASE_ACRE_PRICE = CLASS_ACRE_PRICE[1]
CLASS_MULT = {c: round(p / BASE_ACRE_PRICE, 3) for c, p in CLASS_ACRE_PRICE.items()}
PRICE_PER_HA = round(BASE_ACRE_PRICE * 2.47105)

# Buildings that come with a parcel: preplaced placeables flagged
# boughtWithFarmlandOverwrite="true" in map/config/placeables.xml. A farmland's
# price is area x pricePerHa x priceScale (nothing in the FS25 LuaDoc adds the
# buildings on it), so a parcel whose buildings come free is a money exploit:
# buy the land, sell the buildings. Their value, in dollars, is added on top of
# the soil price here. Store prices for now; tune against what the buildings
# actually sell for in game.
IMPROVEMENTS = {
    # Biogas site: bunker silo 140,000, bgaHall 340,000, manure tank 65,000,
    # trailer house 55,000, 4 floodlights 800, 3 garbage containers 300.
    # The bga250kw plant is standalone (bought on its own), so not included.
    52: 601_100,
}


def mercator_y(lat):
    return math.log(math.tan(math.pi / 4 + math.radians(lat) / 2))


def ssurgo_coverage():
    """SSURGO footprint over the playable area, aligned like build_soil_map.py."""
    half_lon_span = (FULL_EAST - FULL_WEST) / 4
    west, east = CENTER_LON - half_lon_span, CENTER_LON + half_lon_span
    full_y_span = mercator_y(FULL_NORTH) - mercator_y(FULL_SOUTH)
    center_y = mercator_y(CENTER_LAT)
    south_y, north_y = center_y - full_y_span / 4, center_y + full_y_span / 4

    def point_to_pixel(pt):
        lon, lat = pt[:2]
        x = (lon - west) / (east - west) * SIZE
        y = (north_y - mercator_y(lat)) / (north_y - south_y) * SIZE
        return round(x), round(y)

    def iter_polygons(geom):
        if geom["type"] == "Polygon":
            yield geom["coordinates"]
        elif geom["type"] == "MultiPolygon":
            yield from geom["coordinates"]

    coverage = Image.new("1", (SIZE, SIZE), 0)
    draw = ImageDraw.Draw(coverage)
    for feature in json.loads(SOURCE.read_text(encoding="utf-8"))["features"]:
        for polygon in iter_polygons(feature["geometry"]):
            draw.polygon([point_to_pixel(p) for p in polygon[0]], fill=1)
    return np.array(coverage)


def compute_scales():
    soil_small = np.array(Image.open(SOIL_PNG))
    scale = SIZE // soil_small.shape[0]
    soil = soil_small.repeat(scale, 0).repeat(scale, 1)
    farm = np.array(Image.open(FARMLANDS_PNG))
    assert farm.shape == soil.shape, "farmlands/soil raster resolution mismatch"
    coverage = ssurgo_coverage()

    scales, real_coverage = {}, {}
    for fid in sorted(set(np.unique(farm).tolist()) - {255}):
        m = farm == fid
        n = int(m.sum())
        if n == 0:
            continue
        classes = soil[m]
        frac = {c: (classes == c).sum() / n for c in range(4)}
        soil_scale = sum(frac[c] * CLASS_MULT[c] for c in range(4))
        area_ha = n / 10_000  # 1 m/px
        scales[int(fid)] = round(soil_scale + IMPROVEMENTS.get(int(fid), 0) / (area_ha * PRICE_PER_HA), 3)
        real_coverage[int(fid)] = round(100 * coverage[m].mean(), 1)
    return scales, real_coverage


def write_farmlands_xml(scales):
    orig = FARMLANDS_XML.read_text(encoding="utf-8")
    out = []
    for line in orig.splitlines():
        m = re.match(r'(\s*<farmland id="(\d+)"\s+priceScale=")([\d.]+)("(.*)/>\s*)$', line)
        if not m:
            out.append(line)
            continue
        prefix, fid, _old_scale, suffix, _rest = m.groups()
        new_scale = scales.get(int(fid), 1)
        scale_str = "1" if new_scale == 1 else f"{new_scale:.3f}".rstrip("0").rstrip(".")
        out.append(f"{prefix}{scale_str}{suffix}")
    new_xml = "\n".join(out) + ("\n" if orig.endswith("\n") else "")
    new_xml = re.sub(r'pricePerHa="\d+"', f'pricePerHa="{PRICE_PER_HA}"', new_xml)
    FARMLANDS_XML.write_text(new_xml, encoding="utf-8")


if __name__ == "__main__":
    scales, real_coverage = compute_scales()
    print(f"pricePerHa = {PRICE_PER_HA} (${BASE_ACRE_PRICE}/ac at priceScale=1.0)")
    print(f"class multipliers: {CLASS_MULT}")
    low_confidence = [fid for fid, pct in real_coverage.items() if pct < 50]
    print(f"{len(scales)} farmlands scaled; {len(low_confidence)} below 50% real SSURGO coverage: {low_confidence}")
    write_farmlands_xml(scales)
    print(f"Wrote {FARMLANDS_XML}")
