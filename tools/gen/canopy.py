"""The roof of blossom seen from under the water: petals packed in drifts, with gaps where the light comes through.
Run: python3 canopy.py OUT_FOLDER
"""
import sys
import numpy as np
from pack import Pack
from trees import dots

rng = np.random.default_rng(3)
N = 120000
lumps = rng.uniform(-26, 26, (150, 2)); size = rng.uniform(1.6, 5.0, 150)
k = rng.integers(0, 150, N)
p = lumps[k] + rng.normal(0, 1, (N, 2)) * size[k][:, None] * .55
streak = np.abs(p @ np.array([.77, -.64]) - 1.5 * np.sin(p @ np.array([.64, .77]) * .22))   # a river of light runs across
keep = (np.hypot(p[:, 0], p[:, 1]) < 27) & (rng.random(N) < np.clip(streak / 2.0, .22, 1))
p, streak = p[keep], streak[keep]
y = rng.normal(0, .55, len(p)) - .9 * np.exp(-streak / 3) + .8 * np.sin(p[:, 0] * .35) * np.cos(p[:, 1] * .3)
v = np.stack([p[:, 0], y, p[:, 1]], 1)
near = np.exp(-streak / 2.6)
col = np.array([.26, .235, .255]) * (1 - near[:, None]) + np.array([1.25, .98, .95]) * near[:, None]
col *= rng.uniform(.55, 1.25, (len(p), 1))
out = Pack(sys.argv[1])
dots(out, "canopy_leaf", v, rng.uniform(.028, .070, len(p)), col, .35 + .65 * near)
out.save("canopy")
