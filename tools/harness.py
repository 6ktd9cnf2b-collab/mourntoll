"""Geschobene Harnische. Maße in Metern, Ursprung an Hüfte bzw. Schulter."""

from math import cos, pi, sin, tau

# Stahl, Einfassung und Email des Glockenzeichens.
FINISH = {
    "Pilgrim": ("737f87", "bd8c55", "286669"),
    "plate": ("b6bfc6", "dba84a", "592520"),
    "Warden": ("4c525c", "ac804d", "692d1e"),
    "Sovereign": ("403d48", "d69e58", "861e20"),
}
RECESS = "221f20"
LEATHER = "542f1d"
GILT = "e3be80"


def _metal(mesh, rows, colors):
    """Eingetriebene Kanten bleiben dunkel, Grate sind blank gescheuert."""
    first = mesh.grid(rows, colors[0], "iron")
    for j, (row, color) in enumerate(zip(rows, colors, strict=True)):
        base = tuple(v / 255 for v in bytes.fromhex(color))
        for i, (x, y, z) in enumerate(row):
            wear = 0.083 * cos(63 * x + 23 * z) * sin(84 * y - 16 * z)
            oxide = max(0, sin(27 * z + 73 * x) * cos(36 * y - 17 * x)) ** 3
            patina = (0.008, -0.083, -0.14)
            tint = tuple(c * (1 + wear + oxide * p) for c, p in zip(base, patina))
            mesh.tone(first + j * len(row) + i, tint)


def _rivet(mesh, point, size, tint=GILT):
    mesh.oval(point, (size, size, size), tint, "brass", sides=7, rings=4)


# Taillierung über Gürtel, Rippenbogen und Schlüsselbein. Der Rücken ist
# flacher als die Brust. Alle Auflagen folgen demselben Querschnitt.
SECTIONS = (
    (0.080, 0.200, 0.154, 0.149),
    (0.153, 0.190, 0.149, 0.147),
    (0.223, 0.200, 0.161, 0.149),
    (0.308, 0.220, 0.183, 0.153),
    (0.386, 0.243, 0.201, 0.161),
    (0.432, 0.251, 0.204, 0.163),
    (0.467, 0.252, 0.199, 0.162),
    (0.531, 0.245, 0.174, 0.148),
    (0.58, 0.227, 0.148, 0.132),
    (0.615, 0.192, 0.123, 0.109),
    (0.644, 0.119, 0.092, 0.091),
)


def _chest(role, angle, height, offset=0):
    for lo, hi in zip(SECTIONS, SECTIONS[1:]):
        if height <= hi[0]:
            break
    t = (height - lo[0]) / (hi[0] - lo[0])
    width, front, back = (a + t * (b - a) for a, b in zip(lo[1:], hi[1:]))
    s, c = sin(angle), cos(angle)
    # Der Mittelgrat läuft zum Gürtel spitz zu. Die seitlichen Kanneluren
    # fächern zur Schulter auf und enden unter dem Kragen.
    crest = max(0, sin(pi * (height - 0.105) / 0.505))
    keel = 0.019 * max(0, c) ** 64
    folds = 0.006 * cos(26 * abs(s) / (0.78 + height)) * (s * c) ** 2 * 4
    if role == "Sovereign":
        folds *= 1.8
    elif role == "Warden":
        folds *= 0.4
    elif role in ("jerkin", "mail"):
        keel, folds = 0, 0
    elif role == "plate":
        keel *= 1.65
        folds *= 2.4
    r = offset + crest * (keel + folds)
    depth = front if c > 0 else back
    return (s * (width + r), height, -c * (depth + r))


