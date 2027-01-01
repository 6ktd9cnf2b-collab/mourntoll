"""Bruchgrenzen in der Grabplatte und Knochen aus dem vorhandenen Skelett, siehe docs/blender/71.md."""

from math import cos, sin, pi
from pathlib import Path
import sys
import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, ROOT, export
from vault import Module, rotate, BRASS, GOLD
from fracture import fracture


def grave():
    pieces = []
    for side in (-1, 1):
        block = Part()
        block.box((0.19 * side, 0.079, 0), (0.378, 0.158, 0.41), "817765", "bone", bevel=0.025)
        pieces.append(block)
    # Die schrägen Fugen setzen sich über die Rückseite fort.
    levels = [(0.157, 0.157, 0.302), (0.367, 0.29, 0.301), (0.48, 0.54, 0.278),
              (0.64, 0.71, 0.286), (0.79, 0.79, 0.277)]
    # Die letzten drei Bruchstücke bilden zusammen einen elliptischen Bogen.
    # An jeder Bruchkante verwenden beide Teile dieselben Stützpunkte.
    arc = [(0.79+0.2*sin(a),0.79+0.2*sin(a),0.277*cos(a))
           for a in (i*1.54/18 for i in range(19))]
    bands = list(zip(levels, levels[1:])) + [arc[i:i+7] for i in (0,6,12)]
    for i, band in enumerate(bands):
        block = Part()
        rows = []
        for l, r, w in band:
            bevel = min(w*0.49,0.02)
            rows.append([(-w,l,-0.084), (w,r,-0.084), (w,r,0.062),
                         (w-bevel,r,0.082), (-w+bevel,l,0.082), (-w,l,0.062)])
        block.grid(rows, ("968c7b", "afa38e", "b6a992", "c0b49e")[min(3, i)], "bone")
        if i >= 4:
            block.smooth_mantle(0)
        pieces.append(block)
    cross = Module()
    for sign in (-1, 1):
        cross.box((0, 0.62, sign * 0.082), (0.068, 0.48, 0.029), "514a41", "iron")
        cross.box((0, 0.711, sign * 0.083), (0.313, 0.063, 0.032), "514a41", "iron")
        turn = rotate(sign*pi/2,"X")
        cross.profile((0,.711,sign*.096),[(-.019,.067),(.012,.065),(.019,.053)],
                      BRASS,"brass",frame=turn)
        cross.box((0,.711,sign*.117),(.058,.058,.018),GOLD,"brass",rotate(pi/4,"Z"))
    pieces.append(cross)
    fracture("Headstone", pieces, 0.57)


def bones():
    bpy.ops.import_scene.gltf(filepath=str(ROOT / "art/skeleton.glb"))
    objects = list(bpy.context.selected_objects)
    bpy.ops.object.select_all(action="DESELECT")
    skull = [o for o in objects if o.type == "MESH" and o.parent.name == "Skull"
             and o.name != "Mandible" and len(o.data.polygons) > 24]
    deps = bpy.context.evaluated_depsgraph_get()

    def model(sources, center, frame, scale):
        mesh = Part()
        points = []
        for obj in sources:
            if not obj.modifiers:
                reduce = obj.modifiers.new("Distanz", "DECIMATE")
                reduce.ratio = min(1, (620 if obj in skull else 250) / len(obj.data.polygons))
                deps.update()
            obj = obj.evaluated_get(deps)
            start = len(points)
            for vertex in obj.data.vertices:
                x, y, z = obj.matrix_world @ vertex.co
                points.append(Vector((x, z, -y)))
            mesh.faces.extend(tuple(start + j for j in face.vertices) for face in obj.data.polygons)
        unique = {tuple(sorted(face)): face for face in mesh.faces}
        mesh.faces = list(unique.values())
        mid = Vector([(min(row) + max(row)) / 2 for row in zip(*points)])
        for p in points:
            mesh.vertex(Vector(center) + frame @ ((p - mid) * scale), "e1c9a1", "bone")
        return mesh

    parts = []
    for i, bone in enumerate(["Femur_L", "Tibia_R", "Humerus_L", "Tibia_L", "Femur_R", "Humerus_R"]):
        a = i * 2.34
        axis = Matrix.Rotation(a, 3, "Y") @ Matrix.Rotation(pi / 2 + 0.08 * sin(a), 3, "Z")
        parts.append(model([bpy.data.objects[bone]], (0.13 * sin(a), 0.056 + i * 0.032,
                                                     0.14 * cos(a)), axis, 1.28))
    face = Matrix.Rotation(pi + 0.32, 3, "Y") @ Matrix.Rotation(0.21, 3, "X")
    parts.append(model([bpy.data.objects["Mandible"]], (0.08, 0.24, 0.085), face, 1.45))
    parts.append(model(skull, (0.045, 0.356, 0.024), face, 1.45))
    fracture("Ossuary", parts, 0.87)


if __name__ == "__main__":
    bones()
    grave()
    export("ossuary", animated=True)
