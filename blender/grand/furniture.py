"""Display cases, seating, frames, lamps, planting and everything else that fills the rooms."""
import math
import random

from mathutils import Vector

from kit import TAU, Kit, polar


def piece(name, facing=None):
    """Decorator: fn(k) fills a Kit called name. facing (degrees) makes it something a thief can blend in with."""
    def wrap(fn):
        def build():
            k = Kit(name)
            with k.part("Main", **({} if facing is None else {"facing": facing})):
                fn(k)
            return k
        return build
    return wrap


# ---------------------------------------------------------------- plinths and cases

@piece("Plinth", 0)
def plinth(k):
    k.use("Trim")
    k.box((3.4, 3.4, 0.5), (0, 0, 0.25), 0.1)
    k.box((3.0, 3.0, 0.35), (0, 0, 0.68), 0.12)
    k.box((2.6, 2.6, 2.2), (0, 0, 1.9), 0.06)
    k.box((3.0, 3.0, 0.3), (0, 0, 3.1), 0.1)
    k.box((3.3, 3.3, 0.4), (0, 0, 3.4), 0.12)
    k.use("Accent")
    for _ in k.radial(4):
        k.box((1.8, 0.1, 1.5), (0, -1.31, 1.9), 0.04)
    k.use("Brass")
    k.box((1.2, 0.08, 0.5), (0, -1.38, 2.2), 0.03)


@piece("Plinth_Round", 0)
def plinth_round(k):
    k.use("Trim")
    k.lathe([(1.9, 0), (1.9, 0.5), (1.7, 0.6), (1.5, 0.8), (1.4, 1.0), (1.4, 3.6), (1.5, 3.75), (1.75, 3.9), (1.8, 4.2), (1.7, 4.3)], n=40)
    k.use("Brass")
    k.torus((0, 0, 1.05), 1.43, 0.09, n=36, m=6)
    k.torus((0, 0, 3.55), 1.43, 0.09, n=36, m=6)
    k.box((1.1, 0.16, 0.5), (0, -1.38, 2.8), 0.04)


def relic(k, kind, z):
    """A small treasure standing at height z."""
    with k.at((0, 0, z)):
        if kind == "Vase":
            k.use("Terracotta")
            k.lathe([(0.35, 0), (0.4, 0.1), (0.28, 0.2), (0.85, 1.1), (0.95, 1.7), (0.6, 2.3), (0.35, 2.5), (0.4, 2.9), (0.55, 3.0)], n=28)
            k.use("Black")
            for h, r in ((0.95, 0.79), (1.9, 0.91), (2.15, 0.76)):
                k.torus((0, 0, h), r, 0.05, n=28, m=5)
            for s in (-1, 1):
                k.tube([(s * 0.4, 0, 2.75), (s * 0.85, 0, 2.7), (s * 0.85, 0, 2.1)], 0.07, 6, curve=4)
        elif kind == "Mask":
            k.use("Gold")
            k.ball((0, 0, 1.7), (0.8, 0.45, 1.1), 18)
            k.box((0.22, 0.35, 0.6), (0, -0.4, 1.6), 0.08, taper=0.5)
            k.ball((0, -0.36, 1.1), (0.24, 0.12, 0.09), 10)
            k.box((0.1, 0.1, 1.2), (0, 0, 0.5), 0.02)
            k.use("PaintBlue")
            for s in (-1, 1):
                k.ball((s * 0.32, -0.36, 1.9), (0.2, 0.1, 0.09), 10)
                k.box((0.45, 0.4, 1.8), (s * 0.95, 0.05, 1.5), 0.1)
            for i in range(5):
                k.torus((0, 0.02, 2.2 + i * 0.14), 0.72 - i * 0.1, 0.06, n=20, m=5)
        elif kind == "Crown":
            k.use("VelvetRed")
            k.box((1.6, 1.6, 0.5), (0, 0, 0.25), 0.22)
            k.use("Gold")
            k.band((0, 0, 0.75), 0.62, 0.72, 0.18, n=32)
            for i in range(8):
                p = polar(0.68, 45 * i)
                k.tube([(p.x, p.y, 0.85), (p.x * 1.08, p.y * 1.08, 1.5 if i % 2 else 1.25)], [0.14, 0.02], 5)
                k.ball((p.x * 1.08, p.y * 1.08, 1.55 if i % 2 else 1.3), 0.08, 8)
            k.use("GlassRed")
            for i in range(8):
                k.ball(polar(0.74, 45 * i + 22.5, 0.75), 0.1, 8)
        elif kind == "Skull":
            k.use("Bone")
            k.ball((0, 0.1, 1.0), (0.6, 0.75, 0.6), 16)
            k.box((0.75, 0.6, 0.5), (0, -0.4, 0.6), 0.15, taper=1.15)
            k.box((0.65, 0.5, 0.2), (0, -0.4, 0.2), 0.08)
            k.use("Black")
            for s in (-1, 1):
                k.ball((s * 0.25, -0.58, 0.95), (0.16, 0.12, 0.16), 10)
            k.ball((0, -0.68, 0.68), (0.09, 0.08, 0.12), 8)
        elif kind == "Ammonite":
            k.use("Bone")
            pts, rad = [], []
            for i in range(60):
                a, r = i * 0.3, 0.1 + 0.95 * (i / 59) ** 1.3
                pts.append((r * math.cos(a), 0, 1.25 + r * math.sin(a)))
                rad.append(0.04 + 0.26 * (i / 59) ** 1.2 * (1 + 0.12 * (i % 2)))
            k.tube(pts, rad, 10, up=(0, 1, 0))
            k.use("Brass")
            k.box((0.9, 0.5, 0.15), (0, 0, 0.08), 0.04)
        elif kind == "Astrolabe":
            k.use("Brass")
            k.band((0, 0, 1.4), 0.85, 1.05, 0.08, (0, 1, 0), 40)
            k.band((0.1, 0, 1.5), 0.45, 0.52, 0.06, (0, 1, 0), 32)
            for a in (20, 110):
                with k.at((0, -0.08, 1.4), (0, a, 0)):
                    k.box((1.9, 0.05, 0.12), bevel=0.02)
            k.rod((0, 0, 0.1), (0, 0, 0.4), 0.08)
            k.cyl(0.5, 0, 0.14)
            k.torus((0, 0, 2.6), 0.16, 0.04, axis=(0, 1, 0), n=16, m=6)
        elif kind == "Dagger":
            k.use("VelvetNavy")
            k.box((2.0, 1.2, 0.35), (0, 0, 0.3), 0.12, rot=(25, 0, 0))
            with k.at((0, -0.12, 0.62), (25, 0, 0)):
                k.use("Steel")
                k.box((1.3, 0.22, 0.06), (-0.35, 0, 0), 0.03)
                k.use("Gold")
                k.box((0.12, 0.55, 0.14), (0.32, 0, 0), 0.04)
                k.rod((0.35, 0, 0), (0.85, 0, 0), 0.08)
                k.ball((0.9, 0, 0), 0.12, 8)
        elif kind == "Gem":
            k.use("Brass")
            k.lathe([(0.5, 0), (0.45, 0.1), (0.1, 0.25), (0.1, 0.7), (0.3, 0.95)], n=20)
            k.use("GlassBlue")
            k.lathe([(0.02, 0.8), (0.75, 1.6), (0.8, 1.7), (0.5, 2.0), (0.02, 2.02)], n=10)


