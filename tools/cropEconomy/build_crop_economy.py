#!/usr/bin/env python3
"""
Manvel's farm economy at real numbers: yields, sell prices, seasonal curves
and the price of what goes on the field, from Grand Forks County / northern
Red River Valley sources.

Calibrated for Precision Farming (optional, but the map is built around it):
PF's yield map runs 50-125%, where 100% is twice the crop file's base yield
(base plus the full management bonus). So:

1. Yields: <harvest litersPerSqm> in map/foliage/<crop>/<crop>.xml is set so
   a typically managed field yields the county average: half the real
   average, divided by TYPICAL_MANAGEMENT (0.85). The county average is a
   mix of good and average farmers on every kind of ground, so it should be
   what an average player gets, not a perfect one. Manvel's cropland soil
   mix averages out to PF potential 1.0 (silty clay 46%, sandy loam 26%,
   loam 22%, loamy sand 7%), so soil needs no correction. Management does:
   two fertilizer passes, weeds controlled and the plow bonus, with lime
   now and then, is about 85% of the full +100% bonus. So 85% on the PF
   yield map (or the same management without PF) = the county average;
   a perfect sandy-loam field reaches 100% = 1.18x the county, loam more.
2. Forage and mower converters in map/config/fruitTypes.xml, scaled so
   chopping or mowing a crop yields the same silage or straw as before.
3. Sell prices: <fillType> overrides in map/config/fillTypes.xml. Hard pays
   the real price per bushel (cwt, ton); Normal pays 1.8x, Easy more. Each
   crop's seasonal curve averages to the real price over the year.
4. Input prices, same block: seed, fertilizer, liquid fertilizer, herbicide,
   lime and diesel, set so a typical acre costs what NDSU budgets. Buy
   prices are not scaled by difficulty, so these are real on every setting.

Everything is computed from base-game values, so rerunning never compounds.

Usage:
  python tools/cropEconomy/build_crop_economy.py --game "C:/Farming Simulator 2025"
  python tools/cropEconomy/build_crop_economy.py --game ... --dry-run

Rerun after tools/manvelCrops/build_manvel_crops.py, which regenerates the
foliage files and fruitTypes.xml from the base game.
"""
import argparse
import glob
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
LB_PER_KG = 2.20462
M2_PER_ACRE = 4046.86
HA_PER_ACRE = M2_PER_ACRE / 10000
L_PER_GAL = 3.78541
NORMAL = 1.8                 # Normal multiplies sell prices by 1.8 (checked on the price screen)
TYPICAL_MANAGEMENT = 0.85     # share of the full management bonus a typical player reaches
YIELD_RATIO = 0.5 / TYPICAL_MANAGEMENT  # base yield; typical management (0.85 x 2x base) = real average
SEASON_AMPLITUDE = 0.07
RISE_PERIODS = 8
SPRAY_L_HA = 36000           # sprayType litersPerSecond x 36000 = L/ha (PF: lime 0.09 -> 3240 L/ha)

# yield_ is the real average in the crop's own unit (lbs per unit); price is
# $ per unit. Sources:
#   GF   USDA NASS county estimates, Grand Forks County, mean of the
#        published years 2021-2025.
#   NV   NDSU 2026 North Valley budget (EC1656; Grand Forks, Pembina,
#        Walsh), 7-year average 2018-2024 with high and low dropped, used
#        where NASS no longer publishes Grand Forks County.
#   ND   USDA NASS North Dakota state estimates.
#   ACSC American Crystal Sugar Co. annual reports and meeting releases.
# Grain prices: NDSU EC1656 2026 planning prices (North Valley).
# harvest: Manvel harvest months as FS25 periods (1 = March); None = flat
# price all year (contract crop).
CROPS = [
    dict(fill="WHEAT", folder="wheat", unit="bu", lbs=60, yield_=55.8,
         yield_src="GF 2021-23, 2025 (2024 unpublished)", price=5.81, price_src="NDSU", harvest=(6, 7)),
    dict(fill="BARLEY", folder="barley", unit="bu", lbs=48, yield_=75,
         yield_src="NV (malting)", price=4.97, price_src="NDSU", harvest=(5, 6)),
    dict(fill="OAT", folder="oat", unit="bu", lbs=32, yield_=107,
         yield_src="NV", price=2.53, price_src="NDSU", harvest=(6, 7)),
    dict(fill="CANOLA", folder="canola", unit="cwt", lbs=100, yield_=18.45,
         yield_src="GF 2021-24 (2025 unpublished)", price=19.70, price_src="NDSU", harvest=(6, 7)),
    dict(fill="MAIZE", folder="maize", unit="bu", lbs=56, yield_=146.24,
         yield_src="GF 2021-25", price=3.75, price_src="NDSU", harvest=(8, 9)),
    dict(fill="SOYBEAN", folder="soybean", unit="bu", lbs=60, yield_=34.6,
         yield_src="GF 2021-25", price=9.77, price_src="NDSU", harvest=(7, 8)),
    dict(fill="SUNFLOWER", folder="sunflower", unit="cwt", lbs=100, yield_=20.20,
         yield_src="NV (oil type)", price=21.20, price_src="NDSU", harvest=(7, 9)),
    # ACSC 2020-24 crops: 24.8, 28.7, 26.5, 31.9, 32.2 t/ac; final net
    # payments $60.58, $64.98, $70.63, $83.18, $78.00 per ton.
    dict(fill="SUGARBEET", folder="sugarbeet", unit="ton", lbs=2000, yield_=28.82,
         yield_src="ACSC 2020-24", price=71.47, price_src="ACSC final payment 2020-24", harvest=None),
    # ND all potatoes 2021-25: 300, 300, 350, 335, 350 cwt/ac; price
    # $11.50 (2021), $12.90 (2022), $12.20 (2025).
    dict(fill="POTATO", folder="potato", unit="cwt", lbs=100, yield_=327,
         yield_src="ND 2021-25", price=12.20, price_src="ND (NASS)", harvest=(7, 8)),
]
# Fill types priced as a fixed ratio of another, as in the base game.
LINKED = {"SUGARBEET_CUT": "SUGARBEET"}

