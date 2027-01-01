"""Gewölbeteile. blender -b -t 4 -P tools/halls.py -- --preview"""

from math import sin, pi, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import export
from vault import Module, rotate, STONE, PALE, BRASS, IRON, STEEL, OAK, SIDES, GOLD


def ashlar():
    # Die Normale bestimmt, auf welcher Seite der Shader die Fase begrenzt.
    block = Module()
    normals = []
    for i in range(8):
        corner = Vector(1 if i & (1 << n) else -1 for n in range(3))
        for axis in range(3):
            normal = Vector((0, 0, 0))
            normal[axis] = corner[axis]
            block.vertex(corner * 0.44 + normal * 0.06, "ffffff", "bone")
            normals.append((normal.x, -normal.z, normal.y))

    def face(*indices):
        a, b, c = [Vector(block.vertices[i]) for i in indices[:3]]
        if (b-a).cross(c-a).dot(a) < 0:
            indices = indices[::-1]
        block.faces.append(indices)

    for i in range(8):
        face(3*i, 3*i+1, 3*i+2)
    for axis in range(3):
        a, b = (axis+1) % 3, (axis+2) % 3
        for i in range(8):
            if not (i & (1 << axis)):
                j = i | (1 << axis)
                face(3*i+a, 3*i+b, 3*j+b, 3*j+a)
        for side in range(2):
            start = 3*(side << axis) + axis
            u, v = 3 << a, 3 << b
            face(start, start+u, start+u+v, start+v)
    obj = block.build("Ashlar")
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    obj.data.normals_split_custom_set_from_vertices(normals)


def voussoirs(part, foot, radius, thick, depth, count, face=STONE, edge=PALE):
    # Die Keilsteine tragen auf der Vorderseite eine zweite, hellere Archivolte.
    for i in range(count):
        step = pi / count
        key = i == count // 2
        for r, size, z, width, tint in [
            (radius, thick * (1.36 if key else 1), 0, depth, edge if key else face),
            (radius - thick * 0.43, thick * 0.21, depth / 2, 0.065, edge),
        ]:
            part.arc(Vector(foot) + Vector((0, 0, z)), r, size, width,
                     pi/2 - step*(i+0.5), 0.978*step, tint,
                     frame=rotate(-pi/2, "X"), bevel=0.011)


