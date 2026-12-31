"""Blender 5.3 · Gelenkteile für Moorhirsch und Eisuhu. Alle Maße in Metern."""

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

BRASS = "e8af59"
IVORY = "ffe2b2"
MOSS = "557450"
HIDE = "55463c"
PINE = "234b40"
ICE = "9bd7ed"
INK = "162437"
SNOW = "e3ecec"


def plume(mesh, a, b, normal, width, tint, band=None):
    """Gewölbte Fahne mit Kiel und einer leicht versetzten Spitze."""
    a, b = Vector(a), Vector(b)
    axis = (b - a).normalized()
    across = axis.cross(Vector(normal)).normalized()
    out = across.cross(axis)
    rows = []
    for t, size in [(0, 0.19), (0.32, 0.88), (0.64, 1), (0.77, 0.92), (0.86, 0.79), (1, 0.03)]:
        center = a.lerp(b, t) + width * (out * sin(t * 3.14) * 0.45 + across * t * t * 0.24)
        rows.append([center + width * size * (across * cos(i * tau / 6) + out * 0.22 * sin(i * tau / 6))
                     for i in range(6)])
    start = mesh.grid(rows, tint, "hair")
    if band:
        for i in range(6):
            mesh.tone(start + 18 + i, band)


def antler(mesh, side):
    # Die Augsprosse ragt über die Stirn. Die übrigen Enden bilden eine
    # offene Krone, deren äußerste Gabeln wieder nach innen zeigen.
    def branch(points, radii):
        points = [(x * side, y, z) for x, y, z in points]
        first = mesh.tube(points, radii, "d8ae80", "bone")
        for index in range(first + (len(points) - 2) * 8, first + len(points) * 8):
            mesh.tone(index, IVORY)

    branch([(0.16, 0.14, 0.04), (0.29, 0.42, 0.05), (0.51, 0.56, 0.17), (0.84, 0.61, 0.24),
            (1.11, 0.78, 0.36), (1.23, 1.06, 0.44), (1.19, 1.34, 0.31)],
           [0.105, 0.082, 0.072, 0.065, 0.057, 0.039, 0.002])
    branch([(0.26, 0.37, 0.05), (0.33, 0.48, -0.21), (0.41, 0.73, -0.36)],
           [0.067, 0.048, 0.002])
    branch([(0.53, 0.56, 0.17), (0.62, 0.73, -0.05), (0.58, 1.04, -0.19)],
           [0.064, 0.047, 0.002])
    branch([(0.85, 0.61, 0.25), (0.91, 0.89, 0.14), (0.85, 1.22, 0)], [0.062, 0.047, 0.002])
    branch([(1.07, 0.74, 0.34), (1.32, 0.79, 0.19), (1.53, 1.01, 0.03)], [0.059, 0.042, 0.002])
    branch([(1.22, 1.01, 0.41), (1.08, 1.21, 0.56), (0.97, 1.47, 0.53)], [0.045, 0.034, 0.002])
    for i in range(6):
        x = (0.33 + i * 0.14) * side
        p = Vector((x, 0.54 + 0.04 * i, 0.12 + 0.041 * i))
        tip = p + Vector((0.073 * side, -0.28 - 0.15 * sin(2 * i), 0.071))
        mesh.tube([p, p.lerp(tip, 0.44), tip], [0.038, 0.029, 0.002], MOSS, "hair", 5)
    for x, y, z in [(0.23, 0.29, 0.04), (0.93, 0.69, 0.29)]:
        mesh.oval((x * side, y, z), (0.106, 0.065, 0.102), BRASS, "brass", 10, 5)


def stag_head(mesh):
    mesh.oval((0, 0.015, -0.07), (0.272, 0.281, 0.298), HIDE, "hair")
    mesh.tube([(0, 0.1, -0.08), (0, 0, -0.28), (0, -0.16, -0.54), (0, -0.21, -0.68)],
              [0.225, 0.211, 0.137, 0.126], IVORY, "bone", 12)
    mesh.oval((0, -0.181, -0.65), (0.135, 0.075, 0.086), "2c1f1b", "dark")
    mesh.tube([(0, 0.25, -0.23), (0, 0.13, -0.44), (0, -0.1, -0.65)],
              [0.04, 0.055, 0.011], BRASS, "brass", 6)
    for side in (-1, 1):
        antler(mesh, side)
        mesh.oval((0.192 * side, 0.039, -0.272), (0.096, 0.108, 0.128), "1c2620", "dark")
        mesh.tube([(0.06 * side, 0.15, -0.39), (0.19 * side, 0.133, -0.3),
                   (0.32 * side, 0.17, -0.19)], [0.043, 0.056, 0.009], IVORY, "bone")
        for i in range(4):
            point = (side * (0.194 - 0.019 * i), -0.16 - 0.029 * i, -0.23 - 0.09 * i)
            mesh.tube([point, Vector(point) + Vector((0, -0.076, -0.032))],
                      [0.022, 0.009], "e4cc97", "bone", 6)
        ear = (0.57 * side, 0.265, 0.12)
        plume(mesh, (0.13 * side, 0.08, 0), ear, (0, 0, -1), 0.117, HIDE)
        plume(mesh, (0.13 * side, 0.08, -0.03), ear, (0, 0, -1), 0.074, "c79574")


