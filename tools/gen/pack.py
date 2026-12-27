"""Writes meshes and textures as one .bin plus a .json index, which pack_to_res.gd turns into Godot files."""
import json, os
import numpy as np

class Pack:
    def __init__(self, folder):
        self.folder, self.items, self.blob = folder, [], bytearray()
        os.makedirs(folder, exist_ok=True)

    def _put(self, a, kind):
        a = np.ascontiguousarray(a, dtype=kind)
        at = len(self.blob)
        self.blob += a.tobytes()
        return [at, a.nbytes]

    def mesh(self, name, v, n, tri, color=None, uv=None, uv2=None, c0=None, c1=None):
        """Triangles go in counter-clockwise (the maths way). The converter flips them for Godot."""
        it = {"kind": "mesh", "name": name, "v": self._put(v, "<f4"), "n": self._put(n, "<f4"),
              "i": self._put(np.asarray(tri)[:, ::-1], "<i4")}
        for key, a in (("color", color), ("uv", uv), ("uv2", uv2), ("c0", c0), ("c1", c1)):
            if a is not None:
                it[key] = self._put(a, "<f4")
        self.items.append(it)
        print(f"  {name}: {len(v)} points, {len(tri)} triangles")

    def image(self, name, a):
        """a is (h, w, 4) floats"""
        self.items.append({"kind": "image", "name": name, "w": a.shape[1], "h": a.shape[0], "px": self._put(a, "<f4")})

    def save(self, name):
        open(f"{self.folder}/{name}.bin", "wb").write(self.blob)
        json.dump(self.items, open(f"{self.folder}/{name}.json", "w"))
