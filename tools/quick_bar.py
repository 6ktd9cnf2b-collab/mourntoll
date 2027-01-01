"""Mourntolls Inventarleiste. blender -b -t 6 -P tools/quick_bar.py"""

from math import cos, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

ART = Path(__file__).resolve().parents[1] / "art"
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 12
scene.cycles.max_bounces = 3
scene.cycles.use_denoising = True
scene.render.film_transparent = True
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.view_settings.view_transform = "Khronos PBR Neutral"
scene.world = bpy.data.worlds.new("Winter")
scene.world.color = (0.16, 0.21, 0.32)
bpy.ops.object.camera_add(location=(0, 0, 240))
scene.camera = bpy.context.object
scene.camera.data.type = "ORTHO"
scene.camera.data.clip_end = 500
origin = (0, 0)


def sun(direction, power, color):
    bpy.ops.object.light_add(type="SUN")
    light = bpy.context.object
    light.rotation_euler = Vector(direction).to_track_quat("Z", "Y").to_euler()
    light.data.energy = power
    light.data.color = color
    light.data.angle = 0.28


sun((-4, 7, 5), 6, (1, 0.84, 0.65))
sun((4, -2, 2), 3, (0.38, 0.58, 1))
sun((1, 1, 5), 0.85, (1, 0.92, 0.8))


def alloy(name, color, metal=0.55, glow=0, grain=False):
    material = bpy.data.materials.new(name)
    nodes = material.node_tree.nodes
    link = material.node_tree.links.new
    surface = nodes.get("Principled BSDF").inputs
    rgba = [v / 255 for v in bytes.fromhex(color)] + [1]
    rgba[:3] = [v**2.2 for v in rgba[:3]]
    surface["Base Color"].default_value = rgba
    surface["Metallic"].default_value = metal
    surface["Roughness"].default_value = 0.43
    surface["Emission Color"].default_value = rgba
    surface["Emission Strength"].default_value = glow
    if grain:
        texture = nodes.new("ShaderNodeTexNoise")
        texture.inputs["Scale"].default_value = 0.9
        texture.inputs["Detail"].default_value = 4
        link(nodes.new("ShaderNodeTexCoord").outputs["Object"], texture.inputs["Vector"])
        bump = nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.48
        bump.inputs["Distance"].default_value = 0.17
        link(texture.outputs["Fac"], bump.inputs["Height"])
        link(bump.outputs["Normal"], surface["Normal"])
        link(texture.outputs["Fac"], surface["Roughness"])
    return material


iron = alloy("Eisen", "393945", 0.72, grain=True)
pit = alloy("Schiefer", "110f19", 0.012, grain=True)
night = alloy("Fassung", "17131d", 0.09, grain=True)
bronze = alloy("Bronze", "75513a", 0.78, grain=True)
gold = alloy("Messing", "e9ad5e", 0.7, 0.12, True)
star = alloy("Licht", "ffdc84", 0.48, 1.45)
garnet = alloy("Granat", "9e1725", 0.5, 0.33)
steel = alloy("Stahl", "cee2f5", 0.62, 0.48)
fire = alloy("Glut", "ff5120", 0.32, 0.9)
ice = alloy("Reif", "4fcaff", 0.35, 1.4)
jade = alloy("Jade", "42e5b3", 0.5, 0.85)
amethyst = alloy("Amethyst", "b06cff", 0.4, 0.86)


