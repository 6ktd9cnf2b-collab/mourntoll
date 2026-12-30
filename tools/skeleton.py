"""BodyParts3D 4.0 → starre Einzelknochen. Quelle, Lizenz und Aufruf in docs/skelett.md."""

from hashlib import file_digest
from pathlib import Path
import sys
from zipfile import ZipFile

import bmesh
import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
sys.path.insert(0, str(FOLDER))
from characters import Mesh

SOURCE = "ac7d9ab0b3d75b4c75445f0f39e3782f309bbb321d2191f449773107ae504793"
CREDIT = ("BodyParts3D, © The Database Center for Life Science licensed under CC Attribution 4.0 International. "
          "https://dbarchive.biosciencedbc.jp/en/bodyparts3d/ https://creativecommons.org/licenses/by/4.0/ "
          "Adapted for Mourntoll: simplified geometry, separated coccyx, added ossicles, pivots and colours.")
IVORY = "eee0bf"


def read_part(archive, mesh, number, tint=IVORY):
    # Die Quelle blickt in Blender nach −Y. Eine halbe Drehung erhält die Körperseiten.
    vertices, faces = [], []
    with archive.open(f"isa_BP3D_4.0_obj_99/FJ{number}.obj") as obj:
        for line in obj:
            if line.startswith(b"v "):
                x, y, z = map(float, line.split()[1:])
                vertices.append((-x, z, y))
            elif line.startswith(b"f "):
                faces.append(tuple(int(v.split(b"/")[0]) - 1 for v in line.split()[1:]))
    # Isolierte Splitter der Segmentierung würden den Drehpunkt verschieben,
    # etwa auf der Gegenseite des siebten rechten Rippenknorpels.
    adjacent = [set() for _ in vertices]
    for face in faces:
        for i in face:
            adjacent[i].update(face)
    indices = {}
    for start in range(len(vertices)):
        if not adjacent[start]:
            continue
        component = set()
        todo = [start]
        while todo:
            i = todo.pop()
            if adjacent[i]:
                component.add(i)
                todo.extend(adjacent[i])
                adjacent[i].clear()
        if len(component) >= 16:
            for i in sorted(component):
                indices[i] = mesh.vertex(vertices[i], tint, "bone")
    mesh.faces.extend(tuple(indices[i] for i in face) for face in faces if face[0] in indices)


def joint(name, x, y, z):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.empty_display_size = 0.02
    obj.select_set(True)
    # Gelenkzentren im selben Millimeterraum wie die Knochen, Sohlen auf Z = 0.
    obj.location = Vector((x, -z, y + 70)) / 1000
    return obj


def split_tail(data, tail):
    # FJ3393 enthält das Steißbein. Die Trennebene liegt in der Einschnürung.
    bm = bmesh.new()
    bm.from_mesh(data)
    result = bmesh.ops.bisect_plane(
        bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces),
        plane_co=(0, 0, 815), plane_no=(0, 0, 1), clear_outer=tail, clear_inner=not tail)
    edges = [e for e in result["geom_cut"] if isinstance(e, bmesh.types.BMEdge) and e.is_boundary]
    bmesh.ops.triangle_fill(bm, edges=edges, use_dissolve=False)
    bm.to_mesh(data)
    bm.free()


def bone(parent, name, mesh):
    obj = mesh.build(name)
    obj.parent = parent
    if name in ("Sacrum", "Coccyx"):
        split_tail(obj.data, name == "Coccyx")
    # Kleine Hand-, Fuß- und Gesichtsknochen behalten ihre Kontur.
    count = len(obj.data.polygons)
    if count > 600:
        modifier = obj.modifiers.new("Spielform", "DECIMATE")
        modifier.ratio = max(0.32, 490 / count)


