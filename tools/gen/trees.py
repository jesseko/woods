"""Grows the trees. Wood is tubes along branch lines; leaves and blossom are thousands of separate dots.
Run: python3 trees.py OUT_FOLDER
"""
import sys
import numpy as np
from pack import Pack

V = lambda *a: np.array(a, float)
def unit(v): return v / (np.linalg.norm(v) + 1e-9)

class Wood:
    def __init__(self): self.v, self.n, self.f, self.c = [], [], [], []

    def tube(self, pts, rad, sides, shade=(.05, .045, .042), ridge=0., rng=None, flare=0.):
        pts = np.asarray(pts, float); rad = np.asarray(rad, float)
        base = sum(len(a) for a in self.v)
        up = V(0, 0, 1) if abs(unit(pts[-1] - pts[0])[1]) > .8 else V(0, 1, 0)
        ang = np.arange(sides) / sides * 2 * np.pi
        lump = np.ones(sides) if rng is None else 1 + ridge * rng.uniform(-1, 1, sides)
        toes = 1 + flare * np.maximum(0, np.cos(ang * 5 + (0 if rng is None else rng.uniform(0, 6))))
        for i, p in enumerate(pts):
            d = unit(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)])
            a = unit(np.cross(up, d)); b = np.cross(d, a)
            o = np.cos(ang)[:, None] * a + np.sin(ang)[:, None] * b
            low = np.exp(-max(p[1], 0) / .9) if flare else 0
            r = rad[i] * lump * (1 + low * (toes - 1 + flare * .5))
            self.v.append(p + o * r[:, None]); self.n.append(o)
            self.c.append(np.tile(np.append(np.array(shade) * (1 if rng is None else rng.uniform(.8, 1.2)), 1.), (sides, 1)))
        for i in range(len(pts) - 1):
            for k in range(sides):
                a, b = base + i * sides + k, base + i * sides + (k + 1) % sides
                self.f += [(a, b, b + sides), (a, b + sides, a + sides)]

    def sliver(self, a, b, w, shade):
        """a needle or twig: one long thin triangle"""
        d = unit(b - a); s = unit(np.cross(d, V(0, 1, 0)) + 1e-6) * w
        base = sum(len(x) for x in self.v)
        n = unit(np.cross(s, d));  n = n if n[1] > 0 else -n
        self.v.append(np.array([a - s, a + s, b])); self.n.append(np.tile(n, (3, 1)))
        self.c.append(np.tile(np.append(shade, 1.), (3, 1))); self.f.append((base, base + 1, base + 2))

    def put(self, out, name):
        v, n, c = np.concatenate(self.v), np.concatenate(self.n), np.concatenate(self.c)
        out.mesh(name, v, n, np.array(self.f), color=c, uv2=np.zeros((len(v), 2)))

def dots(out, name, p, size, col, shade):
    """each dot is a small square that the shader turns to face the camera. UV2 = size, how deep inside the crown"""
    n = len(p)
    v = np.repeat(p, 4, 0)
    uv = np.tile(np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]], float), (n, 1))
    i = np.arange(n)[:, None] * 4
    f = np.concatenate([i + [0, 1, 2], i + [0, 2, 3]], 0)
    c = np.repeat(np.concatenate([col, np.ones((n, 1))], 1), 4, 0)
    out.mesh(name, v, np.tile(V(0, 1, 0), (n * 4, 1)), f, color=c, uv=uv, uv2=np.repeat(np.stack([size, shade], 1), 4, 0))

def grow(w, rng, p, d, length, r, depth, tips, bend=.35, split=(2, 3), spread=.75, up=.12, keep=.72, sides=6, shade=(.05, .045, .042), minr=.008):
    n = max(3, int(4 + depth))
    pts, rad = [p.copy()], [r]
    r1 = r * (.62 if depth else .25)
    for i in range(n):
        d = unit(d + rng.normal(0, bend / n ** .5, 3) + V(0, up / n, 0))
        p = p + d * length / n
        pts.append(p.copy()); rad.append(r + (r1 - r) * (i + 1) / n)
        if depth <= 1: tips.append((p.copy(), depth))
    w.tube(pts, rad, max(3, sides), shade)
    if depth == 0: return
    k = rng.integers(split[0], split[1] + 1)
    a0 = rng.uniform(0, 2 * np.pi)
    side = unit(np.cross(d, V(.3, .2, .9))); other = np.cross(d, side)
    for j in range(k):
        a = a0 + j * 2 * np.pi / k + rng.normal(0, .3)
        q = unit(d + (np.cos(a) * side + np.sin(a) * other) * spread * rng.uniform(.7, 1.25))
        grow(w, rng, p.copy(), q, length * keep * rng.uniform(.8, 1.15), max(r1 * .86, minr), depth - 1, tips, bend, split, spread, up, keep, sides - 1, shade, minr)

