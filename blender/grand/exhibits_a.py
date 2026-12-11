"""Exhibits 1 to 5. Each stands on its own stage, at most 17.5 studs in radius and 21 tall, with its front towards -Y."""
import math
import random

from mathutils import Vector

from furniture import wheel
from kit import TAU, Kit, polar, smooth_path


def stage(k, r=17, top=1.2, stone="MarbleCream", trim="Brass", n=72):
    """Round two-step platform."""
    k.use(stone)
    k.lathe([(r, 0), (r, 0.45), (r - 0.15, 0.6), (r - 0.9, 0.6), (r - 0.9, top - 0.12), (r - 1.05, top), (0.01, top)], n=n)
    k.use(trim)
    k.torus((0, 0, top), r - 1.0, 0.1, n=n, m=6)


def field_crate(k, at, turn, name, size=3.0):
    """Low packing crate a thief can crouch beside."""
    with k.part(name, facing=turn), k.at(at, (0, 0, turn)):
        s = size
        k.use("WoodOak")
        k.box((s, s * 0.8, s * 0.8), (0, 0, s * 0.42), 0.03)
        k.use("WoodPale")
        for z in (0.08, 0.76):
            k.box((s * 1.08, s * 0.88, s * 0.14), (0, 0, s * z), 0.04)
        k.use("Black")
        k.box((s * 0.4, 0.06, s * 0.2), (0, -s * 0.42, s * 0.45), 0)


# ---------------------------------------------------------------- 1. Tyrannosaurus

def bone(k, a, b, r, knob=1.7, mid=None):
    """Long bone with swollen ends."""
    a, b = Vector(a), Vector(b)
    middle = a.lerp(b, 0.5) if mid is None else Vector(mid)
    k.tube([a, a.lerp(middle, 0.35), middle, middle.lerp(b, 0.65), b], [r * knob, r, r * 0.85, r, r * knob * 0.9], 10, curve=2)
    for p in (a, b):
        k.ball(p, r * knob, 10)