def _fauld(mesh, role):
    """Drei überlappende Bauchreifen mit versenkten Scharnieren."""
    steel, brass, _ = FINISH[role]
    for layer in range(3):
        def hem(angle):
            return 0.111 + layer * 0.054 + (0.009 + 0.006 * layer) * sin(angle) ** 2

        rows = []
        trim = brass if layer == 0 or role != "Pilgrim" else "adb0a8"
        profile = [(0, -0.003, RECESS), (0.001, 0.011, RECESS), (0.005, 0.018, trim),
                   (0.011, 0.018, trim), (0.015, 0.015, steel), (0.034, 0.011, steel),
                   (0.066 if layer < 2 else 0.088, 0.004, RECESS)]
        angles = [i * tau / 48 for i in range(48)]
        for rise, inset, _ in profile:
            rows.append([_chest(role, a, hem(a) + rise, inset) for a in angles])
        _metal(mesh, rows, [color for _, _, color in profile])
        for angle in (-1.6, -0.97, -0.41, 0.41, 0.97, 1.6):
            _rivet(mesh, _chest(role, angle, hem(angle) + 0.029, 0.013), 0.0075, brass)


def _cuirass(mesh, role):
    steel, brass, _ = FINISH[role]
    # Das Gewicht der Brustplatte liegt seitlich auf den Reifen. Der gewölbte
    # Mittelteil hat eine tiefere Schneppe mit eingerolltem Unterrand.
    def hem(a):
        return 0.257 + 0.048 * abs(sin(a)) + 0.016 * max(0, -cos(a))

    def chased(angle, height, proud=0.002):
        base = hem(angle) + 0.02
        height = max(base, height)
        t = (height - base) / (0.644 - base)
        return _chest(role, angle, height, 0.013 * (1 - t) ** 3 + proud)

    angles = [i * tau / 80 for i in range(80)]
    rows = []
    colors = []
    for rise, offset, color in [(0, -0.007, RECESS), (0.001, 0.014, RECESS),
                                (0.005, 0.018, brass), (0.012, 0.017, brass),
                                (0.016, 0.013, RECESS), (0.02, 0.013, steel)]:
        rows.append([_chest(role, a, hem(a) + rise, offset) for a in angles])
        colors.append(color)
    for i in range(1, 16):
        t = i / 15
        rows.append([_chest(role, a, (hem(a) + 0.02) * (1 - t) + 0.644 * t, 0.013 * (1 - t) ** 3)
                     for a in angles])
        colors.append(steel)
    _metal(mesh, rows, colors)
    for side in (-1, 1):
        for i in range(1, 7):
            a = side * (0.253 * i - 0.08)
            _rivet(mesh, _chest(role, a, hem(a) + 0.033, 0.013), 0.006, brass)
        # Der äußere Zug folgt der Schneppe, die Blattspitzen fächern zur
        # Achsel auf. Alle Linien liegen auf derselben Wölbung wie das Blech.
        count = {"Pilgrim": 2, "Warden": 1, "Sovereign": 4, "plate": 3}[role]
        for j in range(count):
            line = []
            radii = []
            for i in range(21):
                u = i * 0.05
                a = side * (0.036 + (1.35 - j * 0.153) * u)
                height = hem(a) + 0.048 + 0.02 * j + (0.109 - 0.018 * j) * u ** 3
                line.append(chased(a, height))
                radii.append(0.0015 + (0.0065 if j == 0 else 0.0038) * sin(pi * u) ** 0.7)
            mesh.tube(line, radii, brass if j % 2 == 0 else "b5a68d", "brass", sides=6)
        # Breiter, nach der Kehle eingezogener Rand mit betonter Hohlkehle.
        collar = []
        for i in range(20):
            a = side * i * 0.06
            h = 0.501 + 0.051 * abs(sin(a)) + 0.036 * sin(a) ** 2
            collar.append(chased(a, h))
        mesh.tube(collar, 0.011, RECESS, "iron")
        mesh.tube([(x, y + 0.004, z - 0.005) for x, y, z in collar], 0.008, brass, "brass")
        for a in (0.19, 0.39, 0.59):
            h = 0.482 + 0.051 * sin(a) + 0.036 * sin(a) ** 2
            _rivet(mesh, chased(a * side, h), 0.0065, brass)
        if role == "Sovereign":
            for j in range(4):
                points = [chased(side * (0.052 + 0.029 * i + 0.16 * j),
                                  0.454 + i * 0.005 - 0.008 * j) for i in range(11)]
                mesh.tube(points, [0.002 + 0.0066 * sin(i * pi / 10) for i in range(11)],
                          brass, "brass", sides=6)
        elif role == "Warden":
            for j in range(3):
                points = [chased(side * (0.32 + j * 0.166 + i * 0.015),
                                  0.332 + 0.018 * j + i * 0.007) for i in range(12)]
                mesh.tube(points, [0.001 + 0.011 * sin(i * pi / 11) for i in range(12)],
                          "90857c", "iron", sides=6)


