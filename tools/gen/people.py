"""Makes the people: six outfits as smooth bodies, and a texture that holds every pose of every movement.

Each body is a handful of rounded shapes melted together, then turned into triangles.
Run: python3 people.py OUT_FOLDER
"""
import sys, json
import numpy as np
from skimage.measure import marching_cubes
import fast_simplification
from pack import Pack

V = lambda *a: np.array(a, float)
# rest pose, metres, facing +Z; the person's left is +X
J = dict(pelvis=V(0, .95, 0), spine=V(0, 1.08, 0), head=V(0, 1.46, 0.0),
         shL=V(.175, 1.395, 0), elL=V(.235, 1.13, -.01), wrL=V(.265, .885, .03),
         shR=V(-.175, 1.395, 0), elR=V(-.235, 1.13, -.01), wrR=V(-.265, .885, .03),
         hipL=V(.09, .93, 0), knL=V(.10, .50, .01), anL=V(.105, .08, -.02),
         hipR=V(-.09, .93, 0), knR=V(-.10, .50, .01), anR=V(-.105, .08, -.02))
BONES = ["pelvis", "spine", "head", "armL", "foreL", "armR", "foreR", "thighL", "shinL", "thighR", "shinR"]
PIVOT = ["pelvis", "spine", "head", "shL", "elL", "shR", "elR", "hipL", "knL", "hipR", "knR"]
PARENT = [-1, 0, 1, 1, 3, 1, 5, 0, 7, 0, 9]
NB = len(BONES)

# ---------------------------------------------------------------- shapes
def capsule(p, a, b, ra, rb):
    ab = b - a
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(p - (a + t[..., None] * ab), axis=-1) - (ra + (rb - ra) * t)

def ball(p, c, r):
    q = (p - c) / r
    k = np.linalg.norm(q, axis=-1)
    return (k - 1) * np.min(r)

def lathe(p, ys, rs, squash=.8, ripple=0., n=9, thick=None, cx=0., cz=0.):
    """A body of revolution through (height, radius) pairs, flattened front to back, with optional cloth folds."""
    x, y, z = p[..., 0] - cx, p[..., 1], (p[..., 2] - cz) / squash
    r = np.interp(y, ys, rs)
    ang = np.arctan2(z, x)
    low = np.clip((ys[-1] - y) / (ys[-1] - ys[0]), 0, 1)
    r = r * (1 + ripple * low * (np.cos(n * ang) + .5 * np.cos((2 * n - 3) * ang + 1.3)))
    d = np.hypot(x, z) - r
    d = np.maximum(d * .8, np.maximum(ys[0] - y, y - ys[-1]))
    return d

def smin(a, b, k=.03):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)

SKIN, TOP, BOTTOM, HAIR, EXTRA = 0, 1, 2, 3, 4

def legs(p, r=1., boots=False):
    out = []
    for s in "LR":
        out.append((capsule(p, J["hip" + s], J["kn" + s], .083 * r, .055 * r), BOTTOM))
        out.append((capsule(p, J["kn" + s], J["an" + s], .055 * r, .040 * (1.25 if boots else r)), BOTTOM))
        out.append((capsule(p, J["an" + s] + V(0, -.035, -.01), J["an" + s] + V(0, -.05, .13), .042, .034), HAIR))
    return out

def arms(p, r=1., sleeve=1., part=TOP):
    out = []
    for s in "LR":
        out.append((capsule(p, J["sh" + s], J["el" + s], .05 * r, .040 * r), part))
        out.append((capsule(p, J["el" + s], J["wr" + s], .038 * r, .028 * r * sleeve), part if sleeve > 1 or r > 1 else SKIN))
        out.append((ball(p, J["wr" + s] + V(0, -.05, .015), V(.026, .062, .034)), SKIN))
    return out

def head(p, r=1.):
    return [(capsule(p, V(0, 1.38, -.01), V(0, 1.50, 0), .050, .046), SKIN),
            (ball(p, V(0, 1.60, .008) , V(.080, .110, .096) * r), SKIN)]

