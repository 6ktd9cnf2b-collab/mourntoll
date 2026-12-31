"""Kopfplastiken in Millimetern, mit der Halsmitte als Bezugspunkt."""

from math import cos, exp, pi, sin, sqrt, tau


# Höhe, halbe Breite, vorderster und hinterster Punkt des Querschnitts.
# Der Hinterkopf beginnt erst über dem Unterkiefer.
SKULL = (
    (32, 13, 89, 62), (36, 24, 98, 47), (42, 34, 102, 27),
    (49, 45, 103, 10), (56, 53, 102, -7), (63, 59, 99, -19),
    (69, 62, 100, -29), (78, 64, 101, -42), (90, 66, 101, -57),
    (105, 69, 99, -74), (120, 73, 98, -86), (138, 76, 96, -94),
    (151, 75, 96, -98), (164, 74, 98, -100), (175, 75, 99, -101),
    (184, 76, 98, -100), (196, 76, 96, -96), (207, 75, 92, -90),
    (218, 73, 86, -82), (230, 68, 77, -72), (242, 61, 65, -62),
    (253, 51, 53, -49), (262, 37, 39, -35), (267, 23, 24, -23),
    (270, 7, 7, -7),
)
# Die Haut behält selbst in den geschützten Augenhöhlen etwas warmes Streulicht.
# Haut, Haar, Iris, Abstand der Pupillen, Kieferbreite, Nasenvorsprung.
PORTRAITS = {
    "Pilgrim": ("b98467", "493729", "766750", 64, 1.00, 1.00),
    "Smith": ("b5785b", "372620", "644635", 67, 1.14, 1.05),
    "Merchant": ("c08c6b", "794632", "637058", 62, 0.88, 0.78),
    "Elder": ("ac7961", "a99b8d", "64716c", 63, 0.93, 1.17),
    "Miller": ("b9795a", "bd8c53", "3e615b", 65, 1.02, 0.92),
    "Sexton": ("956049", "423534", "91654f", 61, 0.96, 1.1),
}


def _point(x, y, depth):
    return x * 0.001, y * 0.001, -depth * 0.001


def _rgb(value):
    return tuple(c / 255 for c in bytes.fromhex(value))


def _tone(color, gain):
    return tuple(min(1.0, c * gain) for c in color)


def _blend(a, b, t):
    return tuple(x + t * (y - x) for x, y in zip(a, b))


def _bump(distance, radius):
    return exp(-(distance / radius) ** 2)


def _sample(profile, h):
    for low, high in zip(profile, profile[1:]):
        if h <= high[0]:
            return _blend(low[1:], high[1:], max(0, (h - low[0]) / (high[0] - low[0])))
    return profile[-1][1:]


def _surface(mesh, rows, kind="skin", closed=False, flip=False, dome=False):
    """Halte Farbverläufe und zugehörige Punkte beim Modellieren zusammen."""
    points = [[p for p, _ in row] for row in rows]
    index = mesh.grid(points, rows[0][0][1], kind, closed=closed, caps=closed and not dome, flip=flip)
    if dome:
        n = len(rows[-1])
        last = index + (len(rows) - 1) * n
        mesh.faces.append(tuple(reversed(range(last, last + n))))
    for row in rows:
        for _, tint in row:
            mesh.tone(index, tint)
            index += 1