def tyrant_king():
    k = Kit("TyrantKing")
    k.use("Granite")
    k.lathe([(17.2, 0), (17.2, 1.3), (16.9, 1.6), (15.9, 1.6), (15.9, 0.6)], n=72)
    k.use("Sand")
    rng = random.Random(3)
    k.disc_terrain(16, lambda x, y: 1.25 + 0.35 * math.sin(x * 0.5 + 1) * math.cos(y * 0.6) + 0.12 * math.sin(x * 1.7 + y * 1.3), 0.2, 16, 56)
    k.use("SandstoneDark")
    for i in range(12):
        p = polar(rng.uniform(9, 14.5), rng.uniform(0, 360), 1.2)
        k.rock(p, (rng.uniform(0.5, 1.5), rng.uniform(0.5, 1.3), rng.uniform(0.3, 0.9)), i)

    with k.at((1.0, 0, 0.2), (0, 0, 24)):
        k.use("Bone")
        tail = smooth_path([(15.6, -1.5, 8.2), (12.5, 0.6, 9.3), (8.5, 0.5, 10.8), (4, 0, 11.6)], 9)
        back = smooth_path([(4, 0, 11.6), (0.5, 0, 12.2), (-3.2, 0, 12.1), (-5.8, 0, 12.9), (-7.6, 0, 14.6), (-9.0, 0, 16.0)], 6)
        for path, r0, r1 in ((tail, 0.16, 0.6), (back, 0.62, 0.46)):
            n = len(path)
            for i, p in enumerate(path):                 # vertebrae
                t = i / (n - 1)
                r = r0 + (r1 - r0) * t
                along = (path[min(i + 1, n - 1)] - path[max(i - 1, 0)]).normalized()
                with k.at(p):
                    k.tube([along * -0.36, along * -0.2, along * 0.2, along * 0.36], [r * 0.85, r * 0.62, r * 0.62, r * 0.85], 9)
                    up = (Vector((0, 0, 1)) - along * along.z).normalized()
                    tall = r * (2.5 if path is back else 1.9)
                    k.box((0.16, 0.14, tall), up * (r * 0.6 + tall / 2), 0.04, taper=0.7)
                    for s in (-1, 1):
                        k.rod((0, s * r * 0.5, r * 0.4), (0.1, s * r * 2.0, r * 0.7), r * 0.2, 5, r * 0.1)
                    if path is tail and i > 3:
                        k.rod((0, 0, -r * 0.6), (0.35, 0, -r * 2.8), r * 0.22, 5, 0.04)
        for i in range(11):                              # ribs
            x = 0.4 - 0.62 * i
            size = math.sin(math.pi * (0.22 + 0.62 * i / 10))
            top = 12.1 + (0.1 if i < 7 else 0.12 * (i - 6))
            for s in (-1, 1):
                k.tube([(x, s * 0.3, top), (x - 0.1, s * 2.1 * size, top - 0.4), (x - 0.3, s * 2.5 * size, top - 2.6 * size), (x - 0.9, s * 1.6 * size, top - 4.8 * size),
                        (x - 1.3, s * 0.5, top - 5.5 * size)], [0.2, 0.2, 0.17, 0.13, 0.08], 7, curve=4)
        for i in range(7):                               # belly ribs
            x = -0.8 - 0.75 * i
            z = 6.9 + 0.1 * abs(i - 3) ** 1.5
            k.tube([(x, -1.1, z + 0.6), (x - 0.25, 0, z), (x, 1.1, z + 0.6)], 0.07, 5, curve=3)
        for s in (-1, 1):                                # hips
            k.extrude([(1.4, 11.8), (2.4, 13.2), (4.4, 13.5), (6.2, 12.9), (6.6, 11.6), (5.0, 11.2), (4.2, 10.5), (3.2, 10.6), (2.4, 11.2)], 0.3, "Y", (0, s * 0.85, 0))
            k.tube([(3.4, s * 0.9, 10.8), (2.4, s * 0.6, 8.8), (1.5, s * 0.15, 7.0), (0.3, s * 0.12, 6.7), (2.4, s * 0.12, 6.6)], [0.4, 0.28, 0.3, 0.3, 0.2], 8, curve=3)
            k.tube([(4.5, s * 0.9, 10.8), (6.0, s * 0.5, 8.8), (7.0, s * 0.15, 7.4)], [0.36, 0.22, 0.2], 8, curve=3)
        for s, knee, ankle, toes in ((-1, (0.4, -2.0, 7.2), (3.6, -2.2, 3.7), (1.6, -2.3, 1.35)), (1, (2.2, 2.0, 6.9), (6.2, 2.2, 4.0), (4.6, 2.3, 1.35))):
            bone(k, (3.8, s * 1.4, 11.0), knee, 0.52)
            bone(k, Vector(knee) + Vector((0.15, 0, -0.5)), ankle, 0.36)
            k.rod(Vector(knee) + Vector((0.4, s * 0.45, -0.5)), Vector(ankle) + Vector((0, s * 0.35, 0.4)), 0.14, 7)
            for d in (-0.35, 0, 0.35):
                bone(k, Vector(ankle) + Vector((-0.1, d, -0.2)), Vector(toes) + Vector((0, d * 1.5, 0.45)), 0.17, 1.4)
                way = Vector((-1, d * 1.5, 0)).normalized()
                base = Vector(toes) + Vector((0, d * 1.5, 0.35))
                k.tube([base, base + way * 0.9 + Vector((0, 0, 0.12)), base + way * 1.7 - Vector((0, 0, 0.12))], [0.24, 0.2, 0.18], 7)
                k.tube([base + way * 1.7 - Vector((0, 0, 0.1)), base + way * 2.2, base + way * 2.6 - Vector((0, 0, 0.35))], [0.2, 0.14, 0.02], 6)
        for s in (-1, 1):                                # shoulders and little arms
            k.tube([(-3.4, s * 1.9, 11.6), (-4.8, s * 1.9, 10.2), (-5.9, s * 1.2, 8.9)], [0.2, 0.28, 0.4], 8, curve=3)
            bone(k, (-5.9, s * 1.3, 9.0), (-5.2, s * 1.7, 7.6), 0.17)
            bone(k, (-5.2, s * 1.7, 7.6), (-6.3, s * 1.7, 7.0), 0.11)
            for d in (-0.12, 0.12):
                k.tube([(-6.3, s * 1.7 + d, 7.0), (-6.9, s * 1.7 + d, 6.9), (-7.2, s * 1.7 + d, 6.5)], [0.1, 0.09, 0.015], 6)
        # skull, drawn facing -X from its hinge
        with k.at((-9.1, 0, 15.6), (0, -6, 0)):
            for s in (-1, 1):
                w = lambda x: s * (1.25 + 0.09 * x if x > -4 else 0.9 + 0.2 * (x + 4) * 0.6)
                bars = [([(0, 2.0), (-1.4, 2.5), (-3.4, 2.1), (-5.2, 1.6), (-6.2, 0.8), (-6.3, 0.1)], 0.3), ([(-6.2, 0.1), (-4.2, -0.1), (-2.2, 0.0), (-0.6, -0.3), (0.2, -0.5)], 0.3),
                        ([(0.0, 2.0), (0.3, 0.8), (0.2, -0.5)], 0.28), ([(-1.5, 2.4), (-1.4, 1.2), (-1.1, -0.1)], 0.22), ([(-2.5, 2.2), (-2.3, 1.1), (-2.3, 0.1)], 0.24),
                        ([(-4.6, 1.7), (-4.3, 0.9), (-4.5, 0.0)], 0.2)]
                for pts, r in bars:
                    k.tube([(x, w(x), z) for x, z in pts], r, 8, curve=3)
                k.extrude([(-4.5, 1.7), (-6.1, 0.9), (-6.2, 0.1), (-4.5, 0.0)], 0.2, "Y", (0, w(-5.2), 0))
                k.tube([(0.1, w(0), -0.6), (-1.6, w(-1.6), -2.3), (-4.0, w(-4) * 0.85, -3.4), (-5.8, w(-5.8) * 0.6, -3.5)], [0.4, 0.5, 0.36, 0.28], 8, curve=4)
                for i in range(9):                       # teeth
                    x = -6.0 + 0.5 * i
                    long = 0.95 - 0.07 * abs(i - 2.5)
                    k.tube([(x, w(x), 0.0), (x - 0.02, w(x), -long * 0.6), (x + 0.12, w(x) * 0.96, -long)], [0.15, 0.12, 0.01], 6)
                for i in range(8):
                    t = 0.3 + 0.085 * i
                    x, z = -0.3 - 5.6 * t, -0.9 - 2.75 * t ** 0.72
                    k.tube([(x, w(x) * 0.82, z), (x, w(x) * 0.82, z + 0.75)], [0.12, 0.01], 6)
            for x, z in ((-1.4, 2.5), (-3.4, 2.15), (-5.2, 1.6), (0.1, 2.0)):
                k.box((1.3, 2.1 if x > -4 else 1.5, 0.35), (x, 0, z), 0.12)
            k.ball((0.1, 0, 0.8), (0.6, 0.9, 1.0), 12)
    k.use("Iron")                                        # steel armature
    with k.at((1.0, 0, 0.2), (0, 0, 24)):
        for x, z in ((3.6, 10.6), (-4.8, 11.6), (10.5, 9.4)):
            k.rod((x, 0, 0.8), (x, 0, z), 0.14, 8)
            k.cyl(0.6, 0.8, 1.2, (x, 0), 16)
    k.use("LeafDark")
    from furniture import frond
    for i, (a, r) in enumerate(((200, 12.5), (330, 13), (95, 12.6))):
        with k.at(polar(r, a, 1.2)):
            for j in range(7):
                b = j * 137.5
                k.use("LeafDark" if j % 2 else "Leaf")
                frond(k, [(0, 0, 0), polar(1.2, b, 1.8), polar(2.6, b, 1.6)], 0.7, 7)
    field_crate(k, polar(13.0, -60, 1.1), 10, "Crate1")
    field_crate(k, polar(13.2, 168, 1.1), 250, "Crate2", 3.4)
    return k


