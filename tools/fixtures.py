"""Lichtträger und Standarten. blender -b -t 4 -P tools/fixtures.py -- --preview"""

from math import cos, sin, pi, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import export
from vault import Module, rotate, PALE, BRASS, IRON, STEEL, SIDES, GOLD


def forge():
    p = Module()
    p.profile((0,0,0),[(-0.49,0.15),(-0.44,0.15),(-0.4,0.093),(-0.26,0.072),(-0.2,0.12),
                       (-0.17,0.116)],IRON,"iron",10)
    p.profile((0,0,0),[(-0.447,0.153),(-0.431,0.146)],BRASS,"brass",10,caps=False)
    p.profile((0,0,0),[(-0.19,0.098),(-0.14,0.166),(-0.014,0.251),(-0.014,0.236),
                       (-0.12,0.161),(-0.16,0.085)],IRON,"iron")
    p.profile((0,0,0),[(-0.034,0.275),(0.023,0.28),(0.023,0.251),(-0.034,0.246)],
              BRASS,"brass",16,caps=False)
    for i in range(12):
        turn = rotate(i*tau/12)
        p.beam(turn @ Vector((0,-0.16,0.149)), turn @ Vector((0,-0.01,0.262)), 0.031, STEEL)
        p.tube([turn @ Vector((0,-0.004,r)) for r in (0.27,0.292)],0.018,GOLD,"brass",6)
    for i in range(15):
        p.oval((0.045*i**0.5*sin(2.4*i),0.002-0.003*i,0.045*i**0.5*cos(2.4*i)),
               (0.068,0.047,0.052),IRON if i%4==0 else "ff802b","dark",6,4)
    p.build("Brazier")
    h = Module()
    h.box((0,-0.42,-0.39),(0.14,0.12,0.82),IRON)
    h.box((0,-0.5,-0.72),(0.27,0.54,0.11),STEEL)
    h.beam((0,-0.47,-0.095),(0,-0.72,-0.689),0.073,BRASS)
    h.build("Holder")


def lamps():
    p = Module()
    p.profile((0,0,0),[(-0.31,0.13),(-0.28,0.191),(-0.22,0.19),(-0.203,0.151)],IRON,"iron",8)
    p.profile((0,0,0),[(0.18,0.176),(0.2,0.242),(0.235,0.236),(0.343,0.067),
                       (0.4,0.058),(0.41,0.031)],"4c3a34","iron",8)
    for y, r in [(0.221,0.241),(-0.252,0.193),(0.348,0.069)]:
        p.profile((0,y,0),[(-0.009,r),(0.009,r)],GOLD,"brass",8,caps=False)
    p.loop((0,0.427,0),0.057,0.062,0.012,IRON,sides=10)
    for i in range(8):
        turn = rotate(tau*i/8)
        p.tube([turn @ Vector((0,-0.217,0.158)),turn @ Vector((0,0.197,0.18))],0.019,IRON,"iron",6)
        p.tube([turn @ Vector((0,h,r)) for h,r in [(0.232,0.239),(0.343,0.068)]],
               [0.011,0.005],BRASS,"brass",4)
    p.build("Cage")
    glass = Module()
    glass.tube([(0,-0.212,0),(0,0.194,0)],[0.148,0.168],"ffffff","eye")
    glass.build("Glass")
    p = Module()
    p.profile((0,0,0),[(-0.33,0.096),(-0.26,0.235),(-0.217,0.235)],BRASS,"brass",8)
    p.profile((0,0,0),[(0.217,0.235),(0.26,0.235),(0.312,0.057)],BRASS,"brass",8)
    for i in range(8):
        turn = rotate(tau*i/8)
        p.tube([turn @ Vector((0,h,0.201)) for h in (-0.22,0.22)],0.018,IRON,"iron",6)
    # Kleine Spitzbögen umfassen das Glas und laufen in der unteren Zwinge aus.
    for i in range(8):
        turn = rotate(tau*i/8)
        for s in SIDES:
            path = [(0,0.064,0.201),(s*0.026,0.134,0.199),
                    (s*0.079,0.182,0.184)]
            p.tube([turn @ Vector(v) for v in path],0.012,GOLD,"brass")
        p.box(turn @ Vector((0,-0.16,0.209)),(0.067,0.067,0.02),GOLD,
              "brass",turn @ rotate(pi/4,"Z"))
    p.profile((0,0,0),[(-0.386,0.022),(-0.357,0.057),(-0.334,0.058),
                       (-0.3,0.087)],GOLD,"brass")
    p.profile((0,0,0),[(-0.26,0.23),(-0.248,0.251),(-0.223,0.24)],GOLD,"brass")
    p.build("Pendant")
    link = Module()
    link.loop((0,0,0),0.047,0.091,0.014,"558680",sides=10)
    link.build("Link")


