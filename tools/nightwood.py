"""Blender 5.3 · Nachtpfau und leuchtender Schirmpilz. Maße in Metern."""

from math import cos, sin, pi, tau, sqrt
from pathlib import Path
from random import Random
import sys

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))
from characters import Mesh

BLACK = "1b1129"
INK = "35182f"
CARMINE = "b63d4d"
COPPER = "c27048"
GOLD = "ffb73f"
CREAM = "fff4be"


def thorax(mesh):
    mesh.oval((0, 0.06, -0.07), (0.413, 0.44, 0.67), INK, "hair", 16)
    for i in range(7):
        r = 0.308 - 0.026 * i
        y = -0.014 * i * i
        center = (0, y, 0.456 + i * 0.149)
        mesh.oval(center, (r, r, 0.218), BLACK if i % 2 else COPPER, "hair")
        for side in (-1, 1):
            mesh.oval((0.71 * r * side, y + 0.63 * r, center[2]), (0.053, 0.045, 0.07),
                      CREAM if i % 2 else GOLD, "brass", 7, 5)
    # Der dichte Pelz schließt am Hals in einem hellen Saum ab.
    for i in range(36):
        a = i * 2.4
        p = Vector((0.28 * cos(a), 0.15 + 0.23 * sin(a), -0.32 + i * 0.018))
        tip = p + Vector((0.215 * cos(a), 0.27 * sin(a), 0.13))
        mesh.tube([p, p.lerp(tip, 0.64), tip], [0.108, 0.092, 0.004],
                  CREAM if i < 13 else COPPER if i % 3 else INK, "hair", 6)
    for side in (-1, 1):
        for i in range(3):
            knee = Vector((side * (0.54 + 0.17 * (i % 2)), -0.27, -0.72 + i * 0.73))
            heel = knee + Vector((0.13 * side, -0.79, (i - 1) * 0.146))
            toe = heel + Vector((-0.076 * side, -0.14, -0.179))
            mesh.tube([(0.12 * side, -0.18, 0.28 * (i - 1)), knee, heel, toe],
                      [0.11, 0.062, 0.04, 0.007], INK, "hair")
            mesh.oval(knee, (0.071, 0.084, 0.085), GOLD, "brass", 7, 5)
            mesh.tube([heel, toe], [0.053, 0.008], CREAM, "bone", 6)


def head(mesh):
    mesh.oval((0, 0, 0), (0.36, 0.301, 0.32), BLACK, "hair", 16)
    mesh.tube([(0, -0.06, -0.25), (0, -0.18, -0.38), (0, -0.42, -0.427)],
              [0.127, 0.061, 0.006], GOLD, "brass")
    for side in (-1, 1):
        mesh.oval((0.213 * side, 0.05, -0.196), (0.174, 0.201, 0.171), COPPER, "brass")
        # Doppelt gekämmte Fühler mit weich gebogener Geißel.
        feeler = [Vector((side * (0.14 + 0.96 * u ** 1.24), 0.19 + 0.68 * sin(u * 1.9),
                          -0.045 - 0.26 * u)) for u in (i / 19 for i in range(20))]
        mesh.tube(feeler, [0.047 - i * 0.0017 for i in range(20)], GOLD, "brass", 6)
        for i in range(3, 19):
            ray = (feeler[i + 1] - feeler[i - 1]).normalized()
            fan = ray.cross(Vector((0, 0, 1))) * (0.205 * sin(pi * i / 19))
            for direction in (-1, 1):
                point = feeler[i]
                tip = point + 0.099 * ray + fan * direction
                mesh.tube([point, point.lerp(tip, 0.61), tip], [0.021, 0.015, 0.003],
                          CREAM if i % 2 else COPPER, "hair", 5)


def spot(x, z, outer, middle):
    # Konzentrische Schuppenbänder mit exzentrischem Lichtreflex.
    d = sqrt(x * x + z * z)
    if d > 1:
        return None
    if (x + 0.22) ** 2 + (z + 0.19) ** 2 < 0.02:
        return CREAM
    for radius, color in [(0.34, BLACK), (0.43, "5effec"), (0.57, "246682"),
                          (0.72, BLACK), (0.84, middle), (0.94, outer)]:
        if d < radius:
            return color
    return INK