class _Head:
    def __init__(self, mesh, role):
        self.mesh = mesh
        self.role = role
        skin, hair, iris, distance, self.jaw, self.nose = PORTRAITS[role]
        self.skin, self.hair, self.iris = map(_rgb, (skin, hair, iris))
        self.eye_x = distance * 0.5
        self.merchant = role in ("Merchant", "Miller")
        self.elder = role == "Elder"

    def section(self, y):
        width, front, back = _sample(SKULL, y)
        width *= 1 + (self.jaw - 1) * _bump(y - 72, 88)
        return width, front, back

    def relief(self, x, y):
        """Stirn, Jochbein, Nasenrücken und Oberkiefer teilen dieselbe Haut."""
        lateral = x
        x = abs(x)
        eye = x - self.eye_x
        socket = _bump(eye, 22) * _bump(y - 154, 12)
        socket_rim = _bump(eye, 18) * _bump(y - 142 - eye * 0.1, 4)
        temple = _bump(x - 59, 14) * _bump(y - 159, 25)
        brow = _bump(eye + 5, 25) * _bump(y - 171 - 0.09 * eye, 9)
        cheek = _bump(x - 43, 19) * _bump(y - 134, 15)
        hollow = _bump(x - 50, 16) * _bump(y - 96, 20)
        bridge = _bump(x, 10.5 * self.nose) * _bump(y - 132, 28)
        tip = _bump(x, 12.5) * _bump(y - 114, 11)
        wing = _bump(x - 12, 6.7) * _bump(y - 109, 7.3)
        philtrum = _bump(x - 4, 2.8) * _bump(y - 94, 7)
        fold = _bump(x - 17 - 0.44 * (107 - y), 3.6) * _bump(y - 92, 16)
        depth = -11 * socket + (5 if self.merchant else 8) * brow + 6 * cheek
        depth -= (2 if self.role in ("Merchant", "Smith") else 6) * hollow + (3 if self.elder else 1.3) * fold
        depth += self.nose * (17 * bridge + 16 * tip + 13.5 * wing) + 1.8 * philtrum
        depth += (3.4 if self.elder else 1.8) * socket_rim - temple * 3.2
        depth += _bump(x - 7, 3.5) * _bump(y - 171, 13) * (1 if self.merchant else 3)
        shade = 1 - 0.48 * socket - 0.12 * hollow - 0.23 * fold - 0.17 * temple
        shade -= (0.20 if self.elder else 0.11) * socket_rim
        shade -= 0.36 * _bump(x, 19) * _bump(y - 103, 4)
        shade -= 0.28 * _bump(x, 21) * _bump(y - 69, 5)
        shade -= 0.18 * _bump(x - 12, 5) * _bump(y - 134, 25)
        shade -= 0.22 * _bump(x - 23, 6) * _bump(y - 79, 5)
        shade -= 0.17 * _bump(x - 64, 18) * _bump(y - 106, 52)
        # Feine, ortsfeste Flecken und Rötungen brechen spiegelgleiche Wangen.
        grain = sin(100 * sin(lateral * 0.7 + y * 0.1) + y + lateral)
        shade += grain * (0.038 if self.elder else 0.021)
        tint = _blend(self.skin, (0.74, 0.30, 0.235), 0.24 * cheek + 0.31 * tip)
        if self.role == "Miller":
            # Sommersprossen und ein Streifen Mehl auf der rechten Wange.
            shade -= max(0, grain) ** 9 * cheek * 0.38
            flour = _bump(lateral + 49, 17) * _bump(y + 0.56 * lateral - 94, 6)
            tint = _blend(tint, (1.0, 0.91, 0.74), (0.53 + 0.32 * grain) * flour)
        if self.role == "Sexton":
            scar = _bump(lateral - 44 + (y - 166) * 0.45, 2.4) * _bump(y - 174, 24)
            depth -= 1.25 * scar
            shade += 0.26 * scar
        if not self.merchant:
            stubble = _bump(y - 64 - x * 0.56, 20)
            tint = _blend(tint, _tone(self.hair, 0.77), 0.61 * stubble)
        return depth, _tone(tint, shade)

    def depth(self, x, y):
        width, front, back = self.section(y)
        c = sqrt(max(0, 1 - (x / width) ** 2))
        return front - (front - back) * 0.5 * (1 - c) ** 1.4 + self.relief(x, y)[0]

    def skull(self):
        # Engere Schleifen über den Nasenflügeln und an den Augenlidern.
        angles = [i * 0.041 for i in range(-23, 24)]
        angles += [angles[-1] + i * (tau - 2 * angles[-1]) / 22 for i in range(1, 22)]
        levels = [y for y, *_ in SKULL if y < 78 or y > 175]
        levels += [78, 84, 90, 94, 98, 101, 104, 106, 108, 110, 113, 116, 119,
                   123, 128, 133, 138, 143, 147, 151, 155, 159, 163, 167, 171, 175]
        rows = []
        for y in sorted(levels):
            width, front, back = self.section(y)
            row = []
            for a in angles:
                x = width * sin(a)
                c = cos(a)
                detail, tint = self.relief(x, y)
                if c >= 0:
                    d = front - (front - back) * 0.5 * (1 - c) ** 1.4 + detail
                else:
                    d = front - (front - back) * 0.5 * (1 - c)
                    tint = self.skin
                row.append((_point(x, y, d), _tone(tint, 1 - 0.24 * _bump(y - 32, 13))))
            rows.append(row)
        _surface(self.mesh, rows, closed=True)

    def eye(self, side):
        # Die Lidspalte verjüngt sich an beiden Augenwinkeln. Glanzlicht und
        # Pupille folgen der Wölbung der Hornhaut bis unter das obere Lid.
        rows = [[] for _ in range(15)]
        for i in range(29):
            u = i / 14 - 1
            arc = max(0.035, (1 - u * u) ** 0.85)
            x = side * (self.eye_x + 15.0 * u)
            center = 154 + (2.1 if self.merchant else 0.7) * u - 1.1 * u ** 2 + side * 0.45
            top = center + (3.7 if self.elder else 4.8) * arc - 1.3 * u * arc
            bottom = center - (3.3 + 0.7 * u) * arc
            for j in range(9):
                t = j / 8
                y = bottom + (top - bottom) * t
                d = self.depth(x, y) + 0.7 + arc * (4.6 + 1.1 * sin(pi * t))
                radius = sqrt((u * 15 + 0.25) ** 2 + (y - 155.5) ** 2)
                tint = _tone((0.71, 0.64, 0.57), 0.52 + 0.48 * arc)
                if radius < 6.4:
                    tint = _tone(self.iris, 0.36 if radius > 5.1 else 1.23 - t * 0.6)
                if radius < 2.7:
                    tint = (0.093, 0.065, 0.052)
                if i == 14 + 2 * side and j == 5:
                    tint = (0.65, 0.60, 0.56)
                rows[j + 3].append((_point(x, y, d), _tone(tint, 1 - 0.48 * t ** 3)))
            for j, y, lift, value in (
                    (0, bottom - 8 * arc, -1.5, 0.62), (1, bottom - 3 * arc, 3, 0.82),
                    (2, bottom - 0.9 * arc, 5, 0.41), (12, top + 1.2 * arc, 5.2, 0.12),
                    (13, top + 3.7 * arc, 3, 0.63), (14, top + 6 * arc, -1, 0.39)):
                d = self.depth(x, y) + 0.72 + arc * lift
                rows[j].append((_point(x, y, d), _tone(self.skin, value * (0.68 + 0.32 * arc))))
        first = len(self.mesh.vertices)
        _surface(self.mesh, rows, "eye", flip=side < 0)
        # Beim Schließen gleitet das obere Lid über die Iris. Die äußeren
        # Hautreihen bleiben fest mit den Augenwinkeln verbunden.
        blink = self.mesh.shapes.setdefault("Blink", {})
        for i in range(len(rows[0])):
            low, high = rows[3][i][0], rows[11][i][0]
            travel = high[1] - low[1]
            for j in range(1, 14):
                index = first + j * len(rows[0]) + i
                x, y, z = self.mesh.vertices[index]
                if j < 3:
                    y += travel * 0.07 * j
                elif j <= 11:
                    y = low[1] + travel * (0.14 + 0.005 * (j - 3))
                    z = low[2] - travel * 0.04
                else:
                    y -= travel * (0.82 if j == 12 else 0.37)
                    z = min(z, low[2]) - travel * 0.13
                blink[index] = (x, y, z)

    def brow(self, side):
        color = _tone(self.hair, 0.58 if self.elder else 0.72)
        peak = {"Merchant": 6, "Smith": -1, "Pilgrim": 3, "Elder": 2, "Miller": 1, "Sexton": 5}[self.role]
        for strand in range(3):
            points = []
            for i in range(9):
                t = i / 8
                x = side * (11 + t * 46 + strand * 2.5)
                y = (165 if self.merchant else 161) + (5 + peak) * sin(t * 2.63)
                y += (strand * 2.3 + 1) * (1 - t ** 2) - 5 * t ** 4
                if self.elder:
                    y += 6 * (1 - t)
                y += side * (0.3 if self.elder else 1.3) + 0.65 * sin(i * 3 + strand)
                points.append(_point(x, y, self.depth(x, y) + 0.95))
            self.mesh.tube(points, [r * (0.00065 if self.merchant else 0.00093)
                                    for r in (0.95, 2.8, 2.9, 2.6, 2.2, 2.0, 1.7, 1.2, 0.27)],
                           _tone(color, 1 + strand * 0.12), "hair", sides=5)

    def mouth(self):
        lip = _blend(self.skin, (0.56, 0.245, 0.20), 0.58 if self.merchant else 0.34)
        rows = [[] for _ in range(8)]
        for i in range(25):
            u = i / 12 - 1
            taper = 1 - u * u
            x = u * (26 if self.role == "Smith" else 24)
            y = 80 + 0.8 * sin(5 * u) ** 2 - 1.2 * u ** 4 + 0.6 * u
            cupid = 1.4 * _bump(abs(x) - 5, 3.4)
            for row, (rise, lift, value) in zip(rows, (
                    (-9, -1, 0.72), (-6.5, 3.4, 0.95), (-3.5, 5.4, 0.94), (-0.8, 4, 0.62),
                    (0, 3.7, 0.23), (1.1, 5.5, 0.62), (3.8 + cupid, 4.6, 0.73), (8, -1, 0.98))):
                h = y + rise * (0.1 + (0.82 if self.merchant else 0.63) * taper)
                d = self.depth(x, h) + 0.7 + lift * taper
                row.append((_point(x, h, d), _tone(self.skin if abs(rise) >= 8 else lip, value)))
        _surface(self.mesh, rows)
        for side in (-1, 1):
            points = []
            for x, y in ((4, 104), (6, 105), (9, 106), (12, 106), (14, 105)):
                points.append(_point(side * x, y, self.depth(x, y) + 0.65))
            self.mesh.tube(points, [0.0003, 0.0017, 0.002, 0.0014, 0.00025],
                           _tone(self.skin, 0.27), "dark", sides=6)

    def ear(self, side):
        color = _blend(self.skin, (0.62, 0.24, 0.19), 0.24)
        rows = []
        # Querschnitte mit Helix, Gegenleiste und tiefer Ohrmuschel.
        for r, depth, gain in ((0.09, 3, 0.38), (0.38, 6, 0.61), (0.54, 11, 0.91),
                               (0.70, 8, 0.68), (0.82, 11, 0.95), (0.96, 9, 1.04),
                               (1, 6, 0.79), (0.82, -4, 0.85), (0.13, -7, 0.77)):
            row = []
            for j in range(18):
                a = tau * j / 18
                y = 133 + 27 * cos(a) * r
                x = 78 + r * (12 + 3 * cos(a)) * sin(a) + 0.12 * (y - 133) + 2.1 * sin(3 * a) * r
                point = _point(side * x, y, depth - (x - 76) * 0.53)
                row.append((point, _tone(color, gain)))
            rows.append(row)
        _surface(self.mesh, rows, closed=True, flip=side < 0)

    def hairline(self, angle):
        fringe = {"Elder": 257, "Merchant": 217, "Pilgrim": 203, "Smith": 213, "Miller": 199, "Sexton": 229}[self.role]
        level, = _sample((
            (0, fringe), (0.32, fringe + 6), (0.74, 248 if self.elder else fringe - 5),
            (0.94, 186), (1.13, 177), (1.31, 105 if not self.merchant else 149), (1.42, 153), (1.59, 159),
            (1.82, 124), (2.12, 92), (2.7, 86), (pi, 89)), abs(angle))
        if self.role == "Pilgrim":
            level -= 16 * _bump(angle + 0.53, 0.21)
        elif self.role == "Smith":
            level += 10 * _bump(abs(angle) - 0.74, 0.28)
        elif self.merchant:
            level -= 12 * _bump(angle - 0.51, 0.23)
        return level + 2.9 * sin(13 * angle) + 2.7 * sin(23 * angle + 1.2)

    def locks(self):
        # Haare über der Schläfe folgen der Stirn und fallen frei vor die Ohren.
        for side in (-1, 1):
            if self.merchant:
                path = [(57, 224, 52), (63, 209, 66), (69, 186, 57), (71, 171, 49),
                        (72, 152, 41), (76, 136, 37), (78, 123, 32), (75, 110, 31),
                        (72, 104, 35), (70, 99, 41)]
            elif self.elder:
                path = [(61, 222, 29), (66, 205, 48), (71, 181, 41), (74, 165, 34),
                        (74, 150, 33), (75, 135, 32), (74, 122, 34), (71, 116, 35)]
            else:
                path = [(56, 221, 55), (64, 203, 61), (68, 185, 57), (72, 172, 49),
                        (72, 157, 41), (75, 146, 38), (76, 136, 35), (73, 124, 31)]
            for j in range(3):
                points, radii = [], []
                for i, (x, y, d) in enumerate(path):
                    t = i / (len(path) - 1)
                    points.append(_point(side * (x + 2 * sin(i + j)),
                                         y + t * (4 * j + side * 5), d + j * 3.2))
                    radii.append(0.00028 + 0.0058 * (1 - t ** 1.4))
                self.mesh.tube(points, radii, _tone(self.hair, 0.75 + 0.21 * j), "hair", sides=5)
        if self.role == "Pilgrim" or self.merchant:
            for j in range(5):
                points = []
                for i in range(11):
                    t = i / 10
                    x = (1 if self.merchant else -1) * (61 * t - 8 + j * 2.2)
                    y = 235 - t * (34 + j * 2) - 13 * sin(t * pi) + 7 * sin(t * 2 * pi)
                    if self.merchant:
                        y += 18 * t
                    d = self.depth(x, y) + 2 + 8.6 * sin(t * pi) - 0.88 * j
                    points.append(_point(x, y, d))
                self.mesh.tube(points, [0.002, 0.004, 0.005, 0.006, 0.006, 0.005, 0.005,
                                       0.004, 0.003, 0.002, 0.0002],
                               _tone(self.hair, 0.92 + 0.19 * sin(j * 3.7)), "hair", sides=6)

    def coiffure(self):
        rows = []
        for i in range(19):
            row = []
            t = i / 18
            for j in range(88):
                a = tau * (j / 88 - 0.5)
                bottom = self.hairline(a)
                y = bottom + (270 - bottom) * sin(t * pi / 2)
                width, front, back = self.section(y)
                c = cos(a)
                d = front - (front - back) * 0.5 * (1 - c) ** (1.4 if c > 0 else 1)
                # Haarbündel folgen dem Wirbel, mit versetzten feinen Rillen.
                sweep = -10 * sin(a) if self.merchant else 11 * cos(a)
                phase = 23 * a + sweep * sin(2.6 * t) + 1.85 * sin(5 * a)
                wave = 0.73 * sin(phase) + 0.27 * cos(2 * phase + 1)
                volume = (8 if self.merchant else 6.1) + 1.5 * wave
                if self.role == "Pilgrim":
                    volume += 8 * _bump(a + 0.55, 0.8) * _bump(t - 0.15, 0.3)
                elif self.elder:
                    volume *= 0.8 - 1.1 * _bump(a, 0.9)
                if i == 0:
                    volume = -3
                push = volume * cos(t * pi / 2)
                x = (width + push) * sin(a)
                point = _point(x, y + volume * t, d + push * c)
                tint = _tone(self.hair, (0.63 if i == 0 else 1) + 0.21 * wave + 0.12 * cos(7 * a + 4 * t))
                row.append((point, tint))
            rows.append(row)
        _surface(self.mesh, rows, "hair", closed=True, dome=True)
        if self.merchant:
            self.bun()

    def bun(self):
        self.mesh.oval(_point(0, 210, -83), (0.054, 0.055, 0.044),
                       _tone(self.hair, 0.75), "hair", 18, 12)
        for j in range(9):
            points = []
            for i in range(11):
                t = i / 10
                a = tau * j / 9 + t * 1.5
                r = (44 + 12 * sin(pi * t)) * cos(t * 1.5)
                points.append(_point(r * sin(a), 210 + r * cos(a), -62 - 65 * sin(t * 1.5)))
            self.mesh.tube(points, [0.012 * (1 - (i / 10) ** 2) + 0.001 for i in range(11)],
                           _tone(self.hair, 1 + 0.13 * cos(3 * j)), "hair", sides=7)

    def beard(self):
        # Seitlich auslaufender Bart unter den Wangen, bis zur Kinnunterseite.
        length = {"Elder": 69, "Smith": 46, "Pilgrim": 9, "Sexton": 89}[self.role]
        rows = []
        for i in range(16):
            row = []
            t = min(1, i / 11)
            # Der Bart rollt unter das Kinn zurück und läuft im Hals aus.
            under = max(0, i - 11) / 4
            for j in range(57):
                u = j / 28 - 1
                a = u * 1.31
                top = 65 + 29 * _bump(abs(u) - 0.57, 0.25) + 92 * u ** 4
                if self.role == "Smith":
                    top += 8 * _bump(abs(u) - 0.64, 0.22)
                wave = sin(55 * u + 2 * t + sin(15 * u + 3 * t)) + 0.4 * cos(27 * u + 3 * t)
                top += 1.3 * wave + 6 * _bump(u, 0.14)
                y = top + (41 + 32 * u * u - top) * t
                width, _, _ = self.section(y)
                x = width * sin(a)
                d = self.depth(x, y)
                bulk = (1 - abs(u) ** 6) * (1 + 0.34 * wave)
                x += (3 + 3 * t + bulk + 0.35 * length * t) * sin(a)
                d += (3 + bulk * (1 + 6 * t) + length * 0.18 * t) * cos(a)
                y -= (length + wave * 2) * t * t * (1 - u * u)
                if self.elder:
                    x *= 1 - 0.45 * t ** 3
                    y += 6 * cos(11 * u) * t ** 2
                if self.role == "Sexton":
                    x *= 1 - 0.29 * t ** 3
                    y += 24 * _bump(u, 0.144) * t ** 3
                d -= 4 * abs(u) ** 4
                if i == 0 or j in (0, 56):
                    d -= 5
                    x -= 5 * sin(a)
                d -= under * (72 * cos(a) + 13)
                x *= 1 - 0.36 * under ** 2
                y += under ** 1.6 * (length + 17)
                shade = 0.79 + 0.15 * wave + 0.14 * cos(23 * u + 2 * t) - 0.19 * under
                shade += 0.085 * sin(71 * sin(13 * u + 2.4 * t))
                if self.elder:
                    shade += 0.11 * sin(8 * u)
                tint = _tone(self.hair, shade)
                if self.role == "Sexton":
                    grey = _bump(u + 0.41, 0.13) + 0.65 * _bump(u - 0.39, 0.11)
                    tint = _blend(tint, (0.69, 0.65, 0.62), grey * (0.63 + 0.18 * wave))
                row.append((_point(x, y, d), tint))
            rows.append(row)
        _surface(self.mesh, rows[::-1], "hair")
        self.moustache()

    def moustache(self):
        short = self.role == "Pilgrim"
        for side in (-1, 1):
            for j in range(5):
                points = []
                for i in range(9):
                    t = i / 8
                    x = side * (-0.68 + j * 0.13 + t * (32 + 3 * sin(j)))
                    y = 97 - 2.45 * j - (23 if not short else 16) * t ** 2.7
                    y += t * (1.1 * sin(2 * i + j) + side)
                    if self.elder:
                        y -= 11 * t ** 3
                    d = self.depth(x, y) + 0.8 + 0.4 * j + (3 if short else 6) * sin(pi * t)
                    d += (0.4 if short else 2.5) * t
                    points.append(_point(x, y, d))
                self.mesh.tube(points, [r * (0.00072 if short else 0.001)
                                        for r in (2.0, 3, 3.6, 3.8, 4, 3.8, 3.4, 2, 0.3)],
                               _tone(self.hair, 0.77 + 0.15 * sin(j * 3.8)), "hair", sides=5)

    def furrows(self):
        for side in (-1, 1):
            for j in range(3):
                points = []
                for i in range(6):
                    x = side * (44 + 3 * i)
                    y = 154 - 1.5 * j + 0.75 * sin(i) + i * (0.55 - 1.2 * j)
                    points.append(_point(x, y, self.depth(x, y)))
                self.mesh.tube(points, [0.0002, 0.0005, 0.0008, 0.0007, 0.0004, 0.0001],
                               _tone(self.skin, 0.56), sides=4)
        for y in (185, 194, 202):
            points = []
            for i in range(15):
                x = (i - 7) * (6 - (y - 185) * 0.08)
                h = y + 1.2 * cos(x * 0.14 + y) - 0.003 * x * x + 0.45 * sin(x * 1.26)
                points.append(_point(x, h, self.depth(x, h)))
            self.mesh.tube(points, 0.00046, _tone(self.skin, 0.71), sides=4)