def torso(p, w=1., hips=1.):
    return [(ball(p, V(0, 1.27, 0), V(.165 * w, .19, .105 * w)), TOP),
            (capsule(p, V(-.13, 1.38, 0), V(.13, 1.38, 0), .058 * w, .058 * w), TOP),
            (ball(p, V(0, 1.02, 0), V(.145 * hips, .16, .112 * hips)), TOP)]

def outfit(name, p):
    hair_ball = lambda r=1.08: (ball(p, V(0, 1.625, -.018), V(.088, .108, .100) * r), HAIR)
    if name == "gown":
        s = lathe(p, [.015, .25, .55, .82, 1.02, 1.1], [.40, .335, .245, .165, .105, .10], .92, .055, 9)
        return head(p, .96) + arms(p, .82) + torso(p, .86, .85) + [(s, BOTTOM), hair_ball(1.04),
               (ball(p, V(0, 1.725, -.075), V(.055, .055, .055)), HAIR)]
    if name == "trousers":
        jacket = lathe(p, [.80, 1.0, 1.2, 1.38], [.185, .165, .175, .15], .72)
        return head(p) + arms(p, 1.18, 1.25) + torso(p, 1.05) + legs(p, 1.12, True) + [(jacket, TOP), hair_ball(1.03)]
    if name == "robe":
        s = lathe(p, [.03, .4, .85, 1.15, 1.42], [.285, .25, .205, .185, .11], .84, .03, 7)
        sl = []
        for q in "LR":
            sl.append((capsule(p, J["el" + q], J["wr" + q] + V(0, .01, 0), .055, .088), TOP))
        cap = (ball(p, V(0, 1.64, -.006), V(.094, .085, .106)), EXTRA)
        return head(p) + arms(p, 1.2) + torso(p) + [(s, TOP), cap] + sl
    if name == "cloak":
        s = lathe(p, [.02, .4, .9, 1.25, 1.44, 1.50], [.33, .285, .235, .215, .13, .08], .88, .035, 8)
        hood = np.maximum(ball(p, V(0, 1.605, -.022), V(.128, .155, .138)), -ball(p, V(0, 1.595, .105), V(.082, .115, .09)))
        return head(p) + arms(p, 1.0) + torso(p) + legs(p) + [(s, TOP), (hood, TOP)]
    if name == "hat":
        coat = lathe(p, [.62, .85, 1.05, 1.25, 1.40], [.235, .205, .175, .185, .14], .76, .02, 6)
        brim = lathe(p, [1.648, 1.668], [.205, .185], 1.0)
        crown = lathe(p, [1.655, 1.70, 1.765, 1.785], [.105, .102, .09, .06], 1.0)
        return head(p) + arms(p, 1.2, 1.25) + torso(p, 1.05) + legs(p, 1.0, True) + [(coat, TOP), (brim, EXTRA), (crown, EXTRA), hair_ball(1.0)]
    if name == "dress":
        s = lathe(p, [.50, .7, .9, 1.04, 1.1], [.245, .215, .165, .115, .11], .85, .06, 8)
        long_hair = (capsule(p, V(0, 1.62, -.05), V(0, 1.28, -.095), .082, .052), HAIR)
        return head(p, .96) + arms(p, .85) + torso(p, .88, .92) + legs(p, .85) + [(s, BOTTOM), hair_ball(1.05), long_hair]
    if name == "hero":  # a long open coat, a scarf wound twice, hair tied up
        coat = lathe(p, [.42, .62, .85, 1.05, 1.25, 1.41], [.265, .235, .200, .168, .185, .13], .80, .05, 5)
        coat = np.maximum(coat, -capsule(p, V(0, .30, .24), V(0, .98, .19), .085, .01))
        a = np.arctan2(p[..., 2], p[..., 0])
        wrap = np.hypot(np.hypot(p[..., 0], p[..., 2] * 1.1) - .088, (p[..., 1] - 1.435 - .018 * np.sin(a + 1.0)) * .8) - .040
        return head(p, .97) + arms(p, 1.12, 1.3) + torso(p, .98) + legs(p, 1.02, True) + [(coat, TOP), (wrap, EXTRA), hair_ball(1.05), (ball(p, V(0, 1.735, -.06), V(.048, .045, .048)), HAIR)]
    raise ValueError(name)

def field(name, p):
    shapes = outfit(name, p)
    d = shapes[0][0]
    for s, _ in shapes[1:]:
        d = smin(d, s, .022)
    return d, shapes

