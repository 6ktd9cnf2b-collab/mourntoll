"""Blender 5.3 · Anbauteile für die beweglichen Gelenke in Mourntoll."""

from functools import lru_cache
from math import cos, sin, tau, pi
from pathlib import Path
import sys

import bpy
from mathutils import Vector

# Erste UV-Koordinate wie in art/sculpture.gd, zweite im glTF nach V-Umkehr.
FINISH = {
    "skin": (0.67, 0), "eye": (0.29, 0), "hair": (0.73, 0),
    "bone": (0.62, 0), "dark": (0.81, 0), "leather": (0.58, 0), "cloth": (0.88, 0),
    "iron": (0.398, 0.56), "brass": (0.326, 0.65),
}


@lru_cache(maxsize=256)
def rgb(code):
    return tuple(value / 255 for value in bytes.fromhex(code))


class Mesh:
    """Ein Teil pro Gelenk. Im Modell liegen die Augen vorn bei negativem Z."""

    def __init__(self):
        self.vertices = []
        self.faces = []
        self.colors = []
        self.finishes = []
        self.shapes = {}

    def vertex(self, point, tint, kind="skin"):
        self.vertices.append(tuple(point))
        self.colors.append(rgb(tint) if isinstance(tint, str) else tuple(tint))
        self.finishes.append(FINISH[kind])
        return len(self.vertices) - 1

    def tone(self, index, tint):
        self.colors[index] = rgb(tint) if isinstance(tint, str) else tuple(tint)

    def is_bone(self, index):
        return self.finishes[index] == FINISH["bone"]

    def finish(self, index, kind):
        self.finishes[index] = FINISH[kind]

    def grid(self, rows, tint, kind="skin", closed=True, caps=True, flip=False):
        first = len(self.vertices)
        n = len(rows[0])
        start = len(self.faces)
        for i, row in enumerate(rows):
            assert len(row) == n
            for point in row:
                self.vertex(point, tint, kind)
            if i:
                for j in range(n if closed else n - 1):
                    a = first + (i - 1) * n + j
                    b = first + (i - 1) * n + (j + 1) % n
                    self.faces.append((a, a + n, b + n, b))
        if caps and closed:
            last = len(self.vertices) - n
            self.faces.append(tuple(range(first, first + n)))
            self.faces.append(tuple(reversed(range(last, last + n))))
        if flip:
            self.faces[start:] = [f[::-1] for f in self.faces[start:]]
        return first

    def tube(self, points, radii, tint, kind="skin", sides=8, flat=1.0):
        points = list(map(Vector, points))
        if isinstance(radii, (int, float)):
            radii = [radii] * len(points)
        rows = []
        # Den Querschnitt längs der Kurve weiterführen, auch bei engen Bögen.
        u = None
        for i, center in enumerate(points):
            axis = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
            if u is None or abs(axis.dot(u)) > 0.99:
                u = axis.orthogonal()
            u = (u - axis * axis.dot(u)).normalized()
            v = u.cross(axis)
            rows.append([center + radii[i] * (cos(j * tau / sides) * u + flat * sin(j * tau / sides) * v)
                         for j in range(sides)])
        return self.grid(rows, tint, kind)

    def oval(self, center, scale, tint, kind="skin", sides=12, rings=8):
        rows = []
        x, y, z = center
        for i in range(rings):
            b = (i / (rings - 1) - 0.5) * (pi - 0.11)
            rows.append([(x + scale[0] * sin(j * tau / sides) * cos(b), y + scale[1] * sin(b),
                          z - scale[2] * cos(j * tau / sides) * cos(b)) for j in range(sides)])
        return self.grid(rows, tint, kind)

    def build(self, name):
        data = bpy.data.meshes.new(name)
        # Godot Y oben, Blender Z oben. Der glTF-Export dreht dies zurück.
        data.from_pydata([(x, -z, y) for x, y, z in self.vertices], [], self.faces)
        data.update()
        assert not data.validate(verbose=True), name
        uv = data.uv_layers.new(name="Finish")
        layer = data.color_attributes.new(name="Dye", type="BYTE_COLOR", domain="POINT")
        for value, color in zip(layer.data, self.colors):
            # Gleiche normierte Farbcodes wie beim SurfaceTool im Spiel.
            value.color = (*color, 1)
        for loop in data.loops:
            roughness, metal = self.finishes[loop.vertex_index]
            uv.data[loop.index].uv = (roughness, 1 - metal)
        for polygon in data.polygons:
            polygon.use_smooth = len(polygon.vertices) <= 4
        obj = bpy.data.objects.new(name, data)
        bpy.context.collection.objects.link(obj)
        if self.shapes:
            obj.shape_key_add(name="Basis")
            for key, positions in self.shapes.items():
                target = obj.shape_key_add(name=key, from_mix=False)
                target.value = 0.0
                for i, (x, y, z) in positions.items():
                    target.data[i].co = (x, -z, y)
        obj.select_set(True)
        print(name, len(data.loop_triangles), "Dreiecke", tuple(round(d, 4) for d in obj.dimensions))
        return obj


def export():
    sys.dont_write_bytecode = True
    folder = Path(__file__).resolve().parent
    sys.path.insert(0, str(folder))
    from faces import face, revenant
    from harness import breastplate, equipment, pauldron
    from headgear import cap, death_mask, helmet, hood, mantle

    def make(name, model, *args):
        part = Mesh()
        model(part, *args)
        part.build(name)

    bpy.ops.object.select_all(action="DESELECT")
    for role in ("Pilgrim", "Smith", "Merchant", "Elder"):
        make(role + "Face", face, role)
    make("Revenant", revenant)
    make("PilgrimHood", hood)
    make("PilgrimCap", cap)
    make("PilgrimMask", death_mask)
    for role in ("Pilgrim", "Warden", "Sovereign"):
        make(role + "Breast", breastplate, role)
        make(role + "Helm", helmet, role)
        make(role + "Mantle", mantle, role)
        make(role + "Right", pauldron, role, -1)
        make(role + "Left", pauldron, role, 1)
    for item in ("plate", "mail", "jerkin"):
        make(item.title(), equipment, item)
    target = folder.parent / "art" / "characters.glb"
    bpy.ops.export_scene.gltf(filepath=str(target), use_selection=True, export_materials="NONE",
                              export_animations=False,
                              export_vertex_color="ACTIVE", export_active_vertex_color_when_no_material=True)


if __name__ == "__main__":
    export()