# Crops nobody grows around Manvel but a player still can. No real data, so
# each takes the yield ratio and price ratio (Manvel / base game) of its
# nearest real relative above; "AVG" is the acre-weighted grain and oilseed
# average (ACRES). harvest = Manvel harvest periods for the seasonal curve
# (from tools/manvelCrops), None = flat. Cotton, sugarcane and both rices
# can't be planted here (manvelCrops disables them) and are left alone.
# keep_conv: rescale forage converters so silage stays at base amounts, as
# for the real crops. Poplar is False: its chips are the crop, so chips per
# hectare follow its yield and the WOODCHIPS price (forestry) stays put.
ANALOGS = [
    dict(fill="SORGHUM", folder="sorghum", like="MAIZE", harvest=(6, 7), keep_conv=True),
    dict(fill="GREENBEAN", folder="greenBean", like="SOYBEAN", harvest=(5, 6), keep_conv=True),
    dict(fill="PEA", folder="pea", like="SOYBEAN", harvest=(4, 5), keep_conv=True),
    dict(fill="BEETROOT", folder="beetRoot", like="SUGARBEET", harvest=(6, 7), keep_conv=True),
    dict(fill="CARROT", folder="carrot", like="POTATO", harvest=(6, 7), keep_conv=True),
    dict(fill="PARSNIP", folder="parsnip", like="POTATO", harvest=(6, 7), keep_conv=True),
    dict(fill="SPINACH", folder="spinach", like="AVG", harvest=None, keep_conv=True),
    dict(fill="GRAPE", folder="grape", like="AVG", harvest=None, keep_conv=True),
    dict(fill="OLIVE", folder="olive", like="AVG", harvest=None, keep_conv=True),
    dict(fill="POPLAR", folder="poplar", like="AVG", harvest=None, keep_conv=False),
]

# Grass and hay. NASS 2025 North Dakota state overview: hay other than
# alfalfa 1.85 t/ac at $68/t (alfalfa 1.9 t at $92; FS25 has no alfalfa).
# A season is CUTS cuts; tedding turns grass windrow into hay liter for
# liter. Grass base yield is set so a typically managed field's cuts add up
# to that tonnage. The hay price is real on Hard; fresh grass, silage,
# chaff and straw keep their base-game price ratio to hay. Converters are
# not rescaled: mowing grass makes less windrow, as it should. Meadow
# (base game file, unfertilized, mowed from field edges) keeps its yield
# and gets the new prices.
HAY = dict(fill="DRYGRASS_WINDROW", tons_ac=1.85, usd_ton=68.0, cuts=3,
           src="NASS 2025 ND state overview, hay excl. alfalfa")
FORAGE_LINKED = ["GRASS_WINDROW", "GRASS", "SILAGE", "CHAFF", "FORAGE_MIXING"]
# Straw is priced from auction sales, not from hay. USDA AMS Dakota Hay
# Auction, Corsica SD, 2025-08-11: wheat straw rounds $75-80/t, average
# $77.45 (barley and oat straw $75). Pipestone MN rounds the same year sold
# at $35-38 a bale, which fits that price for a bale of about 900 lb.
STRAW = dict(fill="STRAW", usd_ton=77.45, src="USDA AMS Dakota Hay Auction, Corsica SD, 2025-08-11, wheat straw")

