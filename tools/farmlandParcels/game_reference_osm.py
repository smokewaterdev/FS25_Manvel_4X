"""Write the game's own geometry as a JOSM reference layer:
releases/manvel_game_reference.osm.

Game field outlines (map.i3d), road centrelines and the edges of their 17 m
corridors, gravel roads and the river edge from the PDA masks, and the edge of
the playable map - all moved into OSM coordinates with the exact inverse of the
placement the farmland build uses. Open it in JOSM next to manvel_parcels.osm
to draw parcels against what's actually in the game. The file is marked
upload="never", so JOSM refuses to upload it.

    python tools/farmlandParcels/game_reference_osm.py

Needs numpy, Pillow, shapely 2.x and contourpy (comes with matplotlib).
"""
import json
from xml.sax.saxutils import escape
import numpy as np
import contourpy
from PIL import Image
from shapely.geometry import LineString, Polygon
import farmland_common as fc

nodes, ways, nid, wid = [], [], [-1], [-1]


def way(coords, tags, closed):
    refs = []
    for x, y in coords:
        la, lo = fc.px_to_osm(x, y)
        nodes.append(f'<node id="{nid[0]}" lat="{la:.9f}" lon="{lo:.9f}" version="1"/>')
        refs.append(nid[0])
        nid[0] -= 1
    if closed:
        refs.append(refs[0])
    t = "".join(f'<tag k="{escape(k)}" v="{escape(v)}"/>' for k, v in tags.items())
    ways.append(f'<way id="{wid[0]}" version="1">' + "".join(f'<nd ref="{r}"/>' for r in refs) + t + "</way>")
    wid[0] -= 1


def mask_outlines(path, min_area, tol, tags):
    m = (np.array(Image.open(path).convert("L")) > 0).astype(float)
    for line in contourpy.contour_generator(z=m, line_type="Separate").lines(0.5):
        pts = line + 0.5  # contour runs through pixel indices; pixel centres sit at +0.5
        if len(pts) < 4 or Polygon(pts).area < min_area:
            continue
        ring = LineString(pts).simplify(tol)
        way(list(ring.coords)[:-1], tags, True)


def main():
    for name, g in fc.read_fields().items():
        for p in getattr(g, "geoms", [g]):
            if p.geom_type == "Polygon":
                way(list(p.simplify(0.5).exterior.coords)[:-1],
                    {"game": "field", "name": f"GAME field {name[5:]}", "note": "reference only - game field outline"}, True)
    roads = json.loads((fc.PDA_SRC / "ingame_roads.json").read_text())
    for lst in roads.values():
        for r in lst:
            line = LineString([(x + fc.O, z + fc.O) for x, z in r["pts"]]).simplify(0.5)
            way(list(line.coords), {"game": "road", "name": f"GAME road {r['name']} (centre)", "note": "17 m wide in game"}, False)
            edge = line.buffer(8.5, cap_style="flat").simplify(0.5)
            for p in getattr(edge, "geoms", [edge]):
                way(list(p.exterior.coords)[:-1], {"game": "road_edge", "name": f"GAME road {r['name']} edge"}, True)
    mask_outlines(fc.PDA_SRC / "road_mask.png", 150, 1.5, {"game": "gravel_road", "name": "GAME gravel road (PDA)"})
    mask_outlines(fc.PDA_SRC / "water_mask.png", 2000, 2.0, {"game": "river", "name": "GAME river edge"})
    way([(0, 0), (fc.N, 0), (fc.N, fc.N), (0, fc.N)], {"game": "map_edge", "name": "GAME playable area edge"}, True)

    corners = [fc.px_to_osm(x, y) for x, y in ((0, 0), (fc.N, 0), (fc.N, fc.N), (0, fc.N))]
    lats, lons = [c[0] for c in corners], [c[1] for c in corners]
    out = ['<?xml version="1.0" encoding="UTF-8"?>',
           '<osm version="0.6" generator="Manvel game reference" upload="never">',
           f'<bounds minlat="{min(lats):.7f}" minlon="{min(lons):.7f}" maxlat="{max(lats):.7f}" maxlon="{max(lons):.7f}"/>']
    path = fc.ROOT / "releases" / "manvel_game_reference.osm"
    path.parent.mkdir(exist_ok=True)
    path.write_text("\n".join(out + nodes + ways + ["</osm>"]) + "\n", encoding="utf-8")
    print(f"wrote {path.relative_to(fc.ROOT)}: {len(ways)} ways")


if __name__ == "__main__":
    main()