def build(name, tris, step=.0145):
    lo, hi = V(-.50, -.012, -.45), V(.50, 1.86, .45)
    n = np.ceil((hi - lo) / step).astype(int)
    ax = [lo[k] + np.arange(n[k]) * step for k in range(3)]
    g = np.stack(np.meshgrid(*ax, indexing="ij"), -1)
    d, _ = field(name, g)
    v, f, _, _ = marching_cubes(d, 0., spacing=(step,) * 3)
    v += lo
    f = f.astype(np.int32)
    v, f = fast_simplification.simplify(v.astype(np.float32), f, target_reduction=max(0, 1 - tris / len(f)), agg=4)
    # normals from the shape itself, so few triangles still shade smoothly
    e, nrm = .006, np.zeros_like(v)
    for k in range(3):
        o = np.zeros(3); o[k] = e
        nrm[:, k] = field(name, v + o)[0] - field(name, v - o)[0]
    nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-9
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    if (fn * nrm[f].mean(1)).sum() < 0:
        f = f[:, ::-1]
    _, shapes = field(name, v)
    part = np.array([k for _, k in shapes])[np.argmin(np.stack([s for s, _ in shapes], 1), 1)]
    return v, nrm, f, part

def weights(v, part, name):
    """How much each point follows each bone. Long skirts share both legs, so a stride swings the cloth."""
    x, y, z = v.T
    w = np.zeros((len(v), NB))
    st = lambda a, b, t: (lambda u: u * u * (3 - 2 * u))(np.clip((t - a) / (b - a), 0, 1))
    skirt = {"gown": 1.0, "robe": .9, "cloak": .9, "dress": 1.04, "hat": .92, "trousers": .88, "hero": .96}[name]
    # trunk
    up = st(.98, 1.18, y)
    w[:, 0], w[:, 1] = 1 - up, up
    hd = st(1.42, 1.50, y)
    if name == "dress":  # long hair hangs from the head but rests on the back
        hd = np.where((part == HAIR) & (z < -.05), np.maximum(hd, st(1.25, 1.55, y)), hd)
    w[:, 1] *= 1 - hd; w[:, 2] = hd * up; w[:, 0] *= 1 - hd
    # arms: by closeness to the arm line
    for s, a, b in (("L", 3, 4), ("R", 5, 6)):
        da = np.minimum(capsule(v, J["sh" + s], J["el" + s], .05, .04), capsule(v, J["el" + s], J["wr" + s] + V(0, -.08, .02), .045, .06))
        db = capsule(v, V(0, .3, 0), V(0, 1.35, 0), .145, .125)
        k = st(-.02, .03, db - da) * st(.10, .165, np.abs(x)) * (np.sign(x) == (1 if s == "L" else -1))
        k *= 1 - hd
        fore = st(1.19, 1.07, y) if False else 1 - st(1.07, 1.19, y)
        w *= (1 - k)[:, None]
        w[:, a] += k * (1 - fore); w[:, b] += k * fore
    # legs and skirts
    arm = w[:, 3:7].sum(1)
    leg = (1 - st(.80, 1.0 if skirt > .95 else .97, y)) * (1 - np.clip(arm, 0, 1))
    side = st(-.11, .11, x) if name in ("gown", "robe", "cloak") else st(-.045, .045, x)
    shin = 1 - st(.42, .58, y)
    loose = {"gown": .30, "robe": .18, "cloak": .25}.get(name, 0.) * leg
    loose = np.where(y < skirt, loose, 0)
    w *= (1 - leg)[:, None]
    w[:, 0] += loose
    leg = leg - loose
    w[:, 7] += leg * side * (1 - shin); w[:, 8] += leg * side * shin
    w[:, 9] += leg * (1 - side) * (1 - shin); w[:, 10] += leg * (1 - side) * shin
    idx = np.argsort(-w, 1)[:, :4]
    ww = np.take_along_axis(w, idx, 1)
    return idx.astype(float), ww / ww.sum(1, keepdims=True)

# ---------------------------------------------------------------- movement
def rot(rx, ry=0., rz=0.):
    cx, sx, cy, sy, cz, sz = np.cos(rx), np.sin(rx), np.cos(ry), np.sin(ry), np.cos(rz), np.sin(rz)
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return Y @ Z @ X