# --- downstream: what animals, greenhouses and factories make -------------
# FS25's animal and greenhouse output rates aren't real (a cow gives about a
# sixth of a real cow's milk, a sheep far more wool than a real one), so a
# real price per liter would make some of them exploits. Instead they earn
# at the same scale as field crops: base price x the acre-weighted grain and
# oilseed value ratio (yield ratio x price ratio, "AVG" in 3b, about 0.18).
# That keeps the base game's balance between livestock, greenhouses and
# field crops.
CROP_VALUE_SCALED = ["MILK", "GOATMILK", "BUFFALOMILK", "EGG", "WOOL", "HONEY",
                     "TOMATO", "LETTUCE", "STRAWBERRY", "SPRING_ONION", "NAPACABBAGE",
                     "CHILLI", "GARLIC", "ENOKI", "OYSTER", "RICESAPLINGS"]
# Priced as fertilizer, as the base game does (same ratio to solid fertilizer).
FERTILIZER_LINKED = ["MANURE", "LIQUIDMANURE", "DIGESTATE"]
# Production outputs: every recipe in the base game's placeables is read.
# Each output's price moves by how much its cheapest recipe's inputs moved
# (input value at Manvel prices / at base prices), so no recipe pays a
# better margin than it does in the base game. Routes through crops that got
# cheaper than others (oats for flour, for example) set the price; the rest
# earn less than base. The wood chain is unchanged, so its outputs are too.
# Electricity and methane are also vehicle fuels, so their prices stay; the
# preplaced biogas plant makes less electricity instead (BIOGAS).
PRODUCTION_SKIP = {"ELECTRICCHARGE", "METHANE", "WOODCHIPS"}
BIOGAS = "assets/bga250kwStandalone/bga250kw.xml"     # preplaced; base: $data/placeables/planET/bga250kw
# Pig food is the base game's complete pig ration in a bag. GIANTS' pig
# guide (farming-simulator.com, Animals 101: pigs) gives the ration: base
# feed 50% (corn), grains 25% (wheat, barley), protein 20% (soybeans), root
# crops 5% (potatoes, sugar beets). The bag's price moves by how much those
# crops moved, by liter, so it keeps its base-game premium over feeding
# your own grain. Fish food (Highlands Fishing) follows the same factor.
PIGFOOD_RATION = dict(MAIZE=0.50, WHEAT=0.125, BARLEY=0.125, SOYBEAN=0.20, POTATO=0.025, SUGARBEET=0.025)

# --- load-time script: scripts/ManvelEconomy.lua --------------------------
# What map XML can't reach: animal buy and sell prices, and types a DLC or
# mod adds (they load after the map and their definition wins). This tool
# writes the factors to SCRIPT_XML; the script applies them at load. DLC
# files are encrypted, so DLC types are named here by hand (names from a
# savegame's economy.xml) and scaled by factor, not set to a price.
SCRIPT_XML = "map/config/manvelEconomy.xml"
# DLC crops: fruit type and its fill types take a real relative's ratios.
DLC_CROPS = [
    dict(fruit="ONION", fills=["ONION", "ONION_DIRTY"], like="POTATO", dlc="Highlands Fishing"),
]
# DLC fill types and the factor each follows: "crop_value" (animals and
# what they make), "feed" (PIGFOOD's factor), "hay", "straw".
DLC_FILLS = [
    ("SALMON", "crop_value", "Highlands Fishing, fish"),
    ("TROUT", "crop_value", "Highlands Fishing, fish"),
    ("SALMONYOUNG", "crop_value", "Highlands Fishing, young fish"),
    ("TROUTYOUNG", "crop_value", "Highlands Fishing, young fish"),
    ("FISHFOOD", "feed", "Highlands Fishing, like pig food"),
    ("HAY_PELLETS", "hay", "Straw Harvest, like hay"),
    ("STRAW_PELLETS", "straw", "Straw Harvest, like straw"),
]

# --- inputs ---------------------------------------------------------------
# Weights: Grand Forks County acres (thousands), 2022 Census of Agriculture
# harvested area; barley from NASS 2020 planted (2022 undisclosed). Canola,
# beets and potatoes are undisclosed for the county and left out.
ACRES = dict(SOYBEAN=166.3, WHEAT=121.2, MAIZE=92.2, BARLEY=11.4, SUNFLOWER=0.76, OAT=0.2)
# NDSU EC1656 North Valley 2026, $/acre: seed, herbicide, fertilizer.
NDSU_INPUTS = dict(
    WHEAT=(26.00, 23.90, 111.88), BARLEY=(20.00, 22.70, 75.95), OAT=(16.00, 6.20, 98.35),
    CANOLA=(75.00, 15.60, 107.20), MAIZE=(94.50, 35.50, 131.14), SOYBEAN=(65.80, 35.40, 4.33),
    SUNFLOWER=(40.80, 28.60, 64.04))
