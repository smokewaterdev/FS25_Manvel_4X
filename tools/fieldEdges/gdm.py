"""Minimal GIANTS GDM density-map codec (numpy). Written from the format notes in
Paint-a-Farm/grleconvert (docs/GDM_FORMAT.md). decode() returns a 2D uint32 array of
combined channel values; encode() writes it back with the original header. Verified
byte-identical round trips on Manvel's densityMap_fruits.gdm and densityMap_ground.gdm."""
import numpy as np

CH = 32  # chunk size


def _header(data):
    if data[:4] == b'"MDF':
        hs, dim_log2, nch, nr = 16, data[8], data[11], data[12]
    elif data[:4] == b'!MDF':
        hs, dim_log2, nch, nr = 9, data[4], data[7], data[8]
    else:
        raise ValueError("not a GDM")
    bounds = [0] + list(data[hs:hs + max(0, nr - 1)]) + [nch]
    bits = [bounds[i + 1] - bounds[i] for i in range(nr)]
    return dict(header=bytes(data[:hs + max(0, nr - 1)]), dim=1 << (dim_log2 + 5),
                nch=nch, nr=nr, bits=bits)


def decode(path):
    data = open(path, "rb").read()
    h = _header(data)
    dim, nr = h["dim"], h["nr"]
    cpd = dim // CH
    nblocks = cpd * cpd * nr
    pos = len(h["header"])
    bd = np.empty(nblocks, np.uint8); pc = np.empty(nblocks, np.uint16)
    off = np.empty(nblocks, np.int64)
    mv = memoryview(data)
    for i in range(nblocks):
        b = mv[pos]; p = mv[pos + 1]
        bd[i] = b; pc[i] = p; off[i] = pos
        pos += 2 + 2 * p + 128 * b
    assert pos == len(data), (pos, len(data))
    arr = np.frombuffer(data, np.uint8)
    vals = np.zeros((nblocks, CH * CH), np.uint16)
    # uniform blocks
    u = bd == 0
    vals[u] = (arr[off[u] + 2].astype(np.uint16) | (arr[off[u] + 3].astype(np.uint16) << 8))[:, None]
    for depth in np.unique(bd[~u]):
        for pcount in np.unique(pc[bd == depth]):
            sel = np.nonzero((bd == depth) & (pc == pcount))[0]
            if not len(sel):
                continue
            bstart = off[sel] + 2 + 2 * int(pcount)
            idx = bstart[:, None] + np.arange(128 * int(depth))[None, :]
            bm = arr[idx]
            bits = np.unpackbits(bm, axis=1, bitorder="little").reshape(len(sel), CH * CH, int(depth))
            v = (bits.astype(np.uint16) << np.arange(int(depth), dtype=np.uint16)).sum(axis=2, dtype=np.uint16)
            if depth <= 2 and pcount > 0:
                pidx = off[sel][:, None] + 2 + 2 * np.arange(int(pcount))[None, :]
                pal = arr[pidx].astype(np.uint16) | (arr[pidx + 1].astype(np.uint16) << 8)
                v = np.take_along_axis(pal, v.astype(np.int64), axis=1)
            vals[sel] = v
    # combine ranges -> image
    vals = vals.reshape(cpd * cpd, nr, CH * CH)
    comb = np.zeros((cpd * cpd, CH * CH), np.uint32); shift = 0
    for r in range(nr):
        comb |= vals[:, r, :].astype(np.uint32) << shift; shift += h["bits"][r]
    img = comb.reshape(cpd, cpd, CH, CH).transpose(0, 2, 1, 3).reshape(dim, dim)
    return img, h


def _encode_blocks(blocks, raw_depth):
    """blocks: (n, 1024) uint16 -> list of bytes, GIANTS layout (palette in first-appearance order)."""
    n = len(blocks); out = [None] * n
    s = np.sort(blocks, axis=1)
    newv = np.ones_like(s, dtype=bool); newv[:, 1:] = s[:, 1:] != s[:, :-1]
    nuniq = newv.sum(axis=1)
    for i in np.nonzero(nuniq == 1)[0]:
        out[i] = b"\x00\x01" + int(blocks[i, 0]).to_bytes(2, "little")
    for depth, sel in ((1, np.nonzero(nuniq == 2)[0]), (2, np.nonzero((nuniq == 3) | (nuniq == 4))[0])):
        if not len(sel):
            continue
        idx = np.empty((len(sel), blocks.shape[1]), np.uint16); pals = []
        for j, k in enumerate(sel):
            u, fi, inv = np.unique(blocks[k], return_index=True, return_inverse=True)
            order = np.argsort(fi); rank = np.empty_like(order); rank[order] = np.arange(len(order))
            pals.append(u[order]); idx[j] = rank[inv]
        bits = ((idx[:, :, None] >> np.arange(depth)) & 1).astype(np.uint8).reshape(len(sel), -1)
        bm = np.packbits(bits, axis=1, bitorder="little")
        for j, k in enumerate(sel):
            out[k] = bytes([depth, len(pals[j])]) + pals[j].astype("<u2").tobytes() + bm[j].tobytes()
    rest = np.nonzero(nuniq > 4)[0]
    if len(rest):
        depths = raw_depth[rest]  # GIANTS writes raw blocks at the full range width
        for depth in np.unique(depths):
            sel = rest[depths == depth]
            b = blocks[sel]
            bits = ((b[:, :, None] >> np.arange(depth)) & 1).astype(np.uint8).reshape(len(sel), -1)
            bm = np.packbits(bits, axis=1, bitorder="little")
            for j, k in enumerate(sel):
                out[k] = bytes([int(depth), 0]) + bm[j].tobytes()
    return out


def encode(img, h, path, batch_rows=8):
    dim, nr = h["dim"], h["nr"]
    cpd = dim // CH
    with open(path, "wb") as f:
        f.write(h["header"])
        for r0 in range(0, cpd, batch_rows):
            sub = img[r0 * CH:(r0 + batch_rows) * CH]
            nrow = sub.shape[0] // CH
            chunks = sub.reshape(nrow, CH, cpd, CH).transpose(0, 2, 1, 3).reshape(nrow * cpd, CH * CH)
            per_range = []; shift = 0
            for r in range(nr):
                per_range.append(((chunks >> shift) & ((1 << h["bits"][r]) - 1)).astype(np.uint16)); shift += h["bits"][r]
            blocks = np.stack(per_range, axis=1).reshape(nrow * cpd * nr, CH * CH)
            raw_depth = np.tile(np.array(h["bits"]), nrow * cpd)
            f.write(b"".join(_encode_blocks(blocks, raw_depth)))