def pose(root=(0, 0, 0), **r):
    """r: bone name to (rx, ry, rz). rx below 0 swings a limb forward."""
    M = []
    for b in range(NB):
        q = J[PIVOT[b]]
        m = np.eye(4)
        m[:3, :3] = rot(*r.get(BONES[b], (0, 0, 0)))
        m[:3, 3] = q - m[:3, :3] @ q
        if b == 0:
            m[:3, 3] += root
        M.append(m if PARENT[b] < 0 else M[PARENT[b]] @ m)
    return np.array(M)

S = lambda t, k=1, o=0.: np.sin(2 * np.pi * (k * t + o))
pos = lambda x: np.maximum(x, 0)

def walk(t, a=.44, bounce=.022, lean=.04, arm=.42):
    d = {}
    for s, o, side in (("L", 0., 1), ("R", .5, -1)):
        d["thigh" + s] = (-a * S(t, 1, o) - .06, 0, 0)
        d["shin" + s] = (.10 + .85 * a / .44 * pos(S(t, 1, o + .22)) ** 1.5 * .95, 0, 0)
        d["arm" + s] = (arm * S(t, 1, o), 0, side * .07)
        d["fore" + s] = (-.28 - .22 * pos(-S(t, 1, o)), 0, 0)
    d["pelvis"] = (lean, .10 * S(t), 0)
    d["spine"] = (.02, -.20 * S(t), .02 * S(t, 1, .25))
    d["head"] = (-lean, .10 * S(t), 0)
    return pose((.012 * S(t, 1, .0), -.022 + bounce * np.cos(4 * np.pi * (t + .0)), 0), **d)

def run(t):
    d = {}
    for s, o, side in (("L", 0., 1), ("R", .5, -1)):
        d["thigh" + s] = (-.80 * S(t, 1, o) - .28, 0, 0)
        d["shin" + s] = (.30 + 1.45 * pos(S(t, 1, o + .27)) ** 1.3, 0, 0)
        d["arm" + s] = (.75 * S(t, 1, o) , 0, side * .16)
        d["fore" + s] = (-1.35 + .2 * S(t, 1, o), 0, 0)
    d["pelvis"] = (.20, .14 * S(t), 0); d["spine"] = (.10, -.30 * S(t), 0); d["head"] = (-.22, .16 * S(t), 0)
    return pose((0, -.05 + .05 * np.cos(4 * np.pi * (t - .07)), 0), **d)

STAND = dict(thighL=(-.02, .05, .05), thighR=(.03, -.05, -.05), shinL=(.03, 0, 0), shinR=(.02, 0, 0))

def idle(t):
    return pose((.028 * S(t), -.004, 0), **{**STAND, "thighL": (-.03, .1, .05 - .035 * S(t)), "thighR": (.02, -.1, -.05 - .035 * S(t))},
        pelvis=(0, .04 * S(t, 1, .1), .02 * S(t)), spine=(.02 + .012 * S(t, 3), .05 * S(t, 1, .3), -.025 * S(t)),
        head=(.05 + .03 * S(t, 2), .22 * S(t, 1, .4), .02 * S(t, 2)),
        armL=(.03 * S(t, 1), 0, .08), armR=(-.03 * S(t, 1, .1), 0, -.08), foreL=(-.18, 0, 0), foreR=(-.2, 0, 0))

def talk(t):
    e = pos(S(t, 1, .0)) ** .7
    f = pos(S(t, 1, .5)) ** .7
    return pose((.02 * S(t), -.004, 0), **STAND, pelvis=(0, .05 * S(t), 0), spine=(.02, .10 * S(t), 0),
        head=(.04 + .10 * S(t, 4) * e, .25 * S(t, 1, .2), .05 * S(t, 2)),
        armR=(-.30 - .45 * e, 0, -.10 - .25 * e * (1 + .4 * S(t, 5))), foreR=(-.75 - .75 * e + .22 * S(t, 6) * e, .3, 0),
        armL=(-.10 - .30 * f, 0, .10 + .2 * f), foreL=(-.35 - .9 * f + .2 * S(t, 7) * f, -.3, 0))

