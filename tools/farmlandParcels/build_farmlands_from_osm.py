"""Build map/data/infoLayer_farmlands.png from manvel_parcels.osm.

The parcels are used exactly as drawn: each is placed into game coordinates
(farmland_common.osm_to_px) and burned into the layer. Nothing is cut, filled
or smoothed. Anything that disagrees with the game is reported instead, in
releases/parcels_conflicts.txt.

Farmland ids: parcel_farmland.json maps each way id to its farmland; a
ref=<id> tag on the way (set in JOSM) overrides that. Ways listed under
"public" stay unowned. A parcel with no id stops the build. Farmyards are
burned on top of the farmland parcels around them.

    python tools/farmlandParcels/build_farmlands_from_osm.py           # write the layer
    python tools/farmlandParcels/build_farmlands_from_osm.py --check   # report only

Needs numpy, Pillow and shapely 2.x.
"""
import argparse, json, re, sys
import numpy as np
from PIL import Image, ImageDraw
import farmland_common as fc


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--check", action="store_true", help="report only, don't write the layer")
    args = ap.parse_args()

    ids = json.loads((fc.HERE / "parcel_farmland.json").read_text())
    parcels = fc.read_parcels()
    missing, shapes = [], []
    for p in parcels:
        ref = p["tags"].get("ref", "")
        if ref.isdigit():
            k = int(ref)
        elif p["id"] in ids["public"]:
            continue
        elif p["id"] in ids["farmland"]:
            k = ids["farmland"][p["id"]]
        else:
            c = p["geom"].representative_point()
            missing.append(f"  way {p['id']} ({p['kind']}, {p['geom'].area / 1e4:.1f} ha, "
                           f"near x {c.x - fc.O:.0f} z {c.y - fc.O:.0f} in game)")
            continue
        if not 1 <= k <= 254:
            sys.exit(f"way {p['id']}: farmland id {k} out of range 1..254")
        p["farmland"] = k
        shapes.append(p)
    if missing:
        sys.exit("These parcels have no farmland id. Add them to parcel_farmland.json, "
                 "or give the way a ref=<id> tag in JOSM:\n" + "\n".join(missing))

    order = sorted(shapes, key=lambda p: (p["kind"] == "farmyard", -p["geom"].area))
    L = fc.rasterize([(p["geom"], p["farmland"]) for p in order])

    # ---- compare with the game ----
    fields = fc.read_fields()
    F = fc.rasterize([(g, i) for i, g in enumerate(fields.values(), 1)], fill=0, dtype=np.uint16)
    field_rep = []
    for i, name in enumerate(fields, 1):
        v = L[F == i]
        if not v.size:
            continue
        vals, cnt = np.unique(v, return_counts=True)
        own = vals[cnt.argmax()]
        if own == fc.UNOWNED:
            field_rep.append(f"{name} in map.i3d: mostly unowned")
            continue
        other = [(int(a), int(c)) for a, c in zip(vals, cnt) if a != own and c >= 5]
        if other:
            # in game a field is numbered by the farmland it sits on
            ys, xs = np.nonzero((F == i) & (L != own))
            where = ", ".join(f"{c} m2 ({100 * c / v.size:.1f}%) in "
                              + ("unowned land" if a == fc.UNOWNED else f"farmland {a}") for a, c in other)
            field_rep.append(f"field {own} ({name} in map.i3d): {where}; "
                             f"in-game position x {xs.min()}-{xs.max()}, z {ys.min()}-{ys.max()}")

    roads = json.loads((fc.PDA_SRC / "ingame_roads.json").read_text())
    im = Image.new("L", (fc.N, fc.N))
    d = ImageDraw.Draw(im)
    for lst in roads.values():
        for r in lst:
            d.line([(x + fc.O, z + fc.O) for x, z in r["pts"]], fill=255, width=17, joint="curve")
    road = (np.array(im) > 0) | (np.array(Image.open(fc.PDA_SRC / "road_mask.png").convert("L")) > 0)
    water = np.array(Image.open(fc.PDA_SRC / "water_mask.png").convert("L")) > 0

    def by_farmland(mask):
        return {int(a): round(b / 1e4, 2) for a, b in zip(*np.unique(L[mask & (L != fc.UNOWNED)], return_counts=True)) if b >= 300}

    on_road, in_river = by_farmland(road), by_farmland(water)

    in_layer = set(np.unique(L).tolist()) - {fc.UNOWNED}
    in_xml = {int(m) for m in re.findall(r'<farmland id="(\d+)"', fc.FARMLANDS_XML.read_text(encoding="utf-8"))}

    lines = ["manvel_parcels.osm vs the game", "",
             f"{len(in_layer)} farmlands, {(L != fc.UNOWNED).sum() / 1e4:.1f} ha owned", ""]
    lines += ["Fields not wholly inside one farmland:"] + ["  " + r for r in field_rep] if field_rep \
        else ["Fields not wholly inside one farmland: none"]
    lines += ["", "Owned land on roads (ha by farmland; 36 and 43 cross the private drive on purpose):"]
    lines += [f"  farmland {k}: {v}" for k, v in on_road.items()] or ["  none"]
    lines += ["", "Owned land in the river: " + (", ".join(f"farmland {k}: {v} ha" for k, v in in_river.items()) or "none")]
    if in_layer - in_xml:
        lines += ["", f"In the layer but missing from farmlands.xml (add them): {sorted(in_layer - in_xml)}"]
    if in_xml - in_layer:
        lines += ["", f"In farmlands.xml but not in the layer (remove them): {sorted(in_xml - in_layer)}"]
    report = "\n".join(lines) + "\n"
    print(report)

    out_dir = fc.ROOT / "releases"
    out_dir.mkdir(exist_ok=True)
    (out_dir / "parcels_conflicts.txt").write_text(report)
    if args.check:
        print("--check: layer not written")
        return
    Image.fromarray(L, "L").save(fc.LAYER, optimize=True)
    print(f"wrote {fc.LAYER.relative_to(fc.ROOT)}")
    print("next: python tools/farmlandPricing/build_farmland_prices.py, then open and save map/map.i3d in GIANTS Editor")


if __name__ == "__main__":
    main()