def _strap(mesh, role, side):
    # Gewölbter Querschnitt mit zwei abgesetzten, helleren Lederkanten.
    crossed = role == "jerkin"

    def point(t, across=0, proud=0.005):
        if crossed:
            angle = side * (2.24 * t - 1.12) + 1.72 * across
            return _chest(role, angle, 0.135 + 0.462 * t, proud + 0.013 + 0.005 * side)
        angle = side * (0.155 + 0.946 * t) + across
        return _chest(role, angle, 0.416 + 0.183 * t, proud)

    section = [(-0.09, -0.005), (-0.09, 0.006), (-0.074, 0.01), (0.074, 0.01),
               (0.09, 0.006), (0.09, -0.005)]
    steps = 30 if crossed else 16
    rows = [[point(i / steps, dx, dy) for dx, dy in section] for i in range(steps + 1)]
    mesh.grid(rows, "3a211c" if crossed else LEATHER, "leather")
    for edge in (-0.074, 0.074):
        cord = [point(i / steps, edge, 0.01) for i in range(steps + 1)]
        mesh.tube(cord, 0.002, "9e6938", "leather", sides=5)
    brass = "bd935c" if crossed else FINISH[role][1]
    studs = (0.12, 0.26, 0.36, 0.81, 0.91) if crossed else (0.11, 0.26, 0.77)
    for t in studs:
        _rivet(mesh, point(t, 0, 0.011), 0.007, brass)
    # Geschlossene Schnalle mit Dorn.
    start, end = (0.654, 0.736) if crossed else (0.4, 0.56)
    buckle = [point(t, u, 0.014) for t, u in [(start, -0.1), (start, 0.1), (end, 0.1),
                                             (end, -0.1), (start, -0.1)]]
    for a, b in zip(buckle, buckle[1:]):
        mesh.tube([a, b], 0.005, brass, "brass")
        _rivet(mesh, a, 0.006, brass)
    mesh.tube([point(t, 0, 0.017) for t in (start - 0.01, end + 0.01)], 0.003, GILT, "brass")


def _seal(mesh, role):
    """Erhabene Glocke mit Klöppel auf dunklem Grubenschmelz."""
    steel, brass, enamel = FINISH[role]
    # In das Blech eingelassener Schild. Sein Rücken sitzt im Brustpanzer.
    shape = {
        "Pilgrim": [(-0.097, 0.005), (-0.034, 0.047), (0.012, 0.054),
                    (0.04, 0.047), (0.063, 0.026), (0.069, 0.007)],
        "Warden": [(-0.074, 0.051), (-0.045, 0.083), (0.035, 0.082),
                   (0.069, 0.048), (0.073, 0.012)],
        "Sovereign": [(-0.125, 0.004), (-0.054, 0.036), (-0.031, 0.063),
                      (0.027, 0.083), (0.062, 0.048), (0.095, 0.01)],
    }[role]
    for scale, depth, color in [(1.0, -0.216, steel), (0.93, -0.22, brass), (0.79, -0.225, enamel)]:
        rows = []
        for h, width in shape:
            row = []
            for i in range(20):
                a = i * tau / 20
                z = depth - 0.022 * cos(a) + 1.36 * h * h
                row.append((scale * width * sin(a), 0.423 + h * scale, z))
            rows.append(row)
        mesh.grid(rows, color, "brass" if color == brass else "iron")
    # Relief in halber Tiefe mit zurückspringender Lippe und Kronenöse.
    rows = []
    for y, r in [(0.394, 0.033), (0.399, 0.032), (0.404, 0.025), (0.432, 0.02),
                 (0.443, 0.016), (0.449, 0.006), (0.455, 0.006)]:
        rows.append([(r * sin(i * tau / 20), y, -0.243 - 0.42 * r * cos(i * tau / 20))
                     for i in range(20)])
    mesh.grid(rows, brass, "brass")
    _rivet(mesh, (0, 0.387, -0.248), 0.009)
    _rivet(mesh, (0, 0.458, -0.245), 0.008)
    for side in (-1, 1):
        for i in range(1, 4):
            h, width = shape[i]
            _rivet(mesh, (side * width * 0.84, 0.423 + h * 0.88, -0.232 + 1.36 * h * h), 0.0045)


