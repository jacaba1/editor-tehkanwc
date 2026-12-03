"""Converts the user's logo and cup pictures into ROM patches (brand/brands.json).
For each brand: title logo (192x128, bg tiles 0x300-0x3ff, sub row records),
small logo (96x64, trophy and victory screens, tile pool in 0x100-0x1ff),
cup (64x160, 4x20 cells on the trophy screen, bg palette 12).
Usage: python3 -I build_brand.py <scratchpad dir>"""
import json, sys, os
import numpy as np
from PIL import Image, ImageDraw
S = sys.argv[1].rstrip('/') + '/'
IN = S + 'brand/in/'
ROM = S + 'rom/'
main = open(ROM + 'twc-1.bin', 'rb').read()
sub = open(ROM + 'twc-4.bin', 'rb').read()
til = open(ROM + 'twc-11.bin', 'rb').read() + open(ROM + 'twc-9.bin', 'rb').read()

def rgba_from(path, bg, thr, crop=None, erase=(), holes=False):
    im = Image.open(path).convert('RGB')
    if crop: im = im.crop(crop)
    d = ImageDraw.Draw(im)
    for box in erase: d.rectangle(box, fill=bg)
    a = np.array(im).astype(int)
    h, w, _ = a.shape
    near = (np.abs(a - np.array(bg)).max(2) <= thr)
    # flood fill the background from the borders
    mask = np.zeros((h, w), bool)
    st = [(y, x) for x in range(w) for y in (0, h - 1)] + [(y, x) for y in range(h) for x in (0, w - 1)]
    while st:
        y, x = st.pop()
        if y < 0 or x < 0 or y >= h or x >= w or mask[y, x] or not near[y, x]: continue
        mask[y, x] = True
        st += [(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)]
    if holes:
        # background enclosed by the cup's handles: big patches of background colour lying in the
        # left or right third of the picture
        lab = np.zeros((h, w), int); n = 0
        for y0 in range(h):
            for x0 in range(w):
                if near[y0, x0] and not mask[y0, x0] and not lab[y0, x0]:
                    n += 1; st = [(y0, x0)]; lab[y0, x0] = n; pts = []
                    while st:
                        cy, cx = st.pop(); pts.append((cy, cx))
                        for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                            if 0 <= ny < h and 0 <= nx < w and near[ny, nx] and not mask[ny, nx] and not lab[ny, nx]:
                                lab[ny, nx] = n; st.append((ny, nx))
                    xs = [q[1] for q in pts]
                    if len(pts) > 2000 and (max(xs) < w * 0.36 or min(xs) > w * 0.64):
                        for q in pts: mask[q] = True
    al = np.where(mask, 0, 255).astype(np.uint8)
    out = Image.fromarray(np.dstack([a.astype(np.uint8), al]), 'RGBA')
    return out.crop(out.getbbox())

