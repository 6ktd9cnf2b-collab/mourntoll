"""Standbilder der Waffenkammer und transparente Leistenbilder in Cycles."""

from math import cos, sin, pi, tau
import sys
import bpy
from mathutils import Vector
from workshop import ROOT
from characters import FINISH

OUT = ROOT / "docs" / "galerien" / "Waffenkammer"
SCENE = bpy.context.scene
SIDE = ("Hatchet", "Greataxe", "Cleaver", "Mallet", "Maul", "Halberd", "Diamondaxe",
        "Greenaxe", "Mjolnir", "Parashu", "Rostam")
# Die Reihenfolge in den sechs Nischen ist zugleich die Lesereihenfolge der Galerie.
PLATES = [
    ("PilgrimBlade", "Dirk", "Bronze", "Greatsword", "Hatchet", "Greataxe"),
    ("Cleaver", "Mallet", "Maul", "Mace", "Pike", "Fork"),
    ("Halberd", "Blacksword", "Diamondaxe", "Firewhip", "Hrunting", "Greenaxe"),
    ("Carnwennan", "Ruyi", "Balmung", "Harpe", "Mjolnir", "Gaebolg"),
    ("Parashu", "Kusanagi", "Rostam", "Trident", "Durendal", "Gram"),
    ("Pelias", "Trishula", "Heracles", "Gungnir", "Vajra", "Excalibur"),
]
COVER = ("Firewhip", "Blacksword", "Diamondaxe")


def finish(name, color, metallic, roughness, grain):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    wire = mat.node_tree.links.new
    shader = nodes.get("Principled BSDF")
    shader.location = (420, 100)
    nodes.get("Material Output").location = (770, 100)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    noise = nodes.new("ShaderNodeTexNoise")
    noise.location = (-590, -330)
    noise.inputs["Scale"].default_value = grain
    noise.inputs["Detail"].default_value = 5
    noise.inputs["Roughness"].default_value = 0.73
    bump = nodes.new("ShaderNodeBump")
    bump.location = (155, -410)
    bump.inputs["Strength"].default_value = 0.44
    bump.inputs["Distance"].default_value = 0.006
    wire(noise.outputs["Fac"], bump.inputs["Height"])
    wire(bump.outputs["Normal"], shader.inputs["Normal"])
    patina = nodes.new("ShaderNodeValToRGB")
    patina.location = (-170, 170)
    for stop, position, factor in zip(patina.color_ramp.elements, (0.32, 0.67), (0.21, 1.28)):
        stop.position = position
        stop.color = (*(v*factor for v in color), 1)
    wire(noise.outputs["Fac"], patina.inputs["Fac"])
    wire(patina.outputs[0], shader.inputs["Base Color"])
    return mat


# Metallanteil, Rauheit, Patina, Ausrichtung der Schleifspuren und Relieftiefe.
SURFACES = {
    "iron": ("Federstahl", 0.88, 0.31, 0.85, (115, 18, 115), 0.00032),
    "brass": ("Antikbronze", 0.91, 0.36, 1.1, (110, 67, 110), 0.00044),
    "wire": ("Silberdraht", 0.89, 0.29, 0.52, (90, 90, 90), 0.00017),
    "crystal": ("Bergkristall", 0.18, 0.115, 0.12, (39, 18, 39), 0.00004),
    "enamel": ("Einlagen", 0.37, 0.205, 0.28, (71, 68, 71), 0.00013),
    "ember": ("Glut", 0.0, 0.64, 0.75, (112, 52, 112), 0.00027),
    "leather": ("Leder", 0.02, 0.57, 1.25, (187, 153, 187), 0.00155),
    "wood": ("Maserung", 0.0, 0.46, 1.34, (198, 9, 198), 0.00086),
    "cloth": ("Leinen", 0, 0.83, 0.92, (240, 168, 240), 0.0016),
    "bone": ("Bein", 0, 0.44, 0.65, (95, 11, 95), 0.00047),
}