def breastplate(mesh, role):
    _fauld(mesh, role)
    _cuirass(mesh, role)
    for side in (-1, 1):
        _strap(mesh, role, side)
    _seal(mesh, role)


def _shell(mesh, role, side, scale):
    """Über dem Armloch läuft der Rand nach oben, außen zum Ellbogen hinab."""
    steel, brass, _ = FINISH[role]
    # Höhe, Halbmesser und Färbung des umgebördelten Randes und der Kuppel.
    cap = [(-0.006, 0.120, RECESS), (-0.005, 0.141, RECESS), (0.001, 0.151, brass),
           (0.01, 0.151, brass), (0.014, 0.148, RECESS), (0.018, 0.147, steel),
           (0.047, 0.137, steel), (0.08, 0.12, steel), (0.103, 0.096, steel),
           (0.121, 0.069, steel), (0.132, 0.037, steel), (0.137, 0.016, steel)]
    if role == "Warden":
        cap = [(h * 1.21, r * (1.0 - h * 1.53), c) for h, r, c in cap]

    def project(angle, h, r, offset=0):
        s, c = sin(angle), cos(angle)
        outward = side * s
        pleat = (0.007 if role == "Warden" else 0.003) * cos(10 * angle)
        radius = (r + offset + pleat * r / 0.15) * scale
        drop = 0.052 * outward + 0.017 * outward ** 2 + 0.014 * max(-c, 0)
        x = (0.031 - 0.09 * h) * side * scale + s * radius
        return (x, scale * (h - drop * r / 0.15), -c * radius * 1.13)

    angles = [i * tau / 40 for i in range(40)]
    rows = [[project(a, h, r) for a in angles] for h, r, _ in cap]
    _metal(mesh, rows, [color for _, _, color in cap])
    for i in range(-1, 7):
        a = side * (i * pi / 5)
        _rivet(mesh, project(a, *cap[5][:2]), 0.0075 * scale, brass)
    # Der König trägt hohe, nach außen getriebene Blattkämme.
    if role == "Sovereign":
        for i in range(-2, 3):
            a = side * (pi / 2 + 0.55 * i)
            rows = []
            for j in range(4, 12):
                h, r, _ = cap[j]
                u = (j - 4) / 7
                lift = 0.115 * sin(pi * u) ** 2.8 * (1 - 0.24 * abs(i))
                inner = project(a, h - 0.006, r - 0.012)
                left = project(a - 0.155, h, r, 0.003)
                right = project(a + 0.155, h, r, 0.003)
                peak = project(a, h + lift + 0.003, r + 0.32 * lift)
                rows.append([inner, left, peak, right])
            _metal(mesh, rows, [brass, "977044", "77522b", brass, brass, brass, "826546", brass])
            mesh.tube([row[2] for row in rows], 0.0032, GILT, "brass", sides=5)
    else:
        ribs = range(-2, 3) if role == "Warden" else (-1, 0, 1)
        for i in ribs:
            a = side * (pi / 2 + i * (pi / 5 if role == "Warden" else 0.775))
            rib = [project(a, h, r, 0.003) for h, r, _ in cap[4:]]
            mesh.tube(rib, [0.002, 0.005, 0.007, 0.006, 0.006, 0.005, 0.004, 0.002],
                      brass if role == "Warden" else "adb0a8", "brass", sides=6)

    # Schulterrosette über dem Gleitniet. Die Außenseite der Waffenschulter
    # bleibt beim Pilger schlicht, damit sich der Schwertarm frei hebt.
    if role != "Pilgrim" or side > 0:
        a = side * (0.093 if role == "Sovereign" else 0.55)
        x, y, z = project(a, *cap[6][:2])
        hub = (x + 0.003 * side, y + 0.006, z - 0.006)
        axis = (sin(a) * 0.80, 0.60, -cos(a) * 0.80)

        def at(t):
            return tuple(pos + t * d for pos, d in zip(hub, axis))

        mesh.tube([at(-0.027), at(0.002), at(0.005), at(0.008), at(0.011)],
                  [0.048, 0.045, 0.043, 0.04, 0.034], brass, "brass", sides=12)
        mesh.tube([at(0.01), at(0.016)], 0.031, RECESS, "iron", sides=12)
        mesh.tube([at(0.013), at(0.021), at(0.035)], [0.022, 0.025, 0.007], GILT, "brass", sides=8)
        for i in range(8):
            b = i * tau / 8
            px, py, pz = at(0.017)
            u, v = 0.028 * cos(b), 0.028 * sin(b)
            stud = (px + u * cos(a) - 0.60 * v * sin(a), py + 0.8 * v,
                    pz + u * sin(a) + 0.60 * v * cos(a))
            _rivet(mesh, stud, 0.0045, brass)


