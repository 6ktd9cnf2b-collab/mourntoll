"""Blender 5.3 · Waffen der Knochenwachen, in Metern ab der hinteren Hand."""

from math import cos, sin, tau
from pathlib import Path
import sys

import bpy

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
sys.path.insert(0, str(FOLDER))
from characters import Mesh

BRASS = "b47a3c"
GOLD = "f2c578"
IRON = "493f40"
STEEL = "8295a1"
EDGE = "dbe6ea"
BLOOD = "82192a"
WOOD = "64321d"
CORD = "e9cda6"


def shaft(m, a, b, r, color, finish="brass", tip=None):
    m.tube([(0, 0, -a), (0, 0, -b)], [r, r if tip is None else tip], color, finish, 16)


def binding(m, start, end, r, turns):
    shaft(m, start, end, r, "3e1b14", "leather")
    points = []
    for i in range(16 * turns + 1):
        angle = tau * i / 16
        points.append((r * cos(angle), r * sin(angle), -start - (end - start) * i / (16 * turns)))
    m.tube(points, .0026, "975339", "leather", 6)
    for d in [start, end]:
        shaft(m, d-.006, d+.006, r+.004, BRASS)
        shaft(m, d-.0015, d+.0015, r+.005, GOLD)


def jewel(m, z, width, depth):
    for side in (-1, 1):
        for size, height, hue, finish in [(1.26, 0, BRASS, "brass"), (1, .007, "b51226", "eye")]:
            m.oval((0, side*(depth+height), -z), (width*size, .012, width*size*1.41),
                   hue, finish, 8, 5)


def blade(m, profile):
    # Jede Facette hat ihre eigene Normale. Lichtkante, Flanken und Hohlkehle
    # bleiben so auch aus der schrägen Spielkamera unterscheidbar.
    section = [(-1, 0), (-.75, .68), (-.26, 1), (-.16, .64),
               (.16, .64), (.26, 1), (.75, .68), (1, 0)]
    for side in [-1, 1]:
        for i, tint in enumerate([EDGE, STEEL, "55606c", "39414c", "55606c", STEEL, EDGE]):
            rows = [[(x*w, side*y*h, -z) for x, y in section[i:i+2]] for z, w, h in profile]
            m.grid(rows, tint, "iron", closed=False, caps=False, flip=side > 0)


def greatsword(m):
    binding(m, -.048, .216, .017, 16)
    shaft(m, -.12, -.101, .012, GOLD, tip=.033)
    shaft(m, -.101, -.073, .033, IRON, "iron", .037)
    shaft(m, -.073, -.048, .037, BRASS, tip=.019)
    jewel(m, -.086, .011, .031)
    blade(m, [(.222, .056, .015), (.31, .074, .015), (.353, .052, .014),
              (.416, .061, .014), (.98, .048, .011), (1.152, .035, .009), (1.30, .0005, .0005)])
    # Geschwungene Parierstange, schmale Zacken über der Fehlschärfe.
    for s in [-1, 1]:
        path = [(s*x, 0, -z) for x, z in [(0, .232), (.065, .232), (.13, .213),
                (.187, .208), (.232, .231), (.253, .282)]]
        m.tube(path, [.042, .033, .023, .017, .015, .001], IRON, "iron", 10)
        m.tube(path[3:], [.02, .017, .0015], BRASS, "brass", 10)
        m.tube([(s*.06, 0, -.24), (s*.095, 0, -.278), (s*.11, 0, -.333)],
               [.022, .014, .001], BRASS, "brass")
        for face in [-1, 1]:
            m.tube([(x, face*d, z) for (x, _, z), d in zip(path, [.042, .033, .024, .02, .016, .001])],
                   [.005, .006, .004, .004, .003, .001], GOLD, "brass")
            m.tube([(s*.085, face*.016, -.24), (s*.044, face*.017, -.302),
                    (0, face*.012, -.381)], [.011, .007, .001], GOLD, "brass")
    for face in [-1, 1]:
        m.tube([(0, face*.01, -.33), (0, face*.01, -.51), (0, face*.008, -.78)],
               [.005, .003, .0005], BRASS, "brass")
    shaft(m, .197, .265, .044, BRASS, tip=.051)
    jewel(m, .238, .026, .044)