def listen(t):  # arms folded, a nod now and then
    return pose((.02 * S(t), -.004, 0), **STAND, spine=(.05, .05 * S(t), 0), head=(.10 + .10 * pos(S(t, 5)) * pos(S(t, 1)), .10 * S(t, 1, .3), .04),
        armL=(-.50, 0, .12), foreL=(-1.55, -1.05, 0), armR=(-.45, 0, -.12), foreR=(-1.65, 1.05, 0))

def raise_arms(t):
    k = .5 + .5 * S(t, 1)
    lift = 2.35 + .35 * k
    return pose((.03 * S(t, 1, .2), 0, 0), **STAND, spine=(-.06 - .05 * k, .05 * S(t), .05 * S(t, 1, .2)), head=(-.38 - .1 * k, 0, 0),
        armL=(-lift, 0, .30 + .10 * S(t, 1, .2)), foreL=(-.25 - .15 * S(t, 2), 0, 0), armR=(-lift, 0, -.30 + .10 * S(t, 1, .2)), foreR=(-.25 + .15 * S(t, 2), 0, 0))

def clap(t):
    c = .5 + .5 * S(t, 4)
    return pose((.02 * S(t), .008 * abs(S(t, 4)), 0), **STAND, head=(-.08, .1 * S(t), 0), spine=(0, .04 * S(t), 0),
        armL=(-.85, 0, .05), foreL=(-1.05, -.55 + .45 * c, 0), armR=(-.85, 0, -.05), foreR=(-1.05, .55 - .45 * c, 0))

def candle(t):  # a small light held in both hands
    return pose((.022 * S(t), -.004, 0), **STAND, spine=(.04, .03 * S(t), -.02 * S(t)), head=(.16 + .05 * S(t, 2), .10 * S(t, 1, .4), 0),
        armL=(-.55, 0, .02), foreL=(-1.0, -.62, 0), armR=(-.55, 0, -.02), foreR=(-1.0, .62, 0))

SIT = dict(thighL=(-1.42, .95, 0), shinL=(2.15, 0, -.25), thighR=(-1.42, -.95, 0), shinR=(2.15, 0, .25))
SITROOT = V(0, -.80, 0)

def sit(t):
    return pose(SITROOT + V(0, .004 * S(t, 2), 0), **SIT, spine=(.12 + .015 * S(t, 2), .06 * S(t), 0), head=(.05 + .05 * S(t, 1, .3), .28 * S(t, 1, .1), 0),
        armL=(-.55, 0, .16), foreL=(-.65, -.35, 0), armR=(-.55, 0, -.16), foreR=(-.65, .35, 0))

def sit_talk(t):
    e = pos(S(t)) ** .7
    return pose(SITROOT, **SIT, spine=(.10 + .10 * e, .10 * S(t), 0), head=(.02 + .1 * S(t, 5) * e, .3 * S(t, 1, .15), 0),
        armL=(-.55, 0, .16), foreL=(-.65, -.35, 0), armR=(-.65 - .5 * e, 0, -.2 - .2 * e), foreR=(-.9 - .5 * e + .25 * S(t, 6) * e, .3, 0))

def sit_meditate(t):
    b = S(t, 3)
    return pose(SITROOT + V(0, .006 * b, 0), **SIT, spine=(.02 - .012 * b, 0, 0), head=(.14, 0, 0),
        armL=(-.42, 0, .34), foreL=(-.55, .1, 0), armR=(-.42, 0, -.34), foreR=(-.55, -.1, 0))

def sit_bench(t):
    return pose((0, -.45, 0), thighL=(-1.50, .12, 0), shinL=(1.48, 0, 0), thighR=(-1.50, -.12, 0), shinR=(1.42, 0, 0),
        spine=(.16 + .02 * S(t), .10 * S(t), 0), head=(.04 + .08 * S(t, 2), .30 * S(t, 1, .2), 0),
        armL=(-.55, 0, .12), foreL=(-.95, -.2, 0), armR=(-.6 - .25 * pos(S(t, 1, .1)), 0, -.12), foreR=(-1.0 - .9 * pos(S(t, 1, .1)) ** 2, .2, 0))

