"""Move each field's nameIndicator (map label / field number) and, where needed,
teleportIndicator to sensible positions inside the field.

maps4fs places every field TransformGroup's origin on the first vertex of its
outline and leaves nameIndicator/teleportIndicator at local 0,0, so labels sit
on a field corner - or, for fields whose first vertex is outside the playable
area, off the map entirely. Base mapUS offsets nameIndicator to (roughly) the
field centroid.

  nameIndicator      -> pole of inaccessibility (interior point farthest from
                        any edge; robust for L-shapes and fields with holes)
  teleportIndicator  -> left alone if it already lies on/inside the field,
                        otherwise moved to the nearest point TELEPORT_INSET m
                        inside the field
  Note under nameIndicator -> translation reset (editor-only marker)

Edits map.i3d in place, touching only those attributes, so the diff stays small.
Close GIANTS Editor first. Assumes no rotation/scale on the field chain
(verified for Manvel); it aborts if it finds any.

    python tools/fieldLabels/fix_field_labels.py            # dry run
    python tools/fieldLabels/fix_field_labels.py --apply
"""
import re, sys, xml.etree.ElementTree as ET
from pathlib import Path
from shapely.geometry import Polygon, Point
from shapely.ops import polylabel, nearest_points

I3D = Path(__file__).resolve().parents[2] / "map" / "map.i3d"
TELEPORT_INSET = 3.0
PLAYABLE = 2048.0


def T(n):
    return [float(v) for v in n.get("translation", "0 0 0").split()]


def fmt(v):
    s = f"{v:.6g}"
    return "0" if s in ("-0", "0") else s


def fields(scene):
    def walk(n, acc):
        for c in n:
            if c.tag not in ("TransformGroup", "Shape", "ReferenceNode"):
                continue
            if c.get("rotation") or c.get("scale"):
                if c.tag == "TransformGroup" and (c.get("name") in ("gameplay", "fields") or c.get("name", "").startswith("field")):
                    sys.exit(f"abort: {c.get('name')} has rotation/scale; offsets would be wrong")
            t = T(c)
            a = [acc[i] + t[i] for i in range(3)]
            name = c.get("name", "")
            if c.tag == "TransformGroup" and name.startswith("field") and name[5:].isdigit():
                yield c, a
            else:
                yield from walk(c, a)
    yield from walk(scene, [0.0, 0.0, 0.0])


def main(apply):
    with open(I3D, encoding="utf-8", newline="") as fh:  # keep line endings as-is
        text = fh.read()
    root = ET.fromstring(text)
    edits = {}  # nodeId -> new translation string, or None to drop attribute
    for f, origin in fields(root.find("Scene")):
        kids = {k.get("name"): k for k in f}
        ox, oz = origin[0], origin[2]
        poly = Polygon([(ox + T(p)[0], oz + T(p)[2]) for p in kids["polygonPoints"]]).buffer(0)
        name = f.get("name")

        ni = kids["nameIndicator"]
        label = polylabel(poly, tolerance=0.5) if poly.geom_type == "Polygon" else polylabel(max(poly.geoms, key=lambda g: g.area), tolerance=0.5)
        ny = T(ni)[1]
        edits[ni.get("nodeId")] = f"{fmt(label.x - ox)} {fmt(ny)} {fmt(label.y - oz)}"
        for note in ni:
            if note.get("translation"):
                edits[note.get("nodeId")] = None
        msg = f"{name:8s} label -> ({label.x:7.1f}, {label.y:7.1f})"

        ti = kids.get("teleportIndicator")
        if ti is not None:
            tt = T(ti)
            tp = Point(ox + tt[0], oz + tt[2])
            if tp.distance(poly) > 0.01 or abs(tp.x) > PLAYABLE or abs(tp.y) > PLAYABLE:
                inner = poly.buffer(-TELEPORT_INSET)
                target = nearest_points(inner if not inner.is_empty else poly, tp)[0]
                edits[ti.get("nodeId")] = f"{fmt(target.x - ox)} {fmt(tt[1])} {fmt(target.y - oz)}"
                msg += f" | teleport moved {tp.distance(poly):5.0f} m outside -> ({target.x:7.1f}, {target.y:7.1f})"
        print(msg)

    count = 0
    def repl(m):
        nonlocal count
        tag, node_id, attrs = m.group(1), m.group(2), m.group(0)
        if node_id not in edits:
            return attrs
        count += 1
        new = edits[node_id]
        attrs = re.sub(r' translation="[^"]*"', "", attrs)
        if new is None:
            return attrs
        return attrs.replace(f' nodeId="{node_id}"', f' translation="{new}" nodeId="{node_id}"', 1)

    out = re.sub(r'<(TransformGroup|Note)\b[^>]*?\bnodeId="(\d+)"', repl, text)
    if count != len(edits):
        sys.exit(f"abort: matched {count} nodes, expected {len(edits)}")
    print(f"\n{len(edits)} node edits")
    if apply:
        with open(I3D, "w", encoding="utf-8", newline="") as fh:
            fh.write(out)
        ET.parse(I3D)
        print("written", I3D)
    else:
        print("dry run - pass --apply to write")


if __name__ == "__main__":
    main("--apply" in sys.argv)
