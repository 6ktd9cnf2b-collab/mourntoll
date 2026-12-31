"""Blender 5.3 · Verwachsener Schlehdorn mit Brettwurzeln, Flechten und Zunderschwämmen."""

from math import cos, sin, tau
from pathlib import Path
from random import Random
import sys

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))
from characters import Mesh


def radial(angle):
    return Vector((cos(angle), 0, sin(angle)))


def bough(mesh, rng, start, direction, radius, length, depth):
    # Lichttrieb nach oben, Eigengewicht nach außen. Jede Gabel dreht sich
    # gegen die vorherige, sodass keine flachen Astfächer entstehen.
    up = Vector((0, 1, 0))
    points = [start]
    for i in range(5):
        direction = (direction + up * (0.18 if i > 2 else -0.07)
                     + radial(rng.random() * tau) * 0.29).normalized()
        points.append(points[-1] + direction * length * rng.uniform(0.15, 0.25))
    widths = [radius * r for r in (1, 0.86, 0.77, 0.56, 0.37, 0.04)]
    mesh.tube(points, widths, rng.choice(["57453c", "4d4036", "5a4940"]), "leather", 5 + depth)
    if depth:
        for i, index in enumerate([2, 4]):
            fork = radial(rng.random() * 1.8 + i * 2.8 + start.y * 1.5)
            fork = (fork + direction * 0.83 + up * rng.uniform(-0.54, 0.7)).normalized()
            bough(mesh, rng, points[index], fork, widths[index] * 0.91,
                  length * rng.uniform(0.46, 0.76), depth - 1)
    else:
        for i in [2, 4]:
            thorn = points[i] + radial(rng.random() * tau) * 0.15 + up * 0.108
            mesh.tube([points[i], thorn], [0.012, 0.001], "987d58", "bone", 4)
            if rng.random() < 0.39:
                mesh.oval(points[i], (0.044, 0.048, 0.044), "915041", "eye", 6, 4)


def grow():
    mesh = Mesh()
    rng = Random(1817)
    trunk = [Vector(p) for p in [(0, -0.3, 0), (0.04, 0.41, 0.03), (-0.21, 1, 0.06),
                                 (-0.26, 1.62, 0), (0.03, 2.13, 0.19), (0.19, 2.65, 0.05),
                                 (-0.09, 3.26, -0.19), (-0.13, 3.96, -0.07),
                                 (0.11, 4.38, 0.04), (0.02, 4.82, 0.11)]]
    radii = [0.81, 0.59, 0.46, 0.4, 0.36, 0.31, 0.24, 0.165, 0.102, 0.01]
    mesh.tube(trunk, radii, "43372f", "leather", 20)
    for i in range(14):
        angle = tau * i / 14
        direction = radial(angle)
        root = [Vector((0, 1.28, 0)), direction * 0.45 + Vector((0, 0.64, 0)),
                radial(angle + 0.17) * 0.76 + Vector((0, 0.17, 0)),
                direction * 1.24 + Vector((0, 0.09, 0)),
                radial(angle - 0.08) * rng.uniform(1.45, 1.85) - Vector((0, 0.1, 0))]
        mesh.tube(root, [0.06, 0.216, 0.183, 0.092, 0.012], "504036", "leather", 9)
        ridge = [p + radial(angle + 0.25 * j) * r * 0.89 for j, (p, r) in enumerate(zip(trunk, radii))]
        mesh.tube(ridge, [0.22 * r for r in radii], "64513e" if i % 3 else "536148", "leather", 6)
    for i in range(9):
        angle = 2.4 * i
        fork = (radial(angle) + Vector((0, rng.uniform(-0.16, 0.76), 0))).normalized()
        bough(mesh, rng, trunk[3 + i // 2], fork, 0.284 - 0.018 * i, 2.35 - 0.095 * i, 3)
    for i in range(21):
        a = i * 0.38 + 1.4
        index = 1 + i // 6
        spot = trunk[index].lerp(trunk[index + 1], (i % 6) / 6) + radial(a) * radii[index]
        width = rng.uniform(0.088, 0.24)
        mesh.oval(spot, (width, 0.043, width), "bc9063", "bone", 10, 5)
        mesh.oval(spot + Vector((0, 0.04, 0)), (width * 0.91, 0.056, width * 0.91),
                  "974d2e", "leather", 10, 5)
    return mesh


if __name__ == "__main__":
    bpy.ops.object.select_all(action="DESELECT")
    grow().build("Blackthorn")
    bpy.ops.export_scene.gltf(filepath=str(ROOT.parent / "art" / "blackthorn.glb"),
                              use_selection=True, export_materials="NONE", export_animations=False,
                              export_vertex_color="ACTIVE", export_active_vertex_color_when_no_material=True)