def forged(kind):
    name, metallic, rough, patina, grain, depth = SURFACES[kind]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    wire = mat.node_tree.links.new
    shader = nodes.get("Principled BSDF")
    shader.location = (500, 140)
    nodes.get("Material Output").location = (850, 150)
    shader.inputs["Metallic"].default_value = metallic
    if kind == "crystal":
        shader.inputs["IOR"].default_value = 2.41
        shader.inputs["Transmission Weight"].default_value = 0.46
        shader.inputs["Coat Weight"].default_value = 0.36
    if kind == "enamel":
        shader.inputs["Coat Weight"].default_value = 0.42

    def node(tag, x, y):
        part = nodes.new("ShaderNode"+tag)
        part.location = (x, y)
        return part

    def noise(coords, scale, detail, x, y):
        n = node("TexNoise", x, y)
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = 0.69
        wire(coords, n.inputs["Vector"])
        return n.outputs["Fac"]

    def ramp(src, lo, hi, a, b, x, y):
        curve = node("ValToRGB", x, y)
        for stop, position, factor in zip(curve.color_ramp.elements, (lo, hi), (a, b)):
            stop.position = position
            stop.color = (factor, factor, factor, 1)
        wire(src, curve.inputs["Fac"])
        return curve.outputs[0]

    dye = node("VertexColor", -780, 450)
    dye.layer_name = "Dye"
    gamma = node("Gamma", -540, 450)
    gamma.inputs[1].default_value = 2.2
    wire(dye.outputs[0], gamma.inputs[0])
    coords = node("TexCoord", -1210, -60).outputs["Object"]
    scale = node("VectorMath", -995, -315)
    scale.operation = "MULTIPLY"
    scale.inputs[1].default_value = grain
    wire(coords, scale.inputs[0])
    fine = noise(scale.outputs[0], 1, 4, -772, -341)
    pits = noise(coords, 16, 5, -780, 61)
    mix = node("Math", -530, -90)
    mix.operation = "ADD"
    wire(fine, mix.inputs[0])
    wire(pits, mix.inputs[1])
    # Entlang der Maserung sitzen dunkle Poren und stumpfe Oxidflecken.
    wear = ramp(mix.outputs[0], 0.74, 1.22, 1-0.64*patina, 1+0.38*patina, -292, 130)
    gloss = ramp(mix.outputs[0], 0.79, 1.21, rough+0.23*patina, rough-0.105*patina, -277, -142)
    shade = node("MixRGB", 107, 235)
    shade.blend_type = "MULTIPLY"
    shade.inputs[0].default_value = 1.0
    wire(gamma.outputs[0], shade.inputs[1])
    wire(wear, shade.inputs[2])
    wire(shade.outputs[0], shader.inputs["Base Color"])
    wire(gloss, shader.inputs["Roughness"])
    bump = node("Bump", 81, -372)
    bump.inputs["Strength"].default_value = 0.54
    bump.inputs["Distance"].default_value = depth
    wire(fine, bump.inputs["Height"])
    wire(bump.outputs["Normal"], shader.inputs["Normal"])
    if kind in ("enamel", "ember"):
        wire(shade.outputs[0], shader.inputs["Emission Color"])
        shader.inputs["Emission Strength"].default_value = 2.23 if kind == "ember" else 0.09
    return mat


def assign_finishes(obj, materials):
    # Jedes Bauteil trägt im Spiel die Rauheit als Kennung in der ersten UV-Koordinate.
    mesh = obj.data
    mesh.materials.clear()
    slots = {}
    uv = mesh.uv_layers["Finish"]
    for face in mesh.polygons:
        code = round(uv.data[face.loop_start].uv[0], 3)
        if code not in slots:
            slots[code] = len(mesh.materials)
            mesh.materials.append(materials[code])
        face.material_index = slots[code]


