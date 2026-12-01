"""Draw the farmland layer over the in-game map (PDA) for checking:
farmland tint, black borders, game field outlines in yellow, farmland ids.

    python tools/farmlandParcels/render_overview.py              # -> releases/farmlands_overview.png
    python tools/farmlandParcels/render_overview.py other.png    # draw another layer

Needs numpy, Pillow, scipy and shapely 2.x.
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as ndi
import farmland_common as fc

PALETTE = [(230, 25, 75), (60, 180, 75), (255, 225, 25), (67, 99, 216),
           (245, 130, 48), (145, 30, 180), (66, 212, 244), (240, 50, 230)]


def font(size):
    for name in ("DejaVuSans-Bold.ttf", "arialbd.ttf", "Arial Bold.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default(size=size)


def main():
    layer = sys.argv[1] if len(sys.argv) > 1 else fc.LAYER
    L = np.array(Image.open(layer))
    # overview.dds covers 8192 m; the playable map is its centre half
    pda = Image.open(fc.ROOT / "map" / "overview.dds").convert("RGBA")
    w = pda.width
    pda = pda.crop((w // 4, w // 4, 3 * w // 4, 3 * w // 4)).resize((fc.N, fc.N), Image.BICUBIC)

    tint = np.zeros((fc.N, fc.N, 4), np.uint8)
    for k in np.unique(L):
        if k != fc.UNOWNED:
            tint[L == k] = PALETTE[k % len(PALETTE)] + (95,)
    border = np.zeros((fc.N, fc.N), bool)
    border[:, 1:] |= L[:, 1:] != L[:, :-1]
    border[1:, :] |= L[1:, :] != L[:-1, :]
    border = ndi.binary_dilation(border)
    tint[border] = (0, 0, 0, 255)
    im = Image.alpha_composite(pda, Image.fromarray(tint, "RGBA"))
    d = ImageDraw.Draw(im)
    for g in fc.read_fields().values():
        for poly in getattr(g, "geoms", [g]):
            if poly.geom_type == "Polygon":
                d.line(list(poly.exterior.coords), fill=(255, 255, 0), width=1)

    f = font(30)
    for k in np.unique(L):
        if k == fc.UNOWNED:
            continue
        lab, n = ndi.label(L == k)
        j = int(np.argmax(ndi.sum(L == k, lab, range(1, n + 1)))) + 1
        sl = ndi.find_objects((lab == j).astype(np.uint8))[0]
        dt = ndi.distance_transform_edt(np.pad(lab[sl] == j, 1))[1:-1, 1:-1]
        y, x = np.unravel_index(dt.argmax(), dt.shape)
        X, Y, t = x + sl[1].start, y + sl[0].start, str(k)
        tw = d.textlength(t, font=f)
        d.rectangle([X - tw / 2 - 4, Y - 18, X + tw / 2 + 4, Y + 18], fill=(255, 255, 255), outline=(0, 0, 0))
        d.text((X - tw / 2, Y - 17), t, fill=(0, 0, 0), font=f)

    out = fc.ROOT / "releases" / "farmlands_overview.png"
    out.parent.mkdir(exist_ok=True)
    im.convert("RGB").save(out)
    print(f"wrote {out.relative_to(fc.ROOT)}")


if __name__ == "__main__":
    main()