# ---------------------------------------------------------------- 2. The pharaoh's tomb

def jackal(k, at, turn, name):
    with k.part(name, facing=turn), k.at(at, (0, 0, turn)):
        k.use("Black")
        k.tube([(-0.35, 0, 0.6), (-0.38, 0, 2.6)], [0.3, 0.36], 10)
        k.tube([(0.35, -0.35, 0.6), (0.38, 0, 2.6)], [0.3, 0.36], 10)
        for s, y in ((-0.35, 0), (0.35, -0.35)):
            k.box((0.5, 1.2, 0.3), (s, y - 0.25, 0.72), 0.1)
        k.lathe([(0.55, 3.4), (0.62, 3.9), (0.85, 4.9), (0.5, 5.3), (0.25, 5.5)], n=18)
        for s in (-1, 1):
            k.ball((s * 0.95, 0, 4.95), 0.32, 10)
            k.tube([(s * 1.0, 0, 4.9), (s * 1.1, 0.05, 3.9), (s * 0.95, -0.7, 3.5)], [0.22, 0.2, 0.17], 8)
            k.tube([(s * 0.22, 0.12, 6.5), (s * 0.3, 0.12, 7.0), (s * 0.28, 0.12, 7.6)], [0.17, 0.15, 0.01], 6)
        k.tube([(0, 0, 5.3), (0, 0.05, 5.9)], 0.3, 10)
        k.ball((0, 0, 6.2), (0.42, 0.5, 0.42), 14)
        k.tube([(0, -0.25, 6.15), (0, -0.85, 6.0), (0, -1.25, 5.9)], [0.3, 0.2, 0.13], 10)
        k.use("Gold")
        k.lathe([(0.82, 2.3), (0.62, 3.4), (0.58, 3.5)], n=18)
        k.lathe([(1.0, 4.75), (0.6, 5.35), (0.4, 5.4)], n=20)
        k.box((0.5, 0.12, 1.3), (0, -0.72, 2.6), 0.04)
        k.rod((-0.95, -0.85, 0.6), (-0.95, -0.85, 6.4), 0.08, 8)
        k.torus((-0.95, -0.85, 6.7), 0.28, 0.07, (0, 1, 0), 16, 6)
        k.use("PaintBlue")
        for i in range(3):
            k.torus((0, 0, 4.95 + 0.14 * i), 0.94 - 0.14 * i, 0.06, n=20, m=5)
        k.use("SandstoneDark")
        k.box((2.8, 2.6, 0.6), (0, -0.1, 0.3), 0.06)


def papyrus_column(k, x, y, z, h):
    k.use("Sandstone")
    k.lathe([(1.3, 0), (1.3, 0.5), (0.95, 0.6), (1.1, 1.4), (1.0, h * 0.72), (0.9, h * 0.78)], (x, y, z), 24)
    k.lathe([(0.9, h * 0.78), (1.1, h * 0.84), (1.7, h * 0.95), (1.75, h * 0.96), (0.9, h * 0.96)], (x, y, z), 24)
    k.box((2.0, 2.0, h * 0.04), (x, y, z + h * 0.98), 0.05)
    k.use("PaintBlue")
    for t in (0.2, 0.5, 0.79):
        k.torus((x, y, z + h * t), 1.08, 0.1, n=24, m=6)
    k.use("Terracotta")
    for t in (0.22, 0.52):
        k.torus((x, y, z + h * t + 0.15), 1.08, 0.09, n=24, m=6)
    k.use("Gold")
    for i in range(8):
        k.tube([(x + 1.0 * math.cos(TAU * i / 8), y + 1.0 * math.sin(TAU * i / 8), z + h * 0.8),
                (x + 1.68 * math.cos(TAU * i / 8), y + 1.68 * math.sin(TAU * i / 8), z + h * 0.94)], [0.12, 0.2], 5)