# Precision Farming nitrogen removal per harvest on sandy loam (kg N/ha,
# fruitRequirement soilTypeIndex 2 "reduction") and kg N per liter of
# fertilizer. A field held at target needs this much N back each season.
PF_N_REMOVAL = dict(WHEAT=160, BARLEY=120, OAT=80, CANOLA=160, MAIZE=120, SOYBEAN=10, SUNFLOWER=50)
PF_N_PER_L = dict(FERTILIZER=0.27, LIQUIDFERTILIZER=0.39)
DIESEL_PER_GAL = 2.55        # NDSU EC1656 2026 farm diesel
LIME_PER_TON = 40.0          # bulk ag lime, $/short ton (2025; extension and custom-rate ranges $30-75 delivered)

BEGIN = "<!-- BEGIN cropEconomy: generated by tools/cropEconomy/build_crop_economy.py, do not edit by hand -->"
END = "<!-- END cropEconomy -->"
MONTHS = ["march", "april", "may", "june", "july", "august", "september",
          "october", "november", "december", "january", "february"]


def season_factors(harvest):
    if harvest is None:
        return [1.0] * 12
    trough = sum(harvest) / 2
    raw = []
    for p in range(1, 13):
        d = (p - trough) % 12
        if d <= RISE_PERIODS:
            v = -SEASON_AMPLITUDE + 2 * SEASON_AMPLITUDE * d / RISE_PERIODS
        else:
            v = SEASON_AMPLITUDE - 2 * SEASON_AMPLITUDE * (d - RISE_PERIODS) / (12 - RISE_PERIODS)
        raw.append(1 + v)
    mean = sum(raw) / 12
    return [round(f / mean, 2) for f in raw]


def read(p):
    raw = open(p, "rb").read()
    return raw.decode("utf-8-sig").replace("\r\n", "\n"), b"\r\n" in raw, raw.startswith(b"\xef\xbb\xbf")


def write(p, text, crlf, bom):
    if crlf:
        text = text.replace("\n", "\r\n")
    open(p, "wb").write((b"\xef\xbb\xbf" if bom else b"") + text.encode("utf-8"))


def fill_block(base_fill, name):
    return re.search(r'[ \t]*<fillType name="%s".*?</fillType>' % name, base_fill, re.S).group(0)


def set_price(block, price, factors=None):
    """Replace the economy price (and the factor list, if given) in a fillType block."""
    if factors is None:
        out, n = re.subn(r'(<economy\s+pricePerLiter=")[\d.]+(")', r"\g<1>%s\2" % price, block, count=1)
        assert n == 1
        return out
    ind = re.match(r"[ \t]*", block).group(0)
    econ = [f'{ind}    <economy pricePerLiter="{price}">', f"{ind}        <factors>"]
    for i, v in enumerate(factors):
        econ.append(f'{ind}            <factor period="{i + 1}" value="{v:.2f}" /> <!-- {MONTHS[i]} -->')
    econ += [f"{ind}        </factors>", f"{ind}    </economy>"]
    out, n = re.subn(r"[ \t]*<economy.*?</economy>", "\n".join(econ), block, count=1, flags=re.S)
    assert n == 1
    return out


def mean_factor(block):
    """Average of a fillType block's 12 monthly price factors (1.0 if it has none).
    A target sale price is divided by this so the year-average selling price
    is the target, whatever seasonal curve the base game gives the fill type.
    Inputs aren't: the factors move selling prices (FillTypeDesc economy
    history), and the inputs are bought."""
    f = [float(x) for x in re.findall(r'<factor period="\d+" value="([\d.]+)"', block)]
    return sum(f) / len(f) if f else 1.0


