"""Erzeugt die steinerne Trauernde der Vorkrypta mit Blender 5.3."""

from math import cos, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

STONE = (0.46, 0.398, 0.316)
PALE = (0.61, 0.56, 0.455)
DARK = (0.16, 0.135, 0.10)
BRASS = (0.54, 0.285, 0.074)
vertices, faces, colors = [], [], []


def shell(rows, tone=STONE, closed=True):
    """Verbinde Querschnitte mit konsistenter Außenfläche."""
    first = len(vertices)
    count = len(rows[0])
    for row in rows:
        vertices.extend(row)
        colors.extend([(*tone, 1)] * count)
    for i in range(len(rows) - 1):
        for j in range(count if closed else count - 1):
            a = first + i * count + j
            b = first + i * count + (j + 1) % count
            faces.append((a, b, b + count, a + count))
    if closed:
        last = len(vertices) - count
        faces.append(tuple(reversed(range(first, first + count))))
        faces.append(tuple(range(last, last + count)))


def tube(profile, tone=STONE, sides=10, flat=1.0):
    """Geschwungenes Profil um die Mittellinie, mit abgeplatteten Federn."""
    rows = []
    points = [Vector(p[:3]) for p in profile]
    for i, (center, point) in enumerate(zip(points, profile)):
        axis = (points[min(len(points) - 1, i + 1)] - points[max(0, i - 1)]).normalized()
        ref = Vector((0, 1, 0)) if abs(axis.y) < 0.95 else Vector((1, 0, 0))
        u = ref.cross(axis).normalized()
        v = axis.cross(u)
        rows.append([center + point[3] * (u * cos(a * tau / sides) + flat * v * sin(a * tau / sides))
                     for a in range(sides)])
    shell(rows, tone)


def drape(profile, pleats, fold, tone=STONE, sides=48):
    rows = []
    for z, x, y, width, depth in profile:
        row = []
        for i in range(sides):
            a = tau * i / sides
            wave = sin(pleats * a + 1.6 * z + sin(3 * a)) + 0.46 * sin(7 * a - 2 * z)
            r = 1 + fold * wave
            row.append((x + width * cos(a) * r, y + depth * sin(a) * r, z))
        rows.append(row)
    shell(rows, tone)


def wing(side):
    # Die Schwungfedern setzen am Flügelbug an. Jede Reihe überlappt
    # die längere dahinter. Die beiden Flügel sind leicht gegeneinander versetzt.
    tube([(side * 0.12, 0.19, 1.41, 0.105), (side * 0.34, 0.167, 1.82, 0.168),
          (side * 0.55, 0.10, 2.27, 0.151), (side * 0.72, 0.03, 2.49, 0.097),
          (side * 0.845, -0.06, 2.66 + side * 0.058, 0.007)], STONE, 14, 0.54)
    for row in range(3):
        for i in range(13 - 2 * row):
            t = i / (12 - 2 * row)
            x = side * (0.25 + 0.50 * t)
            z = 1.64 + 0.87 * t + side * 0.05 * t
            length = (0.82 + 0.85 * sin(t * pi) + 0.18 * cos(i * 3.1)) * (1 - 0.33 * row)
            y = 0.218 - 0.21 * t - 0.052 * row
            tone = tuple(c * (0.66 + 0.16 * row + 0.09 * sin(i * 2.4)) for c in PALE)
            radius = (0.088 - 0.01 * row) * (1.0 - 0.31 * t)
            profile = []
            for u, scale in [(0, 0.1), (0.13, 0.9), (0.34, 1), (0.72, 0.73), (0.93, 0.38), (1, 0.028)]:
                bend = side * (0.26 * sin(u * 2.45) - 0.14 * u * u)
                profile.append((x + bend, y - 0.14 * u, z - length * u, radius * scale))
            tube(profile, tone, 10, 0.39)
            tube([(px, py - r * 0.38, pz, 0.069 * r) for px, py, pz, r in profile], PALE, 6)