def stag(mesh):
    rng = Random(8802)
    mesh.tube([(0, 0, 0.89), (0, 0, 0.57), (0, 0, 0.2), (0, 0.028, -0.27),
               (0, 0.084, -0.52), (0, 0.12, -0.72)], [0.16, 0.343, 0.284, 0.37, 0.371, 0.257],
              "614f42", "hair", 16, 1.25)
    mesh.tube([(0, 0.014, -0.49), (0, 0.35, -0.63), (0, 0.67, -0.73), (0, 0.805, -0.84)],
              [0.35, 0.31, 0.235, 0.19], PINE, "hair", 14)
    mesh.tube([(0, 0.09, 0.74), (0, -0.04, 0.936), (0, -0.29, 1.0)], [0.124, 0.107, 0.013],
              "c79b6a", "hair")
    for j in range(4):
        for i in range(16):
            angle = tau * (i + 0.37 * j) / 16
            outward = Vector((sin(angle), 0, cos(angle)))
            start = Vector((0, 0.11 + 0.155 * j, -0.608 - 0.039 * j)) + outward * (0.298 - j * 0.028)
            end = start + outward * rng.uniform(0.11, 0.21) + Vector((0, -rng.uniform(0.26, 0.52), 0.076))
            plume(mesh, start, end, outward, 0.085, rng.choice([MOSS, PINE, "79985c", "54876a"]))
    for side in (-1, 1):
        for i in range(13):
            x = side * (0.286 + 0.042 * cos(4 * i))
            mesh.oval((x, 0.07 + 0.09 * sin(4 * i), 0.035 + i * 0.051), (0.022, 0.022, 0.043),
                      "dbb276", "hair", 6, 4)
        mesh.tube([(0.18 * side, 0.54, -0.86), (0.32 * side, 0.42, -0.93), (0, 0.19, -1.02)],
                  0.037, BRASS, "brass")
    mesh.tube([(0, 0.2, -1.02), (0, 0.133, -1.02), (0, -0.044, -1.02), (0, -0.087, -1.02)],
              [0.05, 0.11, 0.139, 0.171], BRASS, "brass", 14)
    mesh.oval((0, -0.112, -1.02), (0.067, 0.07, 0.067), "503224", "iron")


def leg(mesh, rear, upper):
    size = 0.65 if rear else 0.61
    if upper:
        mesh.tube([(0, 0.16, 0), (0, 0, 0), (0, -0.34, 0), (0, -size, 0)],
                  [0.155, 0.207 if rear else 0.164, 0.129, 0.077], HIDE, "hair", 10)
        mesh.oval((0, -size, 0), (0.089, 0.103, 0.097), HIDE, "hair")
    else:
        mesh.tube([(0, 0, 0), (0, -0.16, -0.026), (0, -size * 0.84, 0), (0, -size, 0)],
                  [0.078, 0.065, 0.046, 0.069], "392c2a", "leather")
        for t in (0.15, 0.73):
            mesh.tube([(0, -size * t, -0.014), (0, -size * t - 0.036, -0.014)],
                      [0.084, 0.078], BRASS, "brass")


def hoof(mesh):
    for side in [-1, 1]:
        mesh.tube([(0.025 * side, 0.008, 0), (0.041 * side, -0.1, -0.047),
                   (0.051 * side, -0.157, -0.071)], [0.045, 0.052, 0.055], "2a2224", "iron", 8, 1.62)


def owl(mesh):
    mesh.oval((0, -0.035, 0), (0.577, 0.79, 0.542), "3e5b7f", "hair", 18, 12)
    rng = Random(561)
    for row in range(5):
        h = -0.38 + row * 0.176
        for i in range(18):
            angle = tau * (i + 0.5 * (row % 2)) / 18
            side = Vector((sin(angle), 0, -cos(angle)))
            foot = Vector((0, h, 0)) + side * (0.506 - h * h * 0.45)
            end = foot + Vector((0, -0.368, 0.05)) + side * (0.102 + 0.34 * h)
            color = rng.choice([SNOW, ICE, "9aa7cf"]) if cos(angle) > -0.21 else "455577"
            plume(mesh, foot, end, side, 0.153, color, "5578ad")
    for i in range(-5, 6):
        end = Vector((0.14 * i, -0.74, 1.12 - 0.023 * i * i))
        plume(mesh, (0, -0.12, 0.24), end, (0, 1, 0), 0.18, "456290", ICE)
    for side in (-1, 1):
        limb = side * 0.236
        mesh.oval((limb, -0.583, 0.047), (0.18, 0.28, 0.214), "8399bd", "hair")
        mesh.tube([(limb, -0.72, 0.094), (limb, -0.943, -0.12)], [0.087, 0.073], BRASS, "bone")
        for i in range(-1, 2):
            end = Vector((limb + i * 0.141, -0.966, -0.338 + abs(i) * 0.065))
            mesh.tube([(limb, -0.926, -0.105), end], [0.048, 0.042], "ba8652", "bone")
            mesh.tube([end, end + Vector((0, -0.031, -0.069)), end + Vector((0, -0.096, -0.083))],
                      [0.044, 0.032, 0.002], INK, "iron")