def face(mesh, role: str) -> None:
    """Füge einen vollständigen Kopf am beweglichen Halsgelenk hinzu."""
    head = _Head(mesh, role)
    head.skull()
    for side in (-1, 1):
        head.eye(side)
        head.brow(side)
        head.ear(side)
    head.mouth()
    head.coiffure()
    head.locks()
    if not head.merchant:
        head.beard()
    if head.elder:
        head.furrows()


def _mask(x, y):
    """Über dem dunklen Untergrund steht nur die knöcherne Außenschale vor."""
    s = abs(x)
    orbit = sqrt(((s - 45) / 33) ** 2 + ((y - 150 - 0.20 * (s - 45)) / 20) ** 2)
    nasal = sqrt((x / 14) ** 2 + ((y - 107) / 22) ** 2)
    brow = _bump(y - 171 - 0.25 * (s - 38), 11) * _bump(s - 42, 42)
    ridge = _bump(orbit - 1.18, 0.31)
    bridge = _bump(x, 12) * _bump(y - 143, 25)
    arch = _bump(s - 77, 29) * _bump(y - 120 - 0.24 * (s - 67), 13)
    cheek = _bump(s - 53, 14) * _bump(y - 91, 22)
    mouth = _bump(s, 48) * _bump(y - 60, 11)
    jaw = _bump(s - 46 - 0.7 * (y - 44), 11) * _bump(y - 50, 25)
    base = 130 * sqrt(max(0, 1 - (x / 136) ** 2 - ((y - 146) / 150) ** 2)) - 2
    chin = 125 + 14 * _bump(y - 78, 20) - 0.007 * x * x
    depth = max(base, chin - 0.009 * (y - 58) ** 2)
    depth += 14 + 17 * brow + 9 * ridge + 25 * bridge + 18 * arch + 11 * jaw
    depth -= 13 * cheek + 16 * mouth + 28 * _bump(nasal, 0.86)
    depth += 14 * _bump(orbit - 1.15, 0.57)
    depth -= 21 * _bump(orbit, 0.93)
    # Stark abgewetzte Kanten, dunkle Oxidation und einzelne Gussnarben.
    grain = sin(57 * sin(x * 0.57 + 0.3 * y) + y + 0.4 * x)
    depth += grain * 0.53
    value = 0.78 + 0.23 * brow + 0.22 * ridge + 0.18 * arch + 0.14 * jaw
    value += 0.083 * grain + 0.09 * cos(0.24 * y + 0.22 * x) * cos(0.4 * x)
    value *= 1 - 0.96 * _bump(orbit, 1.05)
    value *= 1 - 0.95 * _bump(nasal, 1.12)
    value *= 1 - 0.75 * mouth - 0.48 * cheek
    return depth, _tone((0.64, 0.568, 0.464), value), orbit


