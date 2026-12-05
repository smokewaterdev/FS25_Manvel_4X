#!/usr/bin/env python3
"""
Build the website's yield-zone map: the in-game PDA (map/overview.dds) with
each field tinted by its Precision Farming soil zone (map/data/soilMap.png),
field numbers on top, and a legend underneath.

Writes docs/assets/images/yield-zones.jpg. Reads the shipped assets only;
overview.dds, soilMap.png and map.i3d are never modified.

How the pieces line up
- overview.dds is 4096 px over the 8192 m MapToPlay context box (2 m/px);
  the 4096 m playable square is its center 2048 px.
- soilMap.png is 2048 px over the playable square (also 2 m/px), north up,
  so it overlays that center crop 1:1.
- "Field" pixels are taken from the PDA itself (its hatched field browns),
  so the tint follows exactly what the in-game map draws as field.
- Field numbers sit at each field's nameIndicator, the same spot the game
  puts its label. FS25 numbers a field by the farmland it sits on, so the
  number is read from map/data/infoLayer_farmlands.png at that point.
  Neither the GE node name (fieldN) nor the node order matches it.

Usage:
  python tools/docsImages/build_yield_zone_map.py [mod_root]

Needs Pillow and numpy.
"""
import os
import re
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_SIZE = 1600          # px, map square on the web page
TINT_ALPHA = 0.72        # how strongly the zone colour covers the PDA hatch

# Ordered by yield. Diverging around the "normal" baseline (multiplier 1.0):
# a cool pole for better-than-baseline, warm steps for worse, a neutral
# cream for the baseline. Checked for colour-vision separation; the teal is
# kept darker and greener than the PDA's river blue.
ZONES = [
    # (soilMap value, colour, name, PF label)
    (2, (31, 122, 140), "Prime", "Loam"),
    (1, (236, 230, 212), "Normal", "Sandy loam"),
    (0, (227, 153, 77), "Moderately limited", "Loamy sand"),
    (3, (176, 65, 44), "Wet or flood-prone", "Silty clay"),
]

FONT_CANDIDATES = [
    "Barlow-SemiBold.ttf", "Barlow-Medium.ttf",
    "C:/Windows/Fonts/segoeuib.ttf", "C:/Windows/Fonts/arialbd.ttf",
    "/Library/Fonts/Arial Bold.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "DejaVuSans-Bold.ttf",
]
FONT_REGULAR = [
    "Barlow-Regular.ttf",
    "C:/Windows/Fonts/segoeui.ttf", "C:/Windows/Fonts/arial.ttf",
    "/Library/Fonts/Arial.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    "DejaVuSans.ttf",
]


def font(size, candidates):
    for name in candidates:
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default()