def mourning():
    drape([(0, 0, 0, 0.38, 0.20), (0.08, 0, 0, 0.366, 0.21),
           (0.40, 0.03, 0, 0.30, 0.17), (0.76, 0.047, 0, 0.225, 0.18),
           (1, 0.028, 0, 0.235, 0.15), (1.22, 0, 0, 0.174, 0.131),
           (1.43, -0.02, -0.04, 0.222, 0.168), (1.60, 0, -0.05, 0.28, 0.14),
           (1.72, 0, -0.028, 0.208, 0.14), (1.79, 0, -0.03, 0.086, 0.09)], 13, 0.133)
    # Der Kopf ist über das Schwert gesenkt. Ein dunkler Saum umschließt das Gesicht.
    drape([(1.60, 0, -0.05, 0.308, 0.185), (1.70, 0, -0.04, 0.253, 0.21),
           (1.81, 0, -0.066, 0.211, 0.18), (2.03, 0, -0.092, 0.175, 0.165),
           (2.124, 0, -0.086, 0.14, 0.148), (2.185, 0, -0.074, 0.061, 0.091),
           (2.202, 0, -0.035, 0.012, 0.027)], 8, 0.068)
    tube([(0, -0.215, 1.725, 0.065), (0, -0.211, 1.934, 0.161),
          (0, -0.204, 2.103, 0.086)], DARK, 22, 0.48)
    drape([(1.776, 0, -0.282, 0.034, 0.021), (1.814, 0, -0.274, 0.07, 0.044),
           (1.9, 0, -0.252, 0.112, 0.089), (1.951, 0, -0.252, 0.112, 0.079),
           (2.01, 0, -0.244, 0.094, 0.082), (2.056, 0, -0.23, 0.034, 0.04)], 0, 0, PALE, 20)
    tube([(0, -0.337, 1.91, 0.017), (0, -0.361, 1.858, 0.022),
          (0, -0.345, 1.852, 0.005)], PALE)
    tube([(-0.034, -0.317, 1.824, 0.002), (0, -0.326, 1.823, 0.007),
          (0.034, -0.317, 1.824, 0.002)], DARK)
    for s in (-1, 1):
        wing(s)
        tube([(s * 0.017, -0.337, 1.898, 0.002), (s * 0.049, -0.336, 1.892, 0.007),
              (s * 0.082, -0.311, 1.907, 0.002)], DARK)
        tube([(s * 0.30, -0.08, 1.59, 0.053), (s * 0.174, -0.24, 1.78, 0.064),
              (s * 0.145, -0.29, 1.965, 0.043), (s * 0.099, -0.296, 2.063, 0.046),
              (0, -0.272, 2.11, 0.041)], PALE)
        tube([(s * 0.176, -0.026, 1.652, 0.109), (s * 0.271, -0.04, 1.57, 0.13),
              (s * 0.313, -0.08, 1.32, 0.099), (s * 0.30, -0.168, 1.229, 0.113),
              (s * 0.14, -0.302, 1.389, 0.074)], STONE, 18)
        # Ärmel fallen in langen Bögen von den Handgelenken.
        drape([(0.49, s * 0.31, -0.052, 0.017, 0.03), (0.89, s * 0.32, -0.11, 0.089, 0.119),
               (1.20, s * 0.291, -0.167, 0.102, 0.145),
               (1.37, s * 0.173, -0.254, 0.078, 0.099)], 7, 0.18, STONE, 28)
        level = 1.414 + s * 0.044
        tube([(s * 0.16, -0.293, 1.376, 0.073), (s * 0.073, -0.349, level, 0.063),
              (s * 0.015, -0.361, level, 0.042)], PALE)
        for i in range(4):
            h = level + 0.018 * (i - 1.5)
            tube([(s * 0.062, -0.375, h, 0.013), (0, -0.412, h, 0.012),
                  (-s * 0.031, -0.384, h - 0.008, 0.008)], PALE, 6)
    tube([(0, -0.361, 0.08, 0.002), (0, -0.361, 0.976, 0.081),
          (0, -0.361, 1.251, 0.091)], PALE, 4, 0.33)
    tube([(0, -0.361, 1.203, 0.031), (0, -0.361, 1.504, 0.034),
          (0, -0.361, 1.557, 0.062), (0, -0.361, 1.62, 0.012)], BRASS)
    tube([(i * 0.081, -0.361, 1.252 - 0.007 * i * i, 0.042 if i % 3 == 0 else 0.027)
          for i in range(-3, 4)], BRASS, 8)
    for radius in (0.344, 0.375):
        tube([(radius * cos(a * tau / 64), 0.151, 1.965 + radius * sin(a * tau / 64), 0.014)
              for a in range(65)], BRASS, 7)


def export():
    mesh = bpy.data.meshes.new("Mourner")
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    assert not mesh.validate(), "Ungültige Geometrie"
    layer = mesh.color_attributes.new(name="Stone", type="BYTE_COLOR", domain="POINT")
    for value, color in zip(layer.data, colors):
        value.color = color
    for polygon in mesh.polygons:
        polygon.use_smooth = len(polygon.vertices) <= 4
    obj = bpy.data.objects.new("Mourner", mesh)
    bpy.context.collection.objects.link(obj)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    target = Path(__file__).resolve().parents[1] / "art" / "mourner.glb"
    bpy.ops.export_scene.gltf(filepath=str(target), use_selection=True, export_materials="NONE",
                              export_vertex_color="ACTIVE", export_active_vertex_color_when_no_material=True)


if __name__ == "__main__":
    mourning()
    export()
