"""Shared pieces for the farmland-parcel tools: repo paths, the OSM <-> game
placement, and reading parcels (manvel_parcels.osm) and fields (map.i3d).

Pixel coordinates throughout: 0..4096, 1 px = 1 m, x = column (east),
y = row (south) - the same grid as map/data/infoLayer_farmlands.png.
Game world coordinates are pixel - 2048.
"""
import json, xml.etree.ElementTree as ET
from pathlib import Path
import numpy as np
import shapely
from shapely.geometry import Polygon

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OSM = ROOT / "manvel_parcels.osm"
I3D = ROOT / "map" / "map.i3d"
LAYER = ROOT / "map" / "data" / "infoLayer_farmlands.png"
FARMLANDS_XML = ROOT / "map" / "config" / "farmlands.xml"
PDA_SRC = ROOT / "tools" / "pda" / "sources"
N, O = 4096, 2048
UNOWNED = 255

_cal = json.loads((PDA_SRC / "calibration.json").read_text())
_T = json.loads((HERE / "osm_to_game.json").read_text())
_R, _s, _t = np.array(_T["R"]), _T["s"], np.array(_T["t"])


def osm_to_px(lon, lat):
    """OSM lon/lat -> layer pixel. calibration.json is the maps4fs placement of
    the real-world map; osm_to_game.json is the extra similarity transform
    (-1.32 deg, x1.0016, shift) fitted on 40 fields so OSM fields land on the
    game's fields."""
    p = np.array(((lon - _cal["lon0"]) / _cal["deg_per_m_lon"] + O,
                  _cal["lat_sign"] * (lat - _cal["lat0"]) / _cal["deg_per_m_lat"] + O))
    q = _s * _R @ p + _t
    return float(q[0]), float(q[1])


def px_to_osm(x, y):
    """Layer pixel -> (lat, lon). Exact inverse of osm_to_px."""
    p = _R.T @ ((np.array((x, y)) - _t) / _s)
    gx, gz = p[0] - O, p[1] - O
    return (_cal["lat0"] + _cal["lat_sign"] * gz * _cal["deg_per_m_lat"],
            _cal["lon0"] + gx * _cal["deg_per_m_lon"])


def read_parcels(path=OSM):
    """Closed ways tagged landuse=farmland / farmyard (not deleted in JOSM)."""
    root = ET.parse(path).getroot()
    nodes = {n.get("id"): (float(n.get("lon")), float(n.get("lat")))
             for n in root.iter("node") if n.get("action") != "delete"}
    out = []
    for w in root.iter("way"):
        if w.get("action") == "delete":
            continue
        tags = {t.get("k"): t.get("v") for t in w.findall("tag")}
        if tags.get("landuse") not in ("farmland", "farmyard"):
            continue
        pts = [osm_to_px(*nodes[nd.get("ref")]) for nd in w.findall("nd") if nd.get("ref") in nodes]
        if len(pts) > 2:
            out.append({"id": w.get("id"), "kind": tags["landuse"], "tags": tags,
                        "geom": shapely.make_valid(Polygon(pts))})
    return out


def read_fields(path=I3D):
    """{'field12': Polygon in pixels} from each field's polygonPoints in map.i3d."""
    def T(n):
        return [float(v) for v in n.get("translation", "0 0 0").split()]

    def walk(n, acc):
        for c in n:
            if c.tag not in ("TransformGroup", "Shape", "ReferenceNode"):
                continue
            a = [acc[i] + T(c)[i] for i in range(3)]
            name = c.get("name", "")
            if c.tag == "TransformGroup" and name.startswith("field") and name[5:].isdigit():
                yield c, a
            else:
                yield from walk(c, a)

    fields = {}
    for f, (ox, _, oz) in walk(ET.parse(path).getroot().find("Scene"), [0.0, 0.0, 0.0]):
        pp = next((k for k in f if k.get("name") == "polygonPoints"), None)
        if pp is None:
            continue
        pts = [(ox + T(p)[0] + O, oz + T(p)[2] + O) for p in pp]
        if len(pts) > 2:
            fields[f.get("name")] = shapely.make_valid(Polygon(pts))
    return fields


def rasterize(shapes, fill=UNOWNED, dtype=np.uint8):
    """Burn (geometry, value) pairs into an N x N grid, later pairs on top.
    A pixel belongs to a polygon when its centre is inside it, so two parcels
    sharing a border never both claim the pixels along it."""
    out = np.full((N, N), fill, dtype)
    for g, v in shapes:
        if g.is_empty:
            continue
        x0, y0, x1, y1 = g.bounds
        c0, r0 = max(int(np.floor(x0)), 0), max(int(np.floor(y0)), 0)
        c1, r1 = min(int(np.ceil(x1)), N), min(int(np.ceil(y1)), N)
        if c1 <= c0 or r1 <= r0:
            continue
        shapely.prepare(g)
        X, Y = np.meshgrid(np.arange(c0, c1) + 0.5, np.arange(r0, r1) + 0.5)
        m = shapely.contains_xy(g, X, Y)
        out[r0:r1, c0:c1][m] = v
    return out