def field_labels(i3d_path):
    """[(node order, world x, world z)] of each nameIndicator under gameplay/fields."""
    text = open(i3d_path, encoding="utf-8").read()
    start = text.index('<TransformGroup name="fields"')
    header = re.compile(
        r'<TransformGroup name="field\d+" translation="([^"]+)" nodeId="\d+">')
    name_ind = re.compile(
        r'<TransformGroup name="nameIndicator"(?: translation="([^"]+)")?')
    heads = list(header.finditer(text, start))
    labels = []
    for i, m in enumerate(heads):
        end = heads[i + 1].start() if i + 1 < len(heads) else len(text)
        fx, _, fz = (float(v) for v in m.group(1).split())
        n = name_ind.search(text, m.end(), end)
        nx = nz = 0.0
        if n and n.group(1):
            nx, _, nz = (float(v) for v in n.group(1).split())
        labels.append((i + 1, fx + nx, fz + nz))
    return labels


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "..")
    root = os.path.abspath(root)

    dds = Image.open(os.path.join(root, "map", "overview.dds"))
    dds.load()
    full = dds.convert("RGB")
    c = full.size[0] // 4                       # 1024 for a 4096 canvas
    pda = np.asarray(full.crop((c, c, 3 * c, 3 * c))).astype(np.float32)

    soil = np.asarray(Image.open(os.path.join(root, "map", "data", "soilMap.png")))
    if soil.shape[:2] != pda.shape[:2]:
        raise SystemExit(f"soil map {soil.shape} doesn't match PDA crop {pda.shape}")

    r, g, b = pda[..., 0], pda[..., 1], pda[..., 2]
    is_field = (r - b > 55) & (g - b > 20) & (r < 170)
    print(f"field pixels: {is_field.mean():.1%} of the playable square")

    colour = np.zeros_like(pda)
    for value, rgb, *_ in ZONES:
        colour[soil == value] = rgb
    out = pda.copy()
    m = is_field[..., None]
    out = np.where(m, pda * (1 - TINT_ALPHA) + colour * TINT_ALPHA, pda)
    img = Image.fromarray(out.clip(0, 255).astype(np.uint8))

    src = img.size[0]
    img = img.resize((OUT_SIZE, OUT_SIZE), Image.LANCZOS)
    k = OUT_SIZE / src / 2                      # px per metre at output size

    # Field numbers
    d = ImageDraw.Draw(img)
    f_num = font(24, FONT_CANDIDATES)
    labels = field_labels(os.path.join(root, "map", "map.i3d"))
    farmlands = np.asarray(Image.open(
        os.path.join(root, "map", "data", "infoLayer_farmlands.png")))
    fn = farmlands.shape[0]
    for _, wx, wz in labels:
        px, py = (wx + 2048) * k, (wz + 2048) * k
        if not (0 <= px < OUT_SIZE and 0 <= py < OUT_SIZE):
            continue
        farmland = int(farmlands[int((wz + 2048) / 4096 * fn),
                                 int((wx + 2048) / 4096 * fn)])
        if farmland == 0:
            print(f"warning: label at {wx:.0f},{wz:.0f} isn't on a farmland, skipped")
            continue
        t = str(farmland)
        w = d.textlength(t, font=f_num)
        rad = max(17, w / 2 + 8)
        d.ellipse((px - rad, py - 17, px + rad, py + 17),
                  fill=(255, 255, 255), outline=(40, 40, 40), width=2)
        d.text((px, py), t, font=f_num, fill=(30, 30, 30), anchor="mm")
    print(f"labelled {len(labels)} fields")

    # Legend strip + scale bar
    pad, strip = 24, 120
    canvas = Image.new("RGB", (OUT_SIZE, OUT_SIZE + strip), (250, 248, 242))
    canvas.paste(img, (0, 0))
    d = ImageDraw.Draw(canvas)
    f_b, f_r, f_s = font(26, FONT_CANDIDATES), font(20, FONT_REGULAR), font(18, FONT_REGULAR)
    y0 = OUT_SIZE + 22
    x = pad
    for _, rgb, name, pf in ZONES:
        d.rectangle((x, y0, x + 34, y0 + 34), fill=rgb, outline=(60, 60, 60), width=1)
        d.text((x + 46, y0 - 2), name, font=f_b, fill=(30, 30, 30))
        d.text((x + 46, y0 + 28), f"PF: {pf}", font=f_r, fill=(90, 90, 90))
        x += 46 + max(d.textlength(name, font=f_b), d.textlength(f"PF: {pf}", font=f_r)) + 44

    bar_m = 1000
    bar = bar_m * OUT_SIZE / 4096               # the square is 4096 m across
    bx, by = OUT_SIZE - pad - bar, OUT_SIZE + strip - 34
    d.rectangle((bx, by, bx + bar, by + 6), fill=(40, 40, 40))
    d.text((bx + bar, by - 6), "1 km", font=f_s, fill=(40, 40, 40), anchor="rb")
    d.text((pad, OUT_SIZE + strip - 28),
           "Field color = PF soil zone (USDA SSURGO). Numbers are in-game field numbers. North is up.",
           font=f_s, fill=(90, 90, 90))

    out_path = os.path.join(root, "docs", "assets", "images", "yield-zones.jpg")
    canvas.save(out_path, quality=88, optimize=True, progressive=True)
    print(f"wrote {out_path} ({os.path.getsize(out_path) // 1024} KB)")


if __name__ == "__main__":
    main()
