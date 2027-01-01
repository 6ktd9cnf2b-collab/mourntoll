"""Grubenwagen, Salzbruch und Stollen. blender -b -t 4 -P tools/mining.py -- --preview"""

from math import cos, sin, pi, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import export
from vault import Module, rotate, PALE, DARK, BRASS, IRON, STEEL, OAK, SIDES, COPPER, GOLD


ICE = "b9e8e3"


def halite(m, at, size, frame):
    # Die kubische Spaltbarkeit bleibt auch bei gestuften, angelösten Kanten sichtbar.
    rim = [(-.39,-.5),(.34,-.5),(.5,-.35),(.5,.4),(.38,.5),(-.35,.5),(-.5,.34),(-.5,-.4)]
    rows = []
    for y,r in [(-.5,.75),(-.16,1),(.29,.98),(.448,.91),(.462,.76)]:
        row = []
        for x,z in rim:
            slope = (x*.187-z*.068)*max(0,y)
            local = Vector((r*x,y+slope,r*z))
            row.append(Vector(at)+frame @ (local*Vector(size)))
        rows.append(row)
    start = m.grid(rows,ICE,"bone")
    for j,dye in enumerate(("375053","286a78","479899","81dad3","e2fff0")):
        for i in range(len(rim)):
            index = start+j*len(rim)+i
            m.tone(index,dye)
            if j == 3:
                m.finish(index,"eye")


def cart():
    m = Module()
    for i in range(-2, 3):
        m.box((.32*i, .37, 0), (.135, .06, 1.34), "5c3927")
    m.box((0, .82, 0), (1.09, .15, .73), IRON)
    for s in SIDES:
        m.box((0, .428, s*.5), (1.49, .056, .098), STEEL)
        m.box((0, .455, s*.5), (1.49, .018, .086), PALE)
        m.tube([(s*.354, .73, -.57), (s*.354, .73, .57)], .057, IRON)
        for i in range(3):
            y = .96+i*.148
            m.box((0, y, s*(.32+i*.042)), (.98+i*.116, .144, .078), OAK,
                  rotation=rotate(s*.274, "X"))
            m.box((s*(.46+i*.058), y, 0), (.083, .147, .62+i*.082), "724a32",
                  rotation=rotate(-s*.366, "Z"))
        for rib in (-1, 0, 1):
            m.beam((rib*.38, .85, s*.34), (rib*.50, 1.35, s*.48), .067, IRON)
            for i in range(3):
                m.oval((rib*(.41+i*.03), .961+.148*i, s*(.406+.042*i)),
                       (.025, .025, .026), GOLD, "brass", 6, 4)
        m.box((0, 1.358, s*.43), (1.31, .092, .121), IRON)
        m.box((s*.60, 1.358, 0), (.11, .092, .77), IRON)
        m.box((0, 1.403, s*.43), (1.31, .017, .114), STEEL)
        m.beam((.54, 1.08, s*.29), (.703, 1.29, s*.29), .051, STEEL)
    m.tube([(.703, 1.29, -.36), (.703, 1.29, .36)], .045, BRASS)
    m.box((0, 1.19, 0), (1.04, .26, .71), DARK)
    for i in range(-2, 3):
        for j in range(-1, 2):
            spin = rotate(i*.47, "X") @ rotate(j*.71) @ rotate((i-j)*.86, "Z")
            m.box((i*.2, 1.41-.05*abs(i), j*.218), (.239, .25, .219),
                  ("7b9695", "95b8b2", "bed4d3")[(i-j)%3], rotation=spin, bevel=.036)
    for i in (-1, 0, 1):
        halite(m,(.21+i*.144,1.52,.092+i*.105),(.131,.43-abs(i)*.124,.142),
               rotate(-.47*i+.12,"Z"))
    for s in SIDES:
        m.box((0,1.285,s*.448),(.266,.19,.04),"70412b",bevel=.012)
        for k in SIDES:
            m.beam((k*.089,1.22,s*.478),(-k*.089,1.339,s*.478),.027,GOLD,.02,"brass")
        for i in range(4):
            x = .045*i-.295
            m.tube([(x,1.327,s*.502),(x,1.421,s*.487),(x,1.426,s*.358),
                    (x,1.343,s*.361)],.014,"c19253","leather")
    # Der Haken greift über den Beschlag und durch den senkrechten Lampenbügel.
    m.box((.407,1.365,.454),(.079,.129,.107),IRON,"iron")
    m.tube([(.407,1.364,.44),(.407,1.423,.481),(.407,1.415,.592),
            (.407,1.468,.602)],.019,GOLD,"brass")
    m.build("Cart",.13)

    m = Module()
    # Eine Grubenlampe hängt am Wagenrand. Ihr Glas bleibt immer rund.
    m.profile((0,0,0),[(-.137,.062),(-.122,.094),(-.095,.088)],BRASS,"brass")
    m.profile((0,0,0),[(-.097,.071),(.084,.071)],"ffab48","eye")
    m.profile((0,0,0),[(.081,.087),(.107,.098),(.15,.047)],BRASS,"brass")
    m.loop((0,.17,0),.058,.061,.012,IRON)
    for i in range(5):
        turn = rotate(i*tau/5)
        m.tube([turn @ Vector((0,h,.077)) for h in (-.11,.087)],.008,IRON,"iron")
    m.build("PitLamp")

    m = Module()
    # Spurkranz nach innen, Lauffläche 266 mm unter Achsmitte.
    axis = rotate(pi/2, "X")
    m.profile((0, 0, 0), [(-.079, .20), (-.079, .281), (-.059, .281), (-.049, .266),
              (.056, .266), (.064, .248), (.064, .20), (-.079, .20)], IRON,
              "brass", 24, axis, False)
    m.loop((0, 0, .063), .229, .229, .011, STEEL, sides=24)
    for i in range(4):
        m.box((0, 0, 0), (.04, .43, .06), STEEL, rotation=rotate((i+.5)*pi/4, "Z"))
    m.profile((0, 0, 0), [(-.085, .069), (.087, .083), (.106, .056)], BRASS, "brass", 10, axis)
    m.profile((0,0,0),[(.105,.039),(.12,.038)],STEEL,"iron",frame=axis)
    for i in range(8):
        turn = rotate(tau*(i+.5)/8,"Z")
        rivet = turn @ Vector((0,.228,.071))
        m.oval(rivet,(.02,.02,.014),GOLD,"brass")
        m.beam(turn @ Vector((0,.064,.03)),turn @ Vector((0,.201,.03)),
               .017,COPPER,.013,"brass",.003)
    m.build("Wheel")

    m = Module()
    socket = Vector((-.291, 1.904, -.18))
    foot = Vector((-.08, 1.16, .19))
    m.tube([foot, socket], [.045, .032], OAK)
    m.tube([socket.lerp(foot, .17), socket.lerp(foot, -.04)], .051, BRASS)
    m.box(socket, (.143, .126, .135), STEEL, rotation=rotate(pi/4))
    for s in SIDES:
        points = [socket+Vector((s*.39*t, -.225*t*t, -s*.39*t)) for t in (0, .37, .7, .89, 1)]
        m.tube(points, [.069, .056, .041, .028, .009], "b4b1a2", "brass", 6)
    m.build("Pickaxe")