def colonnade():
    for name, radius, thick, depth in [("Arcade", 1.5, 0.24, 0.48),
                                       ("HighArch", 3.2, 0.63, 0.88),
                                       ("GateArch", 1.24, 0.43, 0.76),
                                       ("PortalArch", 1.22, 0.34, 0.48)]:
        arch = Module()
        if name == "GateArch":
            voussoirs(arch, (0,0,0), radius, thick, depth, 17, "666771", "8f877e")
            arch.arc((0, 0, .38), 1.386, .023, .034, 0, pi-.01, BRASS, "brass",
                     frame=rotate(-pi/2, "X"), bevel=.004)
        else:
            voussoirs(arch, (0,0,0), radius, thick, depth, 17)
        if name == "HighArch":
            # Gefasste Innenkante und vergoldete Schlusssteine auf beiden Schauseiten.
            for s in SIDES:
                z = s * depth/2
                for i in range(17):
                    theta = (i - 8)*pi/17
                    arch.arc((0,0,z), 3.04, 0.058, 0.089, theta, 0.976*pi/17,
                             BRASS, "brass", frame=rotate(-pi/2, "X"), bevel=0.01)
                    if i % 2:
                        continue
                    turn = rotate(-theta, "Z")
                    face = turn @ Vector((0,3.28,z))
                    size = 0.4 if i == 8 else 0.21
                    arch.box(face, (size,size,0.076), BRASS, "brass", turn @ rotate(pi/4, "Z"))
                    arch.box(face+Vector((0,0,s*0.041)), (size*0.65,size*0.65,0.052),
                             "437675" if i else IRON, "iron", turn @ rotate(pi/4, "Z"))
                    arch.oval(face+Vector((0,0,s*0.073)), (size*0.16,size*0.16,0.032), GOLD, "brass")
        arch.build(name, 0.16 if name == "HighArch" else 0)
    column = Module()
    column.box((0,0.46,-0.06), (0.72,0.26,0.72), STONE, bevel=0.029)
    column.profile((0,0,0), [(0.59,0.29),(0.64,0.32),(0.69,0.23),(0.73,0.2),
        (1.24,0.19),(1.25,0.18),(1.27,0.19),(1.96,0.18),(2.02,0.23),(2.22,0.32)], STONE)
    column.box((0,2.29,0.03), (0.73,0.14,0.67), PALE, bevel=0.026)
    for side in SIDES:
        column.loop((side*0.22,2.14,0.305),0.075,0.068,0.026,PALE)
        column.tube([(side*0.22,2.14,0.09),(side*0.22,2.14,0.31)],0.064,STONE)
    column.build("ArcadeColumn")
    pier = Module()
    for i in range(8):
        y = 0.86 + i * 0.56
        pier.box((0,y,0), (0.98,0.55,0.98), "796b5e" if i%2 else "675d52", bevel=0.028)
        if i % 3 == 0:
            pier.box((0,y-0.22,0), (1.26,0.085,1.26), BRASS if i else PALE,
                     "brass" if i else "bone")
    for i in range(4):
        turn = rotate(i*pi/2)
        p = turn @ Vector((0.45,0,0.45))
        pier.profile(p, [(0.58,0.19),(0.77,0.14),(4.77,0.13),(5.08,0.19)], STONE, sides=8)
        width = 1.27 + i*0.12
        pier.box((0,5.135+i*0.15,0), (width,0.146,width), STONE if i%2 else PALE, bevel=0.022)
        for y in (0.85, 4.65):
            pier.profile(p, [(y-0.09,0.145),(y-0.05,0.175),(y,0.156),
                             (y+0.07,0.173),(y+0.09,0.14)], BRASS, "brass")
        for j in range(-2,3):
            at = turn @ Vector((j*0.25,5.25,0.692))
            pier.box(at,(0.159,0.23,0.121),PALE,rotation=turn,bevel=0.023)
    pier.build("Pier", 0.21)
    shaft = Module()
    shaft.profile((0,0,0),[(0.53,0.64),(0.65,0.66),(0.73,0.55),(0.85,0.48),
        (2.76,0.46),(2.79,0.53),(2.89,0.53),(3.04,0.61),(3.16,0.66)],"918b78",sides=18)
    for i in range(18):
        turn = rotate(i*tau/18)
        shaft.tube([turn @ Vector((0,0.79,0.48)),turn @ Vector((0,2.78,0.46))],0.034,PALE,"bone",6)
        if i % 2:
            shaft.tube([turn @ Vector((0,y,z)) for y,z in [(2.84,0.52),(3.02,0.6),(3.11,0.68)]],
                       [0.048,0.093,0.032], PALE, "bone")
    for y in (0.78,2.77):
        shaft.profile((0,y,0),[(-0.063,0.54),(-0.038,0.556),(0.019,0.541),
                               (0.058,0.555),(0.077,0.516)],BRASS,"brass")
    shaft.profile((0,0,0),[(2.24,0.5),(2.28,0.521),(2.59,0.521),(2.63,0.501)],"365955")
    for y in (2.27,2.59):
        shaft.profile((0,y,0),[(-0.02,0.532),(0.02,0.532)],GOLD,"brass")
    for i in range(12):
        turn = rotate(tau*i/12)
        at = turn @ Vector((0,2.43,0.524))
        shaft.box(at,(0.187,0.187,0.032),BRASS,"brass",turn @ rotate(pi/4,"Z"))
        shaft.oval(at+turn.col[2]*0.02,(0.048,0.048,0.048),PALE,"bone")
    shaft.box((0,3.26,0), (1.44,0.245,1.44), "65665a", bevel=0.033)
    shaft.box((0,3.405,0), (1.47,0.076,1.47), STONE)
    shaft.build("TombColumn", 0.18)


