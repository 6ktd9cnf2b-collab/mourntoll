"""Gelenkteile der Gewölbewesen für das vorhandene Gang- und Griffsystem."""

from math import cos, pi, sin, tau
from pathlib import Path
import sys

import bpy

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
sys.path.insert(0, str(FOLDER))
from characters import Mesh, rgb
from creature_heads import BONE, GOLD, MOSS, gnome, helm, skull, troll, vampire

HIDE = "583225"
IRON = "47444a"
RUBY = "aa0d1b"


def shell(m, profile, tint, finish, folds=0, sides=32):
    rows = []
    for y, w, d in profile:
        row = []
        for j in range(sides):
            a = tau*j/sides
            r = 1 + folds*sin(9*a + 4*y)
            row.append((w*r*sin(a), y, -d*r*cos(a)))
        rows.append(row)
    m.grid(rows, tint, finish)


def belt(m, y, w, d):
    shell(m, [(y-.042, w, d), (y+.042, w, d)], HIDE, "leather")
    for h in (y-.04, y+.034):
        shell(m, [(h, w+.003, d+.003), (h+.008, w+.003, d+.003)], GOLD, "brass")
    for i in range(14):
        a = i*tau/14
        m.oval((w*sin(a), y, -d*cos(a)), (.012, .012, .012), GOLD, "brass", 7, 5)
    m.oval((0, y, -d), (.066, .059, .023), GOLD, "brass", 8)
    m.oval((0, y, -d-.018), (.042, .039, .017), IRON, "iron", 8)