def ossicles(head, suffix, side):
    # Vereinfachte Gehörknöchelchen im Schläfenbein. Maße in Millimetern.
    def p(x, h, z=0):
        return (side * (48 + x), 1508 + h, -83 + z)

    hammer = Mesh()
    hammer.oval(p(2, 3), (1.2, 1.5, 1.2), IVORY, "bone")
    hammer.tube([p(2, 3), p(2.5, 0), p(2, -3.8, 1)], [1, .72, .35], IVORY, "bone")
    bone(head, "Malleus" + suffix, hammer)
    anvil = Mesh()
    anvil.tube([p(-.5, 2, 4), p(.5, 3, 1), p(.5, 1, 1), p(-.5, -2, 1)],
               [.35, 1.45, .85, .45], IVORY, "bone")
    bone(head, "Incus" + suffix, anvil)
    stirrup = Mesh()
    stirrup.tube([p(-3.5, -2, 0), p(-2.2, -2, 0), p(-.5, -2, 1), p(-2.2, -2, 2),
                  p(-3.5, -2, 2)], .27, IVORY, "bone")
    stirrup.oval(p(-3.5, -2, 1), (.24, .65, 1.48), IVORY, "bone")
    bone(head, "Stapes" + suffix, stirrup)


def assemble(archive):
    def part(parent, name, *numbers):
        mesh = Mesh()
        for number in numbers:
            read_part(archive, mesh, number, "fff4d8" if number < 1300 else IVORY)
        bone(parent, name, mesh)

    def series(parent, prefix, numbers, suffix="", start=1):
        for i, number in enumerate(numbers, start):
            part(parent, f"{prefix}{i}{suffix}", number)

    pelvis = joint("Pelvis", 0, 811, -79)
    chest = joint("Thorax", 0, 915, -60)
    head = joint("Skull", 0, 1473, -67)
    part(pelvis, "Sacrum", 3393)
    part(pelvis, "Coccyx", 3393)
    series(chest, "C", [3176, 3177, 3161, 3164, 3167, 3170, 3172])
    series(chest, "T", [3158, 3160, 3163, 3166, 3169, 3171, 3173, 3174, 3175, 3154, 3155, 3156])
    series(chest, "L", [3157, 3159, 3162, 3165, 3168])
    part(chest, "Sternum", 3290, 3178, 3153)
    part(chest, "Hyoid", 3201)
    part(head, "Frontal", 3200)
    part(head, "Ethmoid", 3199)
    part(head, "Occipital", 3309)
    part(head, "Sphenoid", 3394)
    part(head, "Vomer", 3395)
    part(head, "Mandible", 3289, *range(1254, 1261), *range(1268, 1275))

    # FJ-Nummern der linken und rechten Seite laut isa_element_parts.txt.
    for index, suffix in enumerate(["_L", "_R"]):
        s = 2 * index - 1
        arm = joint("Arm" + suffix, s * 161, 1314, -78)
        forearm = joint("Forearm" + suffix, s * 210, 1040, -70)
        hand = joint("Hand" + suffix, s * 253, 807, -116)
        thigh = joint("Thigh" + suffix, s * 87, 811, -79)
        shin = joint("Shin" + suffix, s * 72, 373, -83)
        foot = joint("Foot" + suffix, s * 72, -0.5, -73)

        def pair(parent, name, left, right):
            part(parent, name + suffix, (left, right)[index])

        def row(parent, name, left, right, start=1):
            series(parent, name, (left, right)[index], suffix, start)

        pair(head, "Temporal", 3281, 3386)
        pair(head, "Parietal", 3274, 3380)
        pair(head, "Zygomatic", 3287, 3392)
        pair(head, "Palatine", 3273, 3379)
        pair(head, "Nasal", 3272, 3378)
        pair(head, "Lacrimal", 3265, 3371)
        pair(head, "InferiorConcha", 3263, 3369)
        first = 1261 + 14 * index
        part(head, "Maxilla" + suffix, (3269, 3375)[index], *range(first, first + 7))
        ossicles(head, suffix, s)
        ribs = ([3228, 3229, 3230, 3231, 3232, 3233, 3234, 3235, 3236, 3225, 3226, 3227],
                [3334, 3336, 3338, 3340, 3342, 3344, 3346, 3347, 3348, 3330, 3331, 3332])[index]
        cartilage = ([3239, 3242, 3245, 3248, 3251, 3254, 3255], range(3333, 3346, 2))[index]
        for i, number in enumerate(ribs):
            part(chest, f"Rib{i+1}{suffix}", number, *cartilage[i:i+1])
        pair(chest, "Clavicle", 3237, 3362)
        pair(chest, "Scapula", 3279, 3384)
        pair(arm, "Humerus", 3262, 3368)
        pair(forearm, "Radius", 3277, 3349)
        pair(forearm, "Ulna", 3286, 3391)
        pair(hand, "Scaphoid", 3278, 3383)
        pair(hand, "Lunate", 3268, 3374)
        pair(hand, "Triquetrum", 3285, 3390)
        pair(hand, "Pisiform", 3276, 3382)
        pair(hand, "Trapezium", 3283, 3388)
        pair(hand, "Trapezoid", 3284, 3389)
        pair(hand, "Capitate", 3257, 3361)
        pair(hand, "Hamate", 3261, 3367)
        row(hand, "Metacarpal", range(3240, 3253, 3), range(3350, 3359, 2))
        row(hand, "FingerProximal", [3318, 3313, 3316, 3317, 3314], [3327, 3322, 3325, 3326, 3323])
        row(hand, "FingerMiddle", [3296, 3299, 3291, 3297], [3303, 3306, 3292, 3304], 2)
        row(hand, "FingerDistal", [3188, 3183, 3186, 3187, 3184], [3198, 3193, 3196, 3197, 3194])
        pair(pelvis, "Hip", 3288, 3152)
        pair(thigh, "Femur", 3259, 3365)
        pair(shin, "Tibia", 3282, 3387)
        pair(shin, "Fibula", 3260, 3366)
        pair(shin, "Patella", 3275, 3381)
        pair(foot, "Talus", 3280, 3385)
        pair(foot, "Calcaneus", 3256, 3360)
        pair(foot, "Navicular", 3307, 3308)
        pair(foot, "Cuboid", 3258, 3364)
        pair(foot, "MedialCuneiform", 3271, 3377)
        pair(foot, "IntermediateCuneiform", 3264, 3370)
        pair(foot, "LateralCuneiform", 3267, 3373)
        row(foot, "Metatarsal", range(3241, 3254, 3), range(3351, 3360, 2))
        row(foot, "ToeProximal", [3329, 3328, 3311, 3312, 3315], [3310, 3319, 3320, 3321, 3324])
        row(foot, "ToeMiddle", [3293, 3294, 3295, 3298], [3300, 3301, 3302, 3305], 2)
        row(foot, "ToeDistal", [3182, 3179, 3180, 3181, 3185], [3192, 3189, 3190, 3191, 3195])