def light(name, at, target, power, color, size, width):
    data = bpy.data.lights.new(name, "AREA")
    data.shape = "RECTANGLE"
    data.size, data.size_y = size, width
    data.energy = power
    data.color = color
    obj = bpy.data.objects.new(name, data)
    SCENE.collection.objects.link(obj)
    obj.location = at
    obj.rotation_euler = (Vector(target)-Vector(at)).to_track_quat("-Z","Y").to_euler()
    return obj


def studio(objects):
    for obj in list(SCENE.objects):
        if obj.type != 'MESH' or obj.name not in objects:
            bpy.data.objects.remove(obj, do_unlink=True)
    data = bpy.data.cameras.new("Kammer")
    cam = bpy.data.objects.new("Kammer", data)
    SCENE.collection.objects.link(cam)
    cam.location = (0,0,9)
    cam.data.type = "ORTHO"
    SCENE.camera = cam
    SCENE.render.engine = "CYCLES"
    SCENE.cycles.use_denoising = True
    SCENE.cycles.max_bounces = 4
    SCENE.cycles.samples = 20
    SCENE.render.resolution_percentage = 100
    SCENE.view_settings.view_transform = "AgX"
    SCENE.view_settings.look = "AgX - Medium High Contrast"
    SCENE.view_settings.exposure = -0.75
    SCENE.world.use_nodes = False
    SCENE.world.color = (0.105, 0.134, 0.205)
    aim = (0,0,0)
    light("Fenster", (1.7,2.4,3.8), aim, 390, (0.78,0.87,1), 4.8, 1.1)
    light("Esse", (-2.9,-1.2,1.8), aim, 145, (1,0.61,0.38), 1.8, 0.42)
    light("Stahl", (3.4,-0.5,0.95), aim, 135, (0.64,0.79,1), 2.2, 0.24)
    light("Oberlicht", (-2,2.2,1.22), aim, 215, (1,0.88,0.69), 2.6, 0.45)
    light("Spiegel", (-0.4,-2,3.6), aim, 94, (0.77,0.93,1), 4, 0.5)


def bloom():
    nodes = bpy.data.node_groups.new("Glut", "CompositorNodeTree")
    SCENE.compositing_node_group = nodes
    nodes.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    source = nodes.nodes.new("CompositorNodeRLayers")
    source.location = (-320,0)
    glow = nodes.nodes.new("CompositorNodeGlare")
    glow.inputs["Type"].default_value = "Fog Glow"
    glow.inputs["Threshold"].default_value = 1.6
    glow.inputs["Size"].default_value = 0.57
    glow.inputs["Strength"].default_value = 0.5
    end = nodes.nodes.new("NodeGroupOutput")
    end.location = (360,0)
    nodes.links.new(source.outputs["Image"], glow.inputs["Image"])
    nodes.links.new(glow.outputs["Image"], end.inputs[0])


def shot(path, pixels, width, height, samples, alpha=False):
    SCENE.camera.data.ortho_scale = width
    SCENE.render.resolution_x = pixels
    SCENE.render.resolution_y = round(pixels*height/width)
    SCENE.render.film_transparent = alpha
    SCENE.render.image_settings.file_format = "PNG" if alpha else "JPEG"
    SCENE.render.image_settings.color_mode = "RGBA" if alpha else "RGB"
    SCENE.render.image_settings.quality = 96
    SCENE.render.filepath = str(path)
    SCENE.cycles.samples = samples
    bpy.ops.render.render(write_still=True)