RELICS = ["Vase", "Mask", "Crown", "Skull", "Ammonite", "Astrolabe", "Dagger", "Gem"]


def case(kind):
    @piece(f"Case_{kind}", 0)
    def fill(k):
        k.use("WoodDark")
        k.box((4.2, 4.2, 0.5), (0, 0, 0.25), 0.08)
        k.box((3.9, 3.9, 2.6), (0, 0, 1.8), 0.05)
        k.box((4.2, 4.2, 0.3), (0, 0, 3.15), 0.08)
        k.use("Brass")
        for x in (-1.92, 1.92):
            for y in (-1.92, 1.92):
                k.box((0.16, 0.16, 4.6), (x, y, 5.6), 0.03)
        for z in (3.36, 7.9):
            for s in (-1, 1):
                k.box((4.0, 0.16, 0.16), (0, s * 1.92, z), 0.03)
                k.box((0.16, 4.0, 0.16), (s * 1.92, 0, z), 0.03)
        k.box((1.6, 0.08, 0.6), (0, -1.98, 2.2), 0.03)
        k.use("VelvetRed" if RELICS.index(kind) % 2 else "VelvetNavy")
        k.box((2.0, 2.0, 0.5), (0, 0, 3.55), 0.1)
        k.use("WoodDark")
        k.box((4.1, 4.1, 0.35), (0, 0, 8.1), 0.1)
        relic(k, kind, 3.8)
        k.use("Glass")
        for s in (-1, 1):
            k.box((3.7, 0.06, 4.4), (0, s * 1.9, 5.6), 0)
            k.box((0.06, 3.7, 4.4), (s * 1.9, 0, 5.6), 0)
    return fill