def wax():
    c = Module()
    c.profile((0,0,0),[(0,0.045),(0.009,0.045),(0.023,0.033)],BRASS,"brass",8)
    c.profile((0,0,0),[(0.015,0.031),(0.188,0.03),(0.2,0.031),(0.197,0.02),(0.193,0.012)],
              "f1dca6","bone",9)
    c.tube([(0,0.192,0),(0.003,0.222,0)],0.005,"231916","dark",5)
    for i in range(3):
        at = rotate(2.31*i) @ Vector((0,0.19,0.03))
        c.tube([at,at-Vector((0,0.038+0.031*i,0))],[0.007,0.005],"eee4c5","bone",5)
    c.build("Candle")
    flame = Module()
    flame.tube([(0,0.004,0),(0,0.019,0),(0,0.044,0),(0.009,0.085,0)],
               [0.009,0.019,0.016,0.001],"ff9727","eye",7)
    flame.build("WickLight")


def standard(name,tint):
    p = Module()
    p.tube([(-0.79,0,0),(0.79,0,0)],0.048,BRASS,"brass")
    for s in SIDES:
        p.oval((0.79*s,0,0),(0.076,0.072,0.072),GOLD,"brass",8,5)
    def hem(x):
        return 2.67 - abs(x)*1.31 + 0.045*sin(22*x)

    def cloth(x, down, relief=0):
        wave = 0.042*sin(17*x+down) + 0.022*sin(30*x-0.8*down)
        return (x,-down,0.019 + wave*min(1,down*1.6) + relief)

    # Durchgehende Falten. Die Borte und die Stickerei folgen derselben Oberfläche.
    def ribbon(rows, color, lift=0.012):
        start = len(p.faces)
        patch = []
        for y,left,right in rows:
            patch.append([cloth(left+(right-left)*i/16,y,lift) for i in range(17)])
        p.grid(patch,color,"cloth",closed=False,caps=False)
        p.smooth_mantle(start, caps=False)

    xs = [i*0.023 for i in range(-24,25)]
    folds = []
    for row in range(29):
        top = row/28
        face = [cloth(x,top*hem(x)) for x in xs]
        back = [cloth(x,top*hem(x),-0.021) for x in reversed(xs)]
        folds.append(face+back)
    start = len(p.faces)
    p.grid(folds,tint,"cloth",caps=False)
    p.smooth_mantle(start,caps=False)
    for s in SIDES:
        for x,w in [(0.502,0.019),(0.449,0.008)]:
            axis = s*x
            ribbon([(j*hem(axis)*0.98/24,axis-w,axis+w) for j in range(25)],GOLD)
    for i in range(-6,7):
        x = i*0.084
        tip = cloth(x,hem(x)-0.02)
        p.tube([tip,(x,-hem(x)-0.109-0.047*sin(i*7),tip[2])],[0.021,0.004],
               GOLD if i%2==0 else tint,"cloth",6)
    for i in range(-2,3):
        x = i*0.224
        p.loop((x,-0.062,0),0.073,0.112,0.017,BRASS,rotate(pi/2))

    # Wappen der drei Ebenen mit gebrochener Glocke, Salzdruse und Flamme.
    if name == "RedBanner":
        for s in SIDES:
            rows = []
            for j,r in enumerate((0.07,0.157,0.203,0.218,0.22,0.232,0.256,0.309,0.351)):
                crack = 0.036*sin(j*2.35)
                lo,hi = sorted((s*0.021+crack,s*r))
                rows.append((0.57+0.085*j,lo,hi))
            ribbon(rows,GOLD)
        ribbon([(1.29,-0.078,0.078),(1.344,-0.062,0.062),(1.384,-0.015,0.015)],PALE)
    elif name == "BlueBanner":
        ribbon([(0.51,0,0.014),(0.74,-0.13,0.13),(1.36,-0.006,0.006)],GOLD)
        for s in SIDES:
            ribbon([(0.764,s*0.353-0.004,s*0.353+0.004),(1.026,s*0.25-0.08,s*0.25+0.08),
                    (1.35,s*0.06-0.004,s*0.06+0.004)],PALE)
    else:
        ribbon([(0.5,-0.106,-0.092),(0.729,-0.053,0.108),(0.879,-0.124,0.153),
                (1.143,-0.176,0.135),(1.341,-0.012,0.018)],GOLD)
        for s in SIDES:
            ribbon([(0.81,s*0.289-0.008,s*0.289+0.008),(1.13,s*0.271-0.063,s*0.271+0.063),
                    (1.361,s*0.071-0.017,s*0.071+0.017)],PALE)
    for y,r in [(0.338,0.092),(1.731,0.159),(2.097,0.056)]:
        ribbon([(y-r,-0.006,0.006),(y,-r,r),(y+r,-0.006,0.006)],GOLD)
    p.build(name)


if __name__ == "__main__":
    forge()
    lamps()
    wax()
    for name,color in [("RedBanner","761e2c"),("BlueBanner","295161"),("RustBanner","8c3d21")]:
        standard(name,color)
    export("fixtures")
