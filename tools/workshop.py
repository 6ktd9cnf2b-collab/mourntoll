"""Bauteile im Koordinatensystem des Spiels. Aufruf über die jeweiligen Blender-Skripte."""

from pathlib import Path
import math
import sys
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from characters import Mesh

ROOT = Path(__file__).resolve().parents[1]
bpy.ops.object.select_all(action="DESELECT")


class Part(Mesh):
    """Harte Kanten und kleine Fasen mit dem Farb- und Materialformat der Figuren."""

    def __init__(self):
        super().__init__()
        self.curves = []

    def smooth_mantle(self, start, caps=True):
        """Nur die Mantelflächen glätten, beide Deckflächen bleiben eben."""
        self.curves.append((start, len(self.faces) - (2 if caps else 0)))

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

    def build(self, name, occlusion=0.0):
        obj = super().build(name)
        mesh = obj.data
        smooth = [False] * len(mesh.polygons)
        if self.curves:
            # Gesimsstufen und die Flanken von Reifen behalten ihre scharfen Kanten.
            mesh.set_sharp_from_angle(angle=math.radians(42))
            for start, end in self.curves:
                smooth[start:end] = [True] * (end - start)
        mesh.polygons.foreach_set("use_smooth", smooth)
        if occlusion > 0:
            _shade_joints(obj.data, occlusion)
        return obj


def _shade_joints(mesh, reach):
    """Kurze Sichtstrahlen in Blender dunkeln Fugen ab, ohne eine zweite Textur im Spiel."""
    tree = BVHTree.FromPolygons([v.co for v in mesh.vertices], [p.vertices for p in mesh.polygons])
    # Gleichmäßig verteilte Richtungen, für alle Bauteile und Exporte identisch.
    rays = []
    for i in range(32):
        z = (2 * i + 1) / 32 - 1
        r = math.sqrt(1 - z*z)
        a = i * 2.39996323
        rays.append(Vector((r * math.cos(a), r * math.sin(a), z)))
    for v, dye in zip(mesh.vertices, mesh.color_attributes["Dye"].data):
        normal = v.normal
        origin = v.co + normal * 0.003
        blocked = 0.0
        weight = 0.0
        for ray in rays:
            cosine = ray.dot(normal)
            if cosine <= 0:
                continue
            weight += cosine
            distance = tree.ray_cast(origin, ray, reach)[3]
            if distance is not None:
                blocked += cosine * (1 - distance / reach)
        factor = 1 - 0.48 * blocked / max(0.001, weight)
        dye.color = (*(c * factor for c in dye.color[:3]), 1.0)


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