@piece("Case_Table", 0)
def case_table(k):
    k.use("WoodDark")
    for x in (-3.6, 3.6):
        for y in (-1.6, 1.6):
            k.lathe([(0.3, 0), (0.2, 0.3), (0.28, 1.4), (0.18, 1.8), (0.3, 2.6)], (x, y, 0), n=12)
    k.box((8, 4, 0.9), (0, 0, 2.9), 0.1)
    k.use("VelvetGreen")
    k.box((7.5, 3.5, 0.1), (0, 0, 3.38), 0.02)
    k.use("Brass")
    for x in (-3.9, 3.9):
        k.box((0.12, 4, 0.12), (x, 0, 4.4), 0.02)
        for y in (-1.94, 1.94):
            k.box((0.12, 0.12, 1.1), (x, y, 3.85), 0.02)
    for y in (-1.94, 1.94):
        k.box((8, 0.12, 0.12), (0, y, 4.4), 0.02)
    rng = random.Random(5)
    for i in range(18):                                  # coins, shells and beads in rows
        x, y = -3.1 + (i % 6) * 1.24, -1.1 + (i // 6) * 1.1
        kind = rng.randint(0, 2)
        k.use(["Gold", "Bone", "GlassBlue"][kind])
        if kind == 0:
            k.cyl(0.3, 3.43, 3.52, (x, y), 18, bevel=0.02)
        elif kind == 1:
            k.ball((x, y, 3.55), (0.32, 0.22, 0.16), 10)
        else:
            k.crystal((x, y, 3.42), (x + 0.1, y, 3.95), 0.16, seed=i)
    k.use("Glass")
    k.box((7.9, 3.9, 0.06), (0, 0, 4.44), 0)
    for s in (-1, 1):
        k.box((7.7, 0.05, 1.0), (0, s * 1.94, 3.9), 0)


@piece("Lectern")
def lectern(k):
    """Holds an exhibit's plaque: the sign face is 4.4 x 2.4, tilted back 35 degrees at (0, 0, 3.4)."""
    k.use("Iron")
    k.box((2.6, 1.6, 0.25), (0, 0.2, 0.12), 0.08)
    for s in (-1, 1):
        k.box((0.22, 0.4, 3.0), (s * 0.8, 0.3, 1.6), 0.05)
    k.use("Brass")
    k.box((4.8, 0.3, 2.8), (0, 0, 3.4), 0.08, rot=(-55, 0, 0))


# ---------------------------------------------------------------- seating and barriers

@piece("Bench_Gallery", 0)
def bench_gallery(k):
    k.use("Leather")
    for i in range(3):
        for j in range(2):
            k.box((2.5, 1.45, 0.7), (-2.6 + 2.6 * i, -0.75 + 1.5 * j, 1.95), 0.2)
    k.use("WoodDark")
    k.box((8, 3.1, 0.35), (0, 0, 1.5), 0.08)
    for x in (-3.4, 3.4):
        for y in (-1.1, 1.1):
            k.lathe([(0.12, 0), (0.22, 0.3), (0.16, 0.5), (0.26, 1.35)], (x, y, 0), n=10)
    k.use("Brass")
    k.box((1.6, 0.06, 0.22), (0, -1.58, 1.5), 0.02)


@piece("Bench_Gilt", 0)
def bench_gilt(k):
    k.use("Gold")
    for x in (-2.9, 2.9):
        for y in (-0.9, 0.9):
            k.tube([(x, y, 0), (x * 1.03, y * 1.1, 0.5), (x * 0.96, y, 1.3)], [0.1, 0.12, 0.17], 8, curve=4)
        k.tube([(x, -0.9, 1.5), (x * 1.05, -0.95, 2.4), (x * 1.0, 0, 2.7), (x, 0.9, 3.0)], 0.12, 6, curve=4)
    k.box((6.2, 2.1, 0.25), (0, 0, 1.4), 0.08)
    for z in (1.9, 3.9):
        k.box((6.0, 0.2, 0.22), (0, 0.95, z), 0.07)
    for i in range(5):                                   # lattice back
        x = -2.4 + 1.2 * i
        k.rod((x - 0.55, 0.95, 1.9), (x + 0.55, 0.95, 3.9), 0.06, 6)
        k.rod((x + 0.55, 0.95, 1.9), (x - 0.55, 0.95, 3.9), 0.06, 6)
        k.ball((x, 0.95, 2.9), 0.16, 8)
    for x in (-3.0, 3.0):
        k.box((0.22, 0.24, 2.6), (x, 0.95, 2.8), 0.06)
    k.use("Canvas")
    k.box((5.9, 1.9, 0.5), (0, -0.03, 1.75), 0.2)


@piece("Stanchion")
def stanchion(k):
    k.use("Brass")
    k.lathe([(0.75, 0), (0.75, 0.12), (0.5, 0.25), (0.13, 0.4), (0.12, 3.1), (0.2, 3.2), (0.2, 3.45), (0.1, 3.5)], n=20)
    k.ball((0, 0, 3.65), 0.22, 12)


@piece("Rope")
def rope(k):
    """Velvet rope between two posts 6 apart."""
    k.use("VelvetRed")
    k.tube([(-2.85 + 5.7 * i / 10, 0, 3.2 - 0.9 * (1 - (2 * i / 10 - 1) ** 2)) for i in range(11)], 0.13, 8)


@piece("Desk", 0)
def desk(k):
    """Curved reception desk, 16 wide."""
    k.use("MarbleGreen")
    k.sweep_arc([(9.2, 0.4), (10, 0.4), (10, 3.6), (9.2, 3.6)], 210, 330, 24)
    k.use("Brass")
    k.sweep_arc([(9.1, 0), (10.1, 0), (10.1, 0.4), (9.1, 0.4)], 210, 330, 24)
    for i in range(13):
        p = polar(10.02, 210 + 10 * i)
        k.rod((p.x, p.y, 0.4), (p.x, p.y, 3.6), 0.08, 6)
    k.use("WoodRed")
    k.sweep_arc([(8.2, 3.6), (10.4, 3.6), (10.4, 3.95), (8.2, 3.95)], 209, 331, 24)


# ---------------------------------------------------------------- library

BOOKS = ["Leather", "VelvetRed", "VelvetGreen", "VelvetNavy", "Canvas"]


@piece("Bookcase", 0)
def bookcase(k):
    """12 wide, 2.6 deep, 15 tall. Books on the front."""
    k.use("WoodRed")
    k.box((12, 0.3, 14), (0, 1.15, 7.2), 0.04)
    for x in (-5.8, 0, 5.8):
        k.box((0.5, 2.5, 13.2), (x, 0, 7.4), 0.06)
    k.box((12.4, 2.8, 0.9), (0, 0, 0.45), 0.1)
    for i in range(6):
        k.box((11.4, 2.3, 0.25), (0, 0, 0.95 + 2.2 * i), 0.04)
    k.box((12.4, 2.8, 0.6), (0, 0, 14.0), 0.12)
    k.box((13, 3.2, 0.5), (0, 0, 14.6), 0.16)
    k.use("Brass")
    k.rod((-6, -1.35, 12.2), (6, -1.35, 12.2), 0.08, 6)
    rng = random.Random(11)
    for shelf in range(5):
        for side in (-1, 1):
            x = -5.45 if side < 0 else 0.35
            end = x + 5.1
            while x < end - 0.35:
                w = rng.uniform(0.28, 0.6)
                h = rng.uniform(1.25, 1.8)
                if rng.random() < 0.93:
                    k.use(rng.choice(BOOKS))
                    n = rng.randint(1, 3)                # a run of one colour is one box
                    w = min(w * n, end - x)
                    k.box((w - 0.03, 1.5, h), (x + w / 2, -0.2 + rng.uniform(-0.12, 0.12), 1.08 + 2.2 * shelf + h / 2), 0.03)
                x += w


@piece("ReadingTable", 0)
def reading_table(k):
    k.use("WoodRed")
    k.box((12, 5, 0.4), (0, 0, 3.0), 0.12)
    k.box((11, 4, 0.5), (0, 0, 2.6), 0.05)
    for x in (-5, 5):
        k.box((0.8, 3.4, 2.4), (x, 0, 1.2), 0.1)
        k.box((1.1, 4.4, 0.35), (x, 0, 0.18), 0.08)
    k.use("VelvetGreen")
    k.box((11, 4.1, 0.05), (0, 0, 3.22), 0)
    for x in (-3, 3):
        k.use("Brass")
        k.lathe([(0.5, 3.2), (0.45, 3.35), (0.1, 3.5), (0.1, 4.6)], (x, 0, 0), n=14)
        k.use("PaintGreen")
        k.tube([(x - 0.8, 0, 4.7), (x + 0.8, 0, 4.7)], 0.42, 12)
        k.use("GlowSoft")
        k.tube([(x - 0.7, 0, 4.5), (x + 0.7, 0, 4.5)], 0.28, 8)
    k.use("Canvas")
    for x, y, r in ((-4.2, -1, 12), (0.4, 0.9, -20), (4.3, 0.8, 8)):
        with k.at((x, y, 3.3), (0, 0, r)):
            for s in (-1, 1):
                k.box((0.8, 1.1, 0.1), (s * 0.42, 0, 0.04), 0.03, rot=(0, s * -7, 0))


@piece("Chair", 0)
def chair(k):
    k.use("WoodRed")
    for x in (-0.8, 0.8):
        k.rod((x, -0.75, 0), (x, -0.75, 1.7), 0.11, 6)
        k.tube([(x, 0.8, 0), (x, 0.75, 1.7), (x, 1.0, 4.0)], 0.12, 6)
    for z in (2.7, 3.7):
        k.box((1.7, 0.16, 0.5), (0, 0.9 + (z - 2.7) * 0.09, z), 0.06)
    k.use("Leather")
    k.box((2.0, 1.9, 0.3), (0, 0, 1.8), 0.1)


@piece("Globe", 0)
def globe(k):
    k.use("WoodRed")
    for i in range(4):
        p, q = polar(2.1, 90 * i + 45), polar(1.2, 90 * i + 45)
        k.tube([(p.x, p.y, 0), (q.x, q.y, 1.0), (p.x * 1.05, p.y * 1.05, 2.9)], [0.16, 0.2, 0.18], 8, curve=4)
    k.band((0, 0, 3.0), 2.0, 2.5, 0.14, n=40)
    k.use("Brass")
    k.band((0, 0, 3.2), 1.95, 2.08, 0.1, (0, 1, 0), 40)
    k.use("PaintTeal")
    k.ball((0, 0, 3.2), 1.85, 28)
    k.use("PaintYellow")
    rng = random.Random(4)
    for i in range(9):                                   # continents
        a, b = rng.uniform(0, 360), rng.uniform(-45, 55)
        v = polar(math.cos(math.radians(b)), a, math.sin(math.radians(b)))
        k.rock(v * 1.72 + Vector((0, 0, 3.2)), rng.uniform(0.35, 0.62), i, 2, 0.4)


# ---------------------------------------------------------------- frames, lamps, banners

def frame(name, w, h):
    """Gilded frame round a w x h picture; the picture's plane is Y = 0, the wall Y = 0.35."""
    @piece(name)
    def fill(k):
        band = 0.55 + 0.035 * max(w, h)
        k.use("Gold")
        section = [(0, 0.3), (0, -0.12), (band * 0.25, -0.12), (band * 0.4, -0.35), (band * 0.7, -0.5), (band, -0.3), (band, 0.3)]
        rings = []
        for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            rings.append([(sx * (w / 2 + o), y, sz * (h / 2 + o)) for o, y in section])
        k.loft(rings, loop=True)
        k.use("BrassDark")
        for sx in (-1, 1):
            for sz in (-1, 1):
                with k.at((sx * (w / 2 + band * 0.55), -0.42, sz * (h / 2 + band * 0.55)), (90, 0, 0)):
                    k.lathe([(band * 0.55, 0), (band * 0.4, 0.18), (band * 0.15, 0.28), (0.01, 0.3)], n=12)
        for s in (-1, 1):
            k.ball((0, -0.4, s * (h / 2 + band * 0.55)), (band * 0.9, 0.2, band * 0.4), 10)
            k.ball((s * (w / 2 + band * 0.55), -0.4, 0), (band * 0.4, 0.2, band * 0.9), 10)
        k.use("Brass")                                   # picture light
        k.tube([(0, 0.2, h / 2 + band), (0, -1.0, h / 2 + band + 0.5)], 0.06, 6)
        k.tube([(-w * 0.22, -1.0, h / 2 + band + 0.5), (w * 0.22, -1.0, h / 2 + band + 0.5)], 0.16, 8)
    return fill


@piece("Chandelier")
def chandelier(k):
    """Three tiers of brass arms and glass drops. Hangs from Z = 0; 13 tall, 11 wide."""
    k.use("Brass")
    k.rod((0, 0, 0), (0, 0, -5), 0.08, 6)
    k.lathe([(0.05, -5), (0.5, -5.5), (0.25, -6.2), (0.7, -7.4), (0.3, -8.6), (0.9, -10), (0.4, -11), (0.05, -11.8)], n=16)
    for count, r, z in ((6, 2.6, -6.2), (9, 4.2, -8.4), (12, 5.4, -10.2)):
        k.torus((0, 0, z), r * 0.97, 0.09, n=40, m=6)
        for i in range(count):
            a = 360 * i / count
            k.use("Brass")
            k.tube([polar(0.3, a, z), polar(r * 0.5, a, z - 1.0), polar(r, a, z - 0.5), polar(r, a, z + 0.2)], 0.09, 6, curve=3)
            k.lathe([(0.1, 0), (0.32, 0.16), (0.3, 0.22)], polar(r, a, z + 0.15), n=8)
            k.use("GlowSoft")
            k.lathe([(0.13, 0), (0.13, 0.55), (0.17, 0.75), (0.02, 1.15)], polar(r, a, z + 0.35), n=8)
            k.use("Glass")
            p = polar(r, a + 180 / count, z - 0.35)
            k.crystal(p, (p.x, p.y, p.z - 0.9), 0.14, 5, i)
    k.use("Glass")
    k.ball((0, 0, -12.1), 0.45, 10)


@piece("Lantern")
def lantern(k):
    """Hanging lantern: the drop rod reaches Z = 0, the body is centred 6 below."""
    k.use("BrassDark")
    k.rod((0, 0, 0), (0, 0, -4.4), 0.07, 6)
    k.lathe([(0.15, -4.3), (0.9, -4.9), (1.1, -5.0)], n=6)
    k.lathe([(1.0, -7.2), (0.8, -7.4), (0.1, -7.9)], n=6)
    for i in range(6):
        p = polar(0.98, 60 * i)
        k.rod((p.x, p.y, -5), (p.x, p.y, -7.2), 0.07, 5)
    k.use("GlowSoft")
    k.cyl(0.55, -6.9, -5.4, n=12)
    k.use("Glass")
    k.lathe([(0.9, -5), (0.9, -7.2)], n=6)


@piece("Sconce")
def sconce(k):
    """Wall lamp; the wall is at Y = 0."""
    k.use("Brass")
    k.box((0.6, 0.15, 1.8), (0, -0.08, 0), 0.06)
    k.tube([(0, -0.1, -0.4), (0, -0.8, -0.7), (0, -1.0, 0.0)], 0.1, 8, curve=4)
    k.lathe([(0.12, 0), (0.45, 0.25), (0.48, 0.35)], (0, -1.0, 0), n=14)
    k.use("GlowSoft")
    k.lathe([(0.36, 0.3), (0.42, 0.9), (0.3, 1.3), (0.02, 1.5)], (0, -1.0, 0), n=14)


@piece("Spot")
def spot(k):
    """Track spotlight, pointing down -Z from a ceiling at Z = 0."""
    k.use("Black")
    k.cyl(0.28, -0.35, 0, n=14)
    k.rod((0, 0, -0.3), (0, 0, -0.9), 0.07, 6)
    k.cyl(0.5, -2.4, -0.9, n=18, r2=0.36)
    k.use("GlowSoft")
    k.cyl(0.4, -2.44, -2.38, n=16, bevel=0)


@piece("Banner")
def banner(k):
    """Hanging cloth banner, 6 x 18, top at Z = 0. Signs go on both faces."""
    k.use("Accent")
    columns, rows = 12, 6
    k.loft([[(-3 + 6 * i / columns, 0.1 * math.sin(i * 1.3 + j * 0.5) * (j / rows) + d, -0.4 - 17.2 * j / rows) for i in range(columns + 1)]
            + [(3 - 6 * i / columns, 0.1 * math.sin((columns - i) * 1.3 + j * 0.5) * (j / rows) - d, -0.4 - 17.2 * j / rows) for i in range(columns + 1)]
            for j in range(rows + 1) for d in (0.04,)])
    k.use("Brass")
    k.rod((-3.5, 0, -0.2), (3.5, 0, -0.2), 0.16, 10)
    k.rod((-3.1, 0, -17.7), (3.1, 0, -17.7), 0.12, 8)
    for s in (-1, 1):
        k.ball((s * 3.6, 0, -0.2), 0.3, 10)


@piece("Curtain")
def curtain(k):
    """Pleated velvet drum that hides a stage while its exhibit changes. Radius 19, 24 tall, hung from Z = 24."""
    k.use("VelvetRed")
    n = 180
    def ring(r, z, depth):
        return [polar(r + depth * math.cos(math.pi * i), 360 * i / n, z) for i in range(n)]
    k.loft([ring(19.0, 0, 0.35), ring(19.0, 24, 0.35)], caps=False)
    k.use("Gold")
    k.loft([ring(19.05, 0, 0.36), ring(19.05, 0.9, 0.36)], caps=False)


@piece("CurtainRing")
def curtain_ring(k):
    """The brass rail the curtain hangs from, with its spotlights. Radius 19, centred on Z = 0."""
    k.use("Brass")
    k.band((0, 0, 0), 18.8, 19.5, 0.35, n=96)
    k.torus((0, 0, 0.55), 19.15, 0.12, n=96, m=6)
    k.use("Black")
    for i in range(8):
        with k.at(polar(18.5, 45 * i + 22.5, -0.5), (0, 28, 45 * i + 22.5)):
            k.cyl(0.55, -1.5, 0.2, n=14, r2=0.38)
    k.use("GlowSoft")
    for i in range(8):
        with k.at(polar(18.5, 45 * i + 22.5, -0.5), (0, 28, 45 * i + 22.5)):
            k.cyl(0.44, -1.54, -1.48, n=14, bevel=0)


# ---------------------------------------------------------------- planting

@piece("Palm", 0)
def palm(k):
    """Potted palm, about 10 tall."""
    k.use("Terracotta")
    k.lathe([(1.2, 0), (1.3, 0.15), (1.6, 2.2), (1.85, 2.4), (1.85, 2.8), (1.6, 2.8), (1.5, 2.5)], n=28)
    k.use("EarthDark")
    k.cyl(1.52, 2.3, 2.55, n=20, bevel=0)
    k.use("Bark")
    k.tube([(0, 0, 2.4), (0.2, 0, 4), (0.05, 0, 5.6), (0.1, 0, 6.4)], [0.42, 0.3, 0.27, 0.34], 10, curve=4)
    rng = random.Random(2)
    for i in range(13):
        a, lift = i * 137.5, rng.uniform(0.2, 1.0)
        reach = rng.uniform(3.0, 4.2)
        spine = [polar(0.15, a, 6.3), polar(reach * 0.4, a, 7.2 + lift * 1.8), polar(reach * 0.8, a, 7.0 + lift * 2.0), polar(reach, a, 5.6 + lift * 2.0)]
        k.use("Leaf" if i % 2 else "LeafDark")
        frond(k, spine, 1.3, 11)


def frond(k, spine, width, leaves):
    """Feathered leaf along a curve."""
    from kit import smooth_path
    pts = smooth_path(spine, 6)
    k.tube(pts, [0.09, 0.07, 0.02], 5)
    for j in range(leaves):
        t = (j + 1.5) / (leaves + 1)
        i = min(int(t * (len(pts) - 1)), len(pts) - 2)
        p, along = pts[i], (pts[i + 1] - pts[i]).normalized()
        side = along.cross(Vector((0, 0, 1))).normalized()
        w = width * math.sin(math.pi * min(1, 0.18 + t * 0.85)) ** 0.7
        for s in (-1, 1):
            tip = p + side * s * w + along * w * 0.65 - Vector((0, 0, w * 0.35))
            mid = p.lerp(tip, 0.45) + Vector((0, 0, 0.1))
            wide = along * 0.13 * width
            k.loft([[p - wide * 0.4, p + wide * 0.4, p + Vector((0, 0, 0.05))], [mid - wide, mid + wide, mid + Vector((0, 0, 0.08))],
                    [tip - wide * 0.05, tip + wide * 0.05, tip + Vector((0, 0, 0.02))]])


@piece("Topiary", 0)
def topiary(k):
    k.use("Trim")
    k.box((2.8, 2.8, 0.3), (0, 0, 0.15), 0.08)
    k.box((2.4, 2.4, 2.0), (0, 0, 1.3), 0.08, taper=1.14)
    k.box((3.0, 3.0, 0.35), (0, 0, 2.4), 0.1)
    k.use("Bark")
    k.rod((0, 0, 2.4), (0, 0, 7), 0.2, 8)
    k.use("LeafDark")
    k.rock((0, 0, 4.4), 1.45, 1, 3, 0.16)
    k.rock((0, 0, 6.9), 1.1, 2, 3, 0.16)
    k.rock((0, 0, 8.6), 0.75, 3, 3, 0.16)


@piece("Fern")
def fern(k):
    for i in range(12):
        a = i * 137.5
        r = 1.6 + 0.9 * ((i * 7) % 5) / 4
        k.use("Leaf" if i % 3 else "LeafLight")
        frond(k, [(0, 0, 0.1), polar(r * 0.5, a, 1.5), polar(r, a, 1.7), polar(r * 1.35, a, 0.8)], 0.62, 8)


@piece("BroadLeaf")
def broad_leaf(k):
    """Big paddle leaves on tall stalks."""
    rng = random.Random(8)
    for i in range(9):
        a, h, r = i * 137.5, rng.uniform(3.4, 7.4), rng.uniform(0.8, 2.2)
        stalk = [(0, 0, 0), polar(r * 0.35, a, h * 0.6), polar(r, a, h)]
        k.use("LeafLight")
        k.tube(stalk, [0.14, 0.08], 6, curve=4)
        k.use("Leaf" if i % 2 else "LeafDark")
        out, side = polar(1, a), polar(1, a + 90)
        base, rings = Vector(polar(r, a, h)), []
        for j in range(8):
            t = j / 7
            w = 1.15 * math.sin(math.pi * (0.08 + 0.9 * t)) ** 0.8
            c = base + out * (3.0 * t) + Vector((0, 0, 0.9 * math.sin(t * 2.4) - 1.2 * t * t))
            rings.append([c - side * w + Vector((0, 0, 0.3 * w)), c, c + side * w + Vector((0, 0, 0.3 * w)), c - Vector((0, 0, 0.06))])
        k.loft(rings)


@piece("Fig")
def fig(k):
    """Indoor tree, 20 tall, for the conservatory."""
    k.use("Bark")
    k.tube([(0, 0, 0), (0.4, 0.2, 4), (-0.3, 0.3, 8), (0.2, 0, 12)], [1.25, 0.75, 0.6, 0.4], 12, curve=5)
    for i in range(6):
        a = 60 * i
        k.tube([polar(2.4, a, 0.0), polar(1.1, a, 0.6), polar(0.5, a, 2.6)], [0.2, 0.42, 0.4], 7, curve=3)
    rng = random.Random(6)
    tips = []
    for i in range(9):
        a, z = i * 137.5, 7 + i * 0.65
        tip = polar(rng.uniform(3.5, 6), a, z + rng.uniform(2.5, 5.5))
        k.use("Bark")
        k.tube([(0, 0.1, z - 1), tip * 0.5 + Vector((0, 0, z * 0.45)), tip], [0.36, 0.22, 0.1], 7, curve=3)
        tips.append(tip)
    for i, tip in enumerate([*tips, Vector((0, 0, 16.5)), Vector((1.8, 1, 14))]):
        k.use(("Leaf", "LeafDark", "LeafLight")[i % 3])
        k.rock(tip, (rng.uniform(2.2, 3.2), rng.uniform(2.2, 3.2), rng.uniform(1.5, 2.2)), i, 3, 0.42)


@piece("Bed")
def bed(k):
    """Round planting bed, radius 8, with a stone kerb."""
    k.use("Trim")
    k.band((0, 0, 0.9), 7.2, 8.2, 0.9, n=48)
    k.use("EarthDark")
    k.disc_terrain(7.3, lambda x, y: 1.5 + 0.35 * math.sin(x * 0.9) * math.cos(y * 0.8), 0.2, 8, 36)


@piece("Fountain")
def fountain(k):
    k.use("Trim")
    k.band((0, 0, 1.1), 7.4, 8.4, 1.1, n=64)
    k.band((0, 0, 2.3), 7.2, 8.6, 0.2, n=64)
    k.cyl(7.4, 0, 0.5, n=48)
    k.lathe([(1.7, 0.4), (1.5, 1.0), (0.7, 1.6), (0.6, 3.6), (0.9, 4.0), (3.6, 5.2), (3.9, 5.6), (3.5, 5.6), (0.8, 4.7), (0.6, 5.0),
             (0.4, 7.0), (0.6, 7.3), (1.9, 8.0), (2.0, 8.3), (1.7, 8.3), (0.4, 7.8), (0.3, 8.6)], n=48)
    k.ball((0, 0, 9.1), 0.6, 16)
    k.use("Water")
    k.cyl(7.35, 1.4, 1.75, n=48, bevel=0)
    k.cyl(3.6, 5.3, 5.45, n=36, bevel=0)
    k.cyl(1.75, 8.05, 8.15, n=24, bevel=0)
    k.use("Glass")
    for i in range(12):
        a = 30 * i
        k.tube([polar(3.7, a, 5.6), polar(4.5, a, 5.3), polar(5.0, a, 3.6), polar(5.2, a, 1.8)], [0.1, 0.14, 0.2], 6, curve=4)
        if i % 2:
            k.tube([polar(1.9, a, 8.3), polar(2.4, a, 8.0), polar(2.7, a, 5.5)], [0.07, 0.12], 6, curve=4)


# ---------------------------------------------------------------- armoury, stores, cafe

def armour(k, gold="Steel"):
    k.use("WoodDark")
    k.box((3, 3, 0.7), (0, 0, 0.35), 0.12)
    with k.at((0, 0, 0.7)):
        k.use("Steel")
        for s in (-1, 1):
            k.ball((s * 0.42, -0.2, 0.16), (0.24, 0.5, 0.16), 10)
            k.tube([(s * 0.42, 0, 0.2), (s * 0.4, 0.02, 1.2), (s * 0.38, 0, 1.9)], [0.2, 0.28, 0.24], 12)
            k.tube([(s * 0.38, 0, 2.0), (s * 0.36, 0, 3.1)], [0.27, 0.36], 12)
            k.ball((s * 0.38, -0.08, 1.95), (0.26, 0.26, 0.26), 10)
            k.ball((s * 0.92, 0, 4.75), (0.42, 0.42, 0.36), 12)
            for j in range(3):
                k.torus((s * (0.98 + j * 0.03), 0, 4.5 - j * 0.2), 0.3, 0.07, n=16, m=6)
            k.tube([(s * 0.98, 0, 4.4), (s * 1.02, -0.1, 3.7), (s * 0.7, -0.75, 3.3)], [0.22, 0.2, 0.2], 10)
            k.ball((s * 0.45, -0.98, 3.2), (0.3, 0.24, 0.24), 10)
        k.lathe([(0.62, 2.9), (0.55, 3.2), (0.5, 3.5), (0.72, 4.1), (0.76, 4.6), (0.4, 5.0)], n=20)
        k.lathe([(0.9, 2.5), (0.72, 2.9), (0.56, 3.3)], n=20)
        k.lathe([(0.34, 4.95), (0.42, 5.2), (0.5, 5.6), (0.46, 6.0), (0.25, 6.35), (0.02, 6.45)], (0, -0.04, 0), n=18)
        k.box((0.2, 0.55, 0.6), (0, -0.4, 5.55), 0.12, taper=0.7)
        k.use("Black")
        for s in (-1, 1):
            k.box((0.26, 0.12, 0.05), (s * 0.22, -0.5, 5.75), 0)
        k.use("Brass")
        k.torus((0, 0, 2.95), 0.66, 0.06, n=24, m=6)
        k.torus((0, -0.02, 4.95), 0.42, 0.06, n=20, m=6)


@piece("Armour", 0)
def armour_sword(k):
    armour(k)
    with k.at((0, -1.2, 0.7)):
        k.use("Steel")
        k.box((0.3, 0.1, 3.4), (0, 0, 1.75), 0.04)
        k.use("Brass")
        k.box((1.3, 0.16, 0.16), (0, 0, 3.4), 0.05)
        k.rod((0, 0, 3.4), (0, 0, 4.2), 0.08, 8)
        k.ball((0, 0, 4.3), 0.16, 10)
    k.use("ClothRed")
    k.tube([(0, 0.1, 7.1), (0, 0.6, 7.5), (0, 1.0, 6.9), (0, 0.9, 6.0)], [0.08, 0.2, 0.22, 0.04], 8, curve=4)


@piece("Armour_Halberd", 0)
def armour_halberd(k):
    armour(k)
    k.use("WoodDark")
    k.rod((-0.5, -1.35, 0.7), (-0.5, -1.35, 9.2), 0.1, 8)
    k.use("Steel")
    k.tube([(-0.5, -1.35, 9.0), (-0.5, -1.35, 9.5), (-0.5, -1.35, 11)], [0.1, 0.2, 0.01], 6)
    k.extrude([(0.1, 8.2), (1.1, 7.9), (1.3, 8.6), (1.1, 9.3), (0.1, 9.0)], 0.1, "Y", (-0.5, -1.35, 0))
    k.extrude([(-0.1, 8.4), (-0.9, 8.6), (-0.1, 8.8)], 0.1, "Y", (-0.5, -1.35, 0))
    k.use("PaintNavy")
    k.tube([(0, 0.1, 7.1), (0, 0.6, 7.5), (0, 1.0, 6.9), (0, 0.9, 6.0)], [0.08, 0.2, 0.22, 0.04], 8, curve=4)


@piece("ShieldTrophy")
def shield_trophy(k):
    """Shield over crossed swords; the wall is at Y = 0."""
    k.use("Accent")
    outline = [(-1.6, 1.8), (1.6, 1.8), (1.6, 0.2), (1.1, -1.2), (0, -2.2), (-1.1, -1.2), (-1.6, 0.2)]
    k.extrude(outline, 0.3, "Y", (0, -0.5, 0))
    k.use("Brass")
    k.tube([(x, -0.62, z) for x, z in outline], 0.13, 6, loop=True)
    k.box((0.35, 0.12, 3.4), (0, -0.68, -0.05), 0.04)
    k.box((2.9, 0.12, 0.35), (0, -0.68, 0.6), 0.04)
    k.ball((0, -0.7, 0.6), 0.4, 12)
    for s in (-1, 1):
        with k.at((0, -0.22, 0), (0, s * 42, 0)):
            k.use("Steel")
            k.box((0.32, 0.1, 5.2), (0, 0, 0.6), 0.04)
            k.use("Brass")
            k.box((1.3, 0.16, 0.16), (0, 0, -2.1), 0.05)
            k.rod((0, 0, -2.1), (0, 0, -3.0), 0.09, 8)
            k.ball((0, 0, -3.1), 0.17, 8)


@piece("Cannon", 0)
def cannon(k):
    k.use("Verdigris")
    k.tube([(0, 1.9, 2.3), (0, 1.6, 2.32), (0, -0.2, 2.5), (0, -3.6, 2.85), (0, -3.9, 2.9)], [0.35, 0.72, 0.6, 0.44, 0.52], 20)
    k.ball((0, 2.2, 2.28), 0.28, 10)
    k.use("WoodDark")
    for s in (-1, 1):
        k.extrude([(-1.6, 1.0), (2.6, 0.5), (2.6, 1.0), (1.2, 2.2), (-1.2, 2.6)], 0.35, "X", (s * 0.85, 0, 0))
        wheel(k, (s * 1.45, -0.3, 1.5), 1.5, 0.16)
    k.rod((-1.6, -0.3, 1.5), (1.6, -0.3, 1.5), 0.15, 8)


def wheel(k, center, r, half, rim="WoodDark", tyre="Iron", spokes=12):
    """Spoked wheel with its axle along X."""
    k.use(tyre)
    k.band(center, r * 0.95, r, half * 1.1, (1, 0, 0), 36)
    k.use(rim)
    k.band(center, r * 0.82, r * 0.95, half, (1, 0, 0), 36)
    k.band(center, r * 0.05, r * 0.2, half * 1.8, (1, 0, 0), 18)
    for i in range(spokes):
        a = TAU * i / spokes
        v = Vector((0, math.cos(a), math.sin(a)))
        k.rod(Vector(center) + v * r * 0.15, Vector(center) + v * r * 0.85, half * 0.5, 6)


@piece("Crate", 0)
def crate(k):
    k.use("WoodOak")
    k.box((3.7, 3.7, 3.7), (0, 0, 2.0), 0.02)
    k.use("WoodPale")
    for z in (0.35, 3.65):
        for _ in k.radial(4):
            k.box((4.1, 0.25, 0.6), (0, -1.93, z), 0.04)
    for _ in k.radial(4):
        for s in (-1, 1):
            k.box((0.6, 0.25, 2.8), (s * 1.75, -1.93, 2.0), 0.04)
        k.box((0.5, 0.2, 4.0), (0, -1.92, 2.0), 0.04, rot=(0, 42, 0))
    k.use("Black")
    k.box((1.4, 0.05, 0.7), (0.0, -2.08, 3.0), 0)


@piece("StoreShelf", 0)
def store_shelf(k):
    """Archive shelving, 10 wide, 12 tall."""
    k.use("Iron")
    for x in (-4.9, 4.9):
        for y in (-1.3, 1.3):
            k.box((0.25, 0.25, 12), (x, y, 6), 0.03)
    for z in (0.5, 4.2, 7.9, 11.8):
        k.box((10, 2.9, 0.2), (0, 0, z), 0.03)
    rng = random.Random(3)
    for z in (0.6, 4.3, 8.0):
        x = -4.4
        while x < 3.4:
            w, h = rng.uniform(1.2, 2.2), rng.uniform(1.0, 2.8)
            k.use(rng.choice(["WoodPale", "Canvas", "WoodOak", "Leather"]))
            k.box((w, 2.2, h), (x + w / 2, 0, z + h / 2), 0.06)
            x += w + rng.uniform(0.1, 0.5)


@piece("CafeTable")
def cafe_table(k):
    k.use("MarbleWhite")
    k.cyl(2.0, 2.9, 3.15, n=32)
    k.use("Iron")
    k.rod((0, 0, 0.2), (0, 0, 2.9), 0.16, 10)
    for i in range(3):
        k.tube([(0, 0, 0.7), polar(0.7, 120 * i, 0.6), polar(1.3, 120 * i, 0.08)], 0.12, 6, curve=4)
    k.use("PaintWhite")
    k.lathe([(0.3, 3.15), (0.2, 3.2), (0.28, 3.6)], (0.7, 0.3, 0), n=14)
    for i in range(3):                                   # bentwood chairs
        with k.at(polar(3.3, 120 * i + 60), (0, 0, 120 * i + 150)):
            k.use("WoodRed")
            k.cyl(0.95, 1.75, 1.95, n=20)
            for j in range(4):
                p = polar(0.7, 90 * j + 45)
                k.rod((p.x, p.y, 1.8), (p.x * 1.25, p.y * 1.25, 0), 0.09, 6)
            k.tube([(-0.8, -0.4, 1.9), (-0.85, -0.75, 3.4), (0, -0.95, 4.2), (0.85, -0.75, 3.4), (0.8, -0.4, 1.9)], 0.09, 6, curve=5)
            k.tube([(-0.45, -0.7, 1.9), (-0.45, -0.85, 3.1), (0, -0.92, 3.6), (0.45, -0.85, 3.1), (0.45, -0.7, 1.9)], 0.07, 6, curve=5)


# ---------------------------------------------------------------- modern sculpture

@piece("Modern_Knot", 0)
def modern_knot(k):
    k.use("PaintRed")
    n = 120
    pts = []
    for i in range(n):
        t = TAU * i / n
        r = 2.4 + 1.1 * math.cos(3 * t)
        pts.append((r * math.cos(2 * t), 1.25 * math.sin(3 * t), 5.2 + r * math.sin(2 * t)))
    k.tube(pts, 0.55, 14, loop=True)
    k.use("Concrete")
    k.box((4.5, 3, 1.3), (0, 0, 0.65), 0.05)


@piece("Modern_Stack", 0)
def modern_stack(k):
    for i, (mat, s, z, r) in enumerate((("PaintBlue", (4, 4, 2.4), 1.2, 0), ("PaintYellow", (3.2, 3.2, 2.2), 3.5, 24), ("PaintWhite", (2.8, 2.8, 2.4), 5.8, 52),
                                        ("PaintRed", (2.2, 2.2, 2.0), 8.0, 75), ("PaintBlack", (1.5, 1.5, 1.8), 9.9, 101))):
        k.use(mat)
        k.box(s, (0.15 * math.sin(i * 2), 0.15 * math.cos(i * 3), z), 0.04, rot=(0, 0, r))


@piece("Modern_Hoops", 0)
def modern_hoops(k):
    k.use("Steel")
    for i in range(9):
        a = i / 8
        k.torus((0, 0, 4.6), 3.6 - 0.28 * i, 0.16, axis=(math.sin(a * 2.4), math.cos(a * 2.4), 0.3 * math.sin(a * 5)), n=56, m=8)
    k.use("PaintBlack")
    k.cyl(1.8, 0, 0.9, n=36)
    k.use("PaintOrange")
    k.ball((0, 0, 4.6), 0.9, 20)


@piece("Modern_Pierced", 0)
def modern_pierced(k):
    """A rounded standing stone with a hole through it."""
    k.use("PaintWhite")
    shape = Kit("shape")
    shape.tube([(1.9 * math.cos(TAU * i / 40) * (1 + 0.15 * math.sin(TAU * i / 40)), 0, 5 + 3.0 * math.sin(TAU * i / 40)) for i in range(40)],
               [1.0 + 0.35 * math.sin(i / 39 * 6) for i in range(40)], 14, loop=True)
    shape.ball((0.2, 0, 1.9), (1.7, 1.2, 1.2), 18)
    k.sculpt(shape, 0.14, 3500, 6)
    k.use("PaintBlack")
    k.box((4, 3, 1.0), (0, 0, 0.5), 0.05)


@piece("Modern_Mobile")
def modern_mobile(k):
    """Hangs from Z = 0."""
    k.use("Iron")
    k.rod((0, 0, 0), (0, 0, -4), 0.05, 5)
    arms = [((-5, 0, -4.4), (4, 0, -3.8)), ((-7, 1.5, -7.2), (-3, -1.5, -6.9)), ((1.5, -2, -6.6), (6.4, 2, -6.2)), ((4.6, -1.8, -8.8), (8.4, 1.4, -8.5))]
    for a, b in arms:
        k.tube([a, Vector(a).lerp(Vector(b), 0.5) + Vector((0, 0, 0.5)), b], 0.06, 5, curve=4)
    for p, q in (((-5, 0, -4.4), (-5, 0, -6.6)), ((4, 0, -3.8), (4, 0, -5.9)), ((6.4, 2, -6.2), (6.4, -0.2, -8.2))):
        k.rod(p, q, 0.04, 5)
    leaves = [((-7, 1.5, -7.9), "PaintRed", 1.4), ((-3, -1.5, -7.6), "PaintYellow", 1.1), ((1.5, -2, -7.2), "PaintBlue", 1.2), ((4.6, -1.8, -9.5), "PaintBlack", 1.0),
              ((8.4, 1.4, -9.2), "PaintRed", 0.9)]
    for p, mat, r in leaves:
        k.use(mat)
        with k.at(p, (80, 0, 30)):
            k.extrude([(r * math.cos(TAU * i / 20) * 1.3, r * math.sin(TAU * i / 20) * (1 - 0.3 * math.cos(TAU * i / 20))) for i in range(20)], 0.12, "Z")


FILES = {"Furniture": [
    plinth, plinth_round, *[case(r) for r in RELICS], case_table, lectern, bench_gallery, bench_gilt, stanchion, rope, desk,
    bookcase, reading_table, chair, globe, frame("Frame_Landscape", 10, 7), frame("Frame_Portrait", 6, 8), frame("Frame_Large", 16, 10),
    chandelier, lantern, sconce, spot, banner, curtain, curtain_ring,
    palm, topiary, fern, broad_leaf, fig, bed, fountain,
    armour_sword, armour_halberd, shield_trophy, cannon, crate, store_shelf, cafe_table,
    modern_knot, modern_stack, modern_hoops, modern_pierced, modern_mobile,
]}
