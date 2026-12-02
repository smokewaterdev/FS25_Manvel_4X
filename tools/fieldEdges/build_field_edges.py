"""Replace the mudDark apron maps4fs paints outside every field with grass, and
plant meadow on the bare part of it so grass runs right up to the field edge.

    python tools/fieldEdges/build_field_edges.py           # dry run: report only
    python tools/fieldEdges/build_field_edges.py --apply   # edit map/data in place

Close GIANTS Editor first, then open map.i3d in GE and save afterwards so the
terrain caches are rebuilt (see CLAUDE.md). Needs numpy, scipy, Pillow,
shapely (for the field parser) and ~6 GB RAM (16K density maps).
Re-running after --apply is a no-op: the apron no longer has any mud on it.

Rules
- Apron = 1 m terrain cells painted mudDark whose centre lies outside every
  field polygon and within MAX_APRON_M of one (stray mud elsewhere is left).
- Texture: mudDark01 -> grass01, mudDark02 -> grass02 on the apron, keeping
  the 01/02 variant noise. Mud under the fields themselves is untouched.
- Ground: field soil (any ground type) that leaks past the polygon onto the
  apron is cleared, except within KEEP_SOIL_M of the polygon (edge fuzz).
- Meadow: every empty 0.25 m fruit cell on the apron, outside the polygon and
  with no ground type, gets meadow at MEADOW_STATE - the state all existing
  roadside meadow on the map uses. Existing foliage is never replaced.
"""
import sys, numpy as np, xml.etree.ElementTree as ET
from pathlib import Path
from PIL import Image, ImageDraw
from scipy import ndimage

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE)); sys.path.insert(0, str(ROOT / "tools" / "fieldLabels"))
from gdm import decode, encode
from fix_field_labels import fields, T

Image.MAX_IMAGE_PIXELS = None
D = ROOT / "map" / "data"
MAX_APRON_M = 8
KEEP_SOIL_M = 0.5
MEADOW_TYPE = 3     # position of <FoliageType name="meadow"> in the fruits FoliageMultiLayer (1-based)
MEADOW_STATE = 3
MEADOW = MEADOW_TYPE | (MEADOW_STATE << 7)   # 7 type-index channels, then state
S = 4               # density cells per metre (16384 px over 4096 m)


def field_polygons():
    scene = ET.parse(ROOT / "map" / "map.i3d").getroot().find("Scene")
    out = []
    for f, a in fields(scene):
        pp = f.find("TransformGroup[@name='polygonPoints']")
        if pp is not None:
            out.append([(a[0] + T(p)[0] + 2048, a[2] + T(p)[2] + 2048) for p in pp])
    return out


def raster(polys, scale):
    im = Image.new("1", (4096 * scale, 4096 * scale), 0); d = ImageDraw.Draw(im)
    for pts in polys:
        d.polygon([(x * scale, z * scale) for x, z in pts], fill=1)
    return np.array(im)


def main(apply):
    polys = field_polygons()
    print(f"{len(polys)} field polygons")
    field1 = raster(polys, 1)
    L = lambda n: np.array(Image.open(D / f"{n}_weight.png"))
    m1, m2, g1, g2 = L("mudDark01"), L("mudDark02"), L("grass01"), L("grass02")
    near = ndimage.distance_transform_edt(~field1) <= MAX_APRON_M
    apron1 = ((m1 > 0) | (m2 > 0)) & ~field1 & near
    print(f"mud apron outside fields: {apron1.sum() / 1e4:.1f} ha")
    if not apron1.any():
        print("nothing to do"); return

    g1[apron1] = np.maximum(g1[apron1], m1[apron1]); g2[apron1] = np.maximum(g2[apron1], m2[apron1])
    m1[apron1] = 0; m2[apron1] = 0
    if apply:
        for n, a in (("mudDark01", m1), ("mudDark02", m2), ("grass01", g1), ("grass02", g2)):
            Image.fromarray(a).save(D / f"{n}_weight.png", optimize=True)
    del m1, m2, g1, g2, near, field1

    field16 = raster(polys, S)
    apron16 = np.repeat(np.repeat(apron1, S, 0), S, 1) & ~field16
    del apron1

    G, gh = decode(D / "densityMap_ground.gdm")
    keep = ndimage.binary_dilation(field16, ndimage.generate_binary_structure(2, 1), iterations=int(KEEP_SOIL_M * S))
    del field16
    clear = apron16 & ~keep & (G > 0)
    del keep
    print(f"leaked field soil cleared: {clear.sum() / S / S / 1e4:.2f} ha")
    G[clear] = 0
    if apply:
        encode(G, gh, D / "densityMap_ground.gdm")
    plant_ok = G == 0
    del G, clear

    F, fh = decode(D / "densityMap_fruits.gdm")
    plant = apron16 & plant_ok & (F == 0)
    print(f"meadow planted: {plant.sum() / S / S / 1e4:.1f} ha")
    F[plant] = MEADOW
    if apply:
        encode(F, fh, D / "densityMap_fruits.gdm")
        print("written. Open map.i3d in GIANTS Editor and save to rebuild the terrain caches.")
    else:
        print("dry run - pass --apply to write")


if __name__ == "__main__":
    main("--apply" in sys.argv)
