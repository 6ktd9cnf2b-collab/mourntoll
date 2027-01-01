"""Übernimmt die Figuren der nummerierten Blender-Szenen in ein gemeinsames Spielarchiv."""

from pathlib import Path

import bpy
import numpy as np


ROOT = Path(__file__).resolve().parents[1]
# Höhe im Spiel und bewegliche Baugruppen im lokalen Koordinatensystem.
MODELS = [
    ("black_knight", 2.54, "Langschwert"),
    ("bell_golem", 2.25, "Felsblöcke"),
    ("bridge_troll", 2.42, "Brückenpfahl"),
    ("dark_wolf", 1.18, "Fang"),
    ("giant_rat", 0.83, "Nagezähne"),
    ("thorn_widow", 1.09, "Augen"),
    ("salt_scorpion", 1.34, "Stachel"),
    ("ore_beetle", 0.93, "Geweih"),
    ("shaft_bat", 1.57, "Flughaut|Flügeladern"),
    ("bog_toad", 1.08, "Kehlsack"),
    ("shard_witch", 2.34, "Splitterkranz|Schmuck am Schleier"),
    ("chain_penitent", 2.18, "Morgenstern|Verkrusteter"),
    ("plague_reeve", 2.40, "Sichel|Schäfte|Laterne|Wicklung"),
    ("wick_mother", 2.57, "Kerzenkrone|Schäfte"),
    ("coin_eater", 1.22, "Aufgesperrter"),
    ("root_elder", 2.63, "Dornengeäst"),
    ("frost_serpent", 1.65, "Kiefer|Eiszapfen"),
    ("slag_boar", 1.38, "Keilerkopf|Hauer"),
    ("deep_kraken", 1.42, "Acht Saugarme|Tentakel"),
    ("ash_drake", 2.21, "Schwingen|Flügeladern"),
]
LIGHTS = {"Glut", "Blutlicht", "Feuerkern", "Seelenlicht", "Irrlicht", "Gift"}


def finish(material):
    # Der Stoffshader erwartet unkorrigierte Farbcodes, Rauheit und Metallanteil.
    rgb = np.power(material.diffuse_color[:3], 1 / 2.2)
    roughness = 0.15 if material.name in LIGHTS else material.roughness
    return (*rgb, 1, roughness, 1 - material.metallic)


def reduce_parts(scene, output):
    root = scene.objects[scene.name]
    pieces = [o for o in bpy.data.collections[scene.name].objects if o.type == "MESH" and o.parent == root]
    # Nur die Basismaschen ohne die Unterteilung für die Großaufnahmen übernehmen.
    # Fell und Flechten würden bei gleichmäßiger Verteilung den Körper verdrängen.
    weights = [min(15000, len(o.data.vertices)) for o in pieces]
    copies = []
    for obj, weight in zip(pieces, weights):
        part = bpy.data.objects.new(obj.name, obj.data)
        output.collection.objects.link(part)
        decimate = part.modifiers.new("Spielnetz", "DECIMATE")
        decimate.ratio = min(1.0, 11500 * weight / sum(weights) / len(obj.data.vertices))
        decimate.use_collapse_triangulate = True
        copies.append(part)
    graph = bpy.context.evaluated_depsgraph_get()
    for part in copies:
        evaluated = part.evaluated_get(graph)
        yield part.name, evaluated.data
    for part in copies:
        bpy.data.objects.remove(part, do_unlink=True)


def build(scene, output, name, height, joint):
    vertices, triangles, finishes, moving = [], [], [], []
    offset = 0
    for label, mesh in reduce_parts(scene, output):
        points = np.empty((len(mesh.vertices), 3), np.float32)
        mesh.vertices.foreach_get("co", points.ravel())
        faces = np.empty((len(mesh.loop_triangles), 3), np.int32)
        mesh.loop_triangles.foreach_get("vertices", faces.ravel())
        ids = np.empty(len(faces), np.int32)
        mesh.loop_triangles.foreach_get("material_index", ids)
        # Beim Kollabieren sehr feiner Kettenglieder können Dreiecke zusammenfallen.
        _, keep = np.unique(np.sort(faces, axis=1), axis=0, return_index=True)
        keep.sort()
        faces, ids = faces[keep], ids[keep]
        palette = np.array([finish(m) for m in mesh.materials])
        vertices.append(points)
        triangles.append(faces + offset)
        finishes.append(palette[ids])
        moving.extend([float(label[7:].startswith(tuple(joint.split("|"))))] * len(faces))
        offset += len(points)

    # Die Galerie blickt in Blender nach -Y, die Figuren im Spiel nach -Z.
    xyz = np.vstack(vertices)
    xyz[:, 2] -= xyz[:, 2].min()
    xyz *= height / xyz[:, 2].max()
    xyz[:, :2] *= -1
    data = bpy.data.meshes.new(name)
    data.from_pydata(xyz.tolist(), [], np.vstack(triangles).tolist())
    data.update()
    assert not data.validate(verbose=True), name
    data.shade_smooth()
    values = np.repeat(np.vstack(finishes), 3, axis=0).astype(np.float32)
    uv = data.uv_layers.new(name="Finish")
    uv.data.foreach_set("uv", values[:, 4:].flatten())
    assert min(moving) == 0 and max(moving) == 1, name
    mask = data.uv_layers.new(name="Joint")
    mask.data.foreach_set("uv", np.repeat(np.column_stack((moving, np.ones(len(moving)))), 3, axis=0)
                          .astype(np.float32).ravel())
    colors = data.color_attributes.new(name="Dye", type="BYTE_COLOR", domain="CORNER")
    colors.data.foreach_set("color", values[:, :4].flatten())
    model = bpy.data.objects.new(name, data)
    output.collection.objects.link(model)
    model.select_set(True)
    print(name, len(data.polygons), "Dreiecke", tuple(np.ptp(xyz, axis=0).round(2)), flush=True)


def export():
    bpy.ops.wm.open_mainfile(filepath=str(ROOT / "docs/galerien/Bestiarium/Bestiarium.blend"), load_ui=False)
    scenes = list(bpy.data.scenes)[1:]
    output = bpy.data.scenes.new("Spiel")
    bpy.context.window.scene = output
    for number, (scene, profile) in enumerate(zip(scenes, MODELS, strict=True), 1):
        assert scene.name.startswith(f"{number:02} "), scene.name
        build(scene, output, *profile)
    bpy.ops.export_scene.gltf(filepath=str(ROOT / "art/menagerie.glb"), use_selection=True,
                              export_materials="NONE", export_animations=False, export_vertex_color="ACTIVE",
                              export_active_vertex_color_when_no_material=True)


if __name__ == "__main__":
    export()
