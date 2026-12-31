"""Lichtträger und Standarten. blender -b -t 4 -P tools/fixtures.py -- --preview"""

from math import cos, sin, pi, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import export
from vault import Module, rotate, STONE, PALE, DARK, BRASS, IRON, STEEL, OAK, SIDES, COPPER, GOLD


def forge():
    p = Module()
    p.profile((0,0,0),[(-0.49,0.15),(-0.44,0.15),(-0.4,0.093),(-0.26,0.072),(-0.2,0.12),
                       (-0.17,0.116)],BRASS,"brass",10)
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
                       (0.4,0.058),(0.41,0.031)],BRASS,"brass",8)
    p.loop((0,0.427,0),0.057,0.062,0.012,IRON,sides=10)
    for i in range(8):
        turn = rotate(tau*i/8)
        p.tube([turn @ Vector((0,-0.217,0.158)),turn @ Vector((0,0.197,0.18))],0.017,BRASS,"brass",6)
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
    for i in range(-6,7):
        x = i*0.081
        length = 2.71-abs(i)*0.12+0.071*sin(i*2.7)
        z = 0.036*sin(i*1.71)
        p.box((x,-length/2,z),(0.083,length,0.067),GOLD if abs(i)==5 else tint,"cloth",bevel=0.005)
        for j in range(3):
            p.tube([(x+(j-1)*0.025,-length,z),(x+(j-1)*0.03,-length-0.068-0.07*sin(i+j)**2,z)],
                   [0.012,0.004],tint,"cloth",4)
    # Der Riss trennt die goldenen Hälften auch am unteren Rand.
    for s in SIDES:
        for i in range(7):
            size = 0.121+i*i*0.006
            p.box((s*size/2+0.028*sin(2.5*i),-0.64-0.085*i,0.086),
                  (size-0.028,0.086,0.028),GOLD,"cloth",bevel=0)
    p.oval((0,-1.277,0.088),(0.063,0.061,0.019),PALE,"cloth",7,4)
    p.build(name)


if __name__ == "__main__":
    forge()
    lamps()
    wax()
    for name,color in [("RedBanner","761e2c"),("BlueBanner","295161"),("RustBanner","8c3d21")]:
        standard(name,color)
    export("fixtures")
