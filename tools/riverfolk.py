"""Blender 5.3 · Köpfe und Tracht von Jara und Ivo für Dorf und Dialoge."""

from math import cos, sin, tau
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))
from characters import Mesh
from faces import face

GOLD = "d69b45"
LINEN = "e9d8b2"
MOSS = "406a59"
FELT = "47364b"


def headdress(mesh, miller):
    # Die Haube fällt zum Haarknoten hin ab. Naht und Saum liegen
    # auf derselben gewellten Oberfläche wie der Stoff.
    def ring(r, y, angle):
        x = sin(angle)
        front = cos(angle)
        fold = 1 + 0.018 * sin(13 * angle + 31 * y) + 0.012 * cos(7 * angle)
        if miller:
            return Vector((r * x * fold, y + 0.032 * front + 0.006 * cos(3 * angle),
                           0.029 - r * front * fold * 1.42))
        return Vector((r * x * fold + (y - 0.219) * 0.35, y + 0.021 * x, -1.19 * r * front * fold))

    if miller:
        profile = [(0.081, 0.177), (0.096, 0.179), (0.101, 0.197), (0.11, 0.231),
                   (0.103, 0.258), (0.076, 0.283), (0.038, 0.293), (0.011, 0.295)]
    else:
        profile = [(0.086, 0.196), (0.108, 0.197), (0.112, 0.211), (0.111, 0.233),
                   (0.093, 0.242), (0.094, 0.269), (0.061, 0.313), (0.018, 0.33)]
    angles = [tau * i / 56 for i in range(56)]
    first = mesh.grid([[ring(r, y, a) for a in angles] for r, y in profile],
                      LINEN if miller else FELT, "cloth")
    for j in range(56):
        mesh.tone(first + j + 56, MOSS if miller else "251e31")
        mesh.tone(first + j + 112, "cbbb8b" if miller else "694858")
    for index in (1, 3):
        r, y = profile[index]
        edge = [ring(r + 0.001, y, a) for a in angles + [tau]]
        mesh.tube(edge, 0.0023, GOLD if index == 1 else ("92683d" if miller else "1c1c24"), "brass", 5)
    for i in range(32):
        angle = tau * i / 32
        a = ring(profile[2][0] + 0.002, profile[2][1], angle)
        b = ring(profile[2][0] + 0.002, profile[2][1] + 0.007, angle + 0.08)
        mesh.tube([a, b], 0.0014, MOSS if miller else GOLD, "cloth", 4)


def plaits(mesh):
    for side in (-1, 1):
        for strand, color in enumerate(("9f6738", "d5a45f", "a77b54")):
            path = []
            for i in range(34):
                t = i / 33
                a = tau * (strand / 3 + t * 3.4)
                x = 0.079 + 0.019 * sin(t * 3.2) + 0.009 * cos(a)
                path.append(Vector((side * x, 0.142 - t * 0.171, 0.019 - t * 0.086 + 0.009 * sin(a))))
            mesh.tube(path, [0.012 - 0.005 * i / 33 for i in range(34)], color, "hair", 7)
        mesh.oval((0.078 * side, -0.024, -0.064), (0.019, 0.012, 0.021), MOSS, "cloth")
        mesh.oval((0.08 * side, -0.026, -0.082), (0.007, 0.007, 0.005), GOLD, "brass", 8, 5)


def pin(mesh):
    at = Vector((-0.076, 0.201, -0.097))
    mesh.oval(at, (0.021, 0.021, 0.012), GOLD, "brass", 15, 8)
    mesh.oval(at + Vector((0, 0, -0.009)), (0.015, 0.015, 0.006), "2e2732", "iron")
    for i in range(8):
        a = tau * i / 8
        tip = at + Vector((0.013 * sin(a), 0.013 * cos(a), -0.014))
        mesh.tube([at + Vector((0, 0, -0.016)), tip], [0.0036, 0.001], GOLD, "brass", 5)


def export():
    bpy.ops.object.select_all(action="DESELECT")
    for role in ["Miller", "Sexton"]:
        mesh = Mesh()
        face(mesh, role)
        headdress(mesh, role == "Miller")
        if role == "Miller":
            plaits(mesh)
        else:
            pin(mesh)
        mesh.build(role + "Face")
    bpy.ops.export_scene.gltf(filepath=str(ROOT.parent / "art" / "riverfolk.glb"), use_selection=True,
                              export_materials="NONE", export_animations=False, export_vertex_color="ACTIVE",
                              export_active_vertex_color_when_no_material=True, export_morph=True)


if __name__ == "__main__":
    export()