def fit(im, w, h, valign='mid'):
    r = min(w / im.width, h / im.height); nw, nh = max(1, round(im.width * r)), max(1, round(im.height * r))
    rgb = Image.new('RGB', im.size, (0, 0, 0)); rgb.paste(im, (0, 0), im)
    rgb = rgb.resize((nw, nh), Image.LANCZOS); al = im.split()[3].resize((nw, nh), Image.LANCZOS)
    c = Image.new('RGB', (w, h)); m = Image.new('L', (w, h), 0)
    y0 = (h - nh) // 2 if valign == 'mid' else h - nh
    c.paste(rgb, ((w - nw) // 2, y0)); m.paste(al, ((w - nw) // 2, y0))
    return np.array(c).astype(float), np.array(m) >= 128

def kmeans(P, k, seeds=None, it=8):
    P = np.array(P, float)
    if seeds is None:
        C = [P[np.argmax(((P - P.mean(0)) ** 2).sum(1))]]
        while len(C) < k:   # farthest-point start, so small saturated colours survive
            d = np.min([((P - c) ** 2).sum(1) for c in C], 0); C.append(P[np.argmax(d)])
        C = np.array(C)
    else: C = np.array(seeds, float)
    for _ in range(it):
        lab = np.argmin(((P[:, None, :] - C[None]) ** 2).sum(2), 1)
        C = np.array([P[lab == j].mean(0) if (lab == j).any() else C[j] for j in range(len(C))])
    return C

def snap4(c): return tuple(int(min(15, max(0, round(v / 17)))) for v in c)

def index_img(rgb, m, pal, allowed):
    h, w = m.shape; out = np.zeros((h, w), int)
    cand = np.array([[v * 17 for v in pal[i]] for i in allowed], float)
    flat = rgb.reshape(-1, 3); lab = np.argmin(((flat[:, None, :] - cand[None]) ** 2).sum(2), 1)
    idx = np.array(allowed)[lab].reshape(h, w)
    out[m] = idx[m]
    return out

def tiles_of(img, cols, rows):
    return [[tuple(int(v) for v in img[r * 8:(r + 1) * 8, c * 16:(c + 1) * 16].reshape(-1)) for c in range(cols)] for r in range(rows)]

SX = [4, 0, 12, 8, 20, 16, 28, 24]; SX = SX + [256 + v for v in SX]
def enc(px):
    b = bytearray(64)
    for y in range(8):
        for x in range(16):
            bo = y * 32 + SX[x]; v = px[y * 16 + x]
            if bo & 7 == 0: b[bo >> 3] |= v << 4
            else: b[bo >> 3] |= v
    return bytes(b)
def palbytes(pal): return b''.join(bytes([p[2], (p[1] << 4) | p[0]]) for p in pal)
BL = tuple([0] * 128)
def rgb4(d, at): return (d[at + 1] & 15, d[at + 1] >> 4, d[at] & 15)

# ---- free tile codes / map places (checked against the original ROM by the editor)
TROPHY_MAIN = 0xbcc7                    # 20 rows x 4 codes (cols 1-4, rows 6-25), 0 = blank, attr 1c
TROPHY_SUB = 0x4d91                     # sub copy: row r at +32*(r-6), (code, attr) pairs, cell c at +2c
SMALL_MAIN = 0x285a                     # 8 x 8 codes, attr 1d
SMALL_SUB = 0x4d9f                      # 8 rows x 8 (code, attr) pairs, row stride 32
trophy_codes = [c for c in range(0x181, 0x1b0) if c != 0x18a] + list(range(0x1c0, 0x1d0)) + [0x1d2, 0x1d3, 0x1d6, 0x1d7, 0x1d8, 0x1d9, 0x1dc, 0x1dd]
trophy_pool = trophy_codes + [0x18a]
small_pool = [0x1b0, 0x1b2, 0x1b3, 0x1b6, 0x1b7, 0x1b8, 0x1b9, 0x1ba, 0x1bc, 0x1bd] + list(range(0x1e0, 0x200)) + list(range(0x135, 0x13a)) + [0x1b1, 0x1bb]
REC_LIST, REC_AT = 0x5040, 0x5600       # sub ROM: 32 row pointers, 16 row records (16 b each)

def build(name, logo, cup):
    out = {'til': [], 'main': [], 'sub': []}
    tilegfx = {}
    # ---- logos: palette 13 (0 black, 14 white for the copyright line)
    bc, bm = fit(logo, 192, 128); sc, sm = fit(logo, 96, 64)
    pix = np.concatenate([bc[bm], sc[sm]])
    C = kmeans(pix[::3], 15)
    c4 = []
    for c in C:
        s4 = snap4(c)
        if s4 not in c4 and s4 != (15, 15, 15) and s4 != (0, 0, 0): c4.append(s4)
    c4 = c4[:14]
    pal = [None] * 16; pal[0] = (0, 0, 0); pal[14] = (15, 15, 15)
    free = [i for i in range(16) if pal[i] is None]
    for i, c in zip(free, c4): pal[i] = c
    for i in range(16):
        if pal[i] is None: pal[i] = (0, 0, 0)
    allowed = [i for i in range(1, 16)]
    bi = index_img(bc, bm, pal, allowed); si = index_img(sc, sm, pal, allowed)
    bt = tiles_of(bi, 12, 16); st = tiles_of(si, 6, 8)
    bigmap = {}; nxt = 0x301; tilegfx[0x300] = BL
    for row in bt:
        for t in row:
            if t != BL and t not in bigmap: bigmap[t] = nxt; tilegfx[nxt] = t; nxt += 1
    assert nxt <= 0x400, (name, 'big tiles', nxt - 0x301)
    smap = {}
    for row in st:
        for t in row:
            if t != BL and t not in smap: smap[t] = small_pool[len(smap)]
    assert len(smap) <= len(small_pool), (name, 'small tiles', len(smap))
    for t, c in smap.items(): tilegfx[c] = t
    for c in small_pool[len(smap):]: tilegfx[c] = BL
    out['main'].append([0x1093, palbytes(pal).hex()])
    smallmap = bytearray(64)
    for r in range(8):
        for c in range(6):
            t = st[r][c]; smallmap[r * 8 + 1 + c] = (smap[t] - 0x100) if t != BL else 0
    out['main'].append([SMALL_MAIN, bytes(smallmap).hex()])
    for r in range(8):
        out['sub'].append([SMALL_SUB + 32 * r, bytes(b for c in range(8) for b in ((smallmap[r * 8 + c], 0x1d) if smallmap[r * 8 + c] else (0, 0))).hex()])
    L = 0x4995; optr = [sub[L + 2 * i] | sub[L + 2 * i + 1] << 8 for i in range(32)]
    recs = bytearray(); ptrs = []
    for i in range(32):
        r = i - 4
        if 0 <= r < 16:
            codes = [bigmap[t] if t != BL else 0x300 for t in bt[r]]
            addr = 0xe000 + i * 64 + 2 * 2
            ptrs.append(REC_AT + len(recs)); recs += bytes([addr & 255, addr >> 8, 12, 0x3d]) + bytes(c & 255 for c in codes)
        else: ptrs.append(optr[i])
    assert len(recs) == 256
    out['sub'].append([REC_LIST, bytes(b for p in ptrs for b in (p & 255, p >> 8)).hex()])
    out['sub'].append([REC_AT, bytes(recs).hex()])
    out['sub'].append([0x4958, '%02x%02x' % (REC_LIST & 255, REC_LIST >> 8)])
    # ---- cup: palette 12; the trophy screen text uses 1 and 15, 13 is black
    p12 = [rgb4(main, 0x1073 + 2 * i) for i in range(16)]
    cc, cm = fit(cup, 64, 160, 'bottom')
    C = kmeans(cc[cm][::2], 12)
    k4 = []
    for c in C:
        s4 = snap4(c)
        if s4 not in k4 and s4 not in (p12[1], (0, 0, 0), (15, 15, 15)): k4.append(s4)
    tp = list(p12)
    slots = [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 14]
    for i, c in zip(slots, k4): tp[i] = c
    allowed = [1, 13, 15] + slots[:len(k4)]
    ci = index_img(cc, cm, tp, allowed)
    ct = tiles_of(ci, 4, 20)
    cmap = {}; cells = []
    for row in ct:
        cr = []
        for t in row:
            if t == BL: cr.append(0); continue
            if t not in cmap: cmap[t] = trophy_pool[len(cmap)]
            cr.append(cmap[t])
        cells.append(cr)
    assert len(cmap) <= len(trophy_pool), (name, 'cup tiles', len(cmap))
    for t, c in cmap.items(): tilegfx[c] = t
    for c in trophy_pool[len(cmap):]: tilegfx[c] = BL
    out['main'].append([0x1073, palbytes(tp).hex()])
    out['main'].append([TROPHY_MAIN, bytes((c & 255) for row in cells for c in row).hex()])
    for r in range(20):
        out['sub'].append([TROPHY_SUB + 32 * r + 2, bytes(b for c in cells[r] for b in ((c & 255, 0x1c) if c else (0, 0))).hex()])
    out['til'] = [[c, enc(px).hex()] for c, px in sorted(tilegfx.items())]
    # previews
    def prev(img, p, fn, sc=3):
        h, w = img.shape; a = np.array([[[v * 17 for v in p[img[y, x]]] for x in range(w)] for y in range(h)], np.uint8)
        Image.fromarray(a).resize((w * sc, h * sc), Image.NEAREST).save(fn)
    prev(bi, pal, S + 'brand/%s_big.png' % name); prev(si, pal, S + 'brand/%s_small.png' % name); prev(ci, tp, S + 'brand/%s_cup.png' % name)
    print(name, 'big', nxt - 0x301, 'small', len(smap), 'cup', len(cmap), 'pal13', ['%x%x%x' % p for p in pal], 'pal12', ['%x%x%x' % p for p in tp])
    return out

W = (255, 255, 255); K = (0, 0, 0)
cl_logo = rgba_from(IN + 'cl_logo.jpg', K, 40, erase=[(690, 560, 820, 650)])
cl_cup = rgba_from(IN + 'cl_cup.jpg', W, 18, crop=(60, 30, 540, 710), holes=True)
def shield(path):
    # the white inside the shield must stay: opaque = not white, or inside the shield
    # (convex hull of the coloured pixels, below the shield's top edge)
    im = Image.open(path).convert('RGB'); a = np.array(im).astype(int); h, w, _ = a.shape
    col = (np.abs(a - 255).max(2) > 40)
    rows = col.sum(1); top = int(np.argmax(rows > 0.8 * w * 0.9))
    from PIL import ImageDraw as D
    ys, xs = np.nonzero(col[top:]); pts = np.stack([xs, ys + top], 1)
    # convex hull (monotone chain)
    P = sorted(set(map(tuple, pts[::7].tolist())))
    def cr(o, a_, b): return (a_[0]-o[0])*(b[1]-o[1]) - (a_[1]-o[1])*(b[0]-o[0])
    lo = []; up = []
    for q in P:
        while len(lo) >= 2 and cr(lo[-2], lo[-1], q) <= 0: lo.pop()
        lo.append(q)
    for q in reversed(P):
        while len(up) >= 2 and cr(up[-2], up[-1], q) <= 0: up.pop()
        up.append(q)
    hull = lo[:-1] + up[:-1]
    m = Image.new('L', (w, h), 0); D.Draw(m).polygon(hull, fill=255)
    al = np.where(col | (np.array(m) > 0), 255, 0).astype(np.uint8)
    out = Image.fromarray(np.dstack([a.astype(np.uint8), al]), 'RGBA')
    print('shield top', top)
    return out.crop(out.getbbox())
pl_logo = rgba_from(IN + 'pl_logo.png', K, 40)
pl_cup = rgba_from(IN + 'pl_cup.jpg', K, 30)
def from_alpha(path):
    # picture with its own transparency; a light blur first so the stock-photo watermark
    # (faint diagonal text) does not survive the reduction to 4-bit colours
    from PIL import ImageFilter
    im = Image.open(path).convert('RGBA'); al = im.split()[3]
    rgb = im.convert('RGB').filter(ImageFilter.MedianFilter(5))
    out = Image.merge('RGBA', (*rgb.split(), al.point(lambda v: 255 if v >= 128 else 0)))
    return out.crop(out.getbbox())
ll_logo = rgba_from(IN + 'll_b.jpg', K, 40)
ll_cup = from_alpha(IN + 'll_a.png')
for n, im in (('ll_logo', ll_logo), ('ll_cup', ll_cup), ('cl_logo', cl_logo), ('cl_cup', cl_cup), ('pl_logo', pl_logo), ('pl_cup', pl_cup)):
    print(n, im.size); im.save(S + 'brand/cut_%s.png' % n)
res = {'cl': build('cl', cl_logo, cl_cup), 'pl': build('pl', pl_logo, pl_cup), 'll': build('ll', ll_logo, ll_cup)}
json.dump(res, open(S + 'brand/brands.json', 'w'))
print('json bytes', os.path.getsize(S + 'brand/brands.json'))
