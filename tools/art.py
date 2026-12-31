"""Draws the pictures of the worlds, the doors, the round windows, the light of a lamp and Alena into art/.

    pip install numpy scipy pillow
    python3 tools/art.py            # everything
    python3 tools/art.py garden     # one world

The game does not need this file. It is here so that a world can be redrawn or added with the same light and
the same way of shading. Repainting the PNG files by hand works just as well.

A world's picture is 1024 x 576:
    0..255     four textures of 256 x 256 that repeat: the ground, the edge of the ground, the top of the walls, their front
    256..383   two rows of 16 things in boxes of 64 x 64; each stands at (32, 60) of its box
    384..575   the landmark, 192 x 192, standing around its middle; then, from 192 on, the bridge in boxes of 64 x 64 (see bridge())
    320..575   at the right end, from 768 on, the water: one more texture of 256 x 256 that repeats
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "art"
B4 = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47
LIGHT = np.array([-.45, -.72, .53])      # from the upper left, towards us
INK = "2a1a30"


def hx(s): return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
def ramp(*c): return np.array([hx(x) for x in c], float)
def mix(a, b, t): return a + (b - a) * t


class Pic:
    """A picture of w by h dots. With wrap, what leaves on one side comes back on the other, so it can repeat."""
    def __init__(s, w, h, wrap=False):
        s.w, s.h, s.wrap = w, h, wrap
        s.c = np.zeros((h, w, 3)); s.a = np.zeros((h, w))
        s.y, s.x = np.mgrid[0:h, 0:w]
        s.bay = np.tile(B4, (h // 4 + 1, w // 4 + 1))[:h, :w]

    def noise(s, seed, size, tall=None):
        """Soft spots of about this size, from 0 to 1."""
        r = np.random.default_rng(seed); ny = max(2, round(s.h / (tall or size))); nx = max(2, round(s.w / size))
        g = r.random((ny, nx))
        v = nd.map_coordinates(g, [s.y / s.h * ny, s.x / s.w * nx], order=3, mode="grid-wrap")
        return (v - v.min()) / (v.max() - v.min())

    def quant(s, v, rp, dith=.4):
        n = len(rp); v = np.broadcast_to(v, (s.h, s.w))
        return rp[np.clip(np.floor(v * n + s.bay * dith), 0, n - 1).astype(int)]

    def put(s, m, col):
        s.c[m] = col[m] if getattr(col, "ndim", 1) == 3 else np.array(hx(col) if isinstance(col, str) else col, float)
        s.a[m] = 1

    def shade(s, m, alpha=.36, col="1a1034"):
        """A see-through shadow: darkens what is there, or lies on whatever the thing is put on."""
        c = np.array(hx(col), float); full = m & (s.a >= 1); s.c[full] = s.c[full] * (1 - alpha) + c * alpha
        rest = m & (s.a < 1); s.c[rest] = c; s.a[rest] = np.maximum(s.a[rest], alpha)

    def px(s, x, y, col):
        x, y = int(np.floor(x)), int(np.floor(y))
        if s.wrap: x, y = x % s.w, y % s.h
        if 0 <= x < s.w and 0 <= y < s.h: s.c[y, x] = hx(col) if isinstance(col, str) else col; s.a[y, x] = 1

    def oval(s, x, y, a, b): return ((s.x + .5 - x) / a) ** 2 + ((s.y + .5 - y) / b) ** 2 < 1

    def spots(s, seed, d, where=None, tries=9000):
        """Places at least d apart, from back to front."""
        r = np.random.default_rng(seed); out = []
        for x, y in zip(r.random(tries) * s.w, r.random(tries) * s.h):
            if where is not None and not where[int(y), int(x)]: continue
            ok = True
            for a, b in out:
                dx, dy = abs(a - x), abs(b - y)
                if s.wrap: dx, dy = min(dx, s.w - dx), min(dy, s.h - dy)
                if dx * dx + dy * dy < d * d: ok = False; break
            if ok: out.append((x, y))
        return sorted(out, key=lambda p: p[1])

    def puffs(s, places, draw):
        """Fills the whole picture with puffs. What hangs over the upper edge has to lie behind the first row, and so on."""
        r = np.random.default_rng(7); all_ = [(x, y, r.random(), r.random()) for x, y in places]
        for oy, some in ((-s.h, [p for p in all_ if p[1] > s.h - 40]), (0, all_), (s.h, [p for p in all_ if p[1] < 40])):
            for x, y, a, b in some: draw(x, y + oy, a, b, int(y), int(x))

    def puff(s, cx, cy, r, rp, clip=None, flat=1., tex=None, texa=.16, dith=.32, bias=0., bumps=0, seed=0.):
        """A round shaded clump: the building stone of bushes, clouds and trees."""
        for ox in ((-s.w, 0, s.w) if s.wrap else (0,)):
            for px, py in ((cx + ox, cy),):
                x0, x1, y0, y1 = max(int(px - r - 3), 0), min(int(px + r + 4), s.w), max(int(py - r - 3), 0), min(int(py + r + 4), s.h)
                if x0 >= x1 or y0 >= y1: continue
                box = np.s_[y0:y1, x0:x1]
                X = s.x[box] + .5 - px; Y = (s.y[box] + .5 - py) / flat
                rr = r * (1 + (.09 * np.sin(np.arctan2(Y, X) * bumps + seed) if bumps else 0))
                d = np.sqrt(X * X + Y * Y) / rr; m = d < 1
                if clip is not None: m = m & clip[box]
                v = ((X / rr * LIGHT[0] + Y / rr * LIGHT[1] + np.sqrt(np.clip(1 - d * d, 0, 1)) * LIGHT[2]) * .5 + .5 - .12) / .88 + bias
                if tex is not None: v = v + (tex[box] - .5) * texa
                i = np.clip(np.floor(v * len(rp) + s.bay[box] * dith), 0, len(rp) - 1).astype(int)
                s.c[box][m] = rp[i][m]; s.a[box][m] = 1

    def flower(s, x, y, c, mid="f2a63c", big=False):
        for a, b in ((0, -1), (-1, 0), (1, 0), (0, 1)) + (((-1, -1), (1, 1), (-1, 1), (1, -1)) if big else ()): s.px(x + a, y + b, c)
        s.px(x, y, mid)

    def image(s): return Image.fromarray(np.dstack([s.c, s.a * 255]).clip(0, 255).astype("uint8"))


def tile(seed): return Pic(256, 256, True), np.random.default_rng(seed)


class Sheet:
    def __init__(s): s.im = Image.new("RGBA", (1024, 576)); s.n = 0
    def textures(s, ground, edge, top, front):
        for i, p in enumerate((ground, edge, top, front)): s.im.paste(p.image(), (i * 256, 0))
    def thing(s, draw, slot=None):
        if slot is not None: s.n = slot
        p = Pic(64, 64); draw(p); s.im.paste(p.image(), (s.n % 16 * 64, 256 + s.n // 16 * 64)); s.n += 1
    def landmark(s, draw): p = Pic(192, 192); draw(p); s.im.paste(p.image(), (0, 384))
    def river(s, water, piece=None):          # piece draws bridge number i. Without it there are none: see ridge in Scenery.LOOKS
        s.im.paste(water.image(), (768, 320))
        for i in range(8 if piece else 0): s.im.paste(piece(i).image(), (192 + i * 64, 384))


# ---- Things ----

def tree(l, x, y, R, rp, r):
    l.shade(l.oval(x + R * .3, y + R * .05 - 2, R * 1.05, R * .5))
    tex = l.noise(int(r.integers(999)), 2.6)
    l.puff(x, y - R * .8, R * .98, rp[:3], None, .9, bumps=9, seed=r.random() * 6, bias=-.1)
    pts = []
    for _ in range(int(16 + R)):
        a = r.random() * 6.283; q = np.sqrt(r.random()) * R * .72; pts.append((x + np.cos(a) * q, y - R * .85 + np.sin(a) * q * .85))
    for px, py in sorted(pts, key=lambda p: p[1]):
        t = ((px - x) * .5 + (py - y + R * .85) * .8) / R
        l.puff(px, py, R * (.3 + .12 * r.random()), rp, None, .88, tex, .18, .35, bias=.08 - .36 * t, bumps=6, seed=r.random() * 6)

def pine(l, x, y, h, r, rp, sn, snow):
    w = h * .30; x = int(x); l.shade(l.oval(x + w * .5, y, w * 1.4, w * .5), .3, "2a4a80")
    for i in range(int(h * .16)):
        for k in (-1, 0, 1): l.px(x + k, y - i, "4a3040" if k < 1 else "33202e")
    n = max(3, int(h // 8))
    for t in range(n):
        y1 = y - h * .12 - t * (h * .80 / n); hh = h * .88 / n * 1.45; ww = w * (1 - t / (n + .35))
        for j in range(int(hh)):
            q = j / hh; half = ww * q; jag = j % 3 == 0
            for i in range(int(-half - jag), int(half + jag) + 1):
                e = i / max(half, 1)
                if j > hh - 1.3 and (i + t * 2 + x) % 4 < 2: continue
                v = .62 - .42 * e - .35 * q + (((i * 7 + j * 5 + t) % 5) / 5 - .5) * .22 - (.25 if j > hh - 3 else 0)
                c = rp[int(np.clip(v * len(rp), 0, len(rp) - 1))]
                sv = (.55 - e * .55 - q * .75) + snow - .35 + (((i * 3 + j * 11 + x) % 7) / 7 - .5) * .35   # snow lies on the upper left
                if sv > .28: c = sn[2 if e < .05 else 1]
                elif sv > .18: c = sn[0]
                l.px(x + i, y1 - hh + j, c)

STEM = ("a58b9a", "d9c4b8", "f3e6d2"); COLD = ("4c8a94", "8fd0c8", "d8fff0")
def shroom(l, x, y, R, rp, r, spots="ffe9dc", stem=STEM):
    h = R * .95; w0 = max(1.5, R * .24); l.shade(l.oval(x + R * .3, y, R * 1.1, max(R * .42, 2)), .4)
    for j in range(int(h)):
        w = w0 * (1 + .35 * (1 - j / h))
        for i in range(int(-w), int(w) + 1): l.px(x + i, y - j, stem[2 if i < -w * .2 else 1 if i < w * .5 else 0])
    cy = y - h - R * .1; X = (l.x + .5 - x) / R; Y = (l.y + .5 - cy) / (R * .74); m = X * X + Y * Y * np.where(Y > 0, 5., 1) < 1
    v = (X * -.45 + Y * -.72 + np.sqrt(np.clip(1 - X * X - Y * Y, 0, 1)) * .53) * .5 + .42
    l.put(m, l.quant(v, rp, .35)); l.put(m & (Y > .27), rp[0])
    for _ in range(int(3 + R * .35)):
        a = r.random() * 6.28; q = np.sqrt(r.random()) * .8; q2 = max(.9, R * .13 * (1 - .5 * q))
        l.put(l.oval(x + np.cos(a) * q * R, cy - R * .22 + np.sin(a) * q * R * .42, q2 * 1.05, q2 * .8) & m, spots)

def crystal(l, x, y, h, rp, r, n=5):
    l.shade(l.oval(x + 2, y, h * .1 * n * 1.1 + 2, 3), .45)
    for i in sorted(range(n), key=lambda i: -abs(i - (n - 1) / 2)):
        t = i - (n - 1) / 2; hh = h * (1 - .28 * abs(t)) * (.85 + .3 * r.random()); w = max(1.6, h * .10)
        for j in range(int(hh)):
            q = j / hh; ww = w * (1 if q < .72 else (1 - q) / .28); cx = x + t * w * 1.7 + t * .17 * j
            for k in range(int(np.floor(cx - ww)), int(np.ceil(cx + ww)) + 1):
                e = (k - cx) / max(w, 1)
                if abs(k - cx) <= ww + .3: l.px(k, y - j, rp[4 if e < -.45 else 3 if e < .05 else 2 if e < .55 else 1] if q > .12 else rp[0])

def water(seed, rp, light, low=.12, high=.62, flow=1.6, streaks=34):
    """Runs from top to bottom: long soft bands with small ripples of light."""
    p, r = tile(seed); v = low + (high - low) * (.55 * p.noise(seed, 20, 20 * flow * 2) + .45 * p.noise(seed + 1, 9, 9 * flow * 2))
    p.put(p.a < 1, p.quant(v, rp, .5))
    for x, y in p.spots(seed + 2, streaks):
        n = r.integers(4, 9); q = rp[-1] * .55 + np.array(hx(light)) * .45
        for k in range(n): p.px(x + k, y + (k in (0, n - 1)), q)
    return p

def swamp(seed):
    """Still and dark, with a skin of duckweed that is torn open here and there."""
    p, r = tile(seed); p.put(p.a < 1, p.quant(.1 + .8 * (.6 * p.noise(seed, 34) + .4 * p.noise(seed + 1, 12)), ramp("1b2238", "20303f", "284445", "35584a"), .5))
    weed = .62 * p.noise(seed + 2, 34) + .38 * p.noise(seed + 3, 9); fine = p.noise(seed + 4, 1.4)
    mat = weed + (fine - .5) * .34 > .63            # whole mats, that fall apart into single leaves at their edge
    p.put(np.roll(mat, 1, 0), "1c3036"); p.put(mat, p.quant(.12 + (weed - .55) * 1.7 + (p.noise(seed + 5, 2) - .5) * .7, ramp("35593f", "4c7446", "689050", "8db05c"), .5))
    for x, y in p.spots(seed + 6, 40):                # a little light on the water
        if weed[int(y) % 256, int(x) % 256] < .5:
            for k in range(r.integers(4, 9)): p.px(x + k, y, "5d8a80")
    return p

def fog(i):
    """A bank of fog, white and see-through, in steps like the lamp."""
    p = Pic(192, 64); q = 1 - np.hypot((p.x + .5 - 96) / 96, (p.y + .5 - 32) / 32)
    v = np.clip(q * 1.7, 0, 1) * np.clip(-.1 + 1.7 * (.6 * p.noise(300 + i, 34, 9) + .4 * p.noise(310 + i, 13, 4)), 0, 1)
    p.c[:] = 255; p.a = np.floor(np.clip(v * 6 + p.bay * .9, 0, 6)) / 6
    return p.image()

def bridge(wood, moss, i):
    """One tile of a bridge in a box of 64: the deck is 32 x 32 in the middle, and what hangs below it reaches further down.
    0-3 lies from left to right, 4-7 from top to bottom. Of each: a whole piece, one that ends broken on its right (or lower) side,
    one on its left (or upper) side, and one on both."""
    p = Pic(64, 64); r = np.random.default_rng(900 + i); along, kind = i < 4, i % 4; X, Y = p.x - 16, p.y - 16
    dark, deep, mid, lit, top = wood
    def dot(a, b, c):          # a: along the bridge, b: across it
        p.px(16 + (a if along else b), 16 + (b if along else a), c)
    if along: p.shade((X >= (6 if kind & 2 else 0)) & (X < (26 if kind & 1 else 32)) & (Y > 30) & (Y < 42), .3)
    else: p.shade((Y >= (8 if kind & 2 else 0)) & (Y < (26 if kind & 1 else 32)) & (X > 28) & (X < 37), .3)
    if along:                  # the beam below the front edge, and the posts that stand in the water
        for a in range(32):
            if (kind & 1 and a > 25) or (kind & 2 and a < 6): continue
            for b in range(30, 37): dot(a, b, [mid, deep, deep, deep, dark, dark, dark][b - 30])
        for a in ((4, 26) if kind == 0 else (4,) if kind == 1 else (26,) if kind == 2 else (14,)):
            for b in range(35, 45):
                for k in range(4): dot(a + k, b, [mid, deep, deep, dark][k])
            for k in range(-2, 6): dot(a + k, 45, light_of(moss))
    for n in range(8):         # the planks, each with a tone and a length of its own
        out = 0
        if kind & 1 and n > 5: out = [0, 0, 0, 0, 0, 0, 9, 32][n]
        if kind & 2 and n < 2: out = [32, 10][n]
        if out == 32: continue
        tone = [mid, lit, lit, mid, lit, top, mid, lit][(n * 3 + i) % 8]; first, last = 2 + r.integers(0, 2), 30 - r.integers(0, 2)
        if out: first, last = (first, last - out) if n % 2 else (first + out, last)
        for b in range(first, last):
            for a in range(4):
                c = tone if a < 3 else deep
                if a == 0: c = top
                if out and b in (first, last - 1) and a % 2: continue
                if b == last - 1 and along: c = mid
                dot(n * 4 + a, b, c)
        for b in (first + 3, last - 4): dot(n * 4 + 1, b, dark)
        if r.random() < .3: [dot(n * 4 + 1 + k % 2, 9 + int(r.integers(0, 10)) + k, moss) for k in range(3)]
    for b in (0, 28):          # a rope on each side, on short posts
        for a in range(32):
            if (kind & 1 and a > 24) or (kind & 2 and a < 7): continue
            for k in range(3): dot(a, b + k, [top, lit, deep][k])
        for a in ((2, 18) if kind == 0 else (2, 20) if kind == 1 else (8, 26) if kind == 2 else (8, 20)):
            for q in range(4):
                for h in range(-4, 4): p.px(16 + (a + q if along else b + q - (0 if b else 1)), 16 + (b + h if along else a + h), top if h < -2 else [lit, mid, mid, deep][q])
    return p

def ivy(p, i):
    """Grows along both ropes of a bridge and hangs over its front, with a few flowers."""
    r = np.random.default_rng(920 + i); along, kind = i < 4, i % 4; lo, hi = (7 if kind & 2 else 0), (24 if kind & 1 else 32)
    def leaf(a, b, c):
        x, y = (a, b) if along else (b, a)
        for u, v, w in ((0, 0, c), (1, 0, c), (0, 1, "2d7349"), (1, 1, "1f5743")): p.px(16 + x + u, 16 + y + v, w)
    for b in (0, 29):
        for a in range(lo, hi - 1):
            if r.random() < .52: leaf(a, b + int(r.integers(-2, 2)), ["43904a", "64ae4f", "8cc75a"][r.integers(3)])
    if along:
        for a in range(lo + 2, hi - 2, 5):
            for j in range(int(r.integers(1, 5))): leaf(a + j % 2 + int(r.integers(0, 2)), 30 + j * 2, ["43904a", "64ae4f"][j % 2])
    for k in range(3):
        a, b = int(r.integers(lo + 2, hi - 3)), (0, 29, 30)[k]; x, y = (a, b) if along else (b, a); c = ("ffb3c7", "fff6e0", "ffb3c7")[k]
        for u, v in ((-1, 0), (1, 0), (0, -1), (0, 1)): p.px(16 + x + u, 16 + y + v, c)
        p.px(16 + x, 16 + y, "f2a63c")
    return p

def snowed(p, i):
    """Snow in soft heaps on the ropes and on the planks, and ice under the front."""
    r = np.random.default_rng(930 + i); along, kind = i < 4, i % 4; lo, hi = (7 if kind & 2 else 0), (24 if kind & 1 else 32); solid = p.a.copy()
    v = .6 * p.noise(940 + i, 7) + .4 * p.noise(945 + i, 2.5); X, Y = p.x - 16, p.y - 16; a, b = (X, Y) if along else (Y, X)
    m = (solid >= 1) & (v + .50 * (abs(b - 15.5) / 15.5) ** 2 > .74) & (b > 1) & (b < 30)
    p.put(m, "e2edf8"); p.put(m & ~np.roll(m, -1, 0), "a9c0dc"); p.put(m & np.roll(m, 1, 0) & np.roll(m, 1, 1), "ffffff")
    for s in (0, 28):
        for k in range(lo, hi):
            h = 2 + int(1.6 * np.sin(k * .55 + i + s) + r.random())
            for j in range(-max(h, 1), 2): x, y = (k, s + j) if along else (s + 1 + j % 3, k); p.px(16 + x, 16 + y, "ffffff" if j < 0 else "c4d6ea")
    if along:
        for k in range(lo + 1, hi - 1, 3):
            for j in range(int(r.integers(2, 6))): p.px(16 + k, 47 + j - 1, "eaf6ff" if j < 2 else "a5d0ea")
    return p

def boardwalk(i):
    """The bridge of the marsh, in the same eight pieces as bridge(): old logs of all lengths, half eaten by moss, between crooked
    posts with a vine from one to the next."""
    p = Pic(64, 64); r = np.random.default_rng(950 + i); along, kind = i < 4, i % 4; X, Y = p.x - 16, p.y - 16
    bark = ("1d1b24", "37322f", "594d3f", "7d6d55", "a3936e"); moss = ("27452f", "3f6a38", "639445", "93c05a")
    lo, hi = (8 if kind & 2 else 0), (24 if kind & 1 else 32)
    def dot(a, b, c): p.px(16 + (a if along else b), 16 + (b if along else a), c)
    if along: p.shade((X >= lo - 2) & (X < hi + 2) & (Y > 30) & (Y < 41), .34)
    else: p.shade((Y >= lo) & (Y < hi + 2) & (X > 28) & (X < 37), .34)
    if along:                  # a log below the front, and what hangs from it
        for a in range(lo, hi):
            for b in range(30, 36): dot(a, b, bark[[2, 2, 1, 1, 0, 0][b - 30]])
    a = 0
    for n, w in enumerate((5, 6, 5, 5, 6, 5)):     # the logs, round and each with a length of its own
        first, last = int(r.integers(0, 4)), 32 - int(r.integers(0, 4)); mid = a + w / 2; lift = int(r.integers(0, 2))
        if mid < lo or mid > hi:
            near = abs(mid - (lo if mid < lo else hi)) < 6     # the last one is broken off
            if not near: a += w; continue
            first, last = (first, 12 + int(r.integers(0, 5))) if n % 2 else (19 - int(r.integers(0, 5)), last)
        for b in range(first, last):
            for k in range(w):
                t = k / (w - 1); c = 4 if t < .2 else 3 if t < .45 else 2 if t < .8 else 0
                if r.random() < .10: c = max(c - 1, 0)
                if (b * 3 + n * 5) % 13 == 0 and 0 < c < 4: c -= 1
                dot(a + k, b, bark[c])
        for k in range(1, w - 1):                              # the sawn end shows its rings
            if along: dot(a + k, last - 1, bark[4 if k % 2 else 3]); dot(a + k, last, bark[1])
        a += w
    wood = p.a >= 1; v = .62 * p.noise(960 + i, 8) + .38 * p.noise(970 + i, 3); across = Y if along else X; f = p.noise(980 + i, 1.6)
    m = nd.binary_dilation(wood, iterations=1) & (v + .52 * (abs(across - 15.5) / 15.5) ** 2 + (f - .5) * .16 > .73) & (across > -2) & (across < 34)
    p.put(m, p.quant(.45 + (v - .5) * 1.1 + (f - .5) * .6, ramp(*moss), .4)); p.put(m & ~np.roll(m, -1, 0), moss[0])
    if along:                  # moss in long threads below the front
        for q in range(lo + 1, hi - 1):
            if r.random() < .5:
                for j in range(int(r.integers(1, 7))): dot(q, 33 + j, moss[2 if j < 2 else 1 if j < 4 else 0])
    def post(q, b, high, lean):
        foot = 45 if along and b > 16 else b + 3
        if along and b > 16:                                    # duckweed gathers where it stands in the water
            for k in range(-4, 8): dot(q + k, 45 + (abs(k - 2) < 4), moss[3 if k % 3 == 0 else 2])
        for y in range(b - high, foot):
            s = round(lean * (b - y) / high) if y < b else 0
            for k in range(4):
                x, z = (q + s + k, y) if along else (b + s + k, q + (y - b))
                p.px(16 + x, 16 + z, bark[(4, 3, 2, 0)[k]])
        for k in range(-1, 5):                                  # a cap of moss that runs down on one side
            for j in range(-2, 3 if k < 2 else 1):
                if (k in (-1, 4)) and j != 0: continue
                x, z = (q + round(lean) + k, b - high + j) if along else (b + round(lean) + k, q - high + j)
                p.px(16 + x, 16 + z, moss[3 if j < 0 else 2 if k < 3 else 1])
    spots = [q for q in (3, 19) if q >= lo - 2 and q + 4 <= hi + 2] or [14]
    for b in (0, 29):
        for q in range(lo, hi):                                 # the vine sags between the posts
            t = ((q - 5) % 16) / 16; y = b - 6 + round(4 * 4 * t * (1 - t))
            x, z = (q, y) if along else (b + 2 + (q * 2 // 5) % 2, q)
            p.px(16 + x, 16 + z, moss[1]); p.px(16 + x, 17 + z, moss[0])
            if r.random() < .34: p.px(16 + x, 18 + z, moss[2]); p.px(17 + x, 18 + z, moss[1])
        for n, q in enumerate(spots):
            if not (along and b and n): post(q, b, (6 if along and b else 8) + (n + b + i) % 3, (-1.2, .9)[(n + i) % 2])   # one in front is enough
    def cap(x, y, c, w):                                       # small mushrooms, away from the middle where she walks
        p.px(x, y, w); p.px(x, y - 1, w)
        for k in (-1, 0, 1): p.px(x + k, y - 2, c[1]); p.px(x + k * .5, y - 3, c[2])
        p.px(x + 1, y - 2, c[0])
    glow = ("1f8a86", "3cc0ab", "dcffe9"); warm = ("b04e40", "de7a48", "ffd38a"); q = (lo + hi) // 2
    some = ((q + 2, 31, glow), (q + 5, 33, glow)) if along else ((28, q + 1, glow), (30, q + 4, glow))
    for x, y, c in some if kind == 0 else (((q + 1, 3, warm) if along else (3, q + 4, warm)),):
        cap(16 + x, 16 + y, c, "d9c4b8")
    return p

def light_of(c): return tuple(int(v + (255 - v) * .45) for v in hx(c))

VIOLET = ramp("4a2f7a", "6a48b0", "9270dc", "bfa2f4", "f0e2ff"); TEAL = ramp("145a68", "1f8c98", "42c2c2", "93ecdf", "e6fff8")
GLOWCAP = ramp("14585f", "1f8a86", "3cc0ab", "84ecca", "dcffe9")


# ---- The worlds ----

def garden():
    sh = Sheet(); G, r = tile(8); v = .38 + .4 * G.noise(3, 43) + .25 * G.noise(4, 13) - .1
    G.put(G.a < 1, G.quant(v, ramp("b5855a", "c79663", "d8ab74", "e5bf89", "f0d3a2")))
    for x, y in G.spots(21, 21):
        if r.random() < .6:
            for i in range(r.integers(3, 6)): G.px(x + i, y, "fbeccb"); G.px(x + i, y + 1, "e0bd8c"); G.px(x + i, y + 2, "a97c50")
        else: [G.px(x + a, y + b, "b5855a") for a, b in ((0, 0), (1, 0), (4, 2))]
    gr = ramp("3a8038", "4f9c40", "74bb50", "a2d763"); E = Pic(256, 256, True); E.put(E.a < 1, E.quant(.2 + .6 * E.noise(31, 3), gr))
    for x, y in E.spots(35, 26): E.flower(x, y, ["fff6e0", "ffb3c7", "ffe27a"][r.integers(3)])
    b = ramp("17403a", "1f5743", "2d7349", "43904a", "64ae4f", "8cc75a"); dp = ramp("143a3c", "184a45", "20604a", "2c764b", "3f8b4c", "57a04f")
    A = Pic(256, 256, True); A.put(A.a < 1, "17403a"); tex = A.noise(42, 2.6); big = A.noise(44, 64)
    A.puffs(A.spots(45, 10.5), lambda x, y, p, q, j, i: A.puff(x, y, 13 * (.85 + .35 * p), mix(b, dp, .4), None, .86, tex, .16, .3, (big[j, i] - .5) * .22 - .08, 7, q * 6))
    F = Pic(256, 256, True); F.put(F.a < 1, F.quant(.1 + .75 * F.noise(41, 5, 3), ramp("12322f", "173f38", "1d4f40", "276346")))
    for x, y in F.spots(47, 7): [F.px(x + i, y, b[r.integers(2, 4)]) for i in range(r.integers(2, 5))]
    sh.textures(G, E, A, F)
    for i in range(10):    # 0-9 bushes for along the paths
        def bush(p, i=i):
            t = p.noise(i + 1, 2.6); p.puff(32, 52, 7.6 + i * .28, b, None, .86, t, .16, .3, -.06 + (i % 3 - 1) * .05, 7, i)
        sh.thing(bush)
    lime = ramp("1f5743", "2f7a48", "4d9c4a", "78bd52", "a9d763", "d3ec85"); pink = ramp("8a3d6b", "b9557f", "dd7b98", "f3a3b3", "ffc8cc", "ffe6df")
    for R, c in ((13, lime), (16, lime), (19, lime), (17, pink), (20, pink)): sh.thing(lambda p, R=R, c=c: tree(p, 30, 59, R, c, r))   # 10-14
    def bed(p, c):
        for _ in range(6): p.flower(32 + r.integers(-10, 11), 54 + r.integers(-6, 6), c)
    for c in ("fff6e0", "ffb3c7", "ffe27a", "c3beff"): sh.thing(lambda p, c=c: bed(p, c))     # 15-18
    def tuft(p, i):
        for k in range(5):
            for j in range(3 + (k * 7 + i) % 4): p.px(27 + k * 2 + (j // 3) * (k % 2 * 2 - 1), 59 - j, gr[(k + i) % 3 + 1])
    for i in range(3): sh.thing(lambda p, i=i: tuft(p, i))        # 19-21
    def pond(p):
        cx, cy = 96, 100; f = ((p.x - cx) / 43) ** 2 + ((p.y - cy) / 38) ** 2 + (p.noise(50, 27) - .5) * .5; wat = f < .86
        p.put(f < 1.22, p.quant(.3 + .5 * p.noise(51, 4), gr)); p.put(f < .98, "8a6a48")
        p.put(wat, p.quant(.62 - .5 * (1 - f) + .25 * p.noise(52, 20, 5), ramp("1d5a78", "2a7a94", "3f9dae", "66c0c0", "a5e2d4"), .5)); p.put(wat & ~np.roll(wat, 5, 0), "17465c")
        for x, y in ((cx - 18, cy + 4), (cx - 8, cy + 14), (cx + 8, cy - 8), (cx + 14, cy + 13)):
            m = p.oval(x, y, 6.5, 4) & ~((abs(p.y - y) < 1.3) & (p.x > x)); p.put(np.roll(m, 1, 0), "1a4f5e"); p.put(m, "63b257"); p.put(m & (p.y < y - 1), "8ed068")
        p.flower(cx - 18, cy + 2, "ffd1e0", "fff2b0", True); p.flower(cx + 14, cy + 11, "ffffff", "ffe27a", True)
        for i in range(5): [p.px(cx - 26 + i * 12 + k, cy - 14 + (i * 17) % 30, "d8f7ea") for k in range(5)]
        tree(p, cx + 4, cy - 24, 23, pink, r)
    sh.landmark(pond); sh.river(water(81, ramp("1d5a78", "2a7a94", "3f9dae", "66c0c0"), "a5e2d4"), lambda i: ivy(bridge(("3d2630", "6b4334", "96633f", "bd8650", "e0b070"), "74bb50", i), i)); return sh.im


def frost():
    sh = Sheet(); G, r = tile(23); sn = ramp("a9c3e2", "c2d7ee", "d8e7f6", "ebf4fb", "ffffff"); v = .52 + .42 * G.noise(3, 43) + .2 * G.noise(4, 12, 7) - .12
    G.put(G.a < 1, G.quant(v, sn)); E = Pic(256, 256, True); E.put(E.a < 1, E.quant(v - .28, sn))
    for x, y in G.spots(6, 34): [G.px(x + k, y, "b9d0ea") for k in range(r.integers(4, 9))]
    for x, y in G.spots(7, 26): [G.px(x + a, y + b, "ffffff") for a, b in ((0, 0), (1, 0), (0, 1))]
    A = Pic(256, 256, True); A.put(A.a < 1, A.quant(.2 + .6 * A.noise(42, 26), ramp("7fa9c8", "98bfd8", "b1d2e4", "c8e1ee"), .5))
    F = Pic(256, 256, True); F.put(F.a < 1, F.quant(.72 - .5 * F.noise(41, 4, 9), ramp("4f7fb0", "6a98c4", "8bb4d8", "b4d4ec")))
    sh.textures(G, E, A, F)
    green = ramp("12353f", "184a50", "1f6160", "2c7a72", "44968a"); far = ramp("123048", "173f55", "1d5363", "286a74", "3a8288"); snow = ramp("9cc0e0", "d5e8f7", "ffffff")
    for i, h in enumerate((13, 17, 21, 25, 29, 33, 37, 41, 45, 49)): sh.thing(lambda p, i=i, h=h: pine(p, 32, 59, h, r, mix(green, far, (i % 3) * .35), snow, .28 + .1 * (i % 4)))   # 0-9
    def icicles(p, i):
        for k in range(4): [p.px(22 + k * 6 + i, 50 + j, "e6f6ff") for j in range(3 + (k * 5 + i * 3) % 5)]
    for i in range(3): sh.thing(lambda p, i=i: icicles(p, i))     # 10-12
    old = Image.open(ART / "worlds/frost.png").crop((13 * 64 + 16, 256 + 20, 13 * 64 + 48, 256 + 60))
    def man(p):
        q = np.asarray(old).astype(float); p.c[20:60, 16:48] = q[..., :3]; p.a[20:60, 16:48] = q[..., 3] / 255
    sh.thing(man)      # 13
    def lake(p):
        cx, cy = 96, 104; f = ((p.x - cx) / 45) ** 2 + ((p.y - cy) / 33) ** 2 + (p.noise(50, 27) - .5) * .45; ice = f < .92
        p.put(f < 1.04, "f4faff"); p.put(ice, p.quant(.75 - .45 * (1 - f) + .3 * p.noise(52, 24, 6), ramp("4d88ba", "69a6d0", "8fc6e4", "bfe4f4"), .5)); p.put(ice & ~np.roll(ice, 4, 0), "3f74a6")
        for i in range(8): [p.px(cx - 24 + (i * 13) % 46 + k, cy - 12 + (i * 11) % 32 - k // 2, "e8fbff") for k in range(7)]
        q = np.asarray(old); [p.px(58 + i, 88 + j, tuple(q[j, i, :3])) for j in range(40) for i in range(32) if q[j, i, 3] > 127]
        x, y = cx - 2, cy - 56; X, Y = p.x, p.y; p.shade(p.oval(x + 18, y + 31, 20, 5), .35, "2a4a80")
        p.put((abs(X - x - 14) < 15) & (Y > y + 14) & (Y < y + 31), p.quant(.7 - .5 * ((Y % 4) == 0), ramp("4a2c33", "6e4238", "8c5a44"), .2))
        roof = (Y >= y) & (Y < y + 18) & (abs(X - x - 14) < 10 + (Y - y) * .62); p.put(roof, p.quant(.95 - (Y - y) / 30 - .2 * (X > x + 14), ramp("9cbcdc", "c8dff0", "eef7fd", "ffffff"))); p.put(roof & ~np.roll(roof, -2, 0), "7f9fc6")
        w = (abs(X - x - 8) < 4) & (abs(Y - y - 23) < 3.5); p.put(w, "ffd36b"); p.put(w & (X == x + 8), "8c5a44")
        p.put((abs(X - x - 20) < 4) & (Y > y + 19) & (Y < y + 31), "3a222c"); p.put((abs(X - x - 22) < 3) & (Y > y - 6) & (Y < y + 4), "6e4a50"); p.put((abs(X - x - 22) < 3.6) & (Y > y - 8) & (Y <= y - 5), "ffffff")
        for a, b, q in ((24, -12, 3), (28, -19, 4), (34, -27, 5)): p.puff(x + a, y + b, q, ramp("b9c9e4", "d6e2f2", "eef4fb"), None, .9)
        for x, y, h in ((50, 86, 34), (140, 92, 40), (128, 140, 30), (66, 142, 26), (150, 128, 30)): pine(p, x, y, h, r, green, snow, .4)
    sh.landmark(lake); sh.river(water(82, ramp("1f4a78", "2f6698", "4d88ba", "69a6d0"), "bfe4f4"), lambda i: snowed(bridge(("2c2a44", "4c4660", "75657a", "9c90a6", "c3bccb"), "ffffff", i), i)); return sh.im


def marsh():
    sh = Sheet(); G, r = tile(37); v = .38 + .4 * G.noise(3, 37) + .3 * G.noise(4, 10) - .12
    G.put(G.a < 1, G.quant(v, ramp("6f7a4e", "87935a", "a0a866", "b9bd77", "d2d18e")))
    for x, y in G.spots(33, 19):
        for i in range(r.integers(2, 5)): G.px(x, y - i, "6d8a50"); G.px(x + 2, y - i + 1, "87a35a")
    E = Pic(256, 256, True); E.put(E.a < 1, E.quant(.2 + .55 * E.noise(6, 3), ramp("3f5a45", "527349", "6d8f4e")))
    for x, y in E.spots(34, 24):
        G2 = E; G2.px(x, y, "f3e6d2"); G2.px(x, y - 1, "f3e6d2"); [G2.px(x + k, y - 2, "ff9a6b") for k in (-1, 0, 1)]; G2.px(x, y - 3, "ffc08a")
    bush = ramp("21183f", "2d2450", "3b3862", "42556e", "4f7a78"); A = Pic(256, 256, True); A.put(A.a < 1, "20163c"); tex = A.noise(43, 3); big = A.noise(44, 64)
    A.puffs(A.spots(45, 9), lambda x, y, p, q, j, i: A.puff(x, y, 9 + 3 * p, bush, None, .8, tex, .2, .3, (big[j, i] - .5) * .3 - .12, 8, q * 6))
    F = Pic(256, 256, True); F.put(F.a < 1, F.quant(.1 + .8 * F.noise(41, 4, 7), ramp("1c1433", "271b44", "352452", "45305f")))
    sh.textures(G, E, A, F)
    red = ramp("5e1f55", "8a2c63", "bb4470", "de6c80", "f7a093"); vio = ramp("3b2470", "5a37a0", "7f55c8", "a67fe0", "d0b1f2"); org = ramp("7a3040", "b04e40", "de7a48", "f5a65c", "ffd38a")
    for i in range(6): sh.thing(lambda p, i=i: p.puff(32, 52, 7.6 + i * .5, bush, None, .8, p.noise(i + 1, 3), .2, .3, -.06, 8, i))     # 0-5
    for R, c in ((5, red), (6, vio), (7, org), (8.5, red), (9.5, vio), (11, org), (12.5, red), (15, vio), (18, red)): sh.thing(lambda p, R=R, c=c: shroom(p, 31, 58, R, c, r))   # 6-14
    def glow(p, k):
        for a, b, R in ((0, 0, 6.5), (9, 4, 4.5), (-7, 5, 4)): shroom(p, 31 + a, 53 + b, R * k, GLOWCAP, r, "ffffff", COLD)
    sh.thing(lambda p: glow(p, .7)); sh.thing(lambda p: glow(p, 1.0))     # 15, 16
    def reeds(p, i):
        for k in range(5):
            hh = 11 + (k * 7 + i * 5) % 9; X = 25 + k * 3
            for j in range(hh): p.px(X, 59 - j, "5f8250" if k % 2 else "4a6a52")
            for j in range(5): p.px(X, 59 - hh - j, "a8683f"); p.px(X + 1, 59 - hh - j, "7a4636")
    for i in range(2): sh.thing(lambda p, i=i: reeds(p, i))        # 17, 18
    r2 = np.random.default_rng(91); pad = ("2f5a44", "4c8050", "74a85c", "a4cc74")
    def pads(p, i):                                   # leaves that lie flat on the swamp, some with a flower
        for a, b, R in (((0, 0, 7), (11, 4, 4.5)), ((0, 0, 5.5), (-9, 3, 4), (6, 6, 3.5)), ((0, 0, 8.5),))[i]:
            x, y = 32 + a, 52 + b; m = p.oval(x, y, R, R * .62) & ~((p.x > x) & (abs(p.y - y + (p.x - x) * .35) < 1))
            p.put(p.oval(x, y + 1.6, R, R * .62), "18263a"); p.put(m, pad[1]); p.put(m & (p.y < y - R * .1) , pad[2]); p.put(m & (p.y < y - R * .42), pad[3])
        if i == 0:
            x, y = 30, 50
            for k, c in ((-3, "e08ab8"), (3, "c46aa4"), (-1, "ffd0e4"), (1, "f5a8cc")):
                for j in range(4): p.px(x + k * (1 + j * .25), y - j, c)
            p.px(x, y - 1, "ffe27a"); p.px(x, y - 2, "ffe27a")
    for i in range(3): sh.thing(lambda p, i=i: pads(p, i))         # 19-21
    def tuft(p, i):                                   # a tussock: a wet lump of moss with long grass and a few reeds
        p.put(p.oval(32, 57, 12, 4.4), "18263a"); p.puff(32, 54, 9.5, ramp("27403c", "36574a", "4c7550", "6d9858"), None, .5, bumps=6, seed=i)
        for k in range(13):
            hh = int(r2.integers(7, 15)); lean = (k - 6) * .55
            for j in range(hh): p.px(26 + k + lean * (j / hh) ** 2 * 1.6, 53 - j, ("4a6a52", "6d8f4e", "93b45e")[(k + (j > hh * .6)) % 3])
        for k in (0, 1) if i else (0, 1, 2):
            X = 28 + k * 4 + i * 2; hh = 17 + (k * 5 + i * 3) % 7
            for j in range(hh): p.px(X, 53 - j, "5f8250")
            for j in range(5): p.px(X, 53 - hh - j, "a8683f"); p.px(X + 1, 53 - hh - j, "7a4636")
    for i in range(2): sh.thing(lambda p, i=i: tuft(p, i))         # 22, 23
    bark = ("2a2038", "4a3a4c", "6e5a60", "94807a")
    def snag(p, i):                                   # a dead tree that stands in the water
        p.put(p.oval(33, 57, 9, 3), "18263a")
        def limb(x, y, n, dx, w):
            for j in range(n):
                q = w * (1 - j / n * .7)
                for k in range(int(-q), int(q) + 1): p.px(x + dx * j + k, y - j, bark[3 if k < -q * .3 else 2 if k < q * .4 else 1])
        limb(32, 57, 27 if i else 20, .12 if i else -.15, 3.4); limb(33, 44, 12, .8, 1.5); limb(32, 40, 9, -.9, 1.2)
        for k in range(-5, 6): p.px(32 + k, 57 + (abs(k) < 4), "4c7446" if k % 3 else "8db05c")
    for i in range(2): sh.thing(lambda p, i=i: snag(p, i))         # 24, 25
    def log(p):
        p.put(p.oval(33, 56, 17, 4), "18263a")
        for k in range(-15, 15):
            for j in range(6): p.px(32 + k, 50 + j + k // 9, bark[(3, 2, 2, 1, 1, 0)[j]])
        p.put(p.oval(47, 54, 2.4, 3.2), bark[3]); p.put(p.oval(47, 54, 1.2, 1.8), bark[1])
        for k in (-12, -11, -10, -6, -5, 1, 2, 3, 4): p.px(32 + k, 50 + k // 9, "8db05c"); p.px(32 + k, 51 + k // 9, "689050")
    sh.thing(log)                                     # 26
    def giant(p):
        for x, y, R, c in ((62, 78, 10, vio), (132, 74, 12, org)): shroom(p, x, y, R, c, r)
        shroom(p, 94, 126, 34, red, r)
        for x, y, R, c in ((58, 122, 6.5, GLOWCAP), (66, 128, 4.5, GLOWCAP), (134, 122, 13, org), (120, 132, 6, vio), (76, 134, 5, red)):
            shroom(p, x, y, R, c, r, "ffffff" if c is GLOWCAP else "ffe9dc", COLD if c is GLOWCAP else STEM)
    sh.landmark(giant); sh.river(swamp(83), boardwalk); return sh.im


def rocks(p, seed, d, rp, flat, hi):
    """Stones that fill everything. Returns where the gaps between them are."""
    from scipy.spatial import cKDTree
    pts = np.array(p.spots(seed, d)); tone = np.random.default_rng(seed).random(len(pts)); all_, idx = [], []
    for ox in (-p.w, 0, p.w):
        for oy in (-p.h, 0, p.h): all_.append(pts + [ox, oy]); idx.append(np.arange(len(pts)))
    all_, idx = np.vstack(all_), np.concatenate(idx); w = (p.noise(seed + 1, 13) - .5) * 7
    q, i = cKDTree(all_ * [1, flat]).query(np.dstack([p.x + w, (p.y + w) * flat]).reshape(-1, 2), k=2)
    q = q.reshape(p.h, p.w, 2); i = i.reshape(p.h, p.w, 2)[..., 0]; gap = q[..., 1] - q[..., 0]
    v = .46 - (p.x - all_[i][..., 0]) / d * .35 - (p.y - all_[i][..., 1]) / d * .62 + (tone[idx[i]] - .5) * .22 + hi
    return np.where(gap < 1.5, 0, v), gap < 1.7

def cave():
    sh = Sheet(); G, r = tile(53); gr = ramp("8a5348", "a3654f", "ba7a5c", "cd906c", "dfa981"); v = .38 + .4 * G.noise(3, 37) + .24 * G.noise(4, 11) - .1
    G.put(G.a < 1, G.quant(v, gr)); E = Pic(256, 256, True); E.put(E.a < 1, E.quant(v - .32, gr))
    for x, y in G.spots(6, 23):
        if r.random() < .5:
            for k in range(4): G.px(x + k, y, "efc39c"); G.px(x + k, y + 1, "ba7a5c"); G.px(x + k, y + 2, "74423e")
        else: [G.px(x + k, y + (k * 3 % 4) // 2, "8a5348") for k in range(6)]
    rk = ramp("20131f", "33202d", "47303b", "5d4048", "785456", "94706a"); A = Pic(256, 256, True); A.put(A.a < 1, A.quant(rocks(A, 71, 17, rk, 1.25, -.06)[0], rk, .3))
    F = Pic(256, 256, True); fr = ramp("2a1824", "48303a", "6b4648", "8a5e56", "ab7c6a"); F.put(F.a < 1, F.quant(rocks(F, 72, 9, fr, .8, .05)[0], fr, .3))
    sh.textures(G, E, A, F)
    for i, h in enumerate((9, 12, 16, 21, 28)):                      # 0-4 violet, 5-9 teal
        sh.thing(lambda p, h=h: crystal(p, 32, 59, h, VIOLET, r, 3 + (h > 11) * 1 + (h > 20) * 2), i); sh.thing(lambda p, h=h: crystal(p, 32, 59, h, TEAL, r, 3 + (h > 15) + (h > 20)), i + 5)
    def stone(p, R):
        p.shade(p.oval(34, 58, R * 1.2, R * .5)); p.puff(32, 58 - R * .55, R, ramp("33202d", "47303b", "5d4048", "785456", "a27c72"), None, .8, bumps=4, seed=R)
    for R in (5, 7, 9): sh.thing(lambda p, R=R: stone(p, R), None if R > 5 else 10)     # 10-12
    def lava(p):
        cx, cy = 96, 96; val, gap = rocks(p, 71, 17, rk, 1.25, -.06); heat = np.clip(1 - np.hypot(p.x - cx, (p.y - cy) * 1.1) / (62 + 34 * p.noise(75, 32)), 0, 1)
        vein = gap & (heat > .05); p.put(nd.binary_dilation(vein & (heat > .22), iterations=1), "5e2020"); p.put(vein, p.quant(heat * 1.35, ramp("5e2020", "a33422", "e8662a", "ffae48")))
        f = ((p.x - cx) / 38) ** 2 + ((p.y - cy) / 31) ** 2 + (p.noise(50, 24) - .5) * .6; hole = f < 1.12; lv = f < .88
        p.put(hole, "24121a"); p.put(hole & ~np.roll(hole, 2, 0), "8a5e56")
        p.put(lv, p.quant(.18 + .75 * (1 - f) + .34 * (p.noise(77, 15, 6) - .5), ramp("8a1f1c", "c0321f", "e8581f", "fb8f2a", "ffc24a", "ffeb9a"), .5)); p.put(lv & ~np.roll(lv, 4, 0), "5e1a1c")
        p.put((abs(p.noise(78, 16, 8) - .5) < .035) & lv & (f > .35), "ffeb9a")
        crystal(p, 142, 134, 24, VIOLET, r, 6); crystal(p, 48, 72, 15, TEAL, r, 4)
    sh.landmark(lava); sh.river(water(84, ramp("8a1f1c", "c0321f", "e8581f", "fb8f2a", "ffc24a"), "ffeb9a", .05, .72, 1.1)); return sh.im


def balloon(p, cx, cy, R):
    X = (p.x + .5 - cx) / R; Y = (p.y + .5 - cy) / (R * 1.08); X2 = X / np.where(Y > .2, 1 - (Y - .2) * .62, 1); m = X2 ** 2 + Y ** 2 < 1
    v = (X2 * -.45 + Y * -.6 + np.sqrt(np.clip(1 - X2 ** 2 - Y ** 2, 0, 1)) * .6) * .5 + .45
    st = np.floor((np.arcsin(np.clip(X2 / np.sqrt(np.clip(1 - Y ** 2, .02, 1)), -1, 1)) / np.pi + .5) * 7).astype(int) % 2
    p.put(m & (st == 0), p.quant(v, ramp("8a2c4a", "c2425a", "ea6a62", "f99478", "ffc4a0"))); p.put(m & (st == 1), p.quant(v, ramp("b98a6a", "e0b482", "f9d9a0", "fff0cc", "fffbea")))
    p.put(m & (abs(Y - .02) < .07), p.quant(v, ramp("4a3a86", "6a54b0", "8f78d2"))); b = int(cy + R * 1.08)
    for k in (-6, 6): [p.px(cx + k * (1 - j * .03), b + j, "7a5040") for j in range(8)]
    p.put((abs(p.x - cx) < 6) & (p.y >= b + 7) & (p.y < b + 15), p.quant(.8 - .4 * (p.x > cx) - .3 * ((p.y % 3) == 0), ramp("7a4a3a", "a86c48", "cf9460"))); p.put((abs(p.x - cx) < 7) & (abs(p.y - b - 7) < 1.2), "e0b482")

def sky():
    sh = Sheet(); G, r = tile(67); gd = ramp("d9a76e", "e8bd80", "f3d198", "fae2b4", "fff1d2"); v = .42 + .4 * G.noise(3, 43) + .2 * G.noise(4, 12) - .1
    G.put(G.a < 1, G.quant(v, gd)); E = Pic(256, 256, True); E.put(E.a < 1, E.quant(v - .28, gd))
    for x, y in G.spots(6, 29): [G.px(x + np.cos(a) * (4 - a * .5), y + np.sin(a) * (3 - a * .4), "dcae74") for a in np.linspace(0, 4.6, 14)]
    A = Pic(256, 256, True); A.put(A.a < 1, A.quant(.2 + .6 * A.noise(42, 85, 128), ramp("4a92d0", "5b9ed8", "6fafe0", "86c0e8"), .7))
    F = Pic(256, 256, True); F.put(F.a < 1, F.quant(.2 + .7 * F.noise(41, 7), ramp("6f8fd0", "86a5de", "a3bdec")))
    sh.textures(G, E, A, F)
    cl = ramp("7f9fdc", "a3bdec", "c6d8f6", "e2ebfb", "f8f9ff", "ffffff"); warm = ramp("a48fd0", "cbaee0", "ecc6dc", "fbdcd8", "fff0e2", "ffffff")
    for c in (cl, warm):
        for R in (8, 9, 10.5, 12, 14): sh.thing(lambda p, R=R, c=c: p.puff(32, 48, R, c, None, .82, None, 0, .3, .02))     # 0-4 white, 5-9 rosy
    for R in (10, 14): sh.thing(lambda p, R=R: p.puff(32, 53, R, ramp("5f86cc", "7298d8"), None, .8))     # 10, 11 their shade
    old = Image.open(ART / "worlds/sky.png").crop((12 * 64 + 16, 256 + 20, 12 * 64 + 48, 256 + 60))
    def kite(p): q = np.asarray(old).astype(float); p.c[20:60, 16:48] = q[..., :3]; p.a[20:60, 16:48] = q[..., 3] / 255
    sh.thing(kite)     # 12
    def scene(p):
        for x, y, R, c in sorted([(60, 116, 15, cl), (78, 122, 17, warm), (100, 124, 18, cl), (122, 120, 16, warm), (138, 112, 13, cl), (88, 110, 16, cl), (112, 108, 15, warm), (70, 106, 12, cl)], key=lambda q: q[1]):
            p.puff(x, y + 6, R, ramp("5f86cc", "7298d8"), None, .8); p.puff(x, y, R, c, None, .82, None, 0, .3, .02)
        rd = np.hypot(p.x - 82, p.y - 134)
        for i, c in enumerate(("f27a7a", "f9a96a", "fbdc7e", "a8dc90", "84c4ee", "b0a0ec")):
            m = (rd >= 60 - i * 3) & (rd < 63 - i * 3) & (p.y < 118) & (p.a >= 0); p.c[m] = np.array(hx(c)); p.a[m] = np.where(p.a[m] >= 1, 1, .7)
        p.shade(p.oval(118, 122, 20, 6), .3, "5f86cc"); balloon(p, 104, 58, 25)
    sh.landmark(scene); sh.river(water(85, ramp("2f6db4", "3d7fc4", "5596d4", "78b2e4"), "c6e4f8", .05, .6), lambda i: bridge(("6a4a5c", "9a6a5c", "c89468", "ecc088", "fff0cc"), "ffffff", i)); return sh.im

WORLDS = dict(sky=sky, frost=frost, garden=garden, marsh=marsh, cave=cave)


# ---- The door: the same arch for every world, with something of that world on it ----

def door(name):
    p = Pic(44, 54); r = np.random.default_rng(4); cx, by = 22, 50
    def arch(w, h): X = abs(p.x + .5 - cx); t = by - h; return (X < w) & (p.y < by) & ((p.y >= t + w) | (np.hypot(X, p.y + .5 - t - w) < w))
    st = ramp(*dict(sky=("8f7fb8", "bda9d6", "e6d6ec", "fff6f0"), frost=("4a5f8a", "6f88b0", "9fb8d6", "dcebf6"), garden=("5a4038", "8a6650", "b98f66", "e6c290"), marsh=("3a2b52", "5a4672", "806a90", "b09ab0"), cave=("4a2c30", "704640", "986654", "c8917a"))[name])
    p.put(arch(18, 44), INK); o = arch(17, 43); a = np.arctan2(p.y - (by - 26), p.x - cx); seg = np.where(p.y < by - 26, np.floor(a * 3.6), np.floor(p.y / 6.) + 40)
    ln = np.zeros((54, 44), bool); ln[:, 1:] |= seg[:, 1:] != seg[:, :-1]; ln[1:] |= seg[1:] != seg[:-1]
    p.put(o, p.quant(.72 - (p.x - cx) / 40 - (p.y - by + 22) / 90, st, .5)); p.put(o & ln, st[0]); p.put(arch(13, 38), INK)
    q = np.hypot((p.x + .5 - cx) / 12, (p.y + .5 - by) / 37); p.put(arch(12, 37), p.quant(1.02 - q * .95, ramp("e8862e", "f7a93f", "ffc95c", "ffe493", "fff6d2", "ffffff"), .55))
    foot = abs(p.x + .5 - cx) < 19; p.put(foot & (p.y >= by) & (p.y < by + 3), st[2]); p.put(foot & (p.y == by + 3), st[0])
    if name == "garden":
        for k in range(26):
            t = k / 25; x = cx - 17 + 24 * t * t if t < .55 else cx - 9 + (t - .55) * 40; y = by - 3 - t * 62 if t < .55 else by - 41 - 3 * np.sin((t - .55) * 6); x += r.integers(-1, 3)
            for a, b, c in ((0, 0, "64ae4f"), (1, 0, "43904a"), (0, 1, "2d7349"), (1, -1, "8cc75a")): p.px(x + a, y + b, c)
        for x, y in ((cx - 15, by - 20), (cx - 11, by - 36), (cx + 4, by - 44)): p.flower(x, y, "ffb3c7")
    elif name == "frost":
        a = arch(18, 46); m = a & ~np.roll(a, 5, 0) & (p.y < by - 26); p.put(m, "ffffff"); p.put(m & ~np.roll(m, -1, 0), "b4cce8")
        for x in (-12, -6, 3, 10): [p.px(cx + x, by - (34 if abs(x) > 8 else 38) + j, "e6f6ff") for j in range(4)]
    elif name == "marsh":
        for x, y, R in ((cx - 16, by + 2, 6), (cx + 17, by + 2, 4.5)): shroom(p, x, y, R, GLOWCAP, r, "ffffff", COLD)
    elif name == "cave": crystal(p, cx - 16, by + 3, 13, VIOLET, r, 3); crystal(p, cx + 17, by + 3, 9, TEAL, r, 3)
    else:
        for x, y, R in ((-17, 1, 6), (16, 2, 6), (-11, 3, 4), (10, 3, 4)): p.puff(cx + x, by + y, R, ramp("a3bdec", "c6d8f6", "e2ebfb", "ffffff"), None, .8)
    return p.image()


# ---- The round windows on the shift buttons ----

RIM = dict(sky=("fff6e0", "e8bd80"), frost=("ffffff", "9fbfe0"), garden=("fff3cf", "c9a05a"), marsh=("f6e4ff", "9a78c8"), cave=("ffe2c4", "b0705a"))
def window(name, R):
    """Each is 2R + 4 wide."""
    P = Image.open(ART / f"title/{name}.png").convert("RGBA"); big = Image.new("RGBA", (512, 346))
    for fr, tall, under in ((0, 330, 12), (330, 130, 6), (460, 110, 8), (570, 90, 12), (660, 230, 214)): big.alpha_composite(P.crop((0, fr, 512, fr + min(tall, 346))), (0, max(0, 318 + under - tall)))
    S = R * 2 + 4; mid = dict(sky=265, frost=235, garden=258, marsh=239, cave=250)[name]; pic = np.asarray(big.crop((mid - S // 2, 330 - S, mid - S // 2 + S, 330)).convert("RGB")).astype(float)
    p = Pic(S, S); q = np.hypot(p.x + .5 - S / 2, p.y + .5 - S / 2); hi, lo = RIM[name]
    p.put(q < R + 1, INK); p.put(q < R, hi); p.put((q < R) & (p.x + p.y > S + 4), lo); p.put(q < R - 3, INK); m = q < R - 4; p.put(m, pic)
    s = m & (np.hypot(p.x + .5 - S / 2, p.y + .5 - S / 2 - 2) > R - 5) & (p.y < S / 2); p.c[s] *= .6
    g = (q < R - 7) & (abs(p.x + p.y - S * .62) < 3) & (p.y < S * .5); p.c[g] = p.c[g] * .75 + 64
    return p.image()


# ---- Alena ----

N = 44
HAIR = ramp("5a4f9a", "8079c4", "a9a5e2", "cbc9f5", "ebe9ff"); RED, RED1, RED2 = "d8304a", "f2656f", "a01f3e"      # the red of the rift
# PROTOTYPE: darker, and without bows, frills and pink cheeks. "hood": a cloak with its hood up. "mask" and "maskup": the same with a mask of white china,
# on her face or at the side of her head. "doll": a puppet that got away, with thorns in dark red hair and strings that lead nowhere.
# "dollhood": the hood in her colours. "lost": a swordswoman who does not know that she is a ghost
# Mixes of the cloak, the puppet and the swordswoman, all with the hood up: "veil" has hair over one eye, strings and mist; "knight" also wears the
# cloak open over worn armour, with a sword; "ember" is the same in the colours of the puppet
MIXES = ("veil", "knight", "ember")
LOOKS = ("", "hood", *MIXES)
COAL, COAL1, COAL2 = "2b2438", "4d4362", "17111f"; WINE, WINE1, WINE2 = "8c1f38", "b8354c", "56122a"; STEEL, STEEL1 = "c9ccdc", "7f7f98"
HAIRS = dict(hood=ramp("3a3354", "59507a", "7c739f", "a099c0", "c9c4e0"), doll=ramp("35121f", "571f33", "7c3146", "a04f62", "cb8791"), lost=ramp("363d60", "525b84", "717ba6", "97a2c5", "c6cfe4"), ghost=ramp("2f3553", "495273", "69739a", "929cbf", "c6cfe4"), ember=ramp("35121f", "571f33", "7c3146", "a04f62", "cb8791"))
EYES = dict(hood=("1d6f78", "7af0dc"), doll=("7a1020", "ff4d45"), lost=("20243a", "56607c"), ghost=("1d6f78", "7af0dc"), ember=("7a1020", "ff4d45"))
PLUM, PLUM1, PLUM2, COPPER, COPPER1, CLOTH, CLOTH1 = "3c2833", "5e424d", "23151d", "c98a58", "8a5638", "ddd3bd", "9d907c"
def alena(view="d", step=0, sway=0, blink=False, look=""):
    if look: return dark_alena(view, step, sway, blink, look)
    p = Pic(N, N); i, j = p.x, p.y; put = p.put; s = sway
    def poly(*pts):
        im = Image.new("L", (N * 8, N * 8)); ImageDraw.Draw(im).polygon([(x * 8, y * 8) for x, y in pts], fill=255); return np.asarray(im.resize((N, N), Image.BOX)) > 127
    oval = p.oval; side = view == "r"
    def leg(x, up=0, fwd=0):
        x += fwd; put((i >= x) & (i < x + 4) & (j >= 35) & (j < 39 - up), "f2cdbd"); put((i >= x) & (i < x + 4 + side) & (j >= 38 - up) & (j < 43 - up), "4a2f45"); put((i == x) & (j >= 38 - up) & (j < 42 - up), "7a5068"); put((i >= x) & (i < x + 4 + side) & (j == 42 - up), "2e1c30")
    def legs():
        if side: leg(20, 2 * (step == 1), -4 * (step == 1) + 3 * (step == 2)); leg(20, 2 * (step == 2), 3 * (step == 1) - 4 * (step == 2))
        else: leg(17, 3 * (step == 1)); leg(23, 3 * (step == 2))
    def dress(l, m, d, *pts):
        q = poly(*pts); put(q, m); put(q & (i < 20 + side * 3), l); put(q & (i > 26 - side), d); put(q & (j == 37), "e6d3ff"); put(q & (j == 36) & (i % 2 == 0), "9a78d2")
    def gleam(m, cx=22): 
        L = (-(i - cx) * .5 - (j - 9) * .75) / 9; put(m, HAIR[2]); put(m & (L > .02), HAIR[3]); put(m & (L < -.75), HAIR[1]); put(m & (i > cx + 8), HAIR[1])
        put(m & (np.abs(np.hypot((i - cx) * .9, j - 17) - 10.4) < 1.1) & (j < 11) & (i < cx + 6), HAIR[4])
    def bow(x, y):
        for sg in (-1, 1): put(poly((x, y), (x + sg * 4.6, y - 3), (x + sg * 4.6, y + 3)), RED if sg < 0 else RED2)
        put(oval(x, y, 1.4, 1.4), RED1)
    if view == "u":       # from behind: mostly hair
        legs(); dress("7c57b8", "5f3f96", "472d78", (17, 25), (27, 25), (29, 30), (31.5, 38), (12.5, 38), (15, 30))
        for sg in (-1, 1): put(oval(22 + sg * 9, 33, 1.7, 1.6), "f7dccd")
        hair = oval(22, 14.8, 12.6, 12.4) | poly((9.4, 14), (34.6, 14), (35.4, 24), (36 + s, 31), (33.5 + s, 35), (31 + s, 32.5), (29 + s, 36.5), (25.5 + s, 33.5), (22 + s, 37), (18.5 + s, 33.5), (15 + s, 36.5), (13 + s, 32.5), (10.5 + s, 35), (8 + s, 31), (8.6, 24))
        gleam(hair); put(hair & (j > 21 - (i - 22) * .5) & (i < 27), HAIR[2]); put(hair & (j + i * .4 > 40), HAIR[1])
        for x, a, b in ((14, 15, 33), (18, 12, 31), (22, 17, 34), (26, 13, 32), (30, 16, 34)): put(hair & (i == x + (j > 27) * s) & (j > a) & (j < b), HAIR[1] if x < 27 else HAIR[0])
        put(hair & (i > 32), HAIR[0]); bow(14, 7)
    elif side:
        back = oval(21, 15.2, 12, 12.4) | poly((9, 14), (22, 14), (22, 30), (18 + s, 37), (15.5 + s, 33.5), (12.5 + s, 37.5), (10.5 + s, 33), (7.5 + s, 35), (6.6 + s, 29), (8, 22))
        put(back, HAIR[1]); put(back & (i < 14) & (j > 13), HAIR[2]); put(back & (j > 27) & ((i + j // 3) % 5 == 0), HAIR[0])
        legs(); dress("7c57b8", "5f3f96", "472d78", (18, 25), (26, 25), (28, 31), (30, 38), (15, 38), (17, 30))
        sw = {0: 0, 1: 3, 2: -3}[step]; put(poly((20, 26), (24.4, 26), (25 + sw, 32.5), (21 + sw, 33)), "8a63c6"); put((i >= 22 + sw) & (i < 25 + sw) & (j >= 32) & (j < 35), "f7dccd")
        f = oval(25.4, 18.4, 7.4, 7.4); put(f, "fde6d8"); put(f & (j > 23), "f2cdbd"); put(f & (j < 17), "efc7bd")
        put(poly((17, 25), (29, 25), (29.6, 28), (26, 29.6), (18, 29.6), (16, 28)), RED); put((j == 25) & (i >= 18) & (i < 28), RED1); t = poly((17, 27), (20.4, 28), (14 - s + step % 2, 34), (10.4 - s, 32)); put(t, RED); put(t & (j > 31), RED2)
        x = 28
        if blink: put((i >= x) & (i < x + 3) & (j == 20), "5a3f6a")
        else: put((i >= x) & (i < x + 3) & (j >= 17) & (j < 22), "17616e"); put((i >= x) & (i < x + 3) & (j == 17), "2a1f45"); put((i >= x) & (i < x + 3) & (j >= 20) & (j < 22), "3fd0c0"); put((i == x) & (j >= 18) & (j < 20), "ffffff")
        put((i >= 27) & (i < 29) & (j == 22), "f7a8a8"); put((i == 30) & (j == 23), "b8586a")
        top = (oval(21.6, 14.4, 12, 11.9) & ((j < 13) | (i < 22) & (j < 23))) | poly((20, 12), (33.4, 12), (32.6, 17.6), (30.6, 15.2), (28.4, 17.8), (26.6, 15.4), (24, 21), (22.6, 27), (19.6, 28), (18.6, 20))
        gleam(top, 21); put(top & (i > 31), HAIR[1]); put(top & (j > 13) & ~np.roll(top, -1, 0) & (i > 21), HAIR[1]); bow(15, 7)
    else:
        back = oval(22, 15.5, 12.6, 12.6) | poly((9.4, 14), (34.6, 14), (36, 24), (37 + s, 31), (35 + s, 36), (32.5 + s, 33), (31 + s, 38), (28 + s, 34), (16 + s, 34), (13 + s, 38), (11.5 + s, 33), (9 + s, 36), (7 + s, 31), (8, 24))
        put(back, HAIR[1]); put(back & (i < 13 + (j > 24) * s) & (j > 12), HAIR[2]); put(back & (j > 27) & ((i + j // 3) % 5 == 0), HAIR[0]); put(back & (i > 31), HAIR[0])
        legs(); dress("7c57b8", "5f3f96", "472d78", (17, 25), (27, 25), (29, 30), (31.5, 38), (12.5, 38), (15, 30))
        for sg in (-1, 1): put(poly((22 + sg * 4.5, 26), (22 + sg * 7, 27), (22 + sg * 9.3, 32), (22 + sg * 6.6, 33.4)), "7c57b8" if sg < 0 else "472d78"); put(oval(22 + sg * 8.2, 33.6 - (step == (1 if sg > 0 else 2)), 1.7, 1.5), "f7dccd")
        f = oval(22, 18.6, 9.3, 7.6); put(f, "fde6d8"); put(f & (j > 23), "f2cdbd"); put(f & (j < 17), "efc7bd")
        put(poly((15, 25), (29, 25), (30, 28), (26, 29.6), (18, 29.6), (14, 28)), RED); put((j == 25) & (i >= 16) & (i < 28), RED1); put((j == 28) & (i >= 16) & (i < 28), RED2); t = poly((25, 28), (29, 28), (30.5 + s, 34), (26.5 + s, 35)); put(t, RED); put(t & (i > 28), RED2)
        for x in (16, 25):
            if blink: put((i >= x) & (i < x + 3) & (j == 20), "5a3f6a")
            else: put((i >= x) & (i < x + 3) & (j >= 17) & (j < 22), "17616e"); put((i >= x) & (i < x + 3) & (j == 17), "2a1f45"); put((i >= x) & (i < x + 3) & (j >= 20) & (j < 22), "3fd0c0"); put((i == x) & (j >= 18) & (j < 20), "ffffff"); put((i == x + 2) & (j == 21), "a5f5e0")
        for x in (14, 28): put((i >= x) & (i < x + 2) & (j == 22), "f7a8a8")
        put((i >= 21) & (i < 23) & (j == 23), "b8586a")
        top = (oval(22, 14.5, 12.2, 12) & (j < 15)) | poly((9.8, 14), (14.4, 14), (13.4, 20), (12.4, 25), (10.2, 29), (9, 22)) | poly((34.2, 14), (29.6, 14), (30.6, 20), (31.6, 25), (33.8, 29), (35, 22)) \
            | poly((12, 12), (20, 12), (17, 18.4), (15.5, 16), (12.8, 20)) | poly((18, 12), (27, 12), (22.6, 17.8), (20.6, 15.4), (18.4, 17.4)) | poly((24, 12), (32, 12), (31.4, 20), (28.6, 16), (27, 17.8))
        gleam(top); put(top & (j < 14) & (j > 8) & np.isin(i, [17, 24, 28]), HAIR[1]); put(top & (j > 13) & ~np.roll(top, -1, 0) & (i > 13) & (i < 31), HAIR[1]); bow(30, 7)
    return outlined(p)


def dark_alena(view, step, sway, blink, look):
    p = Pic(N, N); i, j = p.x, p.y; put, oval = p.put, p.oval; s = sway; side = view == "r"; kind = look; cloak = kind not in ("doll", "lost"); mixed = kind in MIXES; armed = kind in ("knight", "ember"); look = "ember" if kind == "ember" else "ghost" if mixed else "doll" if kind == "dollhood" else "hood" if cloak else kind; HAIR = HAIRS[look]
    def poly(*pts):
        im = Image.new("L", (N * 8, N * 8)); ImageDraw.Draw(im).polygon([(x * 8, y * 8) for x, y in pts], fill=255); return np.asarray(im.resize((N, N), Image.BOX)) > 127
    def leg(x, up=0, fwd=0):
        x += fwd; w = 4 + side; put((i >= x) & (i < x + 4) & (j >= 33) & (j < 40 - up), COAL2)
        put((i >= x) & (i < x + w) & (j >= 38 - up) & (j < 43 - up), COAL); put((i == x) & (j >= 38 - up) & (j < 42 - up), COAL1); put((i >= x) & (i < x + w) & (j == 42 - up), COAL2)
        put((i >= x) & (i < x + w) & (j == 39 - up), COAL2)
        if look == "lost": m = (i >= x - (x < 22 and not side)) & (i < x + w + (x > 22 and not side)) & (j >= 38 - up) & (j < 43 - up); put(m, "6d5c6c"); put(m & (j == 38 - up), "a59bab"); put(m & (j == 42 - up), "3d3140"); put(m & (j == 40 - up), "55465a")
    def legs():
        if side: leg(20, 2 * (step == 1), -4 * (step == 1) + 3 * (step == 2)); leg(20, 2 * (step == 2), 3 * (step == 1) - 4 * (step == 2))
        else: leg(17, 3 * (step == 1)); leg(23, 3 * (step == 2))
    def body():
        """The coat, the jacket or the cloak. Their hems are torn, and swing a little with her steps."""
        w = {0: 0, 1: 1, 2: -1}[step] + s; c = 23 if side else 22
        if armed and view != "u": m = poly((14, 33.4), (15.4, 35.8), (4.6, 40.8), (4, 39.2)); put(m, "4b4263"); put(m & ~np.roll(m, 1, 0), "8d80ad"); put(m & (i < 7), STEEL)       # the end of her sword
        if kind == "doll":        # copper edges, and pale torn cloth below them
            q = poly((c - 5, 25), (c + 4, 25), (c + 6, 31), (c + 8 - side * 2 + w * .5, 37), (c - 8.6 + side + w * .5, 37), (c - 7 + side, 31))
            u = poly((c - 7.6 + side, 34), (c + 7 - side * 2, 34), (c + 9.4 - side * 2 + w * .7, 41), (c - 10 + side + w * .7, 41)) & ~((j == 40) & ((i + step) % 4 < 2)) & ~((j == 39) & ((i + step) % 4 == 0)); put(u, CLOTH); put(u & ((i + j // 2) % 5 == 0), CLOTH1); put(u & (i > c + 4), CLOTH1)
            for x, y in ((c - 5, 38), (c + 3, 39), (c + 5, 37)): p.px(x + w, y, PLUM2)
        elif kind == "lost": q = poly((c - 5, 25), (c + 4.4, 25), (c + 6.4, 31), (c + 9 - side * 2 + w * .4, 38), (c - 9.4 + side + w * .4, 38), (c - 7 + side, 31))
        else:
            q = poly((c - 6, 24), (c + 6, 24), (c + 9.5 - side * 2, 32), (c + 11.5 - side * 2.5 + w * .6, 41), (c - 12 + side * 2 + w * .6, 41), (c - 9.6 + side * 2, 32)); q &= ~((j >= 40) & ((i + step) % 5 < 2)) & ~((j == 39) & ((i + step) % 5 == 0))
        A, A1, A2 = (PLUM, PLUM1, PLUM2) if look == "doll" else ("6a6074", "877d90", "4a4256") if look == "lost" else (COAL, COAL1, COAL2)
        put(q, A); put(q & (i < c - 3) & (j > 27), A1); put(q & (i > c + 4), A2)
        if kind == "doll":
            zig = 35 + np.abs((i - c) % 4 - 2) // 1; put(q & (j == zig), COPPER); put(q & (j > zig), CLOTH); put(q & (j == zig) & (i > c + 4), COPPER1); put(q & (j == 31), PLUM2)
            if view == "d": put(q & (i == c) & (j > 28) & (j < 35), COPPER); put(q & (j == 31) & (abs(i - c) < 2), COPPER1); p.px(c, 31, "e0383c")
        elif kind == "lost":
            put(q & (j == 37), "9d94a6"); put(q & (j == 36), A2)
            if view != "u":
                m = q & (abs(i - c + .5 - side * 2) < 4 - side) & (j > 26) & (j < 31); put(m, "9aa4bd"); put(m & (j == 27), "cfd6e6"); put(m & (j == 30), "6d7691"); put(m & (i == c + side * 2), "7d87a3")
                m = q & (abs(i - c + .5 - side * 3) < 3 - side) & (j > 32) & (j < 37); put(m, "57343c"); put(m & (abs(i - c + .5 - side * 3) < 2) & (j < 36), "a9a2ad")
            slant = np.floor(32.2 + (i - c) * (.18 if view != "u" else -.18)); put(q & (j == slant), "7a5541"); put(q & (j == slant + 1), "4e3429"); put(q & (j == slant) & (i == c + 4), STEEL)
            if view == "u":      # her sword, in its sheath
                m = poly((12, 37), (14, 39), (32, 24), (30, 22)); put(m, "3a3348"); put(m & ~np.roll(m, 1, 0), "6f6684")
        else:
            if view == "d" and not armed: put(q & (i == c) & (j > 28), A2); put(q & (i == c + 1) & (j > 32), WINE2); put(q & (i == c + 2) & (j > 36), WINE)
            put(q & ~np.roll(q, 1, 1) & (j > 27) & (j < 38) & (i < c), "7d709c" if look != "doll" else "8d6a72")
            for x in (c - 6, c + 6): put(q & (i == x + (j > 35) * w) & (j > 31), A2)
            if mixed: m = q & (j > 37 + (i + step) % 3); put(m, "8f8aa6"); put(m & (i > c + 3), "655f7c")       # pale torn cloth, much less of it than the puppet has
            if armed and view != "u":
                a = c + 5 if side else c - .5; wide = np.clip((j - 25) * .42, 0, 5.4) - side * .6; m = q & (abs(i - a) < wide) & (j > 26); put(m, "5a5268"); put(m & (i > a + 1.5), "463f55")
                put(m & (j < 33), "9aa4bd"); put(m & (j < 33) & (i > a + 1), "76809c"); put(m & (j == 28), "cfd6e6"); put(m & (j == 32), "565e78")
                put(m & (j == 33), "7a5541"); put(m & (j == 34), "4e3429"); p.px(a + .5, 33, STEEL); put(m & (j == 37), "9d94a6")
                e = q & ~m & nd.binary_dilation(m) & (j > 27); put(e, A2); put(e & (i < a), COPPER1 if kind == "ember" else "7d709c")
            if armed and view == "u":        # her sword hangs across her back
                m = poly((9, 37.6), (10.4, 40), (31, 30.2), (29.8, 27.8)); put(m, "4b4263"); put(m & ~np.roll(m, 1, 0), "8d80ad"); put(m & (i < 13), STEEL1); m = poly((29, 26), (30.6, 25.4), (33.4, 31.6), (31.8, 32.4)); put(m, STEEL); m = poly((32, 27.8), (36.6, 25.4), (37.6, 27.4), (33, 29.8)); put(m, "7a5541"); p.px(37, 26, "e0383c")
            if kind == "dollhood":
                zig = 36 + np.abs((i - c) % 4 - 2); m = q & (j > zig); put(m, CLOTH); put(m & ((i > c + 5) | ((i + j // 2) % 5 == 0)), CLOTH1); put(q & (j == zig), COPPER); put(q & (j == zig) & (i > c + 5), COPPER1)
    def arms():
        if cloak: return
        l, d, hand = (PLUM1, PLUM2, CLOTH) if kind == "doll" else ("9a909f", "6a6074", "dcc3c2")
        if side:
            sw = {0: 0, 1: 3, 2: -3}[step]; put(poly((20, 26), (24.6, 26), (25.2 + sw, 33), (21 + sw, 33.4)), l); put((i >= 21 + sw) & (i < 25 + sw) & (j >= 33) & (j < 35), hand)
            if kind == "doll": put((i >= 20 + sw) & (i < 26 + sw) & (j == 32), COPPER); put((i >= 20 + sw) & (i < 26 + sw) & (j >= 33) & (j < 36 - (i % 2)), CLOTH)
            else: put(oval(22.4, 27.6, 2.9, 2.4), "b7adb8")
        else:
            for sg in (-1, 1):
                up = step == (1 if sg > 0 else 2); put(poly((22 + sg * 4.5, 26), (22 + sg * 7, 27), (22 + sg * 9.3, 32), (22 + sg * 6.6, 33.4)), l if sg < 0 else d); put(oval(22 + sg * 8.2, 33.6 - up, 1.7, 1.5), hand)
                if kind == "doll": m = poly((22 + sg * 6.2, 31.4 - up), (22 + sg * 9.6, 30.6 - up), (22 + sg * 11.6, 36 - up), (22 + sg * 7, 36.4 - up)) & ~((j == 35 - up) & (i % 2 == 0)); put(m, CLOTH if sg < 0 else CLOTH1); put(m & (j <= 31 - up), COPPER)
                else: put(oval(22 + sg * 7, 27.8, 2.7, 2.3), "b7adb8" if sg < 0 else "877d90")
    def neck():
        """The clasp of the cloak, or the collar."""
        x = 28 if side else 22
        if kind == "doll": put((j == 25) & (i >= 18 + side * 3) & (i < 26 + side * 4), COPPER); put((j == 26) & (i >= 17 + side * 4) & (i < 27 + side * 3), PLUM2)
        elif kind == "lost": put((j == 25) & (i >= 18 + side * 3) & (i < 26 + side * 4), "4a4256"); put((j == 26) & (i >= 18 + side * 3) & (i < 26 + side * 3), "b7adb8")
        elif kind in ("dollhood", "ember"):     # a cross with a red stone
            x -= side; put(((i == x) & (j >= 26) & (j < 33)) | ((j == 28) & (i >= x - 3) & (i < x + 4)), COPPER); put((i == x) & (j == 32), COPPER1); put((abs(i - x) < 2) & (j == 28), "e0383c"); p.px(x, 28, "ff8a7a"); p.px(x, 29, "e0383c"); p.px(x, 27, "e0383c")
        else: put(oval(x - side, 28.4, 2.2, 2.1), STEEL1); put(oval(x - side, 28.4, 1.3, 1.3), "d8304a"); p.px(x - 1 - side, 27, "f2656f")
    def eye(x):
        d, l = EYES[look]
        if blink: put((i >= x) & (i < x + 3) & (j == 21), "3a2a48"); return
        put((i >= x) & (i < x + 3) & (j >= 18) & (j < 22), d); put((i >= x) & (i < x + 3) & (j == 18), "1a1228")       # heavy lids, no sparkle
        put((i >= x) & (i < x + 3) & (j >= 20) & (j < 22), l)
        if look != "lost": p.px(x, 19, "e9e4f2")
        else: put((i >= x) & (i < x + 3) & (j == 22), "b39aa6")       # empty, and tired
    def gleam(m, cx=22):
        L = (-(i - cx) * .5 - (j - 9) * .75) / 9; put(m, HAIR[2]); put(m & (L > .1), HAIR[3]); put(m & (L < -.6), HAIR[1]); put(m & (i > cx + 8), HAIR[1])
        put(m & (np.abs(np.hypot((i - cx) * .9, j - 17) - 10.4) < .8) & (j < 10) & (i < cx + 3), HAIR[4])
    def strands(m, *xs):
        for x, a, b in xs: put(m & (i == x + (j > 27) * s) & (j > a) & (j < b), HAIR[1] if x < 27 else HAIR[0])
    def hood(*face):
        """The hood, and what is seen in it. It ends in a point that falls back."""
        c = 21 if side else 22; m = oval(c, 15, 13.6, 13.4) | poly((c - 13.4, 14), (c + 13.4, 14), (c + 11, 26), (c - 11, 26)) | (poly((14, 3), (22, 1.4), (12, 12), (5.4, 9 + s)) if side else np.zeros_like(p.a, bool))
        hole = face[0] if face else np.zeros_like(m); m &= ~hole
        A, A1, A2 = (PLUM, PLUM1, PLUM2) if look == "doll" else (COAL, COAL1, COAL2); put(m, A); L = -(i - c) * .5 - (j - 12) * .8; put(m & (L > 5.5), A1); put(m & (L < -6), A2)
        put(m & ~(np.roll(m, 1, 0) & np.roll(m, 1, 1)) & (L > 0) & (j < 24), "7d709c" if look != "doll" else "8d6a72")       # light on its edge, or she is lost among dark walls
        if face: rim = m & nd.binary_dilation(hole); put(rim, A2); put(rim & (j < 14), WINE2)
        if face and look in ("doll", "ember"): put(rim, COPPER1); put(rim & (i < c + 4), COPPER)
        if not face: put(m & (i == c) & (j > 4), A2); put(m & (abs(i - c) == 6) & (j > 18), A2)
    CHINA, CHINA1, PAINT = "f4eff2", "c3b9d0", "c22a40"
    def mask():
        """A smooth face of white china, without ears, with red strokes. Her eyes shine behind it."""
        if side:
            m = poly((23, 14), (24.6, 11), (28, 9.8), (32, 10.8), (33.6, 16.6), (35.4, 21.4), (33.6, 24), (28, 26), (23.6, 23.4)); put(m, CHINA); put(m & (i < 24.6), CHINA1); put(m & (j > 23), CHINA1)
            put((i >= 28) & (i < 31) & (j >= 18) & (j < 20), "1a1228")
            if not blink: put((i >= 29) & (i < 31) & (j == 19), EYES["hood"][1])
            for x, y in ((28, 17), (27, 18), (25, 21), (26, 21), (27, 22), (25, 23), (26, 23), (31, 12), (31, 13), (31, 14)): p.px(x, y, PAINT)
            p.px(34, 21, "1a1228"); put((j == 23) & (i > 30) & (i < 34), "8a7f9c")
        else:
            m = oval(22, 17.2, 9, 7.6) | poly((13.2, 17), (30.8, 17), (27.4, 23.6), (22, 26.6), (16.6, 23.6)); put(m, CHINA); put(m & (i > 27), CHINA1); put(m & (j > 23), CHINA1)
            for x in (16, 25):
                out = x if x < 22 else x + 2; put((i >= x) & (i < x + 3) & (j >= 18) & (j < 20), "1a1228"); p.px(out, 17, "1a1228")
                if not blink: put((i >= x) & (i < x + 3) & (i != out) & (j == 19), EYES["hood"][1])
                a = -1 if x < 22 else 1; [p.px(out + a * dx, y, PAINT) for dx, y in ((0, 16), (1, 17), (1, 21), (0, 21), (-1, 22), (0, 23))]
            put((i >= 21) & (i < 23) & (j >= 11) & (j < 15), PAINT); put((i >= 21) & (i < 23) & (j == 22), "1a1228"); put((j == 24) & (i > 19) & (i < 24), "8a7f9c")
    def mask_up():
        """The same mask, pushed to the side of her head."""
        x, y = (15, 11) if side else (32, 11); m = oval(x, y, 5.6, 5) | poly((x - 4.8, y + 1), (x + 4.8, y + 1), (x + .6, y + 7))
        near = nd.binary_dilation(m) & ~m; put(near & (p.a > 0), COAL2); put(m, CHINA); put(m & (i > x + 2), CHINA1)
        for sg in (-1, 1): [p.px(x + (2 if sg > 0 else -3) + d, y + 1, "1a1228") for d in (0, sg)]; p.px(x + (3 if sg > 0 else -4), y + 3, PAINT); p.px(x + (2 if sg > 0 else -3), y + 4, PAINT)
        put((i == x) & (j >= y - 3) & (j < y), PAINT); p.px(x, y + 4, "1a1228")
    def extra():
        if kind == "mask": mask()
        elif kind == "maskup": mask_up()
        elif (mixed or look == "doll") and view == "d": m = poly((13.4, 11), (20.6, 11), (20, 18), (18.4, 24.6), (16.4, 22), (14.6, 24.4), (13, 18)); put(m, HAIR[2]); put(m & (i > 18), HAIR[1]); put(m & (i == 15) & (j < 20), HAIR[3])       # hides one eye
    def thorns(x, y, spikes=((-160, 8), (-118, 9.6), (-76, 9), (-34, 8.4))):
        """Like leaves of black iron, with copper edges."""
        w1, w2 = (1.2, 1.5) if mixed else (1.8, 2.3)
        for a, long in spikes:
            a = np.radians(a + s * 3); dx, dy = np.cos(a), np.sin(a); m = poly((x - dy * w1, y + dx * w1), (x + dx * long * .5 - dy * w2, y + dy * long * .5 + dx * w2), (x + dx * long, max(y + dy * long, 1)), (x + dx * long * .5 + dy * w2, y + dy * long * .5 - dx * w2), (x + dy * w1, y - dx * w1)); put(m, "3a3150" if mixed else PLUM2); put(m & ~np.roll(m, 1, 0), "8d80ad" if look == "ghost" else COPPER1)
            tip = m & (np.hypot(i - x, j - y) > long * .8); put(tip, STEEL if look == "ghost" else COPPER)
        edge = STEEL1 if look == "ghost" else COPPER; put(oval(x + .5, y + .5, 2.4, 2.4), edge); put(oval(x + .5, y + .5, 1.5, 1.5), "d8304a"); p.px(x, y - 1, "f2656f")
    CROWN = ((-157, 19), (-133, 18.4), (-47, 18.4), (-23, 19))         # at the back of her head, in the middle: from the front, only the points show
    def around(im):
        """What is thin or see-through comes after the outline: her strings, or wisps of mist."""
        c = np.asarray(im).copy(); free = c[..., 3] == 0
        def dot(x, y, col, alpha, over=False):
            x, y = int(round(x)), int(round(y))
            if over and 0 <= x < N and 0 <= y < N and not free[y, x]: c[y, x, :3] = c[y, x, :3] * (1 - alpha * .8) + np.array(hx(col)) * alpha * .8
            elif 0 <= x < N and 0 <= y < N and free[y, x]: c[y, x] = (*hx(col), int(alpha * 255))
        if mixed or look == "doll":
            for x0, x1, y0 in (((23, 14, 33), (10, 7, 30)) if side else ((13, 5, 33), (31, 39, 33))):
                for y in range(0, y0): dot(x1 + (x0 - x1) * y / y0 + s * .5, y, "d3dcee" if mixed else "e8b8a0", .35 + .5 * y / y0, over=view != "u")
        if mixed:
            k = 1 if s or step == 1 else 0
            for x, line in ((1, ((2, 0), (1, 1), (0, 2), (0, 3), (1, 4), (2, 5), (2, 6), (1, 7))), (39, ((1, 0), (2, 1), (3, 2), (3, 3), (2, 4), (1, 5), (1, 6), (2, 7)))):
                for n, (dx, dy) in enumerate(line): dot(x + dx, dy + (26 if x < 9 else 22) - k * 2, "e4ebf4", .3 + .5 * np.sin((n + .5) / 8 * np.pi))
        elif kind == "lost":
            turn = 1 if s or step == 1 else 0
            for x, y, r_, a0, a1 in ((4, 12, 3, 120, 380), (40, 20, 3, -60, 200), (5, 30, 2.6, 60, 300), (39, 36, 2.6, 200, 440), (37, 5, 2.4, 150, 390)):
                for a in range(a0, a1, 14): q = (a - a0) / (a1 - a0); dot(x + np.cos(np.radians(a)) * r_ * (1 - q * .5) + turn, y - turn * 1.5 + np.sin(np.radians(a)) * r_ + q * 3, "e4ebf4", .35 + .5 * np.sin(q * np.pi))
        return Image.fromarray(c)
    skin, dim = "f3ddd6", "cfaeb2"
    if view == "u":
        legs(); body(); arms()
        if cloak:
            hood()
            if mixed: thorns(21, 13, (*CROWN, (150, 9), (90, 8), (30, 9)))
        else:
            hair = oval(22, 14.8, 12.4, 12.4) | poly((9.6, 14), (34.4, 14), (35, 24), (35.4 + s, 30), (33.6 + s, 36), (31.4 + s, 31), (29 + s, 34), (26.5 + s, 30.5), (23 + s, 35.6), (20 + s, 31), (16.6 + s, 35), (14 + s, 31), (11 + s, 36), (8.6 + s, 30), (9, 24))
            gleam(hair); put(hair & (j > 21 - (i - 22) * .5) & (i < 27), HAIR[2]); put(hair & (j + i * .4 > 38), HAIR[1]); strands(hair, (14, 15, 33), (18, 12, 31), (22, 17, 34), (26, 13, 32), (30, 16, 34)); put(hair & (i > 32), HAIR[0])
    elif side:
        if not cloak:
            back = oval(21, 15.2, 12, 12.4) | poly((9, 14), (22, 14), (22, 29), (18 + s, 36), (15.5 + s, 31.5), (12 + s, 37), (10.5 + s, 31), (7 + s, 33.6), (7 + s, 28), (8, 22)); put(back, HAIR[1]); put(back & (i < 14) & (j > 13), HAIR[2]); put(back & (j > 27) & ((i + j // 3) % 5 == 0), HAIR[0])
        legs(); body(); arms(); f = oval(25.4, 18.4, 7.4, 7.2); put(f, skin); put(f & (j > 23), dim); put(f & (j < 18), dim); neck(); eye(28); p.px(30, 23, "6e3a4c")
        top = (oval(21.6, 14.4, 12, 11.9) & ((j < 13) | (i < 22) & (j < 23))) | poly((20, 12), (33.4, 12), (32.8, 19), (31, 16), (29, 18.6), (26.6, 15.4), (24.4, 22), (22.6, 28), (19.6, 29), (18.6, 20))
        if cloak:
            top &= (i > 19) & (j > 7); gleam(top, 21); put(top & (j < 14), HAIR[1]); hood(poly((21, 9), (34, 8), (36, 16), (35, 25.6), (22, 25.6), (19.6, 17))); neck(); extra()
            if mixed: thorns(9, 13, ((164, 7.6), (-150, 8.6), (-112, 12.6)))
        else:
            gleam(top, 21); put(top & (i > 31), HAIR[1]); put(top & (j > 13) & ~np.roll(top, -1, 0) & (i > 21), HAIR[1])
    else:
        if mixed: thorns(21.5, 13, CROWN)
        if not cloak:
            back = oval(22, 15.5, 12.4, 12.4) | poly((9.6, 14), (34.4, 14), (35.4, 24), (36 + s, 30), (34.6 + s, 36), (32 + s, 32), (30.6 + s, 37), (28 + s, 33), (16 + s, 33), (13.4 + s, 37), (12 + s, 32), (9.4 + s, 36), (8 + s, 30), (8.6, 24)); put(back, HAIR[1]); put(back & (i < 13 + (j > 24) * s) & (j > 12), HAIR[2]); put(back & (j > 27) & ((i + j // 3) % 5 == 0), HAIR[0]); put(back & (i > 31), HAIR[0])
        legs(); body(); arms(); f = oval(22, 18.6, 9.3, 7.4); put(f, skin); put(f & (j > 23), dim); put(f & (j < 18), dim); neck(); eye(16); eye(25); put((i >= 21) & (i < 23) & (j == 24), "6e3a4c")
        # a fringe in uneven points, which comes down over one eye's corner
        top = (oval(22, 14.5, 12.2, 12) & (j < 15)) | poly((9.8, 14), (14.6, 14), (14, 20), (13, 26), (10.6, 31), (9, 23)) | poly((34.2, 14), (29.4, 14), (30.2, 20), (31.2, 26), (33.4, 31), (35, 23)) | poly((12, 12), (19, 12), (15.6, 20), (14.4, 17), (12.6, 21)) | poly((16, 12), (25, 12), (20.4, 20), (19, 16.4), (17, 18)) | poly((23, 12), (32, 12), (31.6, 21), (29, 17.6), (27.4, 19), (25, 16), (23.6, 17.6))
        if cloak:
            top &= (i > 11) & (i < 33) & (j > 7); gleam(top); put(top & (j < 13), HAIR[1]); hood(oval(22, 18, 10.4, 10.6) & (j < 26)); neck(); extra()
        else:
            gleam(top); put(top & (j < 14) & (j > 8) & np.isin(i, [17, 24, 28]), HAIR[1]); put(top & (j > 13) & ~np.roll(top, -1, 0) & (i > 13) & (i < 31), HAIR[1]); extra()
    if kind == "doll": thorns(*((30, 9) if view == "d" else (14, 9)))
    return around(outlined(p))


def outlined(p):
    a = p.a > 0; o = np.zeros_like(a); oc = np.zeros((N, N, 3))       # an outline in a dark shade of what it surrounds
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)): m = np.roll(a, (dy, dx), (0, 1)); n = m & ~a & ~o; oc[n] = np.roll(p.c, (dy, dx), (0, 1))[n]; o |= n
    p.c = np.where(o[..., None], oc * .30 + np.array([26, 16, 44]) * .75, p.c); p.a = (a | o) * 1.
    return p.image()


def noise_map():
    """Red: the uneven edge of the paths. Green: small spots. Blue: large ones."""
    p = Pic(256, 256, True); a = p.noise(11, 9) * .62 + p.noise(12, 4) * .38
    return Image.fromarray((np.dstack([a, p.noise(13, 6), p.noise(14, 64)]) * 255).astype("uint8"))


def lamp():
    """A pool of light that gets weaker in steps, white and see-through."""
    p = Pic(144, 116); q = np.clip(1 - np.hypot((p.x + .5 - 72) / 72, (p.y + .5 - 58) / 58), 0, 1) ** 1.2
    p.c[:] = 255; p.a = np.floor(np.clip(q * 7 + p.bay * .9, 0, 7)) / 7
    return p.image()


def girl():
    for look in LOOKS:
        h = Image.new("RGBA", (N * 3, N * 5))
        for x, v in enumerate("dur"):
            for y, k in enumerate((dict(), dict(step=1), dict(step=2, sway=1), dict(sway=1), dict(blink=True))): h.paste(alena(v, look=look, **k), (x * N, y * N))
        h.save(ART / (f"try_{look}.png" if look else "alena.png"))


def main(names):
    (ART / "worlds").mkdir(exist_ok=True)
    for n in names or WORLDS: WORLDS[n]().save(ART / f"worlds/{n}.png")
    if names: return
    noise_map().save(ART / "noise.png")
    lamp().save(ART / "lamp.png")
    f = Image.new("RGBA", (192, 64 * 3)); [f.paste(fog(i), (0, 64 * i)) for i in range(3)]; f.save(ART / "fog.png")
    d = Image.new("RGBA", (44 * 5, 54)); [d.paste(door(n), (i * 44, 0)) for i, n in enumerate(WORLDS)]; d.save(ART / "doors.png")
    w = Image.new("RGBA", (112 * 5, 202)); [w.paste(window(n, R), (i * 112, y)) for i, n in enumerate(WORLDS) for R, y in ((54, 0), (43, 112))]; w.save(ART / "windows.png")
    girl()

if __name__ == "__main__": girl() if sys.argv[1:] == ["alena"] else main(sys.argv[1:])