def pauldron(mesh, role, side):
    """Zwei überlappende Geschübe unter einer bombierten Schulterkachel."""
    scale = {"Pilgrim": 0.92, "Warden": 1.07, "Sovereign": 1.27}[role]
    steel, brass, _ = FINISH[role]
    _shell(mesh, role, side, scale)
    for layer in range(2):
        def lame(angle, h, r):
            s, c = sin(angle), cos(angle)
            radius = (0.132 + r - 0.013 * layer) * scale
            drop = 0.054 * s * side + 0.012 * s * s + 0.012 * max(-c, 0)
            x = s * radius + side * (0.023 - 0.007 * layer)
            y = (h - 0.065 - 0.056 * layer) * scale - drop
            return (x, y, -c * radius * 1.065)

        profile = [(0.0, -0.012, RECESS), (0.001, 0.003, RECESS), (0.006, 0.008, brass),
                   (0.011, 0.008, brass), (0.016, 0.005, steel),
                   (0.04, -0.001, steel), (0.086, -0.01, RECESS)]
        rows = [[lame(i * tau / 32, h, r) for i in range(32)] for h, r, _ in profile]
        _metal(mesh, rows, [color for _, _, color in profile])
        for angle in (0.08, 0.82, 2.32, 3.06):
            _rivet(mesh, lame(angle * side, 0.027, 0.004), 0.0075, brass)


def _plate(mesh):
    """Über dem hellen Kürass sitzt eine vergoldete Verstärkungsrippe."""
    _fauld(mesh, "plate")
    _cuirass(mesh, "plate")
    _, brass, enamel = FINISH["plate"]
    for side in (-1, 1):
        for j in range(4):
            leaf, radii = [], []
            for i in range(17):
                t = i / 16
                angle = side * (0.03 + (1.13 - j * 0.173) * (1 - cos(pi * t / 2)))
                h = 0.338 + j * 0.029 + (0.198 - 0.035 * j) * t
                leaf.append(_chest("plate", angle, h, 0.006))
                radii.append(0.003 + (0.012 - 0.0015 * j) * sin(t * pi))
            mesh.tube(leaf, radii, brass if j % 2 == 0 else "878483", "brass", sides=7)
            _rivet(mesh, leaf[-1], 0.009)
    crest = [_chest("plate", 0, y, d) for y, d in
             [(0.238, 0.022), (0.285, 0.02), (0.36, 0.013), (0.421, 0.011),
              (0.455, 0.01), (0.512, 0.012), (0.568, 0.008)]]
    mesh.tube(crest, [0.002, 0.014, 0.022, 0.038, 0.033, 0.016, 0.004], brass, "brass", sides=8)
    mesh.tube([(0, 0.427, z) for z in (-0.254, -0.28, -0.29)],
              [0.043, 0.046, 0.029], "edd193", "brass", sides=4)
    mesh.oval((0, 0.427, -0.291), (0.018, 0.025, 0.011), enamel, "eye", sides=8, rings=5)


