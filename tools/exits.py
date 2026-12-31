"""Draws the exits that are made of light into art/: exit_bifrost.png, exit_dark.png, exit_light.png, portal.png and portal_light.png.

    pip install numpy pillow
    python3 tools/exits.py

The game does not need this file. It overwrites what was painted by hand. What moves over these pictures is in scripts/warp_light.gd.

exit_*.png: 5 worlds across, 44 x 54 each. Row 0: a still picture for icons, the album and the title. Row 1: the stones on the ground.
portal*.png: 48 pictures of 48 x 26, one turn of the rings, which ends where it began.
"""
import math
from pathlib import Path
import numpy as np
from PIL import Image

ART = Path(__file__).resolve().parent.parent / "art"
TAU = 2 * math.pi
W, H = 44, 54
CX, CY = 21.5, 38.5
def hx(s): return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float)


DARK = [hx(c) for c in ('2a2366', '3c30a2', '5e48e2', '8d79ff', 'd2c8ff')]
LIGHT = [hx(c) for c in ('6db7f2', '8ac8f8', 'a9d9fc', 'cbe9ff', 'f2fbff')]; GOLD = [hx(c) for c in ('f4b132', 'ffd77a')]
B4 = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16


def portal(w, h, cx, cy, rx, ry, p, light=False):
    """The rings of the dark portal around (cx, cy), at p (0 to 1) of their turn: mist that is torn into wisps."""
    if light: return pale(w, h, cx, cy, rx, ry, p)
    PAL = DARK
    X, Y = np.meshgrid(np.arange(w), np.arange(h)); dx, dy = (X - cx) / rx, (Y - cy) / ry
    r = np.hypot(dx, dy); th = np.arctan2(dy, dx); b = B4[Y % 4, X % 4] - .47
    n = lambda s, k: (.5 + .27 * np.sin(3 * th - s * p * TAU + k) + .17 * np.sin(5 * th + s * 2 * p * TAU + k * 2.3 + r * 4)
                      + .12 * np.sin(2 * th - s * p * TAU * 2 + k * 1.7 - r * 6))
    bump = lambda c, q: np.exp(-((r - c) / q)**2)
    n1, n2, n3 = n(1, 0.), n(-1, 2.), n(1, 4.)
    wisp = lambda q: np.clip((q - .5) * 1.9 + .5, 0, 1)  # torn into wisps
    v = np.zeros_like(r) + .06 + .10 * (r < .40)
    v = np.maximum(v, bump(.50 + .05 * (n1 - .5), .095) * (.40 + .62 * wisp(n1)))  # the inner mist
    v = np.maximum(v, bump(.88 + .07 * (n2 - .5), .13) * (.46 + .62 * wisp(n2)))  # the outer mist
    v = np.where((r > .35) & (r < .42), .30, v); v = np.where((r > .64) & (r < .72), np.minimum(v, .10), v)
    v = np.where(np.abs(r - .17) < .055, .72, v); v = np.where(r < .10, .02, v)  # the small ring in the middle
    lv = np.clip((v + b * .13) * 5, 0, 4).astype(int); a = np.zeros((h, w, 4))
    for i in range(5): a[lv == i, :3] = PAL[i]
    a[..., 3] = np.where(r <= .98, 255, 0)
    out = (r > .98); f = np.clip(1 - (r - .98) / (.50 + .22 * (n3 - .5)), 0, 1) * (.55 + .75 * n3); q = np.clip(np.floor((f + b * .22) * 5), 0, 4) / 5
    a[out, :3] = np.where((f > .78)[..., None], PAL[3], np.where((f > .36)[..., None], PAL[2], PAL[1]))[out]; a[out, 3] = (q * 255 * .95)[out]
    return a


