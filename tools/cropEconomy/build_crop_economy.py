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

    # converters: keep forage and mowing output where the base game has it
    conv_edits = []
    for conv in ("FORAGEHARVESTER", "MOWER"):
        sec = re.search(r'<fruitTypeConverter name="%s">.*?</fruitTypeConverter>' % conv, base_fruit, re.S).group(0)
        for c in CROPS:
            m_ = re.search(r'<converter from="%s" to="([A-Z_]+)" factor="([\d.]+)"' % c["fill"], sec)
            if m_:
                conv_edits.append((conv, c["fill"], m_.group(1), round(float(m_.group(2)) * c["base_lps"] / c["lps"], 3)))
    print("\nconverters:", ", ".join(f"{cv}/{f}->{t} {x}" for cv, f, t, x in conv_edits))

    if a.dry_run:
        print("\n(dry run, nothing written)")
        return

    for c in CROPS:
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
    print("\nwrote foliage yields, fruitTypes.xml converters, fillTypes.xml prices")


if __name__ == "__main__":
    main()