def niches():
    for pattern in ("Grille","Votive","Seal"):
        part = Module()
        part.box((0,1.14,-0.305),(1.05,1.16,0.25),"191518")
        part.tube([(0,1.66,-0.44),(0,1.66,-0.18)],0.51,"191518","dark",16)
        voussoirs(part,(0,1.66,-0.305),0.555,0.13,0.36,9)
        for s in SIDES:
            part.box((s*0.555,1.1,-0.305),(0.13,1.12,0.36),STONE)
        part.box((0,0.52,-0.2),(1.48,0.16,0.51),PALE)
        if pattern == "Grille":
            for i in range(-2,3):
                part.tube([(i*0.19,0.59,-0.117),(i*0.19,2.12-i*i*0.045,-0.117)],0.024,STEEL,"iron")
            for y in (0.83,1.58):
                part.box((0,y,-0.106),(1.12,0.05,0.045),BRASS)
                for i in range(-2,3):
                    part.oval((i*0.19,y,-0.082),(0.018,0.018,0.015),PALE,"brass",6,4)
        elif pattern == "Votive":
            part.loop((0,1.76,-0.126),0.218,0.218,0.035,BRASS)
            part.oval((0,1.735,-0.105),(0.123,0.158,0.118),PALE,"bone")
            part.oval((0,1.728,0.008),(0.023,0.036,0.04),STONE,"bone",6,4)
            for i in range(-3,4):
                part.tube([(i*0.094,0.6,-0.08),(i*0.052,1.55,-0.07)], [0.08,0.063], STONE)
            for s in SIDES:
                part.tube([(s*0.18,1.54,-0.08),(s*0.245,1.13,-0.045),(s*0.036,1.39,0.002)],
                          [0.09,0.078,0.055],PALE)
        else:
            part.box((-0.18,1.15,-0.11),(0.42,1.13,0.18),STONE, rotation=rotate(-0.24,"Z"))
            part.box((0.19,0.82,-0.085),(0.63,0.31,0.18),PALE, rotation=rotate(0.29,"Z"))
            part.beam((-0.24,0.87,-0.011),(-0.08,1.53,-0.011),0.042,BRASS,0.021)
            part.box((-0.13,1.36,0),(0.27,0.053,0.021),BRASS,rotation=rotate(-0.24,"Z"))
        part.build(pattern)


def beams():
    for name, tint in (("Girder",IRON),("Crossbeam",OAK)):
        beam = Module()
        beam.box((0,0,0),(6,0.39,0.49),tint,bevel=0.026)
        for s in SIDES:
            beam.beam((2.66*s,-1.78,0),(0.93*s,-0.04,0),0.28,tint,0.27,bevel=0.023)
            for x in (0.24,1.04,2.69):
                beam.box((x*s,0,0),(0.14,0.47,0.57),BRASS)
                for z in SIDES:
                    beam.tube([(x*s,0,z*0.28),(x*s,0,z*0.307)],0.045,STEEL,"iron",6)
            if name == "Girder":
                beam.box((0,s*0.18,0),(6,0.07,0.58),STEEL)
                for i in range(1,7):
                    beam.box((0.43*s*i,0,0),(0.072,0.31,0.54),STEEL)
        beam.build(name)
    post = Module()
    post.box((0,1.5,0),(0.31,3,0.36),OAK,bevel=0.018)
    for h in (0.63,2.04,3):
        post.box((0,h,0),(0.37,0.17,0.42),IRON)
        post.tube([(0,h,0.2),(0,h,0.237)],0.049,STEEL,"iron")
    post.build("PitPost")