def relief(points, z, depth, material, bevel=0.4):
    x, y = origin
    vertices = [(x + u, -y - v, w) for w in (z, z + depth) for u, v in points]
    n = len(points)
    faces = [list(range(n)), list(reversed(range(n, 2 * n)))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((j, i, i + n, j + n))
    if sum(u * points[(i + 1) % n][1] - v * points[(i + 1) % n][0]
           for i, (u, v) in enumerate(points)) < 0:
        faces = [tuple(reversed(f)) for f in faces]
    mesh = bpy.data.meshes.new(material.name)
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(material)
    obj = bpy.data.objects.new(material.name, mesh)
    scene.collection.objects.link(obj)
    if bevel:
        edge = obj.modifiers.new("Schliff", "BEVEL")
        edge.width = bevel
        edge.segments = 3
        edge.harden_normals = True


def plate(x, y, w, h, z, material, cut=1, bevel=0.5):
    u, v = w / 2, h / 2
    corners = [(-u + cut, -v), (u - cut, -v), (u, -v + cut), (u, v - cut),
               (u - cut, v), (-u + cut, v), (-u, v - cut), (-u, -v + cut)]
    relief([(x + a, y + b) for a, b in corners], z, 2, material, bevel)


def line(a, b, width, z, material):
    a, b = Vector(a), Vector(b)
    r = (b - a).orthogonal().normalized() * (width / 2)
    relief([a + r, b + r, b - r, a - r], z, 1.4, material, width * 0.32)


def jewel(x, y, r, z, material, sy=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=r,
        location=(origin[0] + x, -origin[1] - y, z))
    obj = bpy.context.object
    obj.scale = (1, sy, 0.6)
    obj.data.materials.append(material)


def render(name, width, height, scale):
    scene.render.resolution_x = width * scale
    scene.render.resolution_y = height * scale
    scene.camera.data.ortho_scale = width
    scene.camera.location.xy = (width / 2, -height / 2)
    scene.render.filepath = str(ART / (name + ".png"))
    bpy.ops.render.render(write_still=True)
    for obj in list(scene.objects):
        if obj.type == "MESH":
            bpy.data.objects.remove(obj, do_unlink=True)


def rim(w, h, cut, thickness, z, material):
    a, b = w / 2, h / 2
    for side in (-1, 1):
        line((-a + cut, b * side), (a - cut, b * side), thickness, z, material)
        line((a * side, -b + cut), (a * side, b - cut), thickness, z, material)
        for t in (-1, 1):
            line((side * (a - cut), t * b), (a * side, t * (b - cut)), thickness, z, material)


def rail():
    global origin
    plate(496, 52, 992, 96, 0, iron, 14)
    plate(496, 52, 987, 92, 1, bronze, 13)
    plate(496, 52, 983, 88, 2, pit, 12)
    plate(496, 27, 966, 31, 3, night, 10)
    for y, metal in [(8, gold), (10, iron), (41, bronze), (95, gold), (98, bronze)]:
        line((18, y), (974, y), 1.3, 5, metal)
    for side in (-1, 1):
        for x in (22, 280, 686, 970):
            line((x, 17), (x + side * 12, 27), 2, 6, bronze)
            line((x, 37), (x + side * 12, 27), 2, 6, bronze)
        for h in range(3):
            reach = 40 - h * 9
            line((496 + side * 9, 10 - h), (496 + side * reach, 4 + h * 3), 2, 7, gold)
            line((496 + side * reach, 4 + h * 3), (496 + side * (reach + 13), 9), 2, 7, bronze)
    for x in (22, 280, 686, 970, 496):
        y = 9 if x == 496 else 27
        jewel(x, y, 7, 7, bronze, 1.25)
        jewel(x, y, 5, 9, garnet, 1.45)
    for x in range(48, 952, 32):
        jewel(x, 9, 1.35, 6, bronze)
    # Zehn vertiefte Fassungen, die Mitte stimmt mit der Tastenreihe in hud.gd überein.
    for i in range(10):
        origin = (258 + 65 * i, 69)
        plate(0, 0, 64.8, 51, 3, iron, 5)
        plate(0, 0, 62, 48, 4, bronze, 5)
        plate(0, 0, 59, 45, 5, night, 5)
        plate(0, 0, 56, 42, 6, pit, 6)
        rim(55, 41, 5, 0.8, 8, iron)
        for k in range(8):
            angle = tau * k / 8
            radius = 15 if k % 2 == 0 else 10
            relief([(radius * cos(angle), radius * sin(angle)),
                    (4 * cos(angle - 0.55), 4 * sin(angle - 0.55)),
                    (4 * cos(angle + 0.55), 4 * sin(angle + 0.55))], 8, 1, night)
        for side in (-1, 1):
            for t in (-1, 1):
                line((side * 23, t * 22), (side * 29, t * 16), 1.4, 8, gold)
                jewel(side * 29, t * 21, 1.3, 9, bronze)
    render("quick_bar", 992, 100, 5)
    origin = (32, 25)
    rim(61, 46, 6, 3.4, 0, gold)
    rim(61, 46, 6, 1.6, 2, star)
    rim(54, 39, 4, 1.1, 1, gold)
    for side in (-1, 1):
        for t in (-1, 1):
            line((side * 19, t * 21), (side * 29, t * 11), 2.3, 2, star)
        relief([(-6, side * 23), (0, side * 17), (6, side * 23)], 3, 1, star)
    render("quick_selected", 64, 50, 5)


def loop(x, y, rx, ry, z, width, material):
    points = [(x + rx * cos(i * tau / 32), y + ry * sin(i * tau / 32)) for i in range(32)]
    for i, point in enumerate(points):
        line(points[i - 1], point, width, z, material)


def spell(i):
    if i == 0:
        for k in range(3):
            line((-18 + 5 * k, -10 - 5 * k), (8, 7), 4, 2, fire)
        jewel(5, 6, 13, 5, fire)
        jewel(6, 6, 7, 10, star)
    elif i == 1:
        loop(0, 0, 14, 14, 0, 5, fire)
        for k in range(10):
            a = tau * k / 10
            line((12 * cos(a), 12 * sin(a)), (21 * cos(a + 0.3), 21 * sin(a + 0.3)), 3, 2, star)
    elif i == 2:
        for x in (-12, 0, 12):
            relief([(x - 7, 15), (x - 4, -4), (x + 4, -21 if not x else -12), (x + 6, 15)], 1, 3, fire)
            line((x - 1, 12), (x + 1, -4), 3, 4, star)
    elif i == 3:
        for k in range(6):
            a = tau * k / 6
            line((0, 0), (21 * cos(a), 21 * sin(a)), 3, 1, ice)
            for s in (-0.3, 0.3):
                line((9 * cos(a), 9 * sin(a)), (16 * cos(a + s), 16 * sin(a + s)), 2, 2, steel)
    elif i == 4:
        loop(0, 0, 18, 18, 0, 2, gold)
        line((0, -13), (0, 13), 8, 2, jade)
        line((-13, 0), (13, 0), 8, 2, jade)
    elif i == 5:
        loop(0, 0, 14, 20, 0, 4, amethyst)
        loop(0, 0, 8, 14, 1, 2, ice)
        jewel(0, 0, 3, 2, star, 2)
    elif i == 6:
        relief([(-16, 10), (-11, 0), (-9, -11), (0, -17), (9, -11), (11, 0), (16, 10)], 2, 3, gold)
        jewel(0, 14, 5, 4, jade)
        line((-17, 9), (17, 9), 3, 6, star)
        for s in (-1, 1):
            line((s * 14, -15), (s * 20, -4), 2, 4, jade)
    else:
        relief([(0, -21), (10, -5), (0, 9), (-10, -5)], 0, 3, ice)
        line((0, -19), (0, 18), 3, 3, steel)
        for s in (-1, 1):
            line((s * 17, 5), (0, 18), 4, 2, ice)


def icons():
    global origin
    for i in range(8):
        origin = (25 + i * 50, 25)
        spell(i)
    render("quick_icons", 400, 50, 6)


rail()
icons()