def wing(mesh, side, rear):
    # Gemeinsamer Flügelansatz, nach außen gewellter Saum.
    def surface(u, v):
        span = 1.61 if rear else 2.43
        x = u * span * (0.99 - 0.087 * (v - 0.35) ** 2 + 0.021 * cos(14 * pi * v) * u ** 6)
        width = 0.128 + 1.72 * sin(pi * u ** 1.68) ** 0.66
        z = (0.863 * u if rear else -0.92 * u * u) + (v - 0.5) * width
        y = x * 0.086 + 0.066 * sin(pi * v) + 0.084 * sin(u * pi) + 0.035 * z
        return Vector((side * x, y, z))

    rows = 49 if rear else 61
    columns = 41
    grid = [[surface(i / (rows - 1), j / (columns - 1)) for j in range(columns)] for i in range(rows)]
    first = mesh.grid(grid, INK, "cloth", closed=False, caps=False, flip=side > 0)
    for i, row in enumerate(grid):
        u = i / (rows - 1)
        for j, p in enumerate(row):
            v = j / (columns - 1)
            contour = u + 0.027 * cos(14 * pi * v + 1.68 * u) + 0.26 * (v - 0.5) ** 2
            color = "762b65" if rear else CARMINE
            if u < 0.31 + 0.056 * cos(5 * pi * v):
                color = COPPER if v < 0.63 else INK
            if contour > 0.72:
                color = GOLD if contour < 0.78 else "512044" if contour < 0.89 else BLACK
            if i == rows - 1 or j in (0, columns - 1):
                color = CREAM if j % 4 < 2 else COPPER
            elif 0.9 < u < 0.962 and cos(16 * pi * v) > 0.25:
                color = GOLD
            if rear:
                mark = spot((abs(p.x) - 0.98) / 0.428, (p.z - 0.48) / 0.441, CARMINE, CREAM)
            else:
                mark = spot((abs(p.x) - 1.47) / 0.56, (p.z + 0.27) / 0.52, COPPER, GOLD)
            mesh.tone(first + i * columns + j, mark or color)
    for j in (0, 1, 5, 9, 33, 37, 40):
        rib = [row[j] + Vector((0, 0.007, 0)) for row in grid[::4]]
        mesh.tube(rib, [0.019 - 0.01 * i / len(rib) for i in range(len(rib))],
                  INK if j % 3 else GOLD, "hair", 5)
    if rear:
        start = surface(0.82, 0.92)
        mesh.tube([start, start + Vector((side * 0.2, 0.03, 0.35)),
                   start + Vector((side * 0.28, 0.12, 0.98))],
                  [0.142, 0.074, 0.006], "df8363", "cloth", 8, 0.23)


def mushroom(mesh):
    # Ausladender, welliger Hut. Die Lamellen sind auf der Unterseite heller.
    mesh.tube([(0, -0.12, 0), (0.065, 0.27, -0.02), (-0.041, 0.59, 0.03), (0, 0.81, 0)],
              [0.171, 0.123, 0.086, 0.119], "946467", "bone", 10)
    levels = [(0.087, 0.72), (0.53, 0.764), (0.74, 0.697), (0.755, 0.739),
              (0.683, 0.834), (0.521, 0.946), (0.293, 1.04), (0.071, 1.087)]
    tints = [COPPER, CREAM, GOLD, GOLD, "e25f34", "bf3a2f", "7c2538", "411a33"]
    rings = []
    for r, h in levels:
        ring = []
        for i in range(40):
            a = tau * i / 40
            radius = r * (1 + 0.044 * sin(3 * a) + 0.021 * sin(7 * a))
            y = h + radius * (0.068 * sin(4 * a) + 0.021 * cos(9 * a))
            ring.append(Vector((radius * sin(a), y, -radius * cos(a))))
        rings.append(ring)
    first = mesh.grid(rings, CARMINE, "bone")
    for i, color in enumerate(tints):
        for j in range(40):
            mesh.tone(first + i * 40 + j, color if j % 2 or i not in (0, 1) else "d06c4e")
    rng = Random(295)
    for i in range(15):
        p = rings[5 + i % 2][i * 13 % 40]
        r = rng.uniform(0.022, 0.063)
        mesh.oval(p, (r, r * 0.41, r), CREAM, "bone", 5, 3)


def export():
    bpy.ops.object.select_all(action="DESELECT")
    for name, draw in [("MothBody", thorax), ("MothHead", head), ("Cap", mushroom)]:
        model = Mesh()
        draw(model)
        model.build(name)
    for rear, pair in [(True, "Rear"), (False, "Fore")]:
        for side, label in [(-1, "Left"), (1, "Right")]:
            model = Mesh()
            wing(model, side, rear)
            model.build("Moth" + pair + label)
    bpy.ops.export_scene.gltf(filepath=str(ROOT.parent / "art" / "nightwood.glb"),
                              use_selection=True, export_materials="NONE", export_animations=False,
                              export_vertex_color="ACTIVE", export_active_vertex_color_when_no_material=True)


if __name__ == "__main__":
    export()