def _teeth(mesh):
    for i in range(-4, 5):
        x = i * 9.7
        root = 61 + 0.07 * abs(x)
        depth = 136 - 0.007 * x * x
        for direction in (-1, 1):
            length = 11 + 2.4 * cos(i * 3.2 + direction)
            if abs(i) == 3 and direction > 0:
                length += 4
            rows = []
            for t, r, shade in ((0, 0.7, 0.98), (0.25, 1, 0.84), (0.74, 0.88, 0.65), (1, 0.35, 0.35)):
                y = root + direction * (1.2 + t * length)
                row = []
                for j in range(6):
                    a = j * tau / 6
                    p = _point(x + 4.7 * r * sin(a), y, depth + 5.7 * r * cos(a) + 1.9 * direction)
                    row.append((p, _tone((0.66, 0.57, 0.46), shade + 0.07 * sin(i * 4))))
                rows.append(row)
            _surface(mesh, rows, "bone", closed=True, flip=direction < 0)


def revenant(mesh) -> None:
    """Eisenbeschlagene Totenmaske mit freien Augenhöhlen für die Lichtpunkte."""
    # Höhe und Breite folgen dem gebrochenen Kiefer und den Jochbögen.
    profile = ((14, 14), (22, 38), (44, 63), (66, 74), (83, 72), (99, 82),
               (114, 102), (128, 112), (151, 110), (189, 119), (216, 112),
               (235, 98), (251, 80), (270, 58), (282, 35), (289, 8))
    # Die Augenöffnungen bestehen aus echten Aussparungen. Unbenutzte Punkte
    # im Inneren der Augenhöhlen werden gar nicht erst in das Mesh aufgenommen.
    last = []
    for i in range(57):
        y = 14 + 275 * i / 56
        width, = _sample(profile, y)
        row = []
        for j in range(49):
            x = width * (j / 24 - 1)
            depth, tint, orbit = _mask(x, y)
            if orbit < 0.67:
                row.append(None)
                continue
            if orbit < 1.05:
                # Den Rand in die dunkle Augenhöhle einrollen.
                depth -= 26 * (1.05 - orbit) / 0.38
                tint = _tone(tint, 0.47)
            if j in (0, 48) or i in (0, 56):
                depth -= 21
                tint = _tone(tint, 0.36)
            row.append(mesh.vertex(_point(x, y, depth), tint, "bone"))
            if last and j:
                quad = (last[j - 1], row[j - 1], row[j], last[j])
                if None not in quad:
                    mesh.faces.append(quad)
        last = row
    _teeth(mesh)
    # Das Eisenband greift um den Hinterkopf und hält die Maske an den Schläfen.
    rows = []
    for y, inset, tint in ((146, -2, "302b28"), (148, 6, "61574a"), (151, 6, "958060"),
                           (153, 4, "3f3933"), (171, 4, "524739"), (173, 6, "958060"),
                           (176, 6, "61574a"), (178, -2, "302b28")):
        row = []
        for j in range(53):
            a = 0.80 + j * (tau - 1.60) / 52
            r = sqrt(1 - ((y - 146) / 150) ** 2)
            row.append((_point((136 * r + inset) * sin(a), y, (130 * r + inset) * cos(a) - 2), tint))
        rows.append(row)
    _surface(mesh, rows, "iron")
    for side in (-1, 1):
        for a in (1.09, 1.56, 2.04, 2.52):
            mesh.oval(_point(side * 139 * sin(a), 162, 133 * cos(a) - 2),
                      (0.006, 0.006, 0.006), "a18863", "brass", 7, 5)
    # Mittelschiene verläuft spitz zwischen den Brauen und wird an der
    # Stirnplatte mit drei einzeln gesetzten Messingnieten gefasst.
    rows = []
    for i in range(25):
        t = i / 24
        y = 169 + 116 * t
        width = 2 + 17 * sin(pi * t) + 4 * sin(t * pi * 4)
        row = []
        for k in range(-4, 5):
            x = width * k / 4
            depth, _, _ = _mask(x, y)
            tint = "bd9e75" if abs(k) == 3 else ("766e5b" if k == 0 else "423b36")
            row.append((_point(x, y, depth + 8 - abs(k) * 1.45), tint))
        rows.append(row)
    _surface(mesh, rows, "iron")
    for y in (196, 228, 261):
        depth, _, _ = _mask(0, y)
        mesh.oval(_point(0, y, depth + 7), (0.005, 0.005, 0.003), "b08d54", "brass", 8, 5)
