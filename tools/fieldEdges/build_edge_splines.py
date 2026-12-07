"""Write one closed spline exactly on the edge of every field polygon.

    python tools/fieldEdges/build_edge_splines.py

Writes tools/fieldEdges/fieldEdgeSplines.i3d. It does not touch map.i3d:
import the file into the map in GIANTS Editor (File > Import), then save, and
GE stores the curves in map.i3d.shapes like any other spline. Re-run after
fields change, delete the old fieldEdgeSplines group in GE, and import again.

Rules
- Source: each fieldN/polygonPoints in map/map.i3d, read the same way as
  tools/fieldLabels (world = field translation + point translation).
- On the edge: no offset. Original polygon vertices are kept exactly, so
  corners and utility-pole notches stay sharp (linear splines, not cubic).
- A field with a hole (field21's forest island, stored as a zero-width
  "keyhole" slit) becomes one loop for the outside plus one per hole; the
  slit itself gets no spline.
- Long straight sides get extra control points every STEP_M metres so the
  curve follows the terrain instead of cutting through rises and dips.
  Heights are sampled bilinearly from map/data/dem.png (raw / 65535 * 255 m).
Needs numpy, Pillow and shapely.
"""
import sys, math, numpy as np, xml.etree.ElementTree as ET
from pathlib import Path
from PIL import Image
from shapely.geometry import Polygon, MultiPolygon

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "tools" / "fieldLabels"))
from fix_field_labels import fields, T

Image.MAX_IMAGE_PIXELS = None
OUT = HERE / "fieldEdgeSplines.i3d"
STEP_M = 2.0
HEIGHT_SCALE = 255.0  # map.i3d TerrainTransformGroup heightScale


def load_dem():
    return np.array(Image.open(ROOT / "map" / "data" / "dem.png"), dtype=np.float64) / 65535.0 * HEIGHT_SCALE


def height(dem, x, z):
    """Bilinear terrain height at world x, z (dem pixel i sits at world i - 2048)."""
    px, pz = x + 2048.0, z + 2048.0
    n = dem.shape[0] - 1
    px, pz = min(max(px, 0.0), n - 1e-9), min(max(pz, 0.0), n - 1e-9)
    i, j = int(pz), int(px)
    fz, fx = pz - i, px - j
    top = dem[i, j] * (1 - fx) + dem[i, j + 1] * fx
    bot = dem[i + 1, j] * (1 - fx) + dem[i + 1, j + 1] * fx
    return top * (1 - fz) + bot * fz


def loops(world_pts):
    """Closed rings (outside + holes) of a field polygon, keyhole slits removed."""
    P = Polygon(world_pts)
    if not P.is_valid:
        P = P.buffer(0)
    out = []
    for g in (P.geoms if isinstance(P, MultiPolygon) else [P]):
        out.append(("", list(g.exterior.coords)[:-1]))
        for k, h in enumerate(g.interiors, 1):
            out.append((f"Hole{k}", list(h.coords)[:-1]))
    return out, P


def densify(ring):
    pts = []
    for (x0, z0), (x1, z1) in zip(ring, ring[1:] + ring[:1]):
        d = math.hypot(x1 - x0, z1 - z0)
        if d < 1e-6:
            continue
        n = max(1, int(math.ceil(d / STEP_M)))
        pts += [(x0 + (x1 - x0) * t / n, z0 + (z1 - z0) * t / n) for t in range(n)]
    return pts


def f6(v):
    s = f"{v:.6f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def main():
    scene = ET.parse(ROOT / "map" / "map.i3d").getroot().find("Scene")
    dem = load_dem()
    shapes, nodes, report = [], [], []
    sid = 0
    for f, a in fields(scene):
        pp = f.find("TransformGroup[@name='polygonPoints']")
        if pp is None:
            continue
        world = [(a[0] + T(p)[0], a[2] + T(p)[2]) for p in pp]
        rings, P = loops(world)
        name = f.get("name")
        for suffix, ring in rings:
            sid += 1
            pts = densify(ring)
            cvs = "\n".join(
                f'            <cv c="{f6(x - a[0])} {f6(height(dem, x, z) - a[1])} {f6(z - a[2])}"/>' for x, z in pts)
            shapes.append(f'        <NurbsCurve name="{name}Edge{suffix}" shapeId="{sid}" type="linear" degree="1" form="closed">\n{cvs}\n        </NurbsCurve>')
            nodes.append(f'            <Shape name="{name}Edge{suffix}" translation="{f6(a[0])} {f6(a[1])} {f6(a[2])}" nodeId="{sid + 1}" shapeId="{sid}" castsShadows="false" receiveShadows="false"/>')
            report.append((name + "Edge" + suffix, len(ring), len(pts), Polygon(ring).length))
    doc = f"""<?xml version="1.0" encoding="iso-8859-1"?>
<i3D name="fieldEdgeSplines" version="1.6" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://i3d.giants.ch/schema/i3d-1.6.xsd">
    <Asset>
        <Export program="tools/fieldEdges/build_edge_splines.py" version="1.0"/>
    </Asset>
    <Shapes>
{chr(10).join(shapes)}
    </Shapes>
    <Scene>
        <TransformGroup name="fieldEdgeSplines" nodeId="1">
{chr(10).join(nodes)}
        </TransformGroup>
    </Scene>
</i3D>
"""
    OUT.write_text(doc, encoding="iso-8859-1")
    for r in report:
        print(f"{r[0]:<18} {r[1]:>4} vertices  {r[2]:>5} control points  {r[3]:>7.0f} m")
    print(f"{len(report)} splines, {sum(r[2] for r in report)} control points, "
          f"{sum(r[3] for r in report) / 1000:.1f} km of edge -> {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