def lie(t):  # propped on the elbows, legs out
    return pose((0, -.80, 0), pelvis=(-.95, 0, 0), thighL=(-.55, .1, 0), shinL=(.35, 0, 0), thighR=(-1.05, -.1, 0), shinR=(1.35, 0, 0),
        spine=(.30, .05 * S(t), 0), head=(.45, .2 * S(t, 1, .2), 0), armL=(.95, 0, .2), foreL=(-.9, 0, 0), armR=(.95, 0, -.2), foreR=(-.9, 0, 0))

def bow(t):  # kneeling, bends forward and comes back up
    k = (.5 - .5 * np.cos(2 * np.pi * t)) ** 2
    return pose((0, -.50 - .04 * k, 0), thighL=(-.12 - .75 * k, .15, 0), shinL=(1.62 + .7 * k, 0, 0), thighR=(-.12 - .75 * k, -.15, 0), shinR=(1.62 + .7 * k, 0, 0),
        pelvis=(.35 * k, 0, 0), spine=(.12 + .75 * k, 0, 0), head=(.1 + .2 * k, 0, 0),
        armL=(-.5 - 1.2 * k, 0, .1), foreL=(-.9 + .5 * k, -.4 * (1 - k), 0), armR=(-.5 - 1.2 * k, 0, -.1), foreR=(-.9 + .5 * k, .4 * (1 - k), 0))

def waltz(t, lead):
    s = -1 if lead else 1
    rise = .5 - .5 * np.cos(6 * np.pi * t)
    d = dict(thighL=(-.26 * S(t, 1.0) * s, 0, .05), thighR=(.26 * S(t, 1.0) * s, 0, -.05), shinL=(.12 + .25 * pos(S(t, 1, .25)), 0, 0), shinR=(.12 + .25 * pos(S(t, 1, .75)), 0, 0),
             pelvis=(0, .08 * S(t), .03 * S(t, 1, .2)), spine=(-.03 if lead else -.13, .04 * S(t), .05 * S(t, 1, .2)))
    if lead:
        d.update(head=(.02, .28, 0), armL=(-.55, 0, 1.12), foreL=(-1.0, -.1, .25), armR=(-.80, 0, -.38), foreR=(-.85, .75, 0))
    else:
        d.update(head=(-.12, .35, .08), armR=(-.55, 0, -1.12), foreR=(-1.0, .1, -.25), armL=(-1.02, 0, .32), foreL=(-.55, -.35, 0))
    return pose((0, -.025 + .035 * rise, 0), **d)

def swirl(t):  # a gown dancer alone, arms drawing slow circles
    return pose((.05 * S(t), -.02 + .02 * S(t, 2), 0), thighL=(-.18 * S(t), .1, .08), thighR=(.18 * S(t), -.1, -.08), shinL=(.12, 0, 0), shinR=(.12, 0, 0),
        pelvis=(0, .35 * S(t), .06 * S(t, 1, .25)), spine=(-.12 + .14 * S(t, 1, .3), .35 * S(t, 1, .08), .16 * S(t, 1, .25)), head=(-.12, .4 * S(t, 1, .16), .14 * S(t, 1, .2)),
        armL=(-.55 - .9 * pos(S(t, 1, .1)), 0, 1.25 + .75 * S(t, 1, .05)), foreL=(-.35 - .3 * S(t, 1, -.1), 0, .25 * S(t, 1, -.1)),
        armR=(-.55 - .9 * pos(S(t, 1, .6)), 0, -1.25 - .75 * S(t, 1, .55)), foreR=(-.35 - .3 * S(t, 1, .4), 0, -.25 * S(t, 1, .4)))

def groove(t):  # an easy two-step
    return pose((.06 * S(t), -.035 + .022 * np.cos(8 * np.pi * t), 0), thighL=(-.14 - .12 * S(t), .1, .02 - .06 * S(t)), thighR=(-.14 + .12 * S(t), -.1, -.02 - .06 * S(t)),
        shinL=(.28 + .14 * S(t), 0, 0), shinR=(.28 - .14 * S(t), 0, 0), pelvis=(.04, .16 * S(t), .05 * S(t)), spine=(.05 + .05 * S(t, 2), -.22 * S(t), -.10 * S(t)), head=(.06 + .10 * S(t, 2, .1), .1 * S(t), 0),
        armL=(-.45 + .35 * S(t), 0, .28), foreL=(-1.25 + .3 * S(t, 2), -.2, 0), armR=(-.45 - .35 * S(t), 0, -.28), foreR=(-1.25 - .3 * S(t, 2), .2, 0))

