"""Plant meadow on grass-textured ground that has no foliage on it.

    python tools/fieldEdges/fill_bare_grass.py           # dry run: report only
    python tools/fieldEdges/fill_bare_grass.py --apply   # edit densityMap_fruits.gdm in place

A 0.25 m fruit cell gets meadow (greenMiddle) when all of these hold:
- its 1 m terrain cell is painted grass01 or grass02,
- it has no foliage at all (fruit value 0),
- it has no ground type (not field soil),
- it lies outside every field polygon (holes such as field21's forest island
  count as outside).
Existing foliage is never replaced. Placeables are not excluded: clean up
yards in GE by hand where meadow pokes through. Close GIANTS Editor first.
"""
import sys, numpy as np, xml.etree.ElementTree as ET
from pathlib import Path
from PIL import Image, ImageDraw
from shapely.geometry import Polygon, MultiPolygon

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE)); sys.path.insert(0, str(ROOT / "tools" / "fieldLabels"))
from gdm import decode, encode
from fix_field_labels import fields, T

Image.MAX_IMAGE_PIXELS = None
D = ROOT / "map" / "data"
S = 4
MEADOW = 3 | (3 << 7)   # meadow (FoliageType 3), state 3 = greenMiddle


def field_raster(scale):
    scene = ET.parse(ROOT / "map" / "map.i3d").getroot().find("Scene")
    im = Image.new("1", (4096 * scale, 4096 * scale), 0); d = ImageDraw.Draw(im)
    for f, a in fields(scene):
        pp = f.find("TransformGroup[@name='polygonPoints']")
        if pp is None:
            continue
        P = Polygon([(a[0] + T(p)[0] + 2048, a[2] + T(p)[2] + 2048) for p in pp]).buffer(0)
        for g in (P.geoms if isinstance(P, MultiPolygon) else [P]):
            d.polygon([(x * scale, z * scale) for x, z in g.exterior.coords], fill=1)
            for h in g.interiors:
                d.polygon([(x * scale, z * scale) for x, z in h.coords], fill=0)
    return np.array(im)


def main(apply):
    grass = (np.array(Image.open(D / "grass01_weight.png")) > 0) | (np.array(Image.open(D / "grass02_weight.png")) > 0)
    ok = np.repeat(np.repeat(grass, S, 0), S, 1); del grass
    ok &= ~field_raster(S)
    G, _ = decode(D / "densityMap_ground.gdm"); ok &= G == 0; del G
    F, fh = decode(D / "densityMap_fruits.gdm")
    plant = ok & (F == 0); del ok
    print(f"bare grass to plant: {plant.sum() / S / S / 1e4:.2f} ha")
    if not plant.any():
        print("nothing to do"); return
    F[plant] = MEADOW
    if apply:
        encode(F, fh, D / "densityMap_fruits.gdm")
        print("written. Open map.i3d in GIANTS Editor to check, then save.")
    else:
        print("dry run - pass --apply to write")


if __name__ == "__main__":
    main("--apply" in sys.argv)