def crown(rng, tips, n, spread, flat=.6):
    t = np.array([a for a, _ in tips])
    pick = t[rng.integers(0, len(t), n)]
    g = rng.normal(0, 1, (n, 3)); g /= np.linalg.norm(g, axis=1, keepdims=True)
    g *= rng.uniform(0, 1, (n, 1)) ** .5 * spread * rng.uniform(.6, 1.3, (n, 1))
    g[:, 1] *= flat
    p = pick + g
    c, s = p.mean(0), p.std(0) * 1.9
    deep = np.clip(np.linalg.norm((p - c) / s, axis=1), 0, 1)
    low = np.clip((p[:, 1] - p[:, 1].min()) / np.ptp(p[:, 1]), 0, 1)
    return p, np.clip(deep * .65 + low * .35, 0, 1)

def main(folder):
    out = Pack(folder)
    # tall pines: the bars of the picture
    for k in range(3):
        rng = np.random.default_rng(10 + k); w = Wood()
        h = [30., 34., 27.][k]; r = [.46, .58, .36][k]
        ys = np.array([-.3, .0, .25, .6, 1.2, 2.2, 4, 8, 13, 19, 25, h]); ys = ys[ys <= h]
        lean = rng.normal(0, .012, 2)
        pts = [V(lean[0] * y + .05 * np.sin(y * .3), y, lean[1] * y + .05 * np.cos(y * .23)) for y in ys]
        w.tube(pts, r * (1 - .72 * (np.maximum(ys, 0) / h) ** 1.2), 14, (.045, .040, .038), .10, rng, .55)
        for _ in range(9):  # dead stubs
            y = rng.uniform(5, 15); a = rng.uniform(0, 6.28); q = V(np.cos(a), rng.uniform(-.15, .3), np.sin(a)); b = V(lean[0] * y, y, lean[1] * y)
            w.tube([b, b + q * .8, b + q * rng.uniform(1.2, 2.2) + V(0, -.15, 0)], [.045, .03, .008], 4, (.04, .035, .033))
        tips = []
        for y in np.linspace(h * .56, h - .4, 26):
            u = (y - h * .56) / (h * .44)
            for a in rng.uniform(0, 6.28, 3):
                L = (3.6 * (1 - u) ** .7 + .5) * rng.uniform(.7, 1.15)
                q = V(np.cos(a), .10 - .30 * (1 - u), np.sin(a)); b = V(lean[0] * y, y, lean[1] * y)
                w.tube([b, b + q * L * .5, b + q * L + V(0, -.05 * L, 0)], [.06 * (1 - u) + .02, .03, .008], 3, (.04, .036, .034))
                tips += [(b + q * L * s, 0) for s in (.35, .5, .65, .8, .9, 1.)]
        w.put(out, f"pine{k}_wood")
        p, deep = crown(rng, tips, 3600, .75, .42)
        dots(out, f"pine{k}_leaf", p, rng.uniform(.06, .13, len(p)), np.tile([.040, .060, .058], (len(p), 1)) * rng.uniform(.6, 1.4, (len(p), 1)), deep)
    # slim spruces, drooping, drawn with strokes
    for k in range(3):
        rng = np.random.default_rng(30 + k); w = Wood(); h = [9., 12.5, 6.5][k]
        w.tube([V(0, -.2, 0), V(0, h * .5, 0), V(0, h, 0)], [.13, .08, .012], 6, (.035, .033, .034))
        y = h * .10
        while y < h * .985:
            u = y / h
            L = (1 - u) ** .80 * h * .125 + .07
            for a in rng.uniform(0, 6.28, 7 if u < .8 else 5):
                q = V(np.cos(a), 0, np.sin(a)); l = L * rng.uniform(.65, 1.2)
                a0 = V(0, y, 0); b0 = a0 + q * l + V(0, -.42 * l, 0)
                s = np.array([.030, .040, .044]) * rng.uniform(.6, 1.5)
                w.sliver(a0, b0, .022, s)
                for t in np.linspace(.25, .98, 7):
                    c = a0 + (b0 - a0) * t; x = np.cross(q, V(0, 1, 0)) * (1 if rng.random() > .5 else -1)
                    w.sliver(c, c + (q * .35 + x * .75 + V(0, -.55, 0)) * l * .34 * rng.uniform(.6, 1.2), .020 + .010 * (1 - u), s)
            y += h * .020 * rng.uniform(.8, 1.3)
        w.put(out, f"spruce{k}_wood")
    # bare saplings
    for k in range(2):
        rng = np.random.default_rng(50 + k); w = Wood(); h = [7.5, 10.][k]
        w.tube([V(0, -.2, 0), V(.05, h * .5, .04), V(.0, h, .1)], [.075, .045, .006], 5, (.035, .032, .032))
        for y in np.linspace(h * .22, h * .96, 46):
            a = rng.uniform(0, 6.28); q = V(np.cos(a), .22, np.sin(a)); l = (1 - y / h) * 1.9 + .25
            b = V(0, y, 0); e = b + q * l * rng.uniform(.6, 1.1); w.sliver(b, e, .014, V(.035, .032, .032))
            for t in (.4, .6, .8):
                c = b + (e - b) * t; w.sliver(c, c + rng.normal(0, 1, 3) * l * .16 + V(0, .06, 0), .008, V(.035, .032, .032))
        w.put(out, f"sapling{k}_wood")
    # blossom trees: colour comes from the shader's tint
    for k in range(3):
        rng = np.random.default_rng(70 + k); w = Wood(); tips = []
        grow(w, rng, V(0, -.15, 0), V(rng.normal(0, .12), 1, rng.normal(0, .12)), [1.7, 2.1, 1.4][k], [.17, .21, .13][k], 4, tips, .5, (2, 3), .85, .10, .80, 7)
        w.put(out, f"blossom{k}_wood")
        p, deep = crown(rng, tips, [5200, 6400, 3600][k], [.62, .7, .5][k], .62)
        sz = np.where(rng.random(len(p)) < .06, rng.uniform(.05, .08, len(p)), rng.uniform(.020, .042, len(p)))
        dots(out, f"blossom{k}_leaf", p, sz, np.tile([1., 1., 1.], (len(p), 1)) * rng.uniform(.55, 1.25, (len(p), 1)), deep)
    # low flowering bushes
    for k in range(2):
        rng = np.random.default_rng(90 + k); w = Wood(); tips = []
        for _ in range(7):
            a = rng.uniform(0, 6.28); grow(w, rng, V(.1 * np.cos(a), -.05, .1 * np.sin(a)), unit(V(np.cos(a) * .8, 1, np.sin(a) * .8)), .55, .03, 2, tips, .5, (2, 3), .8, .1, .8, 4)
        w.put(out, f"bush{k}_wood")
        p, deep = crown(rng, tips, 2200, .34, .8)
        p[:, 1] = np.abs(p[:, 1])
        dots(out, f"bush{k}_leaf", p, rng.uniform(.014, .034, len(p)), np.ones((len(p), 3)) * rng.uniform(.5, 1.25, (len(p), 1)), deep)
    # the great tree: wide, heavy limbs, roots that run out over the ground
    rng = np.random.default_rng(7); w = Wood(); tips = []
    w.tube([V(0, -1, 0), V(.1, 0, 0), V(.15, 1, .05), V(0, 2.4, .1), V(-.2, 4, 0), V(0, 5.4, 0)], [2.6, 2.35, 1.9, 1.6, 1.5, 1.55], 22, (.042, .038, .038), .16, rng, .75)
    for j in range(8):
        a = j * 2 * np.pi / 8 + rng.normal(0, .2); q = unit(V(np.cos(a), .55 + .5 * (j % 2), np.sin(a)))
        grow(w, rng, V(.5 * np.cos(a), 4.7, .5 * np.sin(a)), q, 5.2 + 1.2 * (j % 2 == 0), .66, 4, tips, .85, (2, 3), .62, .02, .74, 9, (.042, .038, .038), .012)
    for j in range(17):
        a = j * 2 * np.pi / 17 + rng.normal(0, .12); L = rng.uniform(5, 11); pts, rad = [], []
        for t in np.linspace(0, 1, 12):
            b = a + .35 * np.sin(t * 5 + j) * t
            pts.append(V(np.cos(b) * (1.3 + L * t), 1.35 * (1 - t) ** 3.2 + .10 * np.sin(t * 9 + j) * (1 - t) - .16 * t, np.sin(b) * (1.3 + L * t))); rad.append(.50 * (1 - t) ** 1.2 + .03)
        w.tube(pts, rad, 7, (.042, .038, .038), .1, rng)
    w.put(out, "great_wood")
    p, deep = crown(rng, tips, 26000, 1.0, .45)
    dots(out, "great_leaf", p, rng.uniform(.035, .085, len(p)), np.tile([.05, .058, .056], (len(p), 1)) * rng.uniform(.5, 1.5, (len(p), 1)), deep)
    # its other half, hanging under the world
    rng = np.random.default_rng(8); w = Wood(); tips = []
    for j in range(11):
        a = j * 2 * np.pi / 11 + rng.normal(0, .2)
        grow(w, rng, V(1.2 * np.cos(a), 0, 1.2 * np.sin(a)), unit(V(np.cos(a) * .55, -1, np.sin(a) * .55)), 3.6, .42, 3, tips, 1.0, (2, 3), .7, -.1, .78, 7, (.05, .046, .05), .02)
    w.put(out, "roots_wood")
    # ferns and grass tufts
    rng = np.random.default_rng(5); w = Wood()
    for j in range(13):
        a = rng.uniform(0, 6.28); q = V(np.cos(a), 0, np.sin(a)); L = rng.uniform(.45, .9)
        for t in np.linspace(.1, 1, 13):
            c = q * L * t + V(0, .55 * L * np.sin(t * 2.3), 0); x = np.cross(q, V(0, 1, 0))
            for s in (-1, 1): w.sliver(c, c + (x * s + q * .5) * .20 * L * (1.1 - t) + V(0, -.02, 0), .018, V(.05, .058, .055))
    w.put(out, "fern_wood")
    out.save("trees")

if __name__ == "__main__": main(sys.argv[1])
