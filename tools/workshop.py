"""Bauteile im Koordinatensystem des Spiels. Aufruf über die jeweiligen Blender-Skripte."""

from pathlib import Path
import math
import sys
import bpy
from mathutils import Matrix, Vector
from characters import Mesh

ROOT = Path(__file__).resolve().parents[1]
bpy.ops.object.select_all(action="DESELECT")


class Part(Mesh):
    """Harte Kanten und kleine Fasen mit dem Farb- und Materialformat der Figuren."""

    def box(self, at, size, tint, kind="leather", rotation=None, bevel=0.01):
        x, y, z = (s / 2 for s in size)
        r = min(bevel, min(x, y, z) * 0.6)
        center = Vector(at)
        frame = rotation if rotation is not None else Matrix.Identity(3)
        rows = []
        levels = [(-y, r), (-y + r, 0), (y - r, 0), (y, r)] if r else [(-y, 0), (y, 0)]
        for h, inset in levels:
            a, b = x - inset, z - inset
            corner = r - inset * 0.6
            rim = [(-a + corner, -b), (a - corner, -b), (a, -b + corner), (a, b - corner),
                   (a - corner, b), (-a + corner, b), (-a, b - corner), (-a, -b + corner)]
            rows.append([center + frame @ Vector((u, h, v)) for u, v in (rim if r else rim[::2])])
        self.grid(rows, tint, kind)

    def build(self, name):
        obj = super().build(name)
        for face in obj.data.polygons:
            face.use_smooth = False
        return obj


def export(stem, animated=False):
    """Nur die ausgewählten Modelle, ohne Licht und Kamera, in die Spielbibliothek schreiben."""
    bpy.ops.export_scene.gltf(
        filepath=str(ROOT / "art" / (stem + ".glb")), use_selection=True,
        export_materials="NONE", export_animations=animated, export_animation_mode="SCENE",
        export_anim_scene_split_object=False,
        export_vertex_color="ACTIVE", export_active_vertex_color_when_no_material=True)
    if "--preview" in sys.argv:
        preview(stem)


def preview(stem):
    """Blender-Vergleich aus 30° Höhe. Die Teile werden nur für das Bild angeordnet."""
    scene = bpy.context.scene
    scene.frame_set(1)
    subjects = [o for o in bpy.context.selected_objects if not o.animation_data]
    for obj in scene.objects:
        obj.hide_render = obj not in subjects
    ink = bpy.data.materials.new("Dye")
    ink.use_nodes = True
    nodes = ink.node_tree.nodes
    color = nodes.new("ShaderNodeVertexColor")
    color.layer_name = "Dye"
    gamma = nodes.new("ShaderNodeGamma")
    gamma.inputs[1].default_value = 2.2
    ink.node_tree.links.new(color.outputs[0], gamma.inputs[0])
    ink.node_tree.links.new(gamma.outputs[0], nodes.get("Principled BSDF").inputs[0])
    frame = Vector((-0.55, 1, -0.66)).to_track_quat("-Z", "Y")
    cols = math.ceil(math.sqrt(len(subjects) * 1.0))
    rows = math.ceil(len(subjects) / cols)
    for i, obj in enumerate(sorted(subjects, key=lambda o: o.name)):
        obj.data.materials.append(ink)
        mid = sum((Vector(v) for v in obj.bound_box), Vector()) / 8
        obj.scale *= 0.68 / max(obj.dimensions)
        slot = (i % cols - (cols - 1) / 2, (rows - 1) / 2 - i // cols, 0)
        obj.location = frame @ Vector(slot) - mid * obj.scale.x
    bpy.ops.object.camera_add(location=frame @ Vector((0, 0, 10)), rotation=frame.to_euler())
    scene.camera = bpy.context.object
    scene.camera.data.type = "ORTHO"
    scene.camera.data.ortho_scale = max(cols, rows)
    bpy.ops.object.light_add(type="SUN", rotation=(0.6, -0.42, -0.5))
    bpy.context.object.data.energy = 3.2
    scene.world.color = (0.17, 0.18, 0.21)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 5
    scene.render.resolution_percentage = 100
    scene.render.resolution_x = min(1440, cols * 420)
    scene.render.resolution_y = round(scene.render.resolution_x * rows / cols)
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 91
    scene.render.filepath = str(ROOT / "docs" / "blender" / (stem + ".jpg"))
    bpy.ops.render.render(write_still=True)