def pale(w, h, cx, cy, rx, ry, p):
    """The light portal: whole rings, and shades that flow into each other."""
    X, Y = np.meshgrid(np.arange(w), np.arange(h)); dx, dy = (X - cx) / rx, (Y - cy) / ry; r = np.hypot(dx, dy); th = np.arctan2(dy, dx)
    n = lambda s, k: .5 + .3 * np.sin(2 * th - s * p * TAU + k + r * 3) + .2 * np.sin(3 * th + s * p * TAU + k * 2)
    bump = lambda c, q: np.exp(-((r - c) / q)**2)
    # lightest in the middle and on the two rings of mist
    v = (.12 + .55 * np.clip(1 - r / .55, 0, 1) + bump(.46, .13) * (.42 + .22 * n(1, 0.))
         + bump(.84, .16) * (.50 + .22 * n(-1, 2.)))
    t = np.clip(v, 0, 1) * 4; i = np.clip(t.astype(int), 0, 3); L = np.array(LIGHT); q = np.round((t - i) * 3)[..., None] / 3
    a = np.zeros((h, w, 4)); a[..., :3] = L[i] * (1 - q) + L[i + 1] * q; a[..., 3] = np.where(r <= .96, 255, 0)
    m = np.abs(r - .63) < .04; a[m, :3] = .55 * a[m, :3] + .45 * GOLD[1]  # a thin breath of gold inside
    m = np.abs(r - 1.0) < .055; a[m, :3] = GOLD[0] * .55 + GOLD[1] * .45; a[m, 3] = 255  # the golden ring around it
    out = r > 1.055; f = np.clip(1 - (r - 1.055) / (.44 + .10 * (n(1, 4.) - .5)), 0, 1)
    a[out, :3] = GOLD[1] * .45 + LIGHT[4] * .55; a[out, 3] = (np.round(f * 6) / 6 * 205)[out]
    return a


X, Y = np.meshgrid(np.arange(W), np.arange(H))
B = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])[Y % 4, X % 4] / 16.0
def new(): return np.zeros((H, W, 4))


def put(a, m, c, al=255.):
    al = np.broadcast_to(np.asarray(al, float), (H, W)) / 255 * m; ab = a[..., 3] / 255; o = al + ab * (1 - al); q = np.maximum(o, 1e-6)[..., None]
    a[..., :3] = (c * al[..., None] + a[..., :3] * (ab * (1 - al))[..., None]) / q; a[..., 3] = o * 255


def rnd(i, k): return (math.sin(i * 127.1 + k * 311.7) * 43758.5453) % 1
def ell(rx, ry): return np.hypot((X - CX) / rx, (Y - CY) / ry)


def line(rx, ry):
    m = ell(rx, ry) <= 1; p = np.pad(m, 1); return m & ~(p[2:, 1:-1] & p[:-2, 1:-1] & p[1:-1, 2:] & p[1:-1, :-2])


# flat stones in the colours of the path of each world: light, middle, dark, joint
FLAT = [('f6eefb', 'ddd0ea', 'c3b3d8', '9d8cba'), ('eaf4fd', 'cfe0f2', 'aec8e4', '86a6cc'), ('dcb684', 'c69c69', 'aa8052', '86613f'),
        ('8f8a86', '76716f', '5f5a60', '453f4b'), ('c98d6c', 'b17556', '955e47', '703f35')]