def pose(obj, name, center, width, height, angle, z):
    # Die reale Länge im Netz bleibt erhalten. Nur die Ausstellungsstücke
    # im Set werden für ein gemeinsames Bild ins Passepartout eingepasst.
    roll = -1.28 if name in SIDE else 0.24
    obj.rotation_euler = (0.0, roll, angle)
    rotation = obj.rotation_euler.to_matrix()
    verts = obj.data.vertices
    if name == "Firewhip":
        form = obj.data.shape_keys.key_blocks["Serpent"]
        form.value = 1
        verts = form.data
    pts = [rotation @ v.co for v in verts]
    low = Vector([min(p[i] for p in pts) for i in range(3)])
    high = Vector([max(p[i] for p in pts) for i in range(3)])
    factor = min(width/(high.x-low.x), height/(high.y-low.y))
    obj.scale = (factor,)*3
    obj.location = (center[0]-factor*(low.x+high.x)*0.5, center[1]-factor*(low.y+high.y)*0.5, z-factor*low.z)
    obj.hide_render = obj.hide_viewport = False


def atlas(objects):
    # Die ersten zwölf Felder entsprechen den alten Symbolnummern. Die
    # Startklinge liegt am Ende, die Zauber behalten ihre eigene Textur.
    order = ["Bronze", "Dirk", "Greatsword", "Hatchet", "Greataxe", "Cleaver",
             "Mallet", "Maul", "Mace", "Pike", "Fork", "Halberd"]
    order += [name for row in PLATES for name in row if name not in order and name != "PilgrimBlade"]
    order.append("PilgrimBlade")
    assert len(order) == len(set(order)) == len(objects)
    for i, name in enumerate(order):
        pose(objects[name], name, (i%6-2.5, 2.5-i//6), 0.87, 0.87, -0.74, 0)
    shot(ROOT/"art"/"weapon_icons.png", 1536, 6, 6, 20, True)


def architecture():
    stone = finish("Basalt", (0.004,0.006,0.009), 0.0, 0.69, 14)
    vault = finish("Blauschiefer", (0.004,0.011,0.024), 0.06, 0.61, 8)
    gold = finish("Mattgold", (0.19,0.097,0.031), 0.86, 0.39, 32)
    rim = finish("Brünierung", (0.052,0.036,0.018), 0.84, 0.33, 25)

    def slab(name, coords, depth, material, bevel):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([(x,y,depth) for x,y in coords], [], [tuple(range(len(coords)))])
        obj = bpy.data.objects.new(name, mesh)
        SCENE.collection.objects.link(obj)
        mesh.materials.append(material)
        obj.modifiers.new("Tiefe", "SOLIDIFY").thickness = 0.036
        edge = obj.modifiers.new("Kante", "BEVEL")
        edge.width = bevel
        edge.segments = 3

    def trace(name, coords, depth, material, radius, closed=False):
        data = bpy.data.curves.new(name, "CURVE")
        data.dimensions = "3D"
        data.bevel_depth = radius
        data.bevel_resolution = 2
        data.materials.append(material)
        path = data.splines.new("POLY")
        path.points.add(len(coords)-1)
        for p,(x,y) in zip(path.points, coords):
            p.co = (x,y,depth,1)
        path.use_cyclic_u = closed
        SCENE.collection.objects.link(bpy.data.objects.new(name,data))

    slab("Mauer", [(-5,-2),(5,-2),(5,2),(-5,2)], -0.164, stone, 0.01)
    for n in range(-3,4):
        x = n*1.12
        def arch(w, h):
            side = [(x+w, -1.14), (x+w, 0.69)]
            for j in range(1,21):
                u = j/20
                side.append((x+w*(1-u*u), 0.69+(h-0.69)*(1.26*u-0.26*u*u)))
            return side+[(2*x-a,y) for a,y in reversed(side[:-1])]

        slab("Gewände", arch(0.546,1.399), -0.13, rim, 0.013)
        slab("Nische", arch(0.498,1.325), -0.102, vault, 0.008)
        for w,h,r,mat,z in [(0.533,1.38,0.018,stone,-0.091),(0.518,1.36,0.0065,gold,-0.08),
                            (0.497,1.32,0.013,rim,-0.082),(0.465,1.253,0.003,gold,-0.084)]:
            trace("Spitzbogen", arch(w,h), z, mat,r, True)
        def ring(r,a):
            return (x+cos(a)*r, 0.633+sin(a)*r)
        for r in (0.307,0.349,0.364):
            trace("Messkreis", [ring(r,i*tau/96) for i in range(96)], -0.081, gold, 0.0026, True)
        for i in range(48):
            a = i*tau/48
            trace("Kerbe", [ring(0.31,a),ring(0.344 if i%3 else 0.412,a)], -0.082, gold, 0.003)
        for y,r in [(-1.197,0.043),(-1.265,0.012),(1.132,0.042)]:
            trace("Raute", [(x+r*cos(a*pi/2),y+1.6*r*sin(a*pi/2)) for a in range(4)],
                  -0.067, gold, 0.006, True)
        for sign in (-1,1):
            trace("Sockel", [(x+sign*0.06,-1.2),(x+sign*0.405,-1.2),(x+sign*0.456,-1.157)],
                  -0.071, gold, 0.004)
            for i in range(3):
                leaf = [(0.453,0.73),(0.414,0.973),(0.26,1.13),(0.08,1.212)]
                trace("Ranke", [(x+sign*(u+i*0.032), v+i*0.054) for u,v in leaf], -0.072, rim, 0.007)


def arrange(objects, names):
    for obj in objects.values():
        obj.hide_render = obj.hide_viewport = True
    for i, name in enumerate(names):
        x = (i-len(names)//2)*1.12
        pose(objects[name], name, (x,-0.03), 0.88, 2.10, 0.045*(-1)**i, 0.014)
    SCENE.camera.location.x = -0.56 if len(names) == 6 else 0


def render(objects):
    studio(objects)
    materials = {FINISH[key][0]: forged(key) for key in SURFACES}
    for obj in SCENE.objects:
        if obj.type == "MESH":
            obj.hide_render = obj.hide_viewport = True
            assign_finishes(obj, materials)
    proof = "--proof" in sys.argv
    if not proof:
        OUT.mkdir(exist_ok=True, parents=True)
        atlas(objects)
    architecture()
    bloom()
    if not proof:
        for i, names in enumerate(PLATES):
            arrange(objects, names)
            shot(OUT/f"tafel-{i+1}.jpg", 2880, 6.72, 2.89, 28)
    arrange(objects, COVER)
    for x, color, watts in [(-1.12,(1,0.123,0.025),3.4), (0,(1,0.28,0.11),0.92),
                             (1.12,(0.15,0.34,0.61),2.7)]:
        light("Widerschein", (x,0.32,-0.032), (x,0.32,-0.15), watts, color, 0.19, 1.24)
    # Feine glühende Fasern um die Schnur im Titelbild.
    mat = finish("Kohlenglut", (1,0.12,0.018), 0.1, 0.48, 41)
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Emission Color"].default_value = (1,0.24,0.024,1)
    shader.inputs["Emission Strength"].default_value = 3.3
    for i in range(52):
        t = i/52
        x = -1.12+0.20*sin(t*2.6*pi)+0.13*sin(i*1.6)+0.063*cos(i*0.7)
        y = -0.45+1.53*t
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.0019+0.002*(i%3), location=(x,y,0.18))
        mote = bpy.context.object
        mote.name = "Glut"
        mote.scale.y = 1.4+sin(i)
        mote.rotation_euler.z = sin(i*0.31)
        mote.data.materials.append(mat)
    if proof:
        shot(sys.argv[sys.argv.index("--proof")+1], 1200, 3.36, 2.89, 6)
        return
    shot(OUT/"esse.jpg", 2880, 3.36, 2.89, 56)
    SCENE.render.filepath = "//esse.jpg"
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = objects["Blacksword"]
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            area.spaces.active.region_3d.view_perspective = "CAMERA"
            area.spaces.active.overlay.show_overlays = False
            area.spaces.active.shading.color_type = "VERTEX"
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"Waffenkammer.blend"), compress=True)