def plinth():
    # Der Sockel bleibt sichtbar, auch wenn der Sarkophag die Sicht freigibt.
    # Einheitsmaß in X und Z, Nullpunkt an der Oberkante des Sockelsteins.
    lid = Module()
    lid.box((0, -.003, 0), (1, .018, 1), "8d8986", "bone", bevel=.005)
    for i in range(4):
        frame = rotate(i*pi/2)
        for y in (-.059, -.014):
            lid.box(frame @ Vector((0, y, .496)), (.998, .013, .014), BRASS,
                    "brass", frame, 0)
        lid.box(frame @ Vector((0, .007, .447)), (.882, .004, .011), BRASS, "brass", frame, 0)
        # Rauten an den Ecken und eine schmale Kompassnadel in der Mitte.
        lid.box(frame @ Vector((.447, .009, .447)), (.038, .006, .038), GOLD,
                "brass", frame @ rotate(pi/4), 0)
        lid.box(frame @ Vector((0, .007, .115)), (.224, .005, .012), GOLD, "brass", frame, 0)
    for side in SIDES:
        for edge in SIDES:
            lid.box((side*.108, .009, edge*.033), (.228, .005, .01), BRASS, "brass",
                    rotate(side*edge*.297), 0)
    lid.box((0, .009, 0), (.061, .009, .061), GOLD, "brass", rotate(pi/4), .002)
    lid.build("Plinth")


def floor():
    rug = Module()
    rug.box((0,0,0),(1.34,0.006,2.66),"621f2b",bevel=0)
    for s in SIDES:
        for x in (0.46,0.575):
            rug.box((s*x,0.005,0),(0.023,0.002,2.66),BRASS,bevel=0)
        for i in range(16):
            turn = rotate(pi/4)
            rug.box((s*0.515,0.005,i*0.16-1.2),(0.057,0.003,0.057),PALE,rotation=turn,bevel=0)
    for i in range(32):
        length = 0.17+0.07*sin(i*3.3)
        rug.box((i*0.041-0.633,0,1.33+length/2),(0.025,0.005,length),BRASS,bevel=0)
    rug.build("Runner")
    dial = Module()
    # Sterne, Stein und Messing liegen in drei flachen Lagen unter den Wegmarken.
    for i in range(32):
        angle = i*tau/32
        frame = rotate(angle)
        if i not in (2,8,13,22,25,29):
            dial.arc((0,0,0),2.21,0.29,0.007,angle,tau/32-0.005,"344644")
            for r in (2.082,2.336):
                dial.arc((0,0.005,0),r,0.034,0.005,angle,tau/32-0.006,GOLD,"brass")
            at = frame @ Vector((0,0.006,2.21))
            for s in SIDES:
                dial.box(at+frame.col[0]*s*0.125,(0.092,0.006,0.023),BRASS,"brass",frame,0)
            dial.box(at,(0.151,0.006,0.151),GOLD,"brass",frame @ rotate(pi/4),0)
            dial.box(at+Vector((0,0.004,0)),(0.086,0.004,0.086),"3a5452","bone",frame @ rotate(pi/4),0)
        if i % 2 or i in (8,22):
            continue
        dial.arc((0,0.002,0),1.39,0.044,0.006,angle,tau/16-0.012,BRASS,"brass")
        # Beide Hälften der Strahlen teilen eine Kante, das Gold fängt das Kerzenlicht.
        reach = 2.035 if i%4 == 0 else 1.83
        for s in SIDES:
            pts = [(0,1.235),(s*0.142,1.532),(0,reach)]
            rows = [[frame @ Vector((x,h,z)) for x,z in pts] for h in (-0.002,0.006)]
            dial.grid(rows, GOLD if s>0 else "975e36","brass",flip=s<0)
    dial.build("Inlay")
    rubble = Module()
    rubble.grid([[(-0.5,-0.5,-0.17),(-0.13,-0.5,-0.5),(0.49,-0.5,-0.16),(0.43,-0.5,0.5),(-0.31,-0.5,0.26)],
                 [(-0.4,0.08,-0.11),(-0.09,0.5,-0.38),(0.28,0.21,-0.17),(0.23,0.13,0.3),(-0.17,0.35,0.26)]],
                "ffffff","bone")
    rubble.build("Rubble")


if __name__ == "__main__":
    ashlar()
    colonnade()
    niches()
    beams()
    plinth()
    floor()
    export("halls")
