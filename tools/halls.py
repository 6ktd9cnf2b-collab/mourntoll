"""Gewölbeteile. blender -b -t 4 -P tools/halls.py -- --preview"""

from math import cos, sin, pi, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import export
from vault import Module, rotate, STONE, PALE, DARK, BRASS, IRON, STEEL, OAK, SIDES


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


def voussoirs(part, foot, radius, thick, depth, count):
    # Die Keilsteine tragen auf der Vorderseite eine zweite, hellere Archivolte.
    for i in range(count):
        step = pi / count
        key = i == count // 2
        for r, size, z, width, tint in [
            (radius, thick * (1.36 if key else 1), 0, depth, PALE if key else STONE),
            (radius - thick * 0.43, thick * 0.21, depth / 2, 0.065, PALE),
        ]:
            rows = []
            for j in (0.011, 0.989):
                angle = step * (i+j)
                rows.append([Vector(foot) + Vector((cos(angle)*d, sin(angle)*d, z+b*width/2))
                             for d, b in [(r-size/2,-1), (r+size/2,-1), (r+size/2,1), (r-size/2,1)]])
            part.grid(rows, tint, "bone")


def colonnade():
    for name, radius, thick, depth in [("Arcade", 1.5, 0.24, 0.48),
                                       ("HighArch", 3.2, 0.63, 0.88),
                                       ("GateArch", 1.24, 0.43, 0.76),
                                       ("PortalArch", 1.22, 0.34, 0.48)]:
        arch = Module()
        voussoirs(arch, (0,0,0), radius, thick, depth, 17)
        arch.build(name)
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
            pier.box((0,y-0.22,0), (1.26,0.085,1.26), BRASS if i else PALE)
    for i in range(4):
        turn = rotate(i*pi/2)
        p = turn @ Vector((0.45,0,0.45))
        pier.profile(p, [(0.58,0.19),(0.77,0.14),(4.77,0.13),(5.08,0.19)], STONE, sides=8)
        width = 1.27 + i*0.12
        pier.box((0,5.135+i*0.15,0), (width,0.146,width), STONE if i%2 else PALE, bevel=0.022)
    pier.build("Pier")
    shaft = Module()
    shaft.profile((0,0,0),[(0.53,0.64),(0.65,0.66),(0.73,0.55),(0.85,0.48),
        (2.76,0.46),(2.79,0.53),(2.89,0.53),(3.04,0.61),(3.16,0.66)],"918b78",sides=18)
    for i in range(18):
        turn = rotate(i*tau/18)
        shaft.tube([turn @ Vector((0,0.79,0.48)),turn @ Vector((0,2.78,0.46))],0.034,PALE,"bone",6)
        if i % 2:
            shaft.tube([turn @ Vector((0,y,z)) for y,z in [(2.84,0.52),(3.02,0.6),(3.11,0.68)]],
                       [0.048,0.093,0.032], PALE, "bone")
    for i in range(2):
        shaft.profile((0,0,0), [(1.48+i*0.65,0.473),(1.493+i*0.65,0.473)], DARK)
    shaft.box((0,3.26,0), (1.44,0.245,1.44), "65665a", bevel=0.033)
    shaft.box((0,3.405,0), (1.47,0.076,1.47), STONE)
    shaft.build("TombColumn")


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
    for i in range(64):
        if i in (3,4,17,25,26,27,44,49,50,59):
            continue
        frame = rotate(i*tau/64)
        at = frame @ Vector((0,0.002,2.21))
        dial.box(at-Vector((0,0.003,0)),(0.225,0.003,0.29),DARK,rotation=frame,bevel=0)
        for s in SIDES:
            dial.box(at+frame.col[2]*s*0.127,(0.217+s*0.013,0.005,0.023),BRASS,rotation=frame,bevel=0)
            if i%4:
                dial.box(at+frame.col[2]*s*0.051,(0.018,0.008,0.133),BRASS,
                         rotation=frame @ rotate(s*0.7),bevel=0)
        if not i%4:
            dial.box(at,(0.138,0.008,0.138),BRASS,rotation=frame @ rotate(pi/4),bevel=0)
            dial.box(at+Vector((0,0.005,0)),(0.084,0.006,0.084),IRON,rotation=frame @ rotate(pi/4),bevel=0)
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
    floor()
    export("halls")