def _jerkin(mesh):
    """Steppnähte trennen leicht gepolsterte Felder aus Wildleder."""
    rows, colors = [], []
    for j in range(33):
        h = 0.11 + 0.534 * j / 32
        row = []
        for i in range(80):
            a = tau * i / 80
            seam = min(abs(sin((i - j) * pi / 8)), abs(sin((i + j) * pi / 8)))
            row.append(_chest("jerkin", a, h, 0.011 * seam ** 0.52))
            fade = 0.63 + 0.38 * seam ** 0.42 + 0.067 * sin(1.38 * i + 0.63 * j)
            colors.append((0.65 * fade, 0.392 * fade, 0.203 * fade))
        rows.append(row)
    first = mesh.grid(rows, LEATHER, "leather")
    for i, tint in enumerate(colors):
        mesh.tone(first + i, tint)
    for side in (-1, 1):
        _strap(mesh, "jerkin", side)
        for a in (0.223, 0.681):
            seam = [_chest("jerkin", side * a, 0.136 + i * 0.025, 0.008) for i in range(19)]
            mesh.tube(seam, 0.004, "6c3823", "leather", sides=6)
        for i in range(3):
            width = 0.64 - i * 0.17
            points = [_chest("jerkin", side * t * width, 0.154 + 0.036 * i, 0.014)
                      for t in (0, 0.25, 0.5, 0.75, 1)]
            mesh.tube(points, 0.008, LEATHER, "leather", sides=6)
            _rivet(mesh, points[-1], 0.009)
    mesh.tube([(0, 0.366, z) for z in (-0.215, -0.231, -0.235)],
              [0.059, 0.063, 0.052], "b6854b", "brass", sides=20)
    mesh.tube([(0, 0.366, z) for z in (-0.233, -0.238)], 0.043, RECESS, "leather", sides=16)
    mesh.tube([(0, 0.366, z) for z in (-0.236, -0.263)], [0.036, 0.01], GILT, "brass", sides=6)


def _mail(mesh):
    """Versetzte, überlappende Reihen mit vertieften dunklen Ringmitten."""
    def surface(angle, h, offset=0):
        if h > 0.08:
            return _chest("mail", angle, h, offset)
        # Der Schurz weitet sich unter dem Gürtel über die Falten des Rocks.
        t = min(1, max(0, (0.049 - h) / 0.202))
        return (sin(angle) * (0.219 + 0.079 * t + offset), h,
                -cos(angle) * (0.173 + 0.042 * t + offset))

    for base, count, upper in [(0.158, 14, 0.643), (-0.205, 8, 0.043)]:
        skirt = base < 0
        # Der Rand fällt in leichten Bögen. Das obere Gewebe läuft unter dem
        # Kragen aus. Der Gürtel sitzt zwischen Hemd und Schurz.
        profile = [(base - 0.036, 0.0), (base - 0.03, 0.012), (base - 0.021, 0.016)]
        profile.extend((base + 0.057 * i, 0) for i in range(4 if skirt else 8))
        profile.append((upper, 0))
        rows = [[surface(i * tau / 40, h, d) for i in range(40)] for h, d in profile]
        _metal(mesh, rows, [RECESS, "ac8650", "685637"] + ["35363b"] * (len(rows) - 3))
        for j in range(count):
            for i in range(32):
                a = (i + 0.5 * (j % 2)) * tau / 32
                h = base + j * 0.029 + 0.007 * sin(7 * a)
                if not skirt:
                    h -= 0.037 * (j / count) ** 2 * cos(a) ** 10
                # Die Ringe kippen reihenweise abwechselnd nach rechts und
                # links. Der helle untere Bogen greift über die vorige Reihe.
                rings = []
                for radius, offset in [(1, 0.006), (0.53, 0.010)]:
                    row = []
                    for k in range(6):
                        b = k * tau / 6
                        v = radius * cos(b)
                        tilt = (0.031 if j % 2 else -0.031) * v
                        angle = a - 0.122 * radius * sin(b) + tilt
                        row.append(surface(angle, h + 0.027 * v, offset - 0.007 * v))
                    rings.append(row)
                tone = "bd9662" if j == 0 else "868d95" if j % 2 else "6c7377"
                first = mesh.grid(rings, "27272d", "iron")
                for k in (2, 3, 4):
                    mesh.tone(first + k, tone)


def equipment(mesh, item):
    """Austauschbare Rüstungsteile im Raum des Oberkörpers."""
    {"plate": _plate, "jerkin": _jerkin, "mail": _mail}[item](mesh)