def spear(m):
    shaft(m, -.63, -.508, .001, STEEL, "iron", .026)
    shaft(m, -.514, 1.22, .022, WOOD, "leather", .024)
    for offset in [-.5, -.457, .16, .63, .995, 1.037]:
        shaft(m, offset-.009, offset+.009, .026, BRASS)
        shaft(m, offset-.002, offset+.002, .027, GOLD)
    for grip in [0, .36]:
        binding(m, grip-.087, grip+.087, .024, 11)
    shaft(m, 1.047, 1.199, .029, BLOOD, "cloth")
    for i in range(7):
        shaft(m, 1.05+i*.02, 1.061+i*.02, .03, "b72a21", "cloth")
    shaft(m, 1.17, 1.28, .033, IRON, "iron", .048)
    for z, r in [(1.178, .037), (1.244, .048), (1.27, .052)]:
        shaft(m, z-.007, z+.007, r, GOLD)
    blade(m, [(1.254, .039, .026), (1.317, .078, .025), (1.373, .101, .021),
              (1.478, .065, .018), (1.67, .0006, .0005)])
    for s in [-1, 1]:
        # Zwei Flügel am Ansatz des breiten Blatts und ein vergoldeter Mittelgrat.
        m.tube([(0, 0, -1.237), (s*.081, 0, -1.26), (s*.131, 0, -1.31),
                (s*.144, 0, -1.407)], [.033, .024, .018, .001], STEEL, "iron", 8)
        m.tube([(0, 0, -1.277), (0, s*.021, -1.36), (0, s*.015, -1.486),
                (0, s*.004, -1.62)], [.02, .009, .006, .0005], BRASS, "brass")
        for face in [-1, 1]:
            m.tube([(0, face*.04, -1.228), (s*.08, face*.023, -1.258),
                    (s*.131, face*.017, -1.31), (s*.144, 0, -1.405)],
                   [.009, .005, .004, .0005], GOLD, "brass")
    jewel(m, 1.235, .016, .044)


def longbow(m):
    # Beide Sehnenhälften und die Beläge folgen denselben Nocken beim Auszug.
    m.tube([(0, -.115, 0), (0, .115, 0)], .018, "331814", "leather", 16)
    for i in range(-6, 7):
        m.tube([(0, .013*i, 0), (0, .013*i+.009, 0)], .0195, BLOOD, "leather", 16)
    for s in [-1, 1]:
        start = len(m.vertices)
        path = []
        radii = []
        for i in range(33):
            t = i / 32
            path.append((0, s*(.09+.77*t), .18*t**2 - .036*sin(t*tau)))
            radii.append(.029-.019*t + .005*sin(t*tau))
        m.tube(path, radii, WOOD, "leather", 12, .78)
        for side in [-1, 1]:
            m.tube([(side*r*.73, y, z) for (_, y, z), r in zip(path, radii)],
                   [r*.23 for r in radii], "cb9148", "brass", 8)
        m.tube([(0, y, z-r*.93) for (_, y, z), r in zip(path, radii)],
               [r*.23 for r in radii], "e0c49a", "bone")
        for i in [0, 2, 8, 10, 21, 28, 30]:
            m.tube(path[i:i+2], radii[i]+.003, BRASS if i % 4 else IRON, "brass", 12)
            m.tube([path[i], (0, path[i][1]+s*.005, path[i][2])], radii[i]+.004, GOLD, "brass", 12)
        # Hornspitzen und durchbrochene Spangen am Griff.
        m.tube(path[-4:], [.018, .016, .012, .002], GOLD, "brass", 10)
        m.tube([(0, s*.127, -.018), (0, s*.18, -.07), (0, s*.25, -.089),
                (0, s*.315, -.047)], [.019, .011, .008, .003], BRASS, "brass")
        m.oval((0, s*.19, -.049), (.019, .033, .024), "ae1420", "eye", 10, 7)
        for j in range(start, len(m.vertices)):
            x, y, z = m.vertices[j]
            t = max(0, (abs(y)-.09)/.77)
            m.shapes.setdefault("Draw", {})[j] = (x, y-s*.071*t**3, z+.175*t*t)
        first = m.tube([(0, s*.86, .18), (.033, .058, .18)], .0023, CORD, "cloth", 6)
        for j in range(first, len(m.vertices)):
            x, y, z = m.vertices[j]
            at_tip = j < first+6
            m.shapes["Draw"][j] = (x, y-s*.071 if at_tip else y, z+(.175 if at_tip else .51))


def arrow(m):
    shaft(m, 0, .723, .006, "c29860", "leather")
    shaft(m, .703, .735, .01, BRASS)
    blade(m, [(.73, .009, .006), (.747, .024, .008), (.822, .0005, .0005)])
    for s in [-1, 1]:
        m.tube([(0, 0, -.027), (0, s*.014, -.052), (0, s*.009, -.145), (0, 0, -.177)],
               [.004, .015, .011, .002], BLOOD, "cloth", 8, .26)


def export():
    bpy.ops.object.select_all(action="DESELECT")
    for name, make in [("Longbow", longbow), ("Arrow", arrow), ("WarSpear", spear), ("Greatsword", greatsword)]:
        mesh = Mesh()
        make(mesh)
        mesh.build(name)
    bpy.ops.export_scene.gltf(filepath=str(FOLDER.parent / "art" / "skeleton_weapons.glb"),
                              use_selection=True, export_materials="NONE", export_animations=False,
                              export_vertex_color="ACTIVE", export_active_vertex_color_when_no_material=True)


if __name__ == "__main__":
    export()