def ribcage(m):
    # Die einzelnen Rippen laufen vom Wirbelbogen nach vorn zum Brustbein.
    for i in range(16):
        m.oval((0, .04+i*.045, .052-.00087*(i-7)**2), (.045, .032, .046), BONE, "bone")
    m.tube([(0, .31, -.151), (0, .47, -.158), (0, .56, -.104)],
           [.016, .03, .038], BONE, "bone")
    for s in (-1, 1):
        m.tube([(s*.011, .54, -.096), (s*.137, .582, -.085), (s*.26, .546, 0)],
               [.034, .024, .044], BONE, "bone")
        m.tube([(s*.07, .367, .119), (s*.148, .49, .113), (s*.241, .537, .033)],
               [.014, .079, .032], "c2ad8b", "bone", flat=.38)
        m.tube([(0, -.024, .015), (s*.145, .062, .03), (s*.151, -.003, -.06),
                (s*.064, -.111, -.103), (0, -.102, -.1)],
               [.067, .099, .054, .029, .028], BONE, "bone")
        for i in range(6):
            y = .538 - .057*i
            w = .161 + .044*sin(i*.58)
            path = []
            for j in range(15-i//5*3):
                a = pi*j/14
                path.append((s*(.024 + w*sin(a)), y-.046*sin(a)+.002*i*j,
                             (.115+.019*sin(i*.66))*cos(a)-.024))
            m.tube(path, [.016+.003*cos(j*.6) for j in range(len(path))], BONE, "bone", 8, .83)
    m.oval((.236, .54, .02), (.126, .078, .144), IRON, "iron", 10)
    for j in range(-1, 2):
        m.tube([(.24, .589, .074*j), (.314, .708-.028*abs(j), .11*j)],
               [.033, .002], BONE, "bone", 6)
    belt(m, .067, .243, .156)
    # Zwei zerrissene Leinenbahnen lassen die Oberschenkel frei.
    for s in (-1, 1):
        strips = [[(.116*u, .05-t*(.374-.068*u*u+.058*cos(10*u)), s*(.145+.11*t+.022*cos(8*u)))
                   for u in [j/12 for j in range(-12, 13)]] for t in (0, .3, .7, .99, 1)]
        m.grid(strips, "692320", "cloth", closed=False, flip=s < 0)
        m.grid(strips, "411f1e", "cloth", closed=False, flip=s > 0)


def bone(m, end, pair=False):
    for side in (-1, 1) if pair else (0,):
        path = []
        for i in range(9):
            t = i/8
            x, y, z = (v*t for v in end)
            path.append((x+side*(.015+.01*sin(pi*t)), y, z))
        r = .021 if pair else .035
        m.tube(path, [r*v for v in (1.55, 1.26, 1, .9, .88, .91, 1, 1.25, 1.5)], BONE, "bone", 10)
    r = .058 if end[1] else .05
    m.oval(end, (r, r, r if end[1] else r*2.35), "d9c6a5", "bone")


def bone_hand(m):
    bone(m, (0, 0, -1), True)
    for z in (-.62, -.7, -.78):
        m.tube([(0, 0, z), (0, 0, z-.066)], [.058, .053], HIDE, "leather", 10)
    for i in range(-2, 2):
        x = .027*(i+.5)
        m.tube([(x*.53, 0, -.948), (x, .045, -1.02), (x, .024, -1.144),
                (x, -.026, -1.127), (x, -.033, -1.02)],
               [.012, .016, .014, .012, .009], BONE, "bone", 7)


def foot(m, undead):
    hue, finish = (BONE, "bone") if undead else (MOSS, "skin")
    w = .06 if undead else .109
    m.oval((0, 0, -.026), (w, .07, .102), hue, finish)
    for i in range(-2, 3):
        x = i*w*.41
        m.tube([(0, .005, -.025), (x, -.02, -.151), (1.1*x, -.032, -.216+.012*abs(i))],
               [.024, .015, .013] if undead else [.068, .048, .032], hue, finish)
        m.oval((x*1.1, -.041, -.222+.012*abs(i)), (.015 if undead else .022, .018, .035),
               BONE, "bone", 8, 6)


def coat(m, is_vampire):
    cloth = "221b29" if is_vampire else "514238"
    w = .242 if is_vampire else .273
    hem = -.33 if is_vampire else -.194
    shell(m, [(hem, w+.101, .342), (-.12, w+.02, .226), (.05, w-.019, .155),
              (.23, w-.049, .15), (.45, w, .165), (.548, .224, .123), (.63, .099, .094)],
          cloth, "cloth", .052, 48)
    belt(m, .086, w-.001, .177)
    m.tube([(0, .52, 0), (0, .762, -.018)], [.106, .083], "ceb7ba" if is_vampire else HIDE)
    for s in (-1, 1):
        m.tube([(s*.19, .571, -.047), (s*.138, .476, -.15), (s*.043, .134, -.157)],
               [.046, .044, .017], "841726" if is_vampire else HIDE, "cloth", 10, .45)
        for i in range(4):
            m.oval((s*(.047+.017*i), .19+.073*i, -.166), (.011, .012, .012), GOLD, "brass", 8)
    if is_vampire:
        collar(m)
    else:
        # Ausgebeulte Ledertasche am Gürtel.
        m.oval((.19, -.006, -.149), (.11, .13, .079), HIDE, "leather")
        m.oval((.19, .042, -.185), (.118, .068, .059), "925535", "leather")
        m.oval((.19, .018, -.245), (.02, .02, .012), GOLD, "brass")


def collar(m):
    # Die beiden Spitzen stehen frei neben dem Kopf. Messingdraht fasst die Kante.
    for s in (-1, 1):
        rows = []
        for i in range(13):
            t = i/12
            row = []
            for j in range(21):
                u = j/20
                a = u*2.22
                w = .194+.165*t + .054*t*sin(u*pi)
                x = s*w*sin(a)
                y = .536+.086*cos(a)+(.273+.39*u**6)*t
                z = (.159+.127*t)*cos(a)+.079*t
                row.append((x, y, z))
            rows.append(row)
        m.grid(rows, "931525", "cloth", closed=False, flip=s < 0)
        m.grid(rows, "211426", "cloth", closed=False, flip=s > 0)
        m.tube(rows[-1]+[row[-1] for row in rows[::-1][1:]], .009, GOLD, "brass")
        for k in range(3):
            m.tube([(s*(.058+.164*u), .533-.036*k-.051*sin(pi*u), -.173+.097*u*u)
                    for u in [i/16 for i in range(17)]], .004, GOLD, "brass", 6)
    for j in range(4):
        m.oval((0, .586-j*.045, -.157), (.103-.017*j, .054, .044), "ded0b3", "cloth")
    m.oval((0, .548, -.206), (.065, .077, .024), GOLD, "brass", 8)
    m.oval((0, .55, -.227), (.044, .058, .026), RUBY, "eye", 6)


def wings(m):
    # Flügelartig gezackter Samt. Der Formschlüssel spannt den Mantel beim Blutentzug.
    rows = []
    spread = m.shapes["Spread"] = {}
    for i in range(23):
        row = []
        t = i/22
        for j in range(-48, 49):
            u = j/48
            wave = cos(u*5*pi + t*.45) + .27*sin(u*11*pi)
            x = u*(.24+.576*t**.71)
            tatters = .032*sin(85*u) - .117*abs(sin(29*u))**8
            y = -.02-t*(1.17-.18*u**2+.089*cos(4*pi*u)*t**4 + tatters*t**7)
            z = .084+.439*t+.054*wave-(.156+.113*t)*u*u
            row.append((x, y, z))
        rows.append(row)
    for inside in (False, True):
        layer = [[(x, y, z-.009*inside) for x, y, z in row] for row in rows]
        first = m.grid(layer, "88132e", "cloth", closed=False, flip=inside)
        for i, row in enumerate(layer):
            for j, (x, y, z) in enumerate(row):
                index = first+i*97+j
                t, u = i/22, (j-48)/48
                dye = rgb("a4101f" if inside else "3e1122")
                light = .81 + .18*cos(u*5*pi + t*.45)
                m.tone(index, GOLD if j in (1, 95) or i == 21 else tuple(c*light for c in dye))
                spread[index] = (x*(1+.87*t), y+.85*t*u*u, z+.28*t)


def sleeve(m, forearm):
    if not forearm:
        m.tube([(0, 0, z) for z in (.14, 0, -.28, -.47, -.95)],
               [.072, .132, .144, .106, .069], "30233a", "cloth", 18)
        for z in (0, -.12, -.37):
            m.tube([(0, 0, z), (0, 0, z-.049)], [.143, .143], GOLD, "brass", 18)
        return
    m.tube([(0, 0, .06), (0, 0, -.35), (0, 0, -.89)], [.077, .086, .065], IRON, "iron", 12)
    m.tube([(0, 0, -.76), (0, 0, -.84)], [.071, .079], GOLD, "brass", 12)
    m.oval((0, 0, -.981), (.066, .04, .172), "d7c6d9")
    for j in range(-2, 3):
        x = .025*j
        tip = -1.47+.042*abs(j)
        m.tube([(x, 0, -1), (x*1.43, .036, -1.23), (x*1.81, .009, tip)],
               [.017, .014, .009], "d7c6d9")
        m.tube([(x*1.81, .009, tip), (x*2, -.044, tip-.1)], [.011, .001], "73162b", "bone")


def troll_body(m):
    shell(m, [(-.14, .251, .175), (.16, .237, .184), (.318, .291, .221),
              (.456, .349, .222), (.565, .316, .195), (.706, .117, .123)], MOSS, "skin")
    m.oval((0, .531, .113), (.31, .224, .198), "5c5944", sides=24, rings=14)
    for s in (-1, 1):
        m.oval((s*.139, .443, -.13), (.167, .099, .099), "79745a", sides=22)
        m.tube([(s*.067, .647, -.071), (s*.291, .536, .016), (s*.37, .474, .081)],
               [.115, .121, .068], MOSS, sides=18)
        for j in range(5):
            x = s*(.048+j*.06)
            y = .68-.02*j
            m.tube([(x, y-.094, .171), (x, y+.029, .208), (x*1.14, y+.121-.01*j, .289)],
                   [.074, .059, .007], "6c7168", "iron", 5)
    m.tube([(-.218, .156, -.089), (-.069, .257, -.216), (.126, .42, -.24),
            (.246, .566, -.151), (.209, .672, .04), (.103, .538, .32),
            (-.197, .149, .15)], .062, HIDE, "leather", 12, .43)
    shell(m, [(-.266, .301, .24), (-.223, .306, .244), (.114, .249, .213)], "75432c", "leather", .118)
    for j in range(18):
        a = tau*j/18
        m.tube([(.278*sin(a), .065, -.216*cos(a)), (.321*sin(a), -.093, -.259*cos(a)),
                (.32*sin(a), -.18-.109*sin(j*4)**2, -.27*cos(a))],
               [.057, .045, .002], "4a392e", "hair", 7)
    belt(m, .103, .298, .245)
    # Ein massiver, schräg vernietet sitzender Schulterpanzer.
    m.oval((.302, .588, .012), (.214, .146, .238), "433d3a", "iron", 12)
    for i in range(14):
        a = tau*i/14
        x, z = .302+.207*sin(a), .231*cos(a)
        m.oval((x, .586, z), (.019, .022, .019), GOLD, "brass", 6, 5)
        if i % 2:
            m.tube([(.302+.133*sin(a), .661, .151*cos(a)), (x, .729, z),
                    (x+.076*sin(a), .834+.048*cos(4*a), z+.06*cos(a))],
                   [.057, .028, .001], "b7ad8a", "bone", 7)
    for i in range(16):
        a = i/15
        x, y = -.242+.513*a, .56-.253*sin(pi*a)
        m.tube([(x+.021*sin(tau*j/10), y+.014*cos(tau*j/10), -.235+.096*(2*a-1)**2)
                for j in range(11)], .006, GOLD if i%2 else IRON, "iron", 6)


def troll_limb(m, arm, lower):
    end = (0, 0, -1) if arm else (0, -.397, .055) if lower else (0, -.415, -.05)
    r = .158 if arm else .13
    m.tube([tuple(v*t for v in end) for t in (-.12, .11, .33, .54, .71, .98)],
           [r*.67, r, r*1.04, r*.94, r*.72, r*.59], MOSS, sides=20)
    if lower:
        for t in (.46, .71):
            m.tube([tuple(v*k for v in end) for k in (t, t+.111)],
                   [r*1.05, r*.96], IRON, "iron", 14)
        if not arm:
            m.oval((0, -.046, -.083), (.109, .141, .074), IRON, "iron", 9)
            m.tube([(0, -.009, -.114), (0, -.048, -.213)], [.056, .004], GOLD, "brass", 6)
    if arm and lower:
        m.oval(end, (.109, .1, .242), "746c53")
        for j in range(-2, 2):
            x = .045*(j+.5)
            m.tube([(x, .068, -.944), (x, .071, -1.177), (x, -.034, -1.194),
                    (x, -.065, -1.043)], [.025, .031, .027, .018], MOSS)
    if not lower:
        m.oval(end, (r*.68, r*.68, r*1.48 if arm else r*.68), "625941")
        if arm:
            m.oval((0, 0, 0), (.17, .157, .317), MOSS, sides=18)


def club(m):
    m.tube([(0, 0, z) for z in (.22, .1, -.53, -.85, -1.26)],
           [.077, .043, .048, .11, .153], "805438", "leather", 11)
    for j in range(10):
        z = .114-.067*j
        m.tube([(0, 0, z), (0, 0, z-.036)], .054, HIDE, "leather")
    for j in range(9):
        a = tau*j/9
        m.tube([(.084*sin(a), .084*cos(a), -.687), (.163*sin(a), .163*cos(a), -.916),
                (.22*sin(a+.19), .22*cos(a+.19), -1.157), (.123*sin(a), .123*cos(a), -1.282)],
               [.06, .117, .127, .043], ("989484", "807c72", "6e685f")[j%3], "bone", 5)
    for z, r in ((-.716, .165), (-.988, .323), (-1.099, .344)):
        m.tube([(0, 0, z), (0, 0, z-.06)], [r, r+.004], IRON, "iron", 14)
        for i in range(7):
            a = tau*i/7
            m.oval((r*sin(a), r*cos(a), z-.03), (.023, .023, .023), GOLD, "brass", 7, 5)


def export():
    def make(name, model, *args):
        mesh = Mesh()
        model(mesh, *args)
        mesh.build(name)

    bpy.ops.object.select_all(action="DESELECT")
    make("BoneHead", skull)
    make("HornHelm", helm, True)
    make("SpireHelm", helm, False)
    make("BoneBody", ribcage)
    make("BoneArm", bone, (0, 0, -1))
    make("BoneHand", bone_hand)
    make("BoneThigh", bone, (0, -.415, -.05))
    make("BoneShin", bone, (0, -.397, .055), True)
    make("BoneFoot", foot, True)
    make("GnomeHead", gnome)
    make("GnomeBody", coat, False)
    make("VampireHead", vampire)
    make("VampireBody", coat, True)
    make("VampireArm", sleeve, False)
    make("VampireHand", sleeve, True)
    make("VampireMantle", wings)
    make("TrollHead", troll)
    make("TrollBody", troll_body)
    make("TrollArm", troll_limb, True, False)
    make("TrollHand", troll_limb, True, True)
    make("TrollThigh", troll_limb, False, False)
    make("TrollShin", troll_limb, False, True)
    make("TrollFoot", foot, False)
    make("TrollClub", club)
    bpy.ops.export_scene.gltf(filepath=str(FOLDER.parent / "art" / "bestiary.glb"),
                              use_selection=True, export_materials="NONE", export_animations=False,
                              export_vertex_color="ACTIVE", export_active_vertex_color_when_no_material=True)


if __name__ == "__main__":
    export()
