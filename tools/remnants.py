"""Aufgesplittertes Holz und geborstene Eisschollen für die Nebenpfade."""

from math import sin, cos, tau
from pathlib import Path
import sys
from random import Random
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export
from fracture import fracture


def stump():
    rng = Random(231)
    pieces = []
    for i in range(13):
        wood = Part()
        angle = tau * i / 13
        axis = Vector((sin(angle), 0, cos(angle)))
        side = Vector((axis.z, 0, -axis.x))
        up = Vector((0, 1, 0))
        height = rng.uniform(0.35, 0.67)
        tip = rng.uniform(0.01, 0.16)
        rows = []
        for t, r, w in [(0, 0.33, 0.078), (0.32, 0.25, 0.06), (0.94, 0.232, 0.055),
                        (1, 0.223, 0.051)]:
            row = []
            for j, (depth, u) in enumerate([(-0.06, -0.75), (-0.06, 0.75), (0.022, 1),
                                             (0.043, 0.17), (0.022, -1)]):
                splinter = tip if t == 1 and j == 3 else 0
                row.append(axis * (r + depth) + side * w * u + up * (t * height + splinter))
            rows.append(row)
        start = wood.grid(rows, rng.choice(["653b26", "764d36", "4f372d"]), "leather")
        for j in range(15, 20):
            wood.tone(start + j, "daa765")
        if i % 2:
            wood.tube([axis * r + up * h for r, h in [(0.235, 0.28), (0.32, 0.12), (0.51, 0.022)]],
                      [0.062, 0.089, 0.018], "68412e", "leather", 6)
        pieces.append(wood)
    fracture("Splinter", pieces)


def ice():
    pieces = []
    for i in range(11):
        shard = Part()
        a = i * 2.4
        axis = Vector((sin(a), 0, cos(a)))
        edge = Vector((axis.z, 0, -axis.x))
        at = axis * (0.026 * i)
        height = 0.826 - i * 0.055
        rows = []
        for t, width in [(0, 0.075), (0.51, 0.115), (0.84, 0.078), (1, 0.008)]:
            center = at + Vector((0, t * height, 0)) + axis * t * (i * 0.019 + 0.04)
            rows.append([center + width * (edge * x + axis * z) for x, z in
                         [(-1, 0), (0.3, -0.46), (1, -0.21), (0.3, 0.49)]])
        shard.grid(rows, "658fb7", "eye")
        for j in range(8, 16):
            shard.tone(j, "dbf7fe" if j % 3 else "95d6ef")
        pieces.append(shard)
    fracture("IceFloes", pieces, 1.14)


if __name__ == "__main__":
    stump()
    ice()
    export("remnants", animated=True)