def slab(w):
    """Flat old stones around the pool, in the colours of the path of world w."""
    l, m, d, j = map(hx, FLAT[w]); a = new(); r = ell(16.8, 8.4); th = np.arctan2((Y - CY) / 8.4, (X - CX) / 16.8)
    wob = .035 * np.sin(th * 7 + w) + .03 * np.sin(th * 11 + 2 * w)
    body = r < 1 + wob; n = 11; k = ((th / (2 * math.pi)) * n + .3 * w) % n; i = k.astype(int); shade = np.vectorize(lambda q: rnd(q, 3 + w))(i)
    outer = body & (r > .88); inner = body & (r <= .74)
    put(a, body, j, 235)
    for mask, s in ((outer, shade), (inner, np.vectorize(lambda q: rnd(q, 9 + w))(((k * .5)).astype(int)))):
        t = s * .7 + .25 * (Y - CY) / 9 + B * .35
        put(a, mask & (t < .33), l); put(a, mask & (t >= .33) & (t < .72), m); put(a, mask & (t >= .72), d)
    joint = np.abs(k - np.round(k)) * r < .055 + .02 * (r < .8); put(a, outer & joint, j)
    put(a, (ell(17.2, 9.4) < 1.02) & ~body & (Y > CY), j, 110)  # a low edge towards us
    gone = np.vectorize(lambda x, y: rnd(x // 3 + w * 7, y // 2 + 5))(X, Y) < .13
    a[..., 3] = np.where(outer & gone & (r > .95), 0, a[..., 3])  # worn at the rim
    return a


BOW = [hx(c) for c in ('ff5f7e', 'ff9d45', 'ffdc55', '74e08a', '55c4ff', '8f80ff', 'e07cf0')]


def still(kind, w):
    """The exit as it looks when it does not move."""
    a = slab(w); g = np.arctan2((Y - CY) / 6, (X - CX) / 14) / (2 * math.pi) % 1

    def bow(m, v, al):
        for q in range(7): put(a, m & ((np.floor(v * 7).astype(int) % 7) == q), BOW[q], al)
    e = np.hypot((X - CX) / 15, (Y - CY) / 7); th = np.arctan2((Y - CY) / 7, (X - CX) / 15)
    lv = np.clip(((1 - e) * 1.05 + .17 * (.6 * np.sin(th * 3 + e * 7) + .4 * np.sin(th * 2 - e * 5)) + .1 + .05 * ((X + Y).astype(int) % 2)) * 5, 0, 4).astype(int)

    def pool():
        for q in range(5):
            white = (0, 0, .22, .58, .95)[q]
            for k in range(7):
                here = np.floor(((th / TAU + e * .55) % 1) * 7).astype(int) % 7 == k
                put(a, (e <= 1) & (lv == q) & here, BOW[k] * (.84 if q == 0 else 1 - white) + 255 * white, 255)
    if kind in ('dark', 'light'):
        lt = kind == 'light'; a = new(); a[...] = portal(W, H, CX, CY, *((12, 5.7) if lt else (13, 6.2)), .1, lt)
        for y in range(0, 40):
            up = y / 40
            for d, al in ((4, .22), (2.5, .45), (1.2, .9)):
                color = hx('ffffff') if d < 2 else hx('ffcb4a' if lt else '5a3df0')
                put(a, (np.abs(X - CX) <= d) & (Y == int(CY) + 2 - y), color, 255 * al * (1 - up)**1.1)
        for i, (x, y, n) in enumerate(((6, 33, 3), (35, 30, 3), (30, 45, 2), (12, 44, 2), (27, 17, 2))):
            co = hx('fff3cf') if lt else hx('ffffff')
            for d in range(-n, n + 1):
                put(a, (X == x + d) & (Y == y), co, 255 * (1 - abs(d) / (n + 1))); put(a, (X == x) & (Y == y + d), co, 255 * (1 - abs(d) / (n + 1)))
    if kind == 'bifrost':
        put(a, ell(19, 9) < 1, hx('e8dcff'), 110); pool(); bow(line(14, 6), g, 255)
        for x in range(6, 38):
            s = math.sqrt(max(0, 1 - ((x - CX) / 16)**2)); wv = .5 + .25 * math.sin(x * .9) + .25 * math.sin(x * .4 + 1)
            for base, h in ((CY - 6.5 * s, 12 + 22 * wv * wv), (CY + 6.5 * s, 6 + 12 * wv * wv)):
                for j in range(int(h)): put(a, (X == x) & (Y == int(base) - j), BOW[int((x - 6) / 32 * 6.99)], 210 * (1 - j / h) * (.45 + .55 * wv))
    return a


def main():
    for name, light in (('portal', False), ('portal_light', True)):
        im = Image.new('RGBA', (48 * 8, 26 * 6))
        rx, ry = (12.5, 5.9) if light else (14, 6.6)
        for i in range(48):
            one = portal(48, 26, 23.5, 12.5, rx, ry, i / 48, light).round().astype('uint8')
            im.paste(Image.fromarray(one, 'RGBA'), (i % 8 * 48, i // 8 * 26))
        im.save(ART / f'{name}.png')
    for kind in ('dark', 'light', 'bifrost'):
        im = Image.new('RGBA', (W * 5, H * 2))
        for w in range(5):
            for r, a in enumerate((still(kind, w), slab(w))): im.paste(Image.fromarray(np.clip(np.round(a), 0, 255).astype('uint8'), 'RGBA'), (w * W, r * H))
        im.save(ART / f'exit_{kind}.png')


if __name__ == '__main__': main()