def weighted(values):
    """Acre-weighted mean of {crop: value} over ACRES."""
    return sum(ACRES[k] * values[k] for k in ACRES) / sum(ACRES.values())


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--game", required=True, help="FS25 install folder (contains data/)")
    ap.add_argument("--mod-root", default=os.path.join(HERE, "..", ".."))
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    root = os.path.abspath(a.mod_root)
    data = os.path.join(a.game, "data")

    base_fill = read(os.path.join(data, "maps", "maps_fillTypes.xml"))[0]
    base_fruit = read(os.path.join(data, "maps", "maps_fruitTypes.xml"))[0]
    base_spray = read(os.path.join(data, "maps", "maps_sprayTypes.xml"))[0]
    by_fill = {}

    # 1-3. crops
    print(f"{'crop':10}{'real':>9} {'unit':4}{'base L/m2':>10}{'new':>7}{'chg':>6}"
          f"{'$/L Hard':>10}{'old':>7}  {'Normal $/unit':>14}{'Hard':>7}{'real $/ac':>10}")
    blocks = []
    for c in CROPS:
        blk = fill_block(base_fill, c["fill"])
        mass = float(re.search(r'massPerLiter\s*="([\d.]+)"', blk).group(1))
        vprice = float(re.search(r'<economy\s+pricePerLiter="([\d.]+)"', blk).group(1))
        bfol = read(os.path.join(data, "foliage", c["folder"], c["folder"] + ".xml"))[0]
        c["base_lps"] = float(re.search(r'<harvest litersPerSqm="([\d.]+)"', bfol).group(1))
        mfol = read(os.path.join(root, "map", "foliage", c["folder"], c["folder"] + ".xml"))[0]
        c["seed_lps"] = float(re.search(r'<seeding[^>]*litersPerSqm="([\d.]+)"', mfol).group(1))
        unit_l = c["lbs"] / LB_PER_KG / mass            # liters per bushel / cwt / ton
        c["lps"] = round(YIELD_RATIO * c["yield_"] * unit_l / M2_PER_ACRE, 3)
        c["factors"] = season_factors(c["harvest"])
        fmean = sum(c["factors"]) / 12
        c["vprice"], c["newp"] = vprice, round(c["price"] / unit_l / fmean, 5)
        by_fill[c["fill"]] = c
        blocks.append(set_price(blk, f'{c["newp"]:.5f}', c["factors"]))
        hard_unit = c["newp"] * fmean * unit_l
        print(f"{c['fill']:10}{c['yield_']:9.1f} {c['unit']:4}{c['base_lps']:10.3f}{c['lps']:7.3f}"
              f"{(c['lps'] / c['base_lps'] - 1) * 100:5.0f}%{c['newp']:10.4f}{vprice:7.3f}  "
              f"{hard_unit * NORMAL:14.2f}{hard_unit:7.2f}{c['price'] * c['yield_']:10.0f}")

    for fill, src in LINKED.items():
        blk = fill_block(base_fill, fill)
        vprice = float(re.search(r'<economy\s+pricePerLiter="([\d.]+)"', blk).group(1))
        s = by_fill[src]
        p = round(s["newp"] * vprice / s["vprice"], 5)
        blocks.append(set_price(blk, f"{p:.5f}", s["factors"]))
        print(f"{fill:10} {p:.4f} $/L (base ratio to {src}: {vprice / s['vprice']:.2f})")

    # 3b. crops with no real data: copy their nearest relative's ratios
    ratio = {k: (by_fill[k]["lps"] / by_fill[k]["base_lps"], by_fill[k]["newp"] / by_fill[k]["vprice"])
             for k in by_fill}
    ratio["AVG"] = (weighted({k: ratio[k][0] for k in ACRES}), weighted({k: ratio[k][1] for k in ACRES}))
    print(f"\nno real data (ratios of the crop named, AVG = acre-weighted grain/oilseed "
          f"{ratio['AVG'][0]:.3f} yield, {ratio['AVG'][1]:.3f} price):")
    for c in ANALOGS:
        blk = fill_block(base_fill, c["fill"])
        c["vprice"] = float(re.search(r'<economy\s+pricePerLiter="([\d.]+)"', blk).group(1))
        bfol = read(os.path.join(data, "foliage", c["folder"], c["folder"] + ".xml"))[0]
        c["base_lps"] = float(re.search(r'<harvest litersPerSqm="([\d.]+)"', bfol).group(1))
        ry, rp = ratio[c["like"]]
        c["lps"] = round(c["base_lps"] * ry, 3)
        c["factors"] = season_factors(c["harvest"]) if c["harvest"] else None
        c["newp"] = round(c["vprice"] * rp, 5)
        blocks.append(set_price(blk, f'{c["newp"]:.5f}', c["factors"]))
        print(f"  {c['fill']:10} like {c['like']:9} yield {c['base_lps']:7.3f} -> {c['lps']:7.3f}"
              f"   price {c['vprice']:.4f} -> {c['newp']:.4f}   value {ry * rp * 100:4.0f}% of base")

    # 3c. grass and hay at North Dakota numbers
    hblk = fill_block(base_fill, HAY["fill"])
    hmass = float(re.search(r'massPerLiter\s*="([\d.]+)"', hblk).group(1))
    hbase = float(re.search(r'<economy\s+pricePerLiter="([\d.]+)"', hblk).group(1))
    hay_p = round(HAY["usd_ton"] / 907.185 * hmass, 5)
    hay_f = hay_p / hbase
    blocks.append(set_price(hblk, f"{hay_p:.5f}"))
    gbase = float(re.search(r'<harvest litersPerSqm="([\d.]+)"',
                            read(os.path.join(data, "foliage", "grass", "grass.xml"))[0]).group(1))
    cut_l = HAY["tons_ac"] * 907.185 / M2_PER_ACRE / HAY["cuts"] / hmass      # L/m2 of hay per cut
    grass_lps = round(cut_l / (2 * TYPICAL_MANAGEMENT), 3)
    print(f"\ngrass and hay ({HAY['src']}: {HAY['tons_ac']} t/ac, ${HAY['usd_ton']:.0f}/t, {HAY['cuts']} cuts):")
    print(f"  GRASS yield {gbase:.3f} -> {grass_lps:.3f} L/m2 ({grass_lps / gbase * 100:.0f}% of base)")
    print(f"  {HAY['fill']:17}{hay_p:8.5f} $/L   base {hbase:.3f}   ({hay_f * 100:.1f}% of base)")
    for fill in FORAGE_LINKED:
        blk = fill_block(base_fill, fill)
        vprice = float(re.search(r'<economy\s+pricePerLiter="([\d.]+)"', blk).group(1))
        p_ = round(vprice * hay_f, 5)
        blocks.append(set_price(blk, f"{p_:.5f}"))
        print(f"  {fill:17}{p_:8.5f} $/L   base {vprice:.3f}")
    sblk = fill_block(base_fill, STRAW["fill"])
    smass = float(re.search(r'massPerLiter\s*="([\d.]+)"', sblk).group(1))
    sbase = float(re.search(r'<economy\s+pricePerLiter="([\d.]+)"', sblk).group(1))
    straw_p = round(STRAW["usd_ton"] / 907.185 * smass / mean_factor(sblk), 5)
    blocks.append(set_price(sblk, f"{straw_p:.5f}"))
    print(f"  {'STRAW':17}{straw_p:8.5f} $/L   base {sbase:.3f}   (${STRAW['usd_ton']:.2f}/t, {STRAW['src']})")
    grass = dict(folder="grass", lps=grass_lps)

    # 4. inputs
    seed_l_ha = {k: by_fill[k]["seed_lps"] * 10000 for k in ACRES}
    seed_usd_ha = {k: NDSU_INPUTS[k][0] / HA_PER_ACRE for k in ACRES}
    herb_usd_ha = {k: NDSU_INPUTS[k][1] / HA_PER_ACRE for k in ACRES}
    fert_usd_ha = {k: NDSU_INPUTS[k][2] / HA_PER_ACRE for k in ACRES}
    herb_l_ha = float(re.search(r'<sprayType name="HERBICIDE"\s+litersPerSecond="([\d.]+)"', base_spray).group(1)) * SPRAY_L_HA
    usd_per_kg_n = weighted(fert_usd_ha) / weighted(PF_N_REMOVAL)
    inputs = {
        "SEEDS": weighted(seed_usd_ha) / weighted(seed_l_ha),
        "FERTILIZER": usd_per_kg_n * PF_N_PER_L["FERTILIZER"],
        "LIQUIDFERTILIZER": usd_per_kg_n * PF_N_PER_L["LIQUIDFERTILIZER"],
        "HERBICIDE": weighted(herb_usd_ha) / herb_l_ha,
        "LIME": LIME_PER_TON / 907.185 * float(re.search(r'massPerLiter\s*="([\d.]+)"', fill_block(base_fill, "LIME")).group(1)),
        "DIESEL": DIESEL_PER_GAL / L_PER_GAL,
    }
    print(f"\ninputs (acre-weighted over {', '.join(ACRES)}):")
    print(f"  fertilizer: ${usd_per_kg_n:.2f} per kg N delivered (NDSU fertilizer $ / PF N removal; "
          f"covers P and K too)   herbicide: {herb_l_ha:.0f} L/ha per pass")
    for fill, p in inputs.items():
        blk = fill_block(base_fill, fill)
        vprice = float(re.search(r'<economy\s+pricePerLiter="([\d.]+)"', blk).group(1))
        blocks.append(set_price(blk, f"{p:.5f}"))
        print(f"  {fill:17}{p:8.4f} $/L   base {vprice:.3f}   ({p / vprice * 100:.0f}% of base)")
    print("  seed cost per acre, game vs NDSU:",
          ", ".join(f"{k.lower()} ${by_fill[k]['seed_lps'] * M2_PER_ACRE * inputs['SEEDS']:.0f}/{NDSU_INPUTS[k][0]:.0f}"
                    for k in NDSU_INPUTS))

    # 5. downstream: animal and greenhouse products, manure, productions
    base_p = {}
    for m_ in re.finditer(r'<fillType name="([A-Z_0-9]+)".*?</fillType>', base_fill, re.S):
        pm = re.search(r'<economy\s+pricePerLiter="([\d.]+)"', m_.group(0))
        if pm:
            base_p[m_.group(1)] = float(pm.group(1))
    new_p = dict(base_p)
    for b in blocks:
        new_p[re.search(r'<fillType name="([A-Z_0-9]+)"', b).group(1)] = float(
            re.search(r'<economy\s+pricePerLiter="([\d.]+)"', b).group(1))
    crop_value = ratio["AVG"][0] * ratio["AVG"][1]
    fert_f = inputs["FERTILIZER"] / base_p["FERTILIZER"]
    print(f"\nanimal and greenhouse products x{crop_value:.3f} (crop value), manure x{fert_f:.3f} (fertilizer):")
    fixed = {}
    for fill in CROP_VALUE_SCALED:
        fixed[fill] = base_p[fill] * crop_value
    for fill in FERTILIZER_LINKED:
        fixed[fill] = base_p[fill] * fert_f
    feed_f = (sum(s * new_p[k] for k, s in PIGFOOD_RATION.items())
              / sum(s * base_p[k] for k, s in PIGFOOD_RATION.items()))
    fixed["PIGFOOD"] = base_p["PIGFOOD"] * feed_f
    for fill, p_ in fixed.items():
        new_p[fill] = p_
        print(f"  {fill:17}{p_:8.5f} $/L   base {base_p[fill]:.3f}")
    print(f"  (PIGFOOD from its ration x{feed_f:.3f})")

    recipes = []      # (output, amount, [(input, amount)])
    for f_ in sorted(glob.glob(os.path.join(data, "placeables", "**", "*.xml"), recursive=True)):
        t = read(f_)[0]
        if "<productions" not in t:
            continue
        for pr in re.finditer(r'<production\b([^>]*)>(.*?)</production>', t, re.S):
            ins = [(n, float(x)) for n, x in re.findall(r'<input\s+fillType="([A-Z_0-9]+)"\s+amount="([\d.]+)"', pr.group(2))]
            for n, x in re.findall(r'<output\s+fillType="([A-Z_0-9]+)"\s+amount="([\d.]+)"', pr.group(2)):
                recipes.append((n, float(x), ins))
    priced = {re.search(r'<fillType name="([A-Z_0-9]+)"', b).group(1) for b in blocks} | set(fixed)
    outputs = sorted({r[0] for r in recipes} - PRODUCTION_SKIP - priced)

    def factor(ins):
        old = sum(a * base_p.get(n, 0) for n, a in ins)
        return sum(a * new_p.get(n, 0) for n, a in ins) / old if old else None

    for _ in range(20):           # outputs feed other recipes (flour -> bread -> ...); settle
        for o in outputs:
            fs = [x for x in (factor(r[2]) for r in recipes if r[0] == o) if x is not None]
            if fs and o in base_p:
                new_p[o] = base_p[o] * min(fs)
    print("\nproduction outputs (cheapest recipe's input change; unchanged ones left out):")
    for o in outputs:
        if o in base_p and abs(new_p[o] / base_p[o] - 1) > 0.001:
            fixed[o] = new_p[o]
            print(f"  {o:20}{new_p[o]:8.4f} $/L   base {base_p[o]:.3f}   x{new_p[o] / base_p[o]:.3f}")
    for fill, p_ in fixed.items():
        blocks.append(set_price(fill_block(base_fill, fill), f"{p_:.5f}"))

    # preplaced biogas plant: electricity follows its input's price change
    bga_base = read(os.path.join(data, "placeables", "planET", "bga250kw", "bga250kw.xml"))[0]
    bga_edits = []
    print("\nbiogas plant (preplaced), electricity per cycle:")
    for pr in re.finditer(r'<production id="([^"]+)".*?</production>', bga_base, re.S):
        ins = [(n, float(x)) for n, x in re.findall(r'<input\s+fillType="([A-Z_0-9]+)"\s+amount="([\d.]+)"', pr.group(0))]
        el = float(re.search(r'<output\s+fillType="ELECTRICCHARGE"\s+amount="([\d.]+)"', pr.group(0)).group(1))
        f = factor(ins)
        bga_edits.append((pr.group(1), round(el * f)))
        print(f"  {pr.group(1):20}{el:6.0f} -> {round(el * f):5d}   (input x{f:.3f})")

    # converters: keep forage and mowing output where the base game has it
    conv_edits = []
    for conv in ("FORAGEHARVESTER", "MOWER"):
        sec = re.search(r'<fruitTypeConverter name="%s">.*?</fruitTypeConverter>' % conv, base_fruit, re.S).group(0)
        for c in CROPS + [a for a in ANALOGS if a["keep_conv"]]:
            m_ = re.search(r'<converter from="%s" to="([A-Z_]+)" factor="([\d.]+)"' % c["fill"], sec)
            if m_:
                conv_edits.append((conv, c["fill"], m_.group(1), round(float(m_.group(2)) * c["base_lps"] / c["lps"], 3)))
    print("\nconverters:", ", ".join(f"{cv}/{f}->{t} {x}" for cv, f, t, x in conv_edits))

    # load-time script factors
    named = {"crop_value": crop_value, "feed": feed_f, "hay": hay_f, "straw": straw_p / sbase}
    map_scale = {}
    for b in blocks:
        n_ = re.search(r'<fillType name="([A-Z_0-9]+)"', b).group(1)
        if base_p.get(n_):
            map_scale[n_] = new_p[n_] / base_p[n_]
    sx = ['<?xml version="1.0" encoding="utf-8" standalone="no"?>',
          "<!-- Generated by tools/cropEconomy/build_crop_economy.py, do not edit by hand.",
          "     Read at load by scripts/ManvelEconomy.lua. Factors are new/base and are",
          "     multiplied into whatever the game loaded, so a type that doesn't exist",
          "     (DLC not installed) is skipped. -->",
          "<manvelEconomy>",
          f'    <!-- buy and sell curves of every animal subtype: the crop-value scale -->',
          f'    <animals priceScale="{crop_value:.4f}"/>',
          f'    <!-- crops a DLC or mod adds that are not listed below: grain and oilseed average -->',
          f'    <newCrops yieldScale="{ratio["AVG"][0]:.4f}" priceScale="{ratio["AVG"][1]:.4f}"/>',
          "    <crops>"]
    print("\nload-time script (" + SCRIPT_XML + "):")
    print(f"  animals x{crop_value:.3f}; new crops yield x{ratio['AVG'][0]:.3f} price x{ratio['AVG'][1]:.3f}")
    for c in DLC_CROPS:
        ry, rp = ratio[c["like"]]
        sx.append(f'        <crop fruitType="{c["fruit"]}" like="{c["like"]}" yieldScale="{ry:.4f}" priceScale="{rp:.4f}"> <!-- {c["dlc"]} -->')
        sx += [f'            <fillType name="{f}"/>' for f in c["fills"]]
        sx.append("        </crop>")
        print(f"  {c['fruit']:17} like {c['like']}: yield x{ry:.3f} price x{rp:.3f}")
    sx += ["    </crops>", "    <fillTypes>"]
    for f, k, why in DLC_FILLS:
        sx.append(f'        <fillType name="{f}" priceScale="{named[k]:.4f}" why="{why}"/>')
        print(f"  {f:17} x{named[k]:.3f} ({k})")
    sx += ["    </fillTypes>",
           "    <!-- already applied by map/config/fillTypes.xml; the script uses these to price",
           "         the outputs of DLC productions -->",
           "    <mapPrices>"]
    sx += [f'        <fillType name="{n_}" priceScale="{s:.4f}"/>' for n_, s in sorted(map_scale.items())]
    sx += ["    </mapPrices>", "</manvelEconomy>", ""]

    if a.dry_run:
        print("\n(dry run, nothing written)")
        return

    for c in CROPS + ANALOGS + [grass]:
        p = os.path.join(root, "map", "foliage", c["folder"], c["folder"] + ".xml")
        t, crlf, bom = read(p)
        t2, n = re.subn(r'(<harvest litersPerSqm=")[\d.]+(")', r"\g<1>%s\2" % c["lps"], t, count=1)
        assert n == 1, p
        write(p, t2, crlf, bom)

    p = os.path.join(root, "map", "config", "fruitTypes.xml")
    t, crlf, bom = read(p)
    for conv, fill, to, x in conv_edits:
        sec = re.search(r'<fruitTypeConverter name="%s">.*?</fruitTypeConverter>' % conv, t, re.S)
        new_sec, n = re.subn(r'(<converter from="%s" to="%s" factor=")[\d.]+(")' % (fill, to),
                             r"\g<1>%s\2" % x, sec.group(0), count=1)
        assert n == 1, (conv, fill)
        t = t[:sec.start()] + new_sec + t[sec.end():]
    write(p, t, crlf, bom)

    p = os.path.join(root, "map", "config", "fillTypes.xml")
    t, crlf, bom = read(p)
    gen = "        " + BEGIN + "\n" + "\n".join(blocks) + "\n        " + END
    old = re.compile(r"[ \t]*<!-- BEGIN crop(?:Prices|Economy):.*?<!-- END crop(?:Prices|Economy) -->", re.S)
    if old.search(t):
        t = old.sub(lambda _: gen, t, count=1)
    else:
        assert "    </fillTypes>" in t
        t = t.replace("    </fillTypes>", gen + "\n    </fillTypes>", 1)
    write(p, t, crlf, bom)

    p = os.path.join(root, BIOGAS)
    t, crlf, bom = read(p)
    for pid, amt in bga_edits:
        sec = re.search(r'<production id="%s".*?</production>' % pid, t, re.S)
        new_sec, n = re.subn(r'(<output\s+fillType="ELECTRICCHARGE"\s+amount=")[\d.]+(")',
                             r"\g<1>%d\2" % amt, sec.group(0), count=1)
        assert n == 1, pid
        t = t[:sec.start()] + new_sec + t[sec.end():]
    note = "<!-- ELECTRICCHARGE amounts generated by tools/cropEconomy/build_crop_economy.py -->"
    if note not in t:
        t = t.replace("        <productions ", "        " + note + "\n        <productions ", 1)
    write(p, t, crlf, bom)
    p = os.path.join(root, SCRIPT_XML)
    write(p, "\n".join(sx), *(read(p)[1:] if os.path.exists(p) else (True, False)))
    print("\nwrote foliage yields, fruitTypes.xml converters, fillTypes.xml prices, biogas outputs, "
          + SCRIPT_XML)


if __name__ == "__main__":
    main()