def pharaoh():
    k = Kit("SunPharaoh")
    k.use("SandstoneDark")
    k.lathe([(17.2, 0), (17.2, 0.7), (0.01, 0.7)], n=8, start=22.5)
    k.use("Sandstone")
    k.lathe([(16.2, 0.7), (16.2, 1.4), (0.01, 1.4)], n=8, start=22.5)
    # pylon gate across the back
    with k.at((0, 8.5, 1.4)):
        for s in (-1, 1):
            k.use("Sandstone")
            k.box((7.5, 3.6, 14), (s * 7.2, 0, 7), 0.15, taper=0.82)
            k.box((7.2, 3.9, 0.8), (s * 7.2, 0, 14.3), 0.2, taper=1.12)
            k.use("PaintBlue")
            k.box((6.4, 3.4, 0.3), (s * 7.2, -0.1, 12.2), 0.05)
            k.use("Terracotta")
            for z in (3.4, 8.2):
                k.box((6.8 - z * 0.07, 3.5 - z * 0.03, 0.22), (s * 7.2, -0.1, z), 0.03)
            k.use("SandstoneDark")                       # carved figures in profile
            for i, x in enumerate((-1.9, 0, 1.9)):
                with k.at((s * 7.2 + x, -1.66 + 0.02, 4.0)):
                    h = 3.4
                    k.box((0.5, 0.16, 1.5), (0, 0, 0.75), 0.04)
                    k.box((0.9, 0.16, 1.0), (0, 0, 1.9), 0.04, taper=1.25)
                    k.ball((0, 0, 2.85), (0.3, 0.12, 0.38), 10)
                    k.box((1.5, 0.12, 0.2), (0.5, 0, 2.2), 0.03, rot=(0, -20 - 10 * i, 0))
            for i in range(14):                          # rows of glyphs
                rng = random.Random(i + 40 * s)
                k.box((rng.uniform(0.2, 0.45), 0.12, rng.uniform(0.25, 0.55)), (s * 7.2 - 2.5 + (i % 7) * 0.83, -1.62, 9.2 + (i // 7) * 1.2), 0.02)
        k.use("Sandstone")
        k.box((8.4, 3.2, 2.2), (0, 0, 10.4), 0.12)
        k.box((9.0, 3.8, 0.7), (0, 0, 11.8), 0.2, taper=1.06)
        k.use("Gold")                                    # winged sun over the door
        k.ball((0, -1.7, 10.5), (0.75, 0.3, 0.75), 18)
        for s in (-1, 1):
            for j in range(3):
                k.tube([(s * 0.6, -1.72, 10.75 - 0.42 * j), (s * (2.2 - 0.3 * j), -1.72, 10.9 - 0.5 * j), (s * (4.0 - 0.7 * j), -1.7, 10.5 - 0.5 * j)], [0.2, 0.22, 0.05], 6, curve=3, flat=0.5)
        k.use("Black")
        k.box((6.2, 1.0, 9.4), (0, 1.0, 4.7), 0)
    for s in (-1, 1):
        papyrus_column(k, s * 12.2, 1.2, 1.4, 11)
        papyrus_column(k, s * 10.2, -7.5, 1.4, 8.6)
    # dais, open sarcophagus and its lid
    k.use("MarbleBlack")
    k.box((9, 13, 0.8), (0, -1.5, 1.8), 0.1)
    k.box((7.4, 11.4, 0.8), (0, -1.5, 2.6), 0.1)
    def coffin(scale, y0, y1, z):
        pts = [(-0.9, 0), (0.9, 0), (1.35, 3.0), (1.75, 6.0), (1.3, 7.0), (0.95, 7.6), (0.8, 8.6), (-0.8, 8.6), (-0.95, 7.6), (-1.3, 7.0), (-1.75, 6.0), (-1.35, 3.0)]
        return [(x * scale, (y - 4.3) * (1 - (1 - scale) * 0.4), z) for x, y in pts]
    with k.at((0, -1.6, 3.0)):
        k.use("Gold")
        k.loft([coffin(1.2, 0, 0, 0), coffin(1.3, 0, 0, 0.5), coffin(1.25, 0, 0, 1.6)])
        k.use("PaintBlue")
        k.loft([coffin(1.29, 0, 0, 0.7), coffin(1.29, 0, 0, 0.95)])
        k.loft([coffin(1.28, 0, 0, 1.2), coffin(1.27, 0, 0, 1.4)])
        k.use("Gold")                                    # the king's likeness
        with k.at((0, 0, 1.6)):
            k.loft([coffin(1.12, 0, 0, 0), coffin(1.05, 0, 0, 0.6), coffin(0.7, 0, 0, 1.15)])
            k.ball((0, 3.0, 1.35), (0.72, 0.9, 0.6), 18)
            k.box((0.2, 0.5, 0.3), (0, 2.95, 1.95), 0.08)
            k.tube([(0, 2.2, 1.6), (0, 1.5, 1.75)], [0.16, 0.2], 8)
            for s in (-1, 1):                            # crossed arms, crook and flail
                k.tube([(s * 1.15, 1.0, 0.95), (s * 0.9, -0.4, 1.2), (-s * 0.35, 0.5, 1.4)], [0.34, 0.3, 0.26], 8, curve=3)
            k.tube([(0.35, 0.4, 1.5), (0.9, 1.9, 1.6), (1.15, 2.3, 1.6), (1.35, 2.0, 1.6)], 0.1, 6, curve=4)
        k.use("PaintBlue")
        with k.at((0, 0, 1.6)):
            for j in range(7):
                y = 2.0 + 0.36 * j
                k.tube([(-1.12, y, 0.75), (-0.95, y + 0.1, 1.3), (0, y + 0.45, 1.5 if j > 4 else 1.12), (0.95, y + 0.1, 1.3), (1.12, y, 0.75)], 0.09, 6, curve=3)
            for j in range(6):
                y = -0.9 - 0.5 * j
                k.box((1.9 - 0.12 * j, 0.14, 0.1), (0, y, 1.14 - 0.0 * j), 0.02)
            for s in (-1, 1):
                k.ball((s * 0.28, 3.15, 1.88), (0.17, 0.1, 0.08), 8)
    for i, x in enumerate((-5.4, -4.2, 4.2, 5.4)):       # canopic jars
        with k.at((x, -6.6 + (0.5 if abs(x) > 5 else 0), 1.4)):
            k.use("MarbleCream")
            k.lathe([(0.45, 0), (0.5, 0.2), (0.72, 1.3), (0.6, 1.8), (0.4, 1.95)], n=18)
            k.use("Gold")
            k.ball((0, 0, 2.3), (0.4, 0.42, 0.45), 12)
            k.use("PaintBlue")
            k.torus((0, 0, 1.15), 0.7, 0.07, n=18, m=5)
    for s in (-1, 1):                                    # braziers, softly lit
        with k.at((s * 4.6, 3.6, 1.4)):
            k.use("Bronze")
            k.lathe([(0.8, 0), (0.3, 0.4), (0.22, 3.0), (0.9, 3.8), (1.0, 4.1), (0.8, 4.1), (0.5, 3.8)], n=18)
            k.use("GlassAmber")
            k.ball((0, 0, 4.3), (0.6, 0.6, 0.7), 12)
    jackal(k, (-7.2, -11.2, 1.4), -14, "Jackal1")
    jackal(k, (7.2, -11.2, 1.4), 14, "Jackal2")
    return k


# ---------------------------------------------------------------- 3. Lunar landing

def moon_height(x, y):
    h = 1.5 + 0.25 * math.sin(x * 0.45) * math.cos(y * 0.4 + 1) + 0.1 * math.sin(x * 1.3 + y)
    for cx, cy, r, d in ((-9.5, -7, 3.4, 0.9), (10.5, -3.5, 2.6, 0.7), (-3, -13, 2.2, 0.5), (9, 10, 3.6, 0.9), (-12, 5, 2.4, 0.6), (4.5, -11, 1.5, 0.4)):
        q = math.hypot(x - cx, y - cy) / r
        if q < 1.6:
            h += d * (0.55 * math.exp(-((q - 1.0) / 0.22) ** 2) - max(0, 1 - q * q) * 0.9)
    return max(0.5, h)


def astronaut(k, at, turn, name):
    with k.part(name, facing=turn), k.at(at, (0, 0, turn)):
        k.use("PaintWhite")
        for s in (-1, 1):
            k.tube([(s * 0.5, 0.05, 2.6), (s * 0.55, -0.15 * (s + 1), 1.5), (s * 0.6, 0, 0.5)], [0.48, 0.42, 0.4], 12, curve=3)
            k.ball((s * 0.6, -0.2, 0.3), (0.42, 0.7, 0.32), 12)
            k.tube([(s * 0.85, 0, 4.3), (s * 1.25, -0.15, 3.4), (s * 1.1, -0.9, 2.9 + 0.5 * s)], [0.4, 0.34, 0.28], 12, curve=3)
            for j in range(3):
                k.torus((s * 0.56, 0, 1.3 + 0.3 * j), 0.42, 0.06, n=18, m=6)
        k.lathe([(0.75, 2.4), (0.85, 2.8), (0.82, 3.6), (0.9, 4.3), (0.6, 4.7)], n=20)
        k.box((1.5, 0.9, 2.4), (0, 0.95, 3.9), 0.18)
        k.ball((0, 0, 5.35), (0.72, 0.75, 0.75), 20)
        k.box((0.9, 0.35, 0.7), (0, -0.85, 3.8), 0.08)
        k.use("GlassAmber")
        k.ball((0, -0.22, 5.38), (0.58, 0.62, 0.5), 18)
        k.use("Steel")
        k.torus((0, 0, 4.72), 0.58, 0.1, n=24, m=6)
        for s in (-1, 1):
            k.ball((s * 1.08, -1.0, 2.85 + 0.5 * s), 0.28, 10)
        k.use("PaintRed")
        k.box((0.2, 0.06, 0.2), (0.25, -1.04, 3.9), 0)
        k.use("PaintBlue")
        k.box((0.2, 0.06, 0.2), (-0.25, -1.04, 3.9), 0)


def lunar():
    k = Kit("LunarLanding")
    k.use("PaintBlack")
    k.lathe([(17.2, 0), (17.2, 1.2), (17, 1.4), (16.4, 1.4), (16.4, 0.4)], n=72)
    k.use("Moon")
    k.disc_terrain(16.4, moon_height, 0.2, 34, 84)
    rng = random.Random(9)
    for i in range(16):
        p = polar(rng.uniform(7, 15), rng.uniform(0, 360))
        s = rng.uniform(0.25, 0.85)
        k.rock((p.x, p.y, moon_height(p.x, p.y)), (s, s * 0.9, s * 0.7), i, 2)
    # descent stage
    with k.at((0.5, 1.5, 1.4), (0, 0, 22.5)):
        k.use("Foil")
        k.lathe([(4.2, 3.6), (4.4, 3.8), (4.4, 6.4), (4.2, 6.6)], n=8, start=22.5)
        k.use("Black")
        for _ in k.radial(4, 22.5):
            k.box((0.2, 2.2, 2.0), (4.1, 0, 5.1), 0.05)
        k.use("Steel")
        k.lathe([(0.7, 3.7), (0.9, 3.2), (1.5, 2.0), (1.4, 2.0), (0.8, 3.1), (0.6, 3.6)], n=24)
        k.use("Foil")
        for i in range(4):                               # legs
            a = 45 + 90 * i
            foot = polar(8.0, a, 0.25)
            k.tube([polar(4.2, a, 6.2), foot], [0.28, 0.2], 10)
            for s in (-1, 1):
                k.rod(polar(4.2, a + s * 20, 3.9), polar(6.6, a, 2.4), 0.13, 7)
                k.rod(polar(4.2, a + s * 20, 6.3), polar(5.6, a, 4.0), 0.1, 7)
            k.use("Steel")
            k.lathe([(1.1, 0), (1.2, 0.15), (0.9, 0.3), (0.2, 0.4)], (foot.x, foot.y, 0), n=20)
            k.use("Foil")
        k.use("PaintWhite")                              # ladder on the front leg
        with k.at(rot=(0, 0, -45)):
            for s in (-1, 1):
                k.rod((4.5, s * 0.45, 6.3), (7.4, s * 0.45, 1.3), 0.07, 6)
            for j in range(8):
                t = j / 7
                k.rod((4.5 + 2.9 * t, -0.45, 6.3 - 5 * t), (4.5 + 2.9 * t, 0.45, 6.3 - 5 * t), 0.06, 6)
            k.box((2.2, 1.8, 0.15), (5.0, 0, 6.5), 0.04)
        # ascent stage
        k.use("Steel")
        k.lathe([(2.7, 6.7), (3.2, 7.3), (3.2, 10.2), (2.6, 11.2), (1.2, 11.6)], n=10, start=18)
        for s in (-1, 1):
            k.ball((0.2, s * 3.1, 8.4), (1.7, 1.35, 1.55), 16)
            k.box((1.0, 0.8, 1.8), (-2.6, s * 1.7, 8.6), 0.15)
        k.use("PaintWhite")
        k.box((2.0, 3.2, 3.0), (2.7, 0, 8.7), 0.35)
        k.use("Black")
        for s in (-1, 1):
            k.extrude([(0, 0), (1.2, 0.3), (0.2, 1.3)] if s > 0 else [(0, 0), (-1.2, 0.3), (-0.2, 1.3)], 0.12, "X", (3.72, s * 0.25, 9.0))
        k.box((0.12, 1.3, 1.5), (3.74, 0, 7.8), 0.05)
        k.use("Foil")
        k.lathe([(3.3, 6.6), (3.35, 7.1), (3.2, 7.2)], n=10, start=18)
        k.use("Steel")
        for i in range(4):                               # thruster clusters
            c = polar(3.7, 45 + 90 * i, 9.6)
            k.rod(polar(2.9, 45 + 90 * i, 9.6), c, 0.1, 6)
            for d in (Vector((0, 0, 0.6)), Vector((0, 0, -0.6)), polar(0.6, 135 + 90 * i), polar(0.6, -45 + 90 * i)):
                k.tube([c, c + d * 0.4, c + d], [0.1, 0.1, 0.24], 8)
        k.rod((0, 0, 11.5), (0, 0, 13.0), 0.09, 6)       # antennas
        with k.at((-0.4, 1.4, 12.2), (35, 20, 0)):
            k.lathe([(0.1, 0), (0.7, 0.15), (1.15, 0.5), (1.1, 0.5), (0.6, 0.22), (0.05, 0.1)], n=24)
            k.rod((0, 0, 0), (0, 0, 0.8), 0.05, 5)
        k.rod((-0.4, 1.4, 11.0), (-0.4, 1.4, 12.2), 0.1, 6)
    # mission flag, instruments, tracks
    fx, fy = 10.2, -7.6
    z = moon_height(fx, fy)
    k.use("Steel")
    k.rod((fx, fy, z - 0.3), (fx, fy, z + 6.5), 0.07, 8)
    k.rod((fx, fy, z + 6.45), (fx + 3.4, fy, z + 6.45), 0.05, 6)
    k.use("PaintNavy")
    k.loft([[(fx + 0.08 + 3.2 * i / 10, fy + 0.12 * math.sin(i * 1.1) + d, z + h) for h in (6.4, 4.3)] + [(fx + 0.08 + 3.2 * i / 10, fy + 0.12 * math.sin(i * 1.1) + d + 0.05, z + h) for h in (4.3, 6.4)] for i in range(11) for d in (0,)])
    k.use("Gold")
    k.torus((fx + 1.7, fy - 0.12, z + 5.35), 0.6, 0.08, (0, 1, 0), 24, 6)
    k.ball((fx + 1.7, fy - 0.1, z + 5.35), (0.3, 0.1, 0.3), 10)
    with k.at((-10.5, 2.5, moon_height(-10.5, 2.5))):
        k.use("Foil")
        k.box((1.8, 1.4, 0.8), (0, 0, 0.7), 0.06)
        k.use("PaintNavy")
        for s in (-1, 1):
            k.box((2.2, 1.5, 0.08), (s * 2.0, 0, 1.2), 0.02, rot=(0, s * 24, 0))
        k.use("Steel")
        k.rod((0, 0, 1.0), (0, 0, 2.8), 0.06, 6)
    k.use("Moon")
    astronaut(k, (7.0, -9.8, moon_height(7, -9.8) - 0.05), 12, "Astronaut1")
    astronaut(k, (-8.2, -10.2, moon_height(-8.2, -10.2) - 0.05), -28, "Astronaut2")
    # the Earth, hung above
    with k.part("Earth", spin=((-9, 8, 17), (0.25, 0, 1), 8)):
        k.use("PaintBlue")
        k.ball((-9, 8, 17), 2.6, 32)
        k.use("Moss")
        for i in range(11):
            a, b = i * 137.5, -50 + 100 * ((i * 7) % 11) / 10
            v = polar(math.cos(math.radians(b)), a, math.sin(math.radians(b)))
            k.rock(Vector((-9, 8, 17)) + v * 2.12, 0.62 + 0.3 * ((i * 5) % 4) / 3, i + 20, 2, 0.45)
        k.use("Foam")
        for s in (-1, 1):
            k.ball((-9, 8, 17 + s * 2.32), (1.0, 1.0, 0.34), 14)
    k.use("Steel")
    k.rod((-9, 8, 19.5), (-9, 8, 21), 0.06, 6)
    return k


# ---------------------------------------------------------------- 4. The great clockwork

def gear(k, center, r, teeth, half, material, spokes=5, axis="Y"):
    """Toothed wheel standing upright with its axle along Y."""
    k.use(material)
    x, y, z = center
    pitch = TAU / teeth
    root, tip = r * 0.97 - 0.18, r + 0.22
    rim = []
    for i in range(teeth):
        a = pitch * i
        for d, q in ((-0.28, root), (-0.15, tip), (0.15, tip), (0.28, root)):
            rim.append((q * math.cos(a + d * pitch), q * math.sin(a + d * pitch)))
    inner = [(root * 0.82 * math.cos(math.atan2(v, u)), root * 0.82 * math.sin(math.atan2(v, u))) for u, v in rim]
    n = len(rim)
    k.loft([[(x + (o[0] if side else i_[0]), y + d, z + (o[1] if side else i_[1])) for side, d in ((0, -half), (1, -half), (1, half), (0, half))]
            for o, i_ in zip(rim, inner)], loop=True)
    k.band(center, r * 0.06, r * 0.24, half * 1.5, (0, 1, 0), 28)
    for i in range(spokes):
        a = TAU * i / spokes + 0.2
        v = Vector((math.cos(a), 0, math.sin(a)))
        across = Vector((-math.sin(a), 0, math.cos(a)))
        c = Vector(center)
        w0, w1 = r * 0.09, r * 0.055
        k.loft([[c + v * q + across * s * w + Vector((0, d, 0)) for s, d in ((-1, -half * 0.7), (1, -half * 0.7), (1, half * 0.7), (-1, half * 0.7))]
                for q, w in ((r * 0.2, w0), (root * 0.84, w1))])


def clockwork():
    k = Kit("GreatClockwork")
    stage(k, 17, 1.4, "WoodRed", "Brass")
    k.use("Planks")
    k.cyl(15.7, 1.35, 1.5, n=64, bevel=0)
    k.use("WoodDark")                                    # great timber and brass frame
    for x in (-11.5, 11.5):
        for y in (-2.6, 2.6):
            k.box((1.1, 1.1, 14.5), (x, y, 8.7), 0.14)
            k.box((2.0, 2.0, 1.0), (x, y, 1.9), 0.12)
        k.box((1.0, 6.4, 0.9), (x, 0, 15.4), 0.12)
    for y in (-2.6, 2.6):
        k.box((24.5, 0.9, 1.0), (0, y, 16.2), 0.12)
        k.box((24.0, 0.7, 0.8), (0, y, 3.0), 0.1)
    k.use("Brass")
    for x in (-11.5, 11.5):
        for y in (-2.6, 2.6):
            k.lathe([(0.7, 16.7), (0.4, 17.0), (0.75, 17.6), (0.75, 17.9), (0.1, 18.8)], (x, y, 0), 16)
    wheels = [("Great", (-4.6, 0.2, 9.4), 5.6, 48, "Brass", 4.0, 6), ("Second", (3.64, 0.2, 10.6), 2.4, 20, "Copper", -9.6, 5), ("Third", (5.9, 0.2, 6.5), 2.0, 17, "Steel", 11.3, 4),
              ("Fourth", (8.8, 0.2, 12.2), 3.0, 26, "BrassDark", 7.4, 5), ("Small", (-9.9, 0.2, 4.6), 1.45, 12, "Copper", -16, 4), ("Back", (1.2, 1.9, 6.0), 3.4, 28, "Bronze", -5, 6)]
    for name, c, r, teeth, material, speed, spokes in wheels:
        with k.part(f"Wheel{name}", spin=(c, (0, 1, 0), speed)):
            gear(k, c, r, teeth, 0.42, material, spokes)
        k.use("Iron")
        k.rod((c[0], -3.1, c[2]), (c[0], 3.1, c[2]), 0.28, 12)
    # dial in front, high on the frame
    dial = Vector((-4.6, -3.4, 9.4))
    k.use("PaintWhite")
    k.band(dial, 2.7, 4.6, 0.12, (0, 1, 0), 72)
    k.use("Brass")
    k.torus(dial, 4.7, 0.24, (0, 1, 0), 72)
    k.torus(dial, 2.65, 0.15, (0, 1, 0), 60)
    k.use("Black")
    for i in range(12):
        a = TAU * i / 12
        with k.at(dial + Vector((3.65 * math.sin(a), -0.14, 3.65 * math.cos(a))), (0, 30 * i, 0)):
            for j in range(1 + i % 3):
                k.box((0.16, 0.08, 1.2), ((j - (i % 3) / 2) * 0.32, 0, 0), 0)
    for name, long, speed, y in (("Minute", 4.2, 12, -0.5), ("Hour", 2.9, 1.0, -0.32)):
        with k.part(f"Hand{name}", spin=(dial, (0, 1, 0), speed)):
            k.use("PaintBlack")
            k.extrude([(-0.16, -1.2), (0.16, -1.2), (0.28, long * 0.55), (0, long), (-0.28, long * 0.55)], 0.1, "Y", dial + Vector((0, y, 0)))
            k.torus(dial + Vector((0, y, -1.3)), 0.3, 0.09, (0, 1, 0), 18, 6)
    k.use("Gold")
    k.ball(dial + Vector((0, -0.6, 0)), 0.4, 12)
    k.use("Steel")                                       # weights on chains
    for x, z in ((-1.2, 5.2), (0.3, 8.0), (10.4, 5.0)):
        k.rod((x, -2.0, z + 2), (x, -2.0, 15.8), 0.06, 5)
        k.use("Brass")
        k.lathe([(0.1, 2.2), (0.55, 2.0), (0.6, 0.2), (0.45, 0), (0.1, -0.1)], (x, -2.0, z), 20)
        k.use("Steel")
    with k.part("Pendulum", spin=((4.6, -3.2, 15.6), (0, 1, 0), 7)):
        k.parts["Pendulum"]["swing"] = True
        k.use("Brass")
        k.rod((4.6, -3.2, 15.6), (4.6, -3.2, 5.4), 0.13, 8)
        with k.at((4.6, -3.2, 4.8), (90, 0, 0)):
            k.lathe([(0.05, -0.4), (1.0, -0.25), (1.35, 0), (1.0, 0.25), (0.05, 0.4)], n=36)
    k.use("Gold")                                        # bells over the top
    for i, x in enumerate((-6, -2, 2, 6)):
        s = 1.2 - 0.12 * i
        k.lathe([(0.12, 1.9), (0.5, 1.8), (0.7, 1.1), (1.15, 0.1), (1.2, 0), (1.05, 0), (0.6, 1.0)], (x, 0, 16.9), 24)
        k.rod((x, -2.6, 18.9), (x, 2.6, 18.9), 0.12, 6)
    with k.part("WheelFloor", spin=((0, -9.4, 1.75), (0, 0, 1), 6)), k.at((0, -9.4, 1.75), (90, 0, 0)):   # a spare wheel let into the floor
        gear(k, (0, 0, 0), 4.6, 40, 0.25, "Brass", 6)
    for x, turn, name in ((-9.5, -20, "Automaton1"), (10.5, 24, "Automaton2")):
        automaton(k, (x, -9.2, 1.5), turn, name)
    return k


def automaton(k, at, turn, name):
    with k.part(name, facing=turn), k.at(at, (0, 0, turn)):
        k.use("WoodDark")
        k.box((2.6, 2.4, 0.6), (0, 0, 0.3), 0.1)
        k.use("Brass")
        k.lathe([(0.75, 2.9), (0.55, 3.4), (0.75, 4.5), (0.5, 5.0)], n=18)
        k.ball((0, 0, 5.7), (0.48, 0.5, 0.58), 16)
        for s in (-1, 1):
            k.tube([(s * 0.35, 0, 0.6), (s * 0.36, -0.1, 1.8), (s * 0.36, 0, 3.0)], [0.24, 0.2, 0.28], 10)
            k.box((0.45, 1.0, 0.3), (s * 0.35, -0.2, 0.75), 0.1)
            k.tube([(s * 0.8, 0, 4.6), (s * 1.15, 0.1, 3.7), (s * 0.7, -0.7, 3.3)], [0.17, 0.15, 0.13], 8)
        k.use("Copper")
        for s in (-1, 1):
            k.ball((s * 0.82, 0, 4.65), 0.3, 12)
            k.ball((s * 1.15, 0.1, 3.7), 0.22, 10)
            k.ball((s * 0.36, -0.1, 1.8), 0.26, 10)
            k.ball((s * 0.62, -0.78, 3.28), 0.2, 8)
        k.band((0, -0.62, 4.1), 0.12, 0.34, 0.06, (0, 1, 0), 20)
        k.lathe([(0.62, 6.1), (0.36, 6.2), (0.36, 6.9), (0.3, 6.95)], n=20)
        k.use("GlassAmber")
        for s in (-1, 1):
            k.ball((s * 0.18, -0.44, 5.78), 0.1, 8)


# ---------------------------------------------------------------- 5. The amethyst cathedral

def geode():
    """Two halves of a giant geode, split so that visitors can stand between them."""
    k = Kit("AmethystGeode")
    stage(k, 17.2, 0.9, "Slate", "Steel")
    rng = random.Random(12)
    def shell(side, tilt):
        """Half an egg, open towards the visitors' path; side is -1 or 1."""
        n, m = 28, 14
        def point(u, v, d):
            a = math.pi * v / m                          # around the opening's rim to its back
            b = TAU * u / n
            bump = 0.35 * math.sin(b * 5 + v) + 0.25 * math.sin(b * 9 + v * 2)
            r = 1 - d
            return Vector((side * (7.6 * r + bump * (1 if d == 0 else 0.4)) * math.sin(a * 0.5), (5.8 * r + bump * 0.6) * math.cos(b) * math.cos(a * 0.5),
                           8.6 + (8.2 * r + bump * 0.7) * math.sin(b) * math.cos(a * 0.5)))
        k.use("RockDark")
        outer = [[point(u, v, 0) for u in range(n)] for v in range(m)]
        inner = [[point(u, v, 0.14) for u in range(n)] for v in range(m)]
        verts = [p for ring in outer + inner for p in ring]
        faces = []
        for v in range(m - 1):
            for u in range(n):
                w = (u + 1) % n
                faces.append((v * n + u, v * n + w, (v + 1) * n + w, (v + 1) * n + u))
                o = m * n
                faces.append((o + v * n + u, o + (v + 1) * n + u, o + (v + 1) * n + w, o + v * n + w))
        for u in range(n):
            w = (u + 1) % n
            faces.append((u, m * n + u, m * n + w, w))
        faces += [tuple((m - 1) * n + u for u in range(n)), tuple(m * n + (m - 1) * n + u for u in reversed(range(n)))]
        k.closed(verts, faces)
        k.use("MarbleWhite")                             # pale agate band at the rim
        k.loft([[point(u, 0, d) + Vector((-side * e, 0, 0)) for d, e in ((0.05, 0.02), (0.05, 0.14), (0.14, 0.14), (0.14, 0.02))] for u in range(n)], loop=True)
        for v in range(1, m - 1):                        # crystals lining the hollow
            count = max(6, int(27 * math.cos(math.pi * v / m * 0.5)))
            for i in range(count):
                u = (i + rng.random() * 0.8) * n / count
                root = point(u, v + rng.uniform(-0.4, 0.4), 0.15)
                heart = Vector((side * 1.0, 0, 8.6))
                way = (heart - root).normalized()
                way += Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3)))
                long = rng.uniform(1.1, 3.0)
                k.use("Amethyst" if rng.random() < 0.72 else "AmethystPale")
                k.crystal(root, root + way.normalized() * long, rng.uniform(0.3, 0.56) * (0.7 + long * 0.22), 6, rng.random())
    with k.at((-5.2, 2.2, 0.6), (0, -5, -40)):
        shell(-1, 0)
    with k.at((5.2, 2.2, 0.6), (0, 5, 40)):
        shell(1, 0)
    k.use("Slate")                                       # cradle stones
    for x, y, r in ((-11.5, 1.5, 2.2), (-7.5, 9.0, 2.6), (11.5, 1.5, 2.3), (7.5, 9.0, 2.5), (-2.6, 8.2, 1.7), (2.8, 8.0, 1.8)):
        k.rock((x, y, 1.4), (r, r, r * 0.8), int(x * 3 + y), 3, 0.3)
    specimens = [(-11.5, -7.5, "GlassBlue", 5), (11.5, -7.5, "AmethystPale", 6), (0, 12.6, "GlassAmber", 7)]
    for i, (x, y, material, seed) in enumerate(specimens):   # smaller specimens on plinths
        turn = (-25, 25, 180)[i]
        with k.part(f"Specimen{i + 1}", facing=turn), k.at((x, y, 0.9), (0, 0, turn)):
            k.use("MarbleBlack")
            k.box((3.0, 3.0, 2.4), (0, 0, 1.2), 0.08)
            k.use("Steel")
            k.box((1.4, 0.08, 0.5), (0, -1.54, 1.6), 0.02)
            k.use("Slate")
            k.rock((0, 0, 2.6), (1.2, 1.1, 0.6), seed, 2)
            k.use(material)
            r2 = random.Random(seed)
            for j in range(13):
                a = j * 137.5
                lean = 0.12 + 0.7 * (j / 13)
                tip = polar(lean * 2.2, a, 2.6 + 3.2 * (1 - lean * 0.75) * r2.uniform(0.7, 1.1))
                k.crystal(polar(lean * 0.7, a, 2.5), tip, r2.uniform(0.2, 0.42), 6, j)
    k.use("AmethystPale")                                # fallen points between the halves
    for i in range(12):
        x, y = rng.uniform(-3, 3), rng.uniform(1.5, 6.5)
        k.crystal((x, y, 0.8), (x + rng.uniform(-0.6, 0.6), y + rng.uniform(-0.5, 0.5), 0.9 + rng.uniform(0.8, 2.6)), rng.uniform(0.2, 0.45), 6, i)
    return k


FILES = {"TyrantKing": [tyrant_king], "SunPharaoh": [pharaoh], "LunarLanding": [lunar], "GreatClockwork": [clockwork], "AmethystGeode": [geode]}