def outcrop():
    m = Module()
    ring = [(.48, .16), (.23, .42), (-.32, .46), (-.49, .06),
            (-.41, -.27), (-.14, -.48), (.29, -.41), (.49, -.21)]
    m.grid([[(x*r, y+z*.09, z*r) for x, z in ring] for y, r in
            [(-.45, .72), (-.16, .94), (.13, 1), (.45, .71)]], "ffffff")
    m.build("Rock")
    m = Module()
    halite(m,(0,0,0),(.68,.964,.63),rotate(.09))
    halite(m,(.255,.047,-.21),(.34,.693,.423),rotate(-.18,"Z"))
    halite(m,(-.221,-.093,.218),(.37,.491,.371),rotate(.23,"Z"))
    m.build("Crystal")
    m = Module()
    m.box((0, 0, 0), (1, .004, .69), "94b4af", bevel=0)
    m.box((.13, .001, .31), (.41, .004, .43), ICE, bevel=0)
    m.build("Vein")


def workshop():
    m = Module()
    for s in SIDES:
        m.box((s*.36, .41, 0), (.106, .82, .18), OAK)
        m.box((s*.36, .69, 0), (.133, .18, .212), IRON)
        m.profile((s*.36, .68, 0), [(-.086, .094), (.086, .094)], BRASS, frame=rotate(pi/2, "Z"))
    m.tube([(-.52, .68, 0), (.52, .68, 0)], .05, STEEL)
    m.tube([(-.279, .68, 0), (.279, .68, 0)], .087, OAK)
    rope = [(-.254+i*.047/12, .68+.101*sin(i*tau/12), .101*cos(i*tau/12)) for i in range(133)]
    m.tube(rope+[(.263, .01, .101)], .021, PALE, sides=6)
    m.beam((.49, .71, 0), (.49, .36, 0), .072, COPPER)
    m.tube([(.48, .39, 0), (.72, .39, 0)], .039, OAK)
    m.build("Winch")
    m = Module()
    m.box((0, 0, 0), (.151, 1, .042), "c79c71", bevel=.006)
    m.box((-.029, -.27, .02), (.008, .297, .004), OAK, bevel=0)
    m.build("Plank")
    m = Module()
    m.grid([[(-.50, y, -.015), (-.34, y, -.025), (.50, y, 0), (-.40, y, .025)]
            for y in (-.005, .005)], OAK)
    m.build("Splinter")
    m = Module()
    m.box((0, 0, 0), (1.06, .006, .16), OAK, bevel=0)
    for s in SIDES:
        m.box((s*.362,.004,0),(.201,.005,.116),IRON,bevel=0)
        m.box((s*.421,.009,0),(.047,.007,.049),BRASS,"brass",bevel=0)
    m.build("Sleeper")
    m = Module()
    m.box((0, .007, 0), (.105, .006, 1), IRON, bevel=0)
    m.box((0,.012,0),(.055,.004,1),"c2b9a2","iron",bevel=0)
    m.build("Rail")


if __name__ == "__main__":
    cart()
    outcrop()
    workshop()
    export("mining")