def work(t):  # a stall keeper busy with their hands
    return pose((.03 * S(t), -.004, 0), **STAND, spine=(.20, .16 * S(t), 0), head=(.28 - .3 * pos(S(t, 1, .3)) ** 3, .25 * S(t), 0),
        armL=(-.62 + .10 * S(t, 3), 0, .10), foreL=(-1.05 + .2 * S(t, 4), -.3, 0), armR=(-.62 - .10 * S(t, 3), 0, -.10), foreR=(-1.05 - .2 * S(t, 5), .3, 0))

def swim(t):  # body level, head forward: the shader tips nothing, the pose does
    k = S(t)
    return pose((0, -.95, 0), pelvis=(1.35 + .10 * k, 0, .10 * S(t, 1, .25)), spine=(-.18 - .10 * S(t, 1, .1), 0, .08 * S(t, 1, .3)), head=(-.45, .1 * S(t, 1, .2), 0),
        armL=(-2.3 + .75 * S(t, 1, .1), 0, .55 + .45 * S(t, 1, .35)), foreL=(-.35, 0, 0), armR=(-2.3 + .75 * S(t, 1, .1), 0, -.55 - .45 * S(t, 1, .35)), foreR=(-.35, 0, 0),
        thighL=(.05 + .24 * S(t, 2), 0, .06), shinL=(.30 + .22 * S(t, 2, -.15), 0, 0), thighR=(.05 - .24 * S(t, 2), 0, -.06), shinR=(.30 - .22 * S(t, 2, -.15), 0, 0))

def glance(t):  # turns to look, one hand rising a little: used when someone notices you
    return pose((.02 * S(t), 0, 0), **STAND, spine=(0, .12 * S(t), 0), head=(-.02, .12 * S(t), .04 * S(t, 2)),
        armR=(-.75, 0, -.35 + .06 * S(t, 3)), foreR=(-1.75, 0, -.25 + .30 * S(t, 3)), armL=(0, 0, .08), foreL=(-.2, 0, 0))

FR = 64
CLIPS = [  # name, function, seconds for one loop
    ("idle", idle, 6.4), ("walk", walk, 1.10), ("run", run, .66), ("talk", talk, 5.2), ("listen", listen, 6.8), ("raise", raise_arms, 4.6),
    ("clap", clap, 1.9), ("candle", candle, 7.4), ("sit", sit, 8.2), ("sit_talk", sit_talk, 5.6), ("meditate", sit_meditate, 13.),
    ("bench", sit_bench, 7.0), ("lie", lie, 9.), ("bow", bow, 9.5), ("lead", lambda t: waltz(t, True), 2.14), ("follow", lambda t: waltz(t, False), 2.14),
    ("swirl", swirl, 5.72), ("groove", groove, 1.43), ("work", work, 4.2), ("swim", swim, 2.6), ("glance", glance, 2.4)]

if __name__ == "__main__":
    out = Pack(sys.argv[1])
    for name in ("gown", "trousers", "robe", "cloak", "hat", "dress", "hero"):
        for level, tris in (("near", 5200),) if name == "hero" else (("crowd", 1050), ("far", 360)):
            v, n, f, part = build(name, tris)
            idx, w = weights(v, part, name)
            out.mesh(f"person_{name}_{level}", v, n, f, uv2=np.stack([part.astype(float), v[:, 1]], 1), c0=idx, c1=w)
    tex = np.zeros((len(CLIPS) * FR, NB * 3, 4))
    for c, (_, fn, _) in enumerate(CLIPS):
        for k in range(FR):
            tex[c * FR + k] = fn(k / FR)[:, :3, :].reshape(NB * 3, 4)
    out.image("poses", tex)
    out.save("people")
    json.dump({"frames": FR, "clips": [{"name": a, "seconds": s} for a, _, s in CLIPS]}, open(f"{sys.argv[1]}/clips.json", "w"), indent=1)