def owl_head(mesh):
    mesh.oval((0, 0, 0), (0.666, 0.564, 0.55), "43598b", "hair", 20, 12)
    for side in (-1, 1):
        center = Vector((side * 0.261, 0.018, -0.466))
        for i in range(22):
            angle = i * tau / 22
            ray = Vector((side * cos(angle), sin(angle), 0.0))
            tip = center + ray * 0.467 + Vector((0, -0.037, 0.11))
            if tip.x * side > 0.0:
                plume(mesh, center, tip, (0, 0, -1), 0.108, SNOW if i % 3 else ICE)
        mesh.oval(center, (0.219, 0.215, 0.139), INK, "dark")
        mesh.oval(center + Vector((0, 0, -0.091)), (0.131, 0.126, 0.081), "ffb73f", "brass")
        mesh.oval(center + Vector((0, 0, -0.165)), (0.063, 0.088, 0.032), "080b10", "eye")
        for i in range(6):
            top = (side * (0.63 + i * 0.023), 0.95 - 0.087 * i, 0.25 - 0.071 * i)
            plume(mesh, (side * 0.266, 0.256, -0.231), top, (0, 0, -1), 0.12, "45619a", ICE)
        for i in range(4):
            plume(mesh, (side * 0.02, 0.11, -0.59), (side * 0.76, 0.29 + i * 0.087, -0.291),
                  (0, 0, -1), 0.087, ICE if i else INK)
        mesh.tube([(0, 0.161, -0.548), (side * 0.212, 0.316, -0.473), (side * 0.475, 0.521, -0.228)],
                  [0.062, 0.036, 0.009], BRASS, "brass")
    mesh.tube([(0, 0.14, -0.454), (0, 0.009, -0.569), (0, -0.128, -0.665), (0, -0.291, -0.666)],
              [0.118, 0.099, 0.082, 0.009], BRASS, "brass", 10)
    mesh.tube([(0, 0.118, -0.55), (0, 0.289, -0.525), (0, 0.589, -0.345)],
              [0.015, 0.12, 0.001], "66dcff", "eye", 5)


def wing(mesh, side, outer):
    # Die langen Handschwingen spreizen sich nach außen. Die Armschwingen
    # überlappen sie in zwei zum Körper hin kürzer werdenden Reihen.
    normal = (0, 0.68, -0.73)
    mesh.tube([(0, 0, 0), (side * 0.36, 0.096, 0.037), (side * 0.85, 0, 0)],
              [0.153, 0.17, 0.096], "415281", "hair")
    for i in range(11):
        t = i * 0.1
        if outer:
            end = (side * (0.41 + 1.25 * t), -0.67 + 0.77 * t * t, 0.92 - 0.91 * t)
            color = "617bb4" if i % 2 == 0 else "445e93"
        else:
            end = (side * (0.06 + 0.97 * t), -0.83 + 0.16 * t, 0.78 + 0.1 * t)
            color = "768dc3"
        start = Vector((side * 0.78 * t, 0.02, -0.011))
        plume(mesh, start, end, normal, 0.153, color, ICE)
        tip = start.lerp(Vector(end), 0.68) + Vector((0, 0.022, -0.071))
        plume(mesh, start, tip, normal, 0.117, SNOW if i % 2 else ICE, "6a8aab")
        tip = start.lerp(tip, 0.66) + Vector((0, 0.019, -0.086))
        plume(mesh, start, tip, normal, 0.113, "7695bb", INK)


def export():
    def part(name, draw, *args):
        model = Mesh()
        draw(model, *args)
        model.build(name)

    bpy.ops.object.select_all(action="DESELECT")
    part("StagBody", stag)
    part("StagHead", stag_head)
    part("Hoof", hoof)
    part("OwlBody", owl)
    part("OwlHead", owl_head)
    for rear, pair in [(True, "Hind"), (False, "Fore")]:
        part(pair + "Thigh", leg, rear, True)
        part(pair + "Shin", leg, rear, False)
    for side, label in [(-1, "Left"), (1, "Right")]:
        part(label + "Wing", wing, side, False)
        part(label + "Fan", wing, side, True)
    bpy.ops.export_scene.gltf(filepath=str(ROOT.parent / "art" / "guardians.glb"),
                              use_selection=True, export_materials="NONE", export_animations=False,
                              export_vertex_color="ACTIVE", export_active_vertex_color_when_no_material=True)


if __name__ == "__main__":
    export()