def center_parts():
    deps = bpy.context.evaluated_depsgraph_get()
    parts = [obj for obj in bpy.context.selected_objects if obj.type == "MESH"]
    assert len(parts) == 206
    for obj in parts:
        if obj.modifiers:
            original = obj.data
            obj.data = bpy.data.meshes.new_from_object(obj.evaluated_get(deps))
            bpy.data.meshes.remove(original)
            obj.data.name = obj.name
            obj.modifiers.clear()
        points = [obj.data.vertices[i].co for i in {loop.vertex_index for loop in obj.data.loops}]
        center = Vector((min(axis) + max(axis)) / 2 for axis in zip(*points))
        obj.location = (center + Vector((0, 0, 70))) / 1000 - obj.parent.location
        for vertex in obj.data.vertices:
            vertex.co = (vertex.co - center) / 1000
        obj.data.update()


def export(source):
    bpy.ops.object.select_all(action="DESELECT")
    with source.open("rb") as stream:
        if file_digest(stream, "sha256").hexdigest() != SOURCE:
            raise ValueError("Erwartet wird das unveränderte Archiv isa_BP3D_4.0_obj_99.zip")
        with ZipFile(stream) as archive:
            assemble(archive)
    center_parts()
    bpy.ops.export_scene.gltf(filepath=str(FOLDER.parent / "art" / "skeleton.glb"),
                              use_selection=True, export_materials="NONE", export_animations=False,
                              export_copyright=CREDIT, export_vertex_color="ACTIVE",
                              export_active_vertex_color_when_no_material=True)


if __name__ == "__main__":
    export(Path(sys.argv[sys.argv.index("--") + 1]))
