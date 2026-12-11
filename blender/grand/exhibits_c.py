"""Exhibits 11 to 15. Each stands on its own stage, at most 17.5 studs in radius and 21 tall, with its front towards -Y."""
import math
import random

from mathutils import Vector, noise

from exhibits_a import stage
from exhibits_b import barrel, trunk
from furniture import frond
from kit import TAU, Kit, polar, smooth_path


# ---------------------------------------------------------------- 11. The sea wolves

def viking(k, at, turn, name, cloth):
    with k.part(name, facing=turn), k.at(at, (0, 0, turn)):
        k.use("WoodOak")
        k.lathe([(1.5, 0), (1.5, 0.3), (0.01, 0.3)], n=20)
        k.use("Leather")
        for s in (-1, 1):
            k.tube([(s * 0.42, 0, 2.5), (s * 0.5, -0.08, 1.5), (s * 0.52, 0, 0.5)], [0.42, 0.33, 0.3], 10, curve=3)
            k.ball((s * 0.52, -0.22, 0.48), (0.3, 0.56, 0.24), 10)
        k.use("Steel")
        k.lathe([(1.0, 1.9), (0.88, 2.6), (0.84, 3.3), (0.98, 4.2), (0.65, 4.75), (0.4, 4.9)], n=20)
        k.use(cloth)
        for s in (-1, 1):
            k.tube([(s * 0.92, 0, 4.4), (s * 1.3, 0.05, 3.5), (s * 1.0, -0.7, 3.0)], [0.36, 0.3, 0.24], 10, curve=3)
        k.loft([[(math.sin(a) * r, 0.25 + 0.75 * math.cos(a) * r, z) for a in (math.pi * (i / 10 - 0.5) * 1.15 for i in range(11))]
                + [(math.sin(a) * (r - 0.12), 0.2 + 0.75 * math.cos(a) * (r - 0.12), z) for a in (math.pi * (i / 10 - 0.5) * 1.15 for i in range(10, -1, -1))]
                for r, z in ((1.55, 0.7), (1.35, 2.4), (1.15, 4.0), (0.75, 4.95))])
        k.use("Skin")
        k.ball((0, -0.03, 5.4), (0.43, 0.47, 0.55), 14)
        for s in (-1, 1):
            k.ball((s * 0.95, -0.85, 2.95), 0.22, 8)
        k.use("PaintOrange")
        for i in range(9):
            a = -1.1 + 2.2 * i / 8
            k.tube([(0.4 * math.sin(a), -0.4 * math.cos(a), 5.25), (0.3 * math.sin(a), -0.5 * math.cos(a) - 0.05, 4.5)], [0.14, 0.03], 6)
        k.use("Steel")
        k.lathe([(0.52, 5.5), (0.54, 5.7), (0.46, 6.05), (0.2, 6.4), (0.03, 6.55)], n=20)
        k.box((0.12, 0.1, 0.5), (0, -0.52, 5.5), 0.02)
        k.use("WoodOak")
        k.rod((-0.95, -0.95, 0.3), (-0.95, -0.95, 6.0), 0.09, 7)
        k.use("Iron")
        k.extrude([(0, 0.5), (0.95, 0.85), (1.1, -0.1), (0.95, -0.9), (0, -0.15)], 0.1, "Y", (-0.9, -0.95, 5.5))
        round_shield(k, (1.0, -1.1, 2.6), (90, 0, 0), 1.15, cloth)


def round_shield(k, at, rot, r, color, other="Canvas"):
    with k.at(at, rot):
        for i in range(8):
            k.use(color if i % 2 == 0 else other)
            a0 = 45 * i
            k.loft([[polar(0.01, a0, z)] + [polar(r, a0 + 45 * j / 5, z) for j in range(6)] for z in (-0.07, 0.07)])
        k.use("Iron")
        k.torus((0, 0, 0), r, 0.08, n=28, m=6)
        k.ball((0, 0, 0.06), (0.3, 0.3, 0.24), 12)


def longship():
    k = Kit("SeaWolves")
    k.use("WoodDark")
    k.lathe([(17.3, 0), (17.3, 0.9), (17.0, 1.1), (16.5, 1.1), (16.5, 0.3)], n=72)
    heading = 16
    def sea(x, y):
        c, s = math.cos(math.radians(heading)), math.sin(math.radians(heading))
        u = x * c + y * s
        return 1.9 + 0.62 * math.sin(u * 0.62 + 0.6) + 0.22 * math.sin(y * 0.7 + u * 0.3) + 0.12 * math.sin(x * 1.7 + y * 1.3)
    k.use("WaterDeep")
    k.disc_terrain(16.6, sea, 0.3, 30, 84)
    k.use("Foam")
    rng = random.Random(6)
    for j in range(-3, 4):                               # crests
        u = (math.pi / 2 - 0.6 + TAU * j) / 0.62
        if abs(u) > 15:
            continue
        c, s = math.cos(math.radians(heading)), math.sin(math.radians(heading))
        half = math.sqrt(15.6 ** 2 - u * u)
        n = int(half * 1.6)
        for i in range(n):
            v = -half + 2 * half * (i + rng.random()) / n
            x, y = u * c - v * s, u * s + v * c
            if abs(v) < 4.2 and abs(u) < 14:
                continue
            k.ball((x, y, sea(x, y)), (rng.uniform(0.2, 0.36), rng.uniform(0.6, 1.5), 0.1), 7, rot=(0, 0, heading + rng.uniform(-12, 12)))
    with k.at((0, 1.0, 2.5), (2, -2, heading)):          # the ship, prow to -X
        L = 13.6
        wide = lambda t: 2.75 * max(0.0, 1 - abs(t) ** 2.6) ** 0.62
        keel = lambda t: -0.9 + 3.2 * abs(t) ** 3.4
        rail = lambda t: 1.7 + 3.0 * abs(t) ** 3.2
        strakes = 7
        steps = 30
        for j in range(strakes):                         # overlapping planks
            k.use("WoodOak" if j % 2 else "WoodRed")
            for s in (-1, 1):
                rings = []
                for i in range(steps + 1):
                    t = -0.985 + 1.97 * i / steps
                    def side(q, push):
                        w = wide(t) * math.sin(math.pi / 2 * min(1, q * 1.06)) ** 0.75
                        return Vector((t * L, s * (w + push), keel(t) + (rail(t) - keel(t)) * q ** 1.15))
                    q0, q1 = j / strakes, (j + 1.15) / strakes
                    a, b = side(q0, 0.1), side(q1, 0.02)
                    rings.append([a, b, b - Vector((0, s * 0.14, 0)), a - Vector((0, s * 0.14, 0))])
                k.loft(rings)
        k.use("WoodDark")
        k.tube([(t * L, 0, keel(t) - 0.1) for t in (i / 12 - 1 for i in range(25))], 0.26, 8)
        for s in (-1, 1):
            k.tube([(t * L, s * (wide(t) + 0.04), rail(t)) for t in (-0.98 + 1.96 * i / 24 for i in range(25))], 0.17, 7)
        k.use("Planks")
        k.loft([[(t * L, -wide(t) * 0.86, 0.5), (t * L, wide(t) * 0.86, 0.5), (t * L, wide(t) * 0.86, 0.65), (t * L, -wide(t) * 0.86, 0.65)] for t in (-0.82 + 1.64 * i / 16 for i in range(17))])
        k.use("WoodOak")
        for t in (-0.6, -0.36, 0.36, 0.58):              # benches
            k.box((0.7, wide(t) * 1.9, 0.2), (t * L, 0, 1.35), 0.04)
        # the dragon
        k.use("WoodDark")
        neck = smooth_path([(-12.6, 0, 2.4), (-13.9, 0, 4.6), (-13.8, 0, 7.0), (-12.8, 0, 8.8), (-13.3, 0, 10.2)], 6)
        k.tube(neck, [0.62, 0.58, 0.5, 0.44, 0.5], 12, flat=0.8)
        for p, q in zip(neck[2::2], neck[3::2]):
            k.rod(p + Vector((0.4, 0, 0.1)), q + Vector((0.95, 0, 0.35)), 0.2, 5, 0.03)
        k.tube([(-13.1, 0, 10.2), (-14.1, 0, 10.7), (-15.4, 0, 10.4), (-16.1, 0, 10.2)], [0.62, 0.6, 0.4, 0.26], 12, curve=3)
        k.tube([(-13.4, 0, 9.8), (-14.6, 0, 9.4), (-15.5, 0, 9.5)], [0.4, 0.28, 0.12], 10, curve=3)
        for s in (-1, 1):
            k.tube([(-13.2, s * 0.4, 10.6), (-12.4, s * 0.6, 11.2), (-12.2, s * 0.65, 12.0)], [0.24, 0.18, 0.02], 7, curve=3)
            for i in range(4):
                k.use("Bone")
                k.rod((-14.2 - 0.42 * i, s * 0.28, 10.1), (-14.2 - 0.42 * i, s * 0.26, 9.75), 0.09, 5, 0.01)
            k.use("Gold")
            k.ball((-14.1, s * 0.46, 10.9), 0.18, 8)
            k.torus((-13.35, s * 0.02, 8.2), 0.52, 0.1, (0.3, 0, 1), 20, 6)
            k.use("WoodDark")
        tail = smooth_path([(12.6, 0, 2.6), (14.2, 0, 4.8), (14.4, 0, 7.2), (13.2, 0, 8.2), (12.6, 0, 7.2), (13.2, 0, 6.6)], 6)
        k.tube(tail, [0.58, 0.5, 0.4, 0.3, 0.24, 0.16], 10)
        colors = ("PaintRed", "PaintYellow", "PaintTeal", "PaintBlack")
        for i in range(12):                              # shields along the rail
            t = -0.62 + 1.24 * i / 11
            for s in (-1, 1):
                round_shield(k, (t * L, s * (wide(t) + 0.26), rail(t) - 0.1), (90 * -s, 0, 0), 0.92, colors[(i + (s > 0)) % 4])
        k.use("WoodPale")                                # oars
        for i in range(7):
            t = -0.52 + 1.04 * i / 6
            for s in (-1, 1):
                a, b = Vector((t * L + 0.6, s * (wide(t) - 0.4), 1.5)), Vector((t * L + 1.6, s * 6.6, -0.5))
                k.rod(a, b, 0.1, 6)
                k.box((0.5, 1.8, 0.1), b + Vector((0, s * 0.4, -0.1)), 0.04, rot=(s * -20, 0, 0))
        k.use("WoodOak")                                 # mast, yard and sail
        k.lathe([(0.36, 0.5), (0.3, 8), (0.2, 16.4), (0.02, 16.6)], n=12)
        k.rod((-0.3, -6.6, 14.2), (-0.3, 6.6, 14.2), 0.2, 8)
        stripes = 9
        for i in range(stripes):
            k.use("ClothRed" if i % 2 == 0 else "Canvas")
            rings = []
            for j in range(13):
                v = j / 12
                row = []
                for q in (0, 0.5, 1):
                    u = (i + q) / stripes
                    y = (-6.2 + 12.4 * u) * (1 - 0.1 * math.sin(v * math.pi))
                    belly = 2.7 * math.sin(math.pi * min(1, v * 0.96 + 0.02)) ** 0.8 * (1 - (2 * u - 1) ** 2 * 0.45)
                    row.append(Vector((-0.6 - belly, y, 14.1 - 8.6 * v + 0.25 * (2 * u - 1) ** 2)))
                rings.append(row + [p + Vector((0.07, 0, 0)) for p in reversed(row)])
            k.loft(rings)
        k.use("Rope")
        for a, b in (((0, 0, 16.2), (-13.0, 0, 5.4)), ((0, 0, 16.2), (13.2, 0, 5.4)), ((-0.6, -6.0, 5.6), (4.4, -2.4, 1.9)), ((-0.6, 6.0, 5.6), (4.4, 2.4, 1.9)),
                     ((0, 0, 15.6), (2.4, -2.5, 1.9)), ((0, 0, 15.6), (2.4, 2.5, 1.9))):
            k.rod(a, b, 0.06, 5)
        k.use("Gold")
        k.extrude([(0, 0), (1.7, 0.25), (1.5, 0.9), (0.1, 0.9)], 0.06, "Y", (0.1, 0, 16.4))
    k.use("Rock")                                        # a landing for the crew's goods
    for x, y, r in ((9.6, -11.2, 2.9), (-9.8, -10.8, 2.8)):
        k.lathe([(r * 1.06, 0.8), (r * 1.04, 2.4), (r * 0.94, 2.8), (0.01, 2.8)], (x, y, 0), 9)
    viking(k, (9.0, -11.8, 2.8), 20, "Viking1", "PaintTeal")
    viking(k, (-9.2, -11.4, 2.8), -22, "Viking2", "PaintRed")
    with k.part("Barrel1", facing=45), k.at((11.5, -9.6, 2.75)):
        barrel(k, 1.0, 2.8)
    with k.part("SeaChest", facing=-60), k.at((-11.6, -9.4, 2.75), (0, 0, -60)):
        trunk(k, (2.6, 1.8, 1.9), "WoodRed", "Iron")
    return k


# ---------------------------------------------------------------- 12. The jaguar temple

def jaguar(k, at, turn, name):
    with k.part(name, facing=turn), k.at(at, (0, 0, turn)):
        k.use("Granite")
        k.box((2.6, 3.2, 1.6), (0, 0, 0.8), 0.1, taper=0.94)
        k.box((2.2, 0.1, 0.8), (0, -1.62, 0.8), 0.04)
        k.use("MarbleGreen")                             # jade
        k.tube([(0, 0.9, 2.6), (0, 0.4, 3.6), (0, -0.4, 4.4)], [0.8, 0.85, 0.7], 14, curve=3)
        k.ball((0, -0.75, 5.0), (0.72, 0.72, 0.64), 14)
        k.ball((0, -1.35, 4.75), (0.42, 0.36, 0.34), 12)
        for s in (-1, 1):
            k.tube([(s * 0.5, -0.5, 3.9), (s * 0.55, -0.8, 2.8), (s * 0.55, -0.9, 1.8)], [0.36, 0.28, 0.28], 10, curve=2)
            k.ball((s * 0.55, -1.15, 1.76), (0.3, 0.42, 0.2), 8)
            k.ball((s * 0.75, 0.7, 2.3), (0.45, 0.75, 0.65), 12)
            k.ball((s * 0.48, -0.6, 5.6), (0.24, 0.16, 0.26), 8)
        k.tube([(0, 1.3, 1.9), (0.9, 1.3, 1.8), (1.2, 0.3, 1.8), (1.15, -0.6, 1.9)], [0.2, 0.18, 0.16, 0.14], 8, curve=3)
        k.use("Gold")
        k.torus((0, -0.45, 4.45), 0.74, 0.12, (0, -0.5, 1), 20, 6)
        for s in (-1, 1):
            k.ball((s * 0.3, -1.32, 5.1), 0.12, 8)
            k.rod((s * 0.18, -1.6, 4.62), (s * 0.18, -1.62, 4.25), 0.07, 5, 0.01)


def temple():
    k = Kit("JaguarTemple")
    k.use("Granite")
    k.lathe([(17.2, 0), (17.2, 0.8), (17.0, 1.0), (16.4, 1.0), (16.4, 0.3)], n=72)
    ground = lambda x, y: 1.15 + 0.25 * math.sin(x * 0.5) * math.cos(y * 0.45) + 0.1 * math.sin(x * 1.6 + y)
    k.use("Moss")
    k.disc_terrain(16.5, ground, 0.2, 16, 60)
    base = Vector((0, 4.0, 1.2))
    tiers, rise = 6, 1.9
    with k.at(base):
        for i in range(tiers):                           # stepped pyramid
            w = 18.4 - 2.3 * i
            z = rise * i
            k.use("Limestone" if i % 2 == 0 else "Travertine")
            k.box((w, w, rise * 0.74), (0, 0, z + rise * 0.37), 0.12, taper=0.975)
            k.box((w + 0.35, w + 0.35, rise * 0.28), (0, 0, z + rise * 0.86), 0.1)
            k.use("Terracotta")
            n = int(w / 1.7)
            for s, axis in ((-1, "x"), (1, "x"), (-1, "y"), (1, "y")):
                for j in range(n):
                    q = (j - (n - 1) / 2) * w / n
                    if axis == "y" and s < 0 and abs(q) < 3.2:
                        continue
                    k.box((0.7, 0.14, 0.62) if axis == "y" else (0.14, 0.7, 0.62),
                          (q, s * (w / 2 - 0.02), z + rise * 0.36) if axis == "y" else (s * (w / 2 - 0.02), q, z + rise * 0.36), 0.03)
        top = tiers * rise
        steps = 22                                       # stair up the front
        run = 8.6
        k.use("Limestone")
        for j in range(steps):
            y = -9.2 - 1.6 + (run / steps) * j * 0.98
            k.box((4.2, run / steps + 2.2, top / steps + 0.02), (0, y + 1.1, top / steps * (j + 0.5)), 0.02)
        for s in (-1, 1):
            a, b = Vector((s * 2.6, -10.8, 0.4)), Vector((s * 2.6, -2.5, top + 0.2))
            k.loft([[p + Vector((dx, 0, dz)) for dx, dz in ((-0.5, -1.0), (0.5, -1.0), (0.5, 0.5), (-0.5, 0.5))] for p in (a, b)])
            k.use("MarbleGreen")                         # feathered serpents at the foot
            k.ball((s * 2.6, -11.6, 0.75), (0.75, 1.1, 0.75), 14)
            k.ball((s * 2.6, -12.4, 0.5), (0.6, 0.6, 0.4), 12)
            for e in (-1, 1):
                k.use("Gold")
                k.ball((s * 2.6 + e * 0.5, -12.0, 1.2), 0.17, 8)
                k.use("Bone")
                k.rod((s * 2.6 + e * 0.3, -12.8, 0.6), (s * 2.6 + e * 0.3, -12.85, 0.1), 0.1, 5, 0.01)
            k.use("Terracotta")
            for j in range(7):
                a_ = math.radians(-80 + 160 * j / 6)
                k.rod((s * 2.6, -11.1, 0.8), (s * 2.6 + 1.5 * math.sin(a_), -10.9, 0.8 + 1.5 * math.cos(a_)), 0.22, 5, 0.08)
            k.use("Limestone")
        with k.at((0, 1.0, top)):                        # shrine
            k.use("Limestone")
            for s in (-1, 1):
                k.box((1.7, 4.2, 3.6), (s * 2.4, 0, 1.8), 0.1)
            k.box((6.5, 1.2, 3.6), (0, 1.6, 1.8), 0.1)
            k.use("Terracotta")
            k.box((7.2, 5.0, 0.7), (0, 0, 3.9), 0.12)
            k.use("Limestone")
            k.box((6.4, 4.4, 1.0), (0, 0, 4.7), 0.12, taper=0.88)
            k.box((4.6, 0.8, 2.6), (0, 0.3, 6.3), 0.1, taper=0.85)
            k.use("PaintTeal")
            for j in range(7):
                k.box((0.46, 0.12, 0.46), (-2.7 + 0.9 * j, -2.52, 3.9), 0.02, rot=(0, 45, 0))
            k.use("Black")
            k.box((3.2, 0.6, 3.5), (0, 0.9, 1.75), 0)
            k.use("GlassAmber")
            k.ball((0, -0.6, 0.9), (0.45, 0.45, 0.6), 12)
            k.use("Bronze")
            k.lathe([(0.35, 0), (0.25, 0.3), (0.6, 0.6), (0.55, 0.6)], (0, -0.6, 0), 16)
    # sun stone, leaning at the left
    with k.at((-11.2, -5.4, 4.5), (-14, 0, -34)):
        k.use("Granite")
        k.tube([(0, 0.35, 0), (0, -0.35, 0)], 3.2, 48)
        k.use("SandstoneDark")
        for r, w in ((2.95, 0.12), (2.3, 0.1), (1.6, 0.1), (0.95, 0.1)):
            k.torus((0, -0.36, 0), r, w, (0, 1, 0), 48, 6)
        for i in range(20):
            a = TAU * i / 20
            k.box((0.42, 0.22, 0.42), (2.62 * math.cos(a), -0.36, 2.62 * math.sin(a)), 0.05, rot=(0, -math.degrees(a), 0))
        k.use("Gold")
        for i in range(8):
            a = TAU * i / 8
            u, c = Vector((math.cos(a), 0, math.sin(a))), Vector((0, -0.42, 0))
            k.rod(c + u * 1.68, c + u * 2.3, 0.28, 4, 0.02)
        k.ball((0, -0.36, 0), (0.75, 0.3, 0.75), 18)
        k.use("Black")
        for s in (-1, 1):
            k.ball((s * 0.26, -0.62, 0.16), 0.1, 6)
        k.box((0.5, 0.1, 0.14), (0, -0.64, -0.28), 0.02)
    k.use("Granite")
    k.rock((-12.4, -4.4, 1.4), (2.2, 1.6, 1.0), 3, 2)
    rng = random.Random(21)                              # the forest coming back
    for i, (x, y, size) in enumerate(((-12.8, 3.0, 1.5), (12.6, 4.2, 1.6), (-11, 9.8, 1.4), (11.4, 10.2, 1.5), (13.2, -3.6, 1.0), (3.6, 15.0, 1.1), (-14.6, -1.0, 0.9))):
        with k.at((x, y, ground(x, y) - 0.1), (0, 0, i * 50), size):
            for j in range(8):
                a = 45 * j + rng.uniform(-12, 12)
                reach = rng.uniform(2.0, 2.9)
                k.use("LeafDark" if j % 2 else "Leaf")
                frond(k, [(0, 0, 0), polar(reach * 0.45, a, reach * 0.95), polar(reach, a, reach * 0.8)], 0.62, 7)
    k.use("Bark")
    for x, y, lean, h in ((13.4, 8.0, 2.2, 12.5), (-13.6, 7.0, -1.6, 10.5)):
        crown = Vector((x - lean, y + 0.6, h))
        k.use("Bark")
        k.tube([(x, y, 0.8), (x + 0.4, y, h * 0.45), crown], [0.62, 0.42, 0.34], 10, curve=5)
        for j in range(9):
            a = 40 * j
            k.use("Leaf" if j % 2 else "LeafLight")
            with k.at(crown):
                frond(k, [(0, 0, 0), polar(1.9, a, 1.3), polar(3.6, a, 0.1), polar(4.3, a, -1.4)], 1.0, 10)
    k.use("LeafDark")                                    # vines over the tiers
    for i in range(12):
        s = rng.choice((-1, 1))
        x = s * rng.uniform(3.6, 8)
        tier = int((9.2 - abs(x)) / 1.15)
        y0 = base.y - (9.2 - 1.15 * max(0, min(tier, 4))) - 0.3
        z0 = base.z + rise * (max(0, min(tier, 4)) + 1)
        k.tube([(x, y0 + 0.4, z0), (x + 0.2, y0 - 0.02, z0 - 0.2), (x - 0.1, y0 - 0.1, z0 - 1.5), (x + 0.15, y0 - 0.4, z0 - 2.2)], [0.12, 0.2, 0.16, 0.05], 6, curve=3)
    jaguar(k, (7.4, -11.6, 1.1), 24, "Jaguar1")
    jaguar(k, (-5.6, -13.2, 1.1), -16, "Jaguar2")
    with k.part("Stela", facing=48), k.at((12.2, -7.6, 1.1), (0, 0, 48)):
        k.use("Travertine")
        k.box((3.0, 1.4, 0.6), (0, 0, 0.3), 0.08)
        k.box((2.4, 0.9, 5.8), (0, 0, 3.4), 0.12, taper=0.92)
        k.use("Terracotta")
        k.box((1.3, 0.3, 1.3), (0, -0.45, 4.6), 0.12)
        for j in range(4):
            for q in (-1, 1):
                k.box((0.7, 0.16, 0.5), (q * 0.5, -0.46, 1.2 + 0.64 * j), 0.1)
        k.box((2.0, 0.24, 0.4), (0, -0.44, 5.7), 0.06)
    return k


# ---------------------------------------------------------------- 13. The inventor's workshop

def inventor():
    k = Kit("InventorsDream")
    stage(k, 17.2, 1.2, "MarbleAmber", "Brass")
    k.use("Planks")
    k.cyl(15.8, 1.15, 1.3, n=64, bevel=0)
    k.use("Brass")                                       # a compass drawn in the floor
    k.band((0, 0, 1.32), 11.6, 11.85, 0.04, n=96)
    k.band((0, 0, 1.32), 6.6, 6.8, 0.04, n=72)
    # the aerial screw, right
    c = Vector((6.2, 2.4, 1.3))
    k.use("WoodOak")
    k.lathe([(4.6, 1.2), (4.6, 1.6), (0.3, 1.6), (0.3, 1.2)], (c.x, c.y, c.z), 36)
    for i in range(6):
        k.rod(c + polar(4.0, 60 * i, 0), c + polar(3.2, 60 * i, 1.3), 0.2, 8)
        k.rod(c + polar(4.2, 60 * i, 1.6), c + polar(0.5, 60 * i, 5.0), 0.12, 6)
    k.torus(c + Vector((0, 0, 0.12)), 4.1, 0.16, n=40, m=6)
    with k.part("Screw", spin=(c, (0, 0, 1), 26)):
        k.use("WoodOak")
        k.lathe([(0.4, 1.6), (0.3, 5), (0.24, 14.4), (0.02, 15)], (c.x, c.y, c.z), 14)
        for i in range(4):
            k.rod(c + polar(0.2, 90 * i + 20, 2.8), c + polar(3.6, 90 * i + 20, 2.8), 0.1, 6)
        n, turns = 60, 1.6
        rim, hub = [], []
        for i in range(n + 1):
            t = i / n
            a, r = 360 * turns * t, 5.8 * (1 - t) ** 0.55 + 0.5
            rim.append(c + polar(r, a, 5.2 + 8.6 * t - 0.5))
            hub.append(c + polar(0.25, a, 5.2 + 8.6 * t))
        k.tube(rim, 0.11, 6)
        for i in range(0, n + 1, 4):
            k.rod(hub[i], rim[i], 0.07, 5)
        k.use("Canvas")
        rows = []
        for p, q in zip(hub, rim):
            mid = p.lerp(q, 0.55) + Vector((0, 0, -0.28))
            rows.append([p, mid, q, q + Vector((0, 0, 0.06)), mid + Vector((0, 0, 0.06)), p + Vector((0, 0, 0.06))])
        k.loft(rows)
        k.use("Rope")
        for i in range(2, 26, 4):
            k.rod(rim[i], c + Vector((0, 0, 2.6)), 0.035, 4)
    # the ornithopter, hung at the left
    with k.at((-6.2, 3.4, 12.4), (12, 0, 24)):
        k.use("WoodRed")
        k.tube([(0, -4.6, 0.6), (0, -2, 0), (0, 2, 0.1), (0, 6.2, 0.8)], [0.12, 0.3, 0.28, 0.1], 8, curve=4)
        for s in (-1, 1):
            k.tube([(s * 0.8, -2.6, -1.0), (s * 1.0, 0, -1.3), (s * 0.7, 2.4, -0.8)], 0.1, 6, curve=3)
            k.rod((s * 0.95, -0.6, -1.25), (0, -0.6, 0), 0.08, 6)
            k.rod((s * 0.9, 1.2, -1.15), (0, 1.2, 0), 0.08, 6)
        k.use("Leather")
        k.box((1.5, 3.4, 0.16), (0, -0.1, -1.25), 0.06)
        k.use("Brass")
        k.torus((0, -1.2, -0.2), 0.75, 0.09, (0, 1, 0), 24, 6)
        k.use("Canvas")
        k.loft([[(0, 5.0, 0.62), (0, 5.0, 0.7)], [(2.3, 8.2, 0.95), (2.3, 8.2, 1.0)], [(0, 7.6, 0.95), (0, 7.6, 1.02)], [(-2.3, 8.2, 0.95), (-2.3, 8.2, 1.0)]], caps=False, closed=True, loop=True)
        matrix = k.matrix.copy()
    for i, s in enumerate((-1, 1)):
        hinge, axis = matrix @ Vector((s * 0.2, 0, 0.2)), matrix.to_3x3() @ Vector((0, 1, 0))
        with k.part(f"Wing{i + 1}", spin=(hinge, axis, 9 * s)):
            k.parts[f"Wing{i + 1}"]["swing"] = True
            before, k.matrix = k.matrix, matrix
            lead = smooth_path([(0.2, -1.4, 0.2), (3.0, -2.4, 1.6), (6.0, -2.4, 1.9), (8.8, -0.6, 1.0), (10.2, 1.8, -0.2)], 6)
            trail = smooth_path([(0.2, 2.2, 0.2), (2.4, 3.0, 0.9), (5.2, 2.8, 1.1), (7.8, 2.6, 0.5), (10.2, 1.9, -0.2)], 6)
            lead = [Vector((s * p.x, p.y, p.z)) for p in lead]
            trail = [Vector((s * p.x, p.y - 0.5 * abs(math.sin(j * math.pi / 6)), p.z)) for j, p in enumerate(trail)]
            k.use("WoodOak")
            k.tube(lead, [0.2, 0.16, 0.13, 0.1, 0.04], 7)
            for j in range(0, len(lead) - 1, 4):
                k.tube([lead[j], lead[j].lerp(trail[j], 0.5) + Vector((0, 0, 0.35)), trail[j]], [0.11, 0.08, 0.04], 6, curve=3)
            k.use("Canvas")
            k.loft([[a, a.lerp(b, 0.5) + Vector((0, 0, 0.3)), b, b + Vector((0, 0, 0.05)), a.lerp(b, 0.5) + Vector((0, 0, 0.36)), a + Vector((0, 0, 0.05))] for a, b in zip(lead, trail)])
            k.matrix = before
    k.use("Rope")
    for x, y in ((-6.2, 1.2), (-7.6, 5.8)):
        k.rod((x, y, 12.4), (x * 0.98, y, 21), 0.05, 5)
    # drawing table
    with k.at((-5.6, -6.4, 1.3), (0, 0, 12)):
        k.use("WoodDark")
        k.box((7.0, 3.4, 0.3), (0, 0, 3.1), 0.06)
        for x in (-2.9, 2.9):
            for y in (-1.2, 1.2):
                k.lathe([(0.24, 0), (0.3, 0.4), (0.16, 0.8), (0.26, 1.6), (0.16, 2.4), (0.28, 3.0)], (x, y, 0), 12)
        k.box((5.8, 0.2, 0.3), (0, 0, 0.7), 0.04)
        k.use("Canvas")
        k.box((2.8, 2.0, 0.05), (-1.4, -0.3, 3.28), 0, rot=(0, 0, 8))
        k.box((1.9, 2.3, 0.05), (1.2, 0.2, 3.3), 0, rot=(0, 0, -14))
        for i in range(3):
            k.rod((2.2, -1.2 + 0.4 * i, 3.45), (3.4, 0.2 + 0.4 * i, 3.45), 0.16, 8)
        k.use("Terracotta")
        for j in range(5):
            k.box((1.7 - 0.22 * j, 0.05, 0.03), (-1.4, -0.95 + 0.32 * j, 3.32), 0, rot=(0, 0, 8))
        k.torus((1.2, 0.2, 3.33), 0.6, 0.03, n=24, m=4)
        k.use("Brass")                                   # dividers, armillary, candlestick
        k.rod((0.2, -1.0, 3.4), (0.7, -0.4, 4.3), 0.05, 5)
        k.rod((1.1, -0.9, 3.4), (0.7, -0.4, 4.3), 0.05, 5)
        for axis in ((0, 0, 1), (1, 0.3, 0.2), (0.2, 1, 0.3)):
            k.torus((-2.8, 0.8, 4.6), 0.75, 0.06, axis, 28, 6)
        k.lathe([(0.5, 3.25), (0.2, 3.45), (0.12, 3.85)], (-2.8, 0.8, 0), 14)
        k.use("Statue")
        k.ball((-2.8, 0.8, 4.6), 0.26, 10)
    with k.part("Easel", facing=28), k.at((4.6, -11.6, 1.3), (0, 0, 28)):
        k.use("WoodOak")
        for s in (-1, 1):
            k.rod((s * 1.5, -0.3, 0), (s * 0.4, 0.2, 6.6), 0.14, 7)
        k.rod((0, 2.0, 0), (0, 0.3, 6.2), 0.14, 7)
        k.box((3.4, 0.5, 0.2), (0, -0.35, 1.9), 0.04)
        k.box((4.3, 0.2, 4.2), (0, -0.2, 4.1), 0.04, rot=(-5, 0, 0))
        k.use("Canvas")
        k.box((3.9, 0.06, 3.8), (0, -0.34, 4.1), 0, rot=(-5, 0, 0))
        k.use("Terracotta")                              # a study of proportion
        k.torus((0, -0.4, 4.1), 1.45, 0.035, (0, 1, 0.08), 40, 4)
        for s in (-1, 1):
            k.rod((s * 1.2, -0.4, 2.9), (s * 1.2, -0.42, 5.3), 0.03, 4)
            k.rod((-1.2, -0.4, 4.1 + s * 1.2), (1.2, -0.4, 4.1 + s * 1.2), 0.03, 4)
            k.rod((0, -0.4, 4.6), (s * 1.2, -0.4, 4.75), 0.07, 5)
            k.rod((0, -0.4, 4.6), (s * 1.05, -0.4, 5.1), 0.05, 5)
            k.rod((0, -0.4, 3.9), (s * 0.35, -0.4, 2.8), 0.08, 5)
            k.rod((0, -0.4, 3.9), (s * 0.85, -0.4, 2.95), 0.05, 5)
        k.rod((0, -0.4, 3.9), (0, -0.4, 4.7), 0.14, 6)
        k.ball((0, -0.4, 5.05), (0.2, 0.06, 0.24), 10)
    with k.part("Lion", facing=-35), k.at((-11.6, -9.0, 1.3), (0, 0, -35)):   # the clockwork lion
        k.use("WoodOak")
        k.box((2.4, 4.4, 0.4), (0, 0.2, 0.2), 0.06)
        k.tube([(0, 1.8, 3.0), (0, 0, 2.9), (0, -1.1, 3.4)], [0.75, 0.8, 0.85], 14, curve=3)
        k.use("WoodRed")
        for j in range(14):
            a = TAU * j / 14
            k.rod((0.5 * math.cos(a), -1.2, 4.2 + 0.5 * math.sin(a)), (1.2 * math.cos(a), -0.9, 4.2 + 1.2 * math.sin(a)), 0.28, 5, 0.06)
        k.use("WoodOak")
        k.ball((0, -1.5, 4.2), (0.7, 0.6, 0.72), 14)
        k.ball((0, -2.05, 3.95), (0.42, 0.4, 0.34), 12)
        for s in (-1, 1):
            k.tube([(s * 0.5, -0.9, 3.0), (s * 0.55, -1.0, 1.6), (s * 0.55, -1.1, 0.5)], [0.4, 0.26, 0.28], 10, curve=2)
            k.tube([(s * 0.5, 1.7, 2.9), (s * 0.6, 1.3, 1.7), (s * 0.55, 1.7, 0.5)], [0.48, 0.28, 0.26], 10, curve=2)
        k.use("Brass")
        for s in (-1, 1):
            k.ball((s * 0.28, -2.0, 4.42), 0.11, 8)
            k.torus((s * 0.82, 0.2, 2.9), 0.5, 0.1, (1, 0, 0), 20, 6)
            k.ball((s * 0.6, -1.0, 1.65), 0.3, 10)
            k.ball((s * 0.62, 1.35, 1.7), 0.3, 10)
        k.tube([(0, 2.4, 3.2), (0, 3.2, 3.6), (0, 3.4, 4.6)], [0.14, 0.11, 0.1], 7, curve=3)
        k.ball((0, 3.4, 4.8), 0.26, 8)
    with k.part("Trunk1", facing=55), k.at((12.4, -7.2, 1.3), (0, 0, 55)):
        trunk(k, (3.4, 2.2, 2.3), "WoodDark")
    return k


# ---------------------------------------------------------------- 14. The code of life

def code_of_life():
    k = Kit("CodeOfLife")
    k.use("PaintWhite")
    k.lathe([(17.2, 0), (17.2, 0.5), (16.9, 0.8), (16.0, 1.0), (0.01, 1.0)], n=80)
    k.use("Steel")
    for r in (16.0, 8.2, 5.4):
        k.band((0, 0, 1.0), r - 0.08, r + 0.08, 0.05, n=80)
    c = Vector((0, 1.6, 1.0))
    k.use("PaintWhite")
    k.lathe([(4.8, 0), (4.6, 0.8), (3.2, 1.2), (2.0, 1.4)], c, 48)
    k.use("Steel")
    k.lathe([(1.0, 1.3), (0.5, 1.8), (0.3, 2.2), (0.24, 18.2), (0.02, 18.6)], c, 20)
    with k.part("Helix", spin=(c, (0, 0, 1), 14)):       # the double helix
        turns, height, r, n = 2.0, 15.4, 3.9, 96
        for strand, material in ((0, "PaintTeal"), (1, "PaintNavy")):
            k.use(material)
            k.tube([c + polar(r, 360 * turns * i / n + 150 * strand, 2.5 + height * i / n) for i in range(n + 1)], 0.36, 10)
        pairs = (("PaintRed", "PaintYellow"), ("PaintWhite", "PaintOrange"), ("PaintYellow", "PaintRed"), ("PaintOrange", "PaintWhite"))
        rungs = 25
        for i in range(rungs):
            t = (i + 0.5) / rungs
            a = c + polar(r, 360 * turns * t, 2.5 + height * t)
            b = c + polar(r, 360 * turns * t + 150, 2.5 + height * t)
            mid = a.lerp(b, 0.5)
            one, two = pairs[(i * 7 + i // 3) % 4]
            k.use(one)
            k.rod(a, mid, 0.21, 8)
            k.use(two)
            k.rod(mid, b, 0.21, 8)
            k.use("Steel")
            k.ball(mid, 0.27, 8)
            for p, m in ((a, "PaintTeal"), (b, "PaintNavy")):
                k.use(m)
                k.ball(p, 0.56, 10)
    # a living cell cut open, left
    with k.at((-10.6, -2.6, 4.9), (0, 0, -32)):
        k.use("Steel")
        k.lathe([(1.6, -3.9), (1.4, -3.6), (0.4, -3.3), (0.35, -2.6)], n=24)
        k.use("SquidPale")                               # cup: outer skin, rim and hollow
        n, m = 40, 12
        big, small = 3.4, 3.1
        cut = math.radians(104)
        bowl = lambda r, j: [Vector((r * math.sin(cut * j / m) * math.cos(TAU * i / n), r * math.cos(cut * j / m), r * math.sin(cut * j / m) * math.sin(TAU * i / n))) for i in range(n)]
        k.loft([bowl(big, j) for j in range(1, m + 1)] + [bowl(small, j) for j in range(m, 0, -1)])
        k.use("GlassAmber")                              # jelly
        k.loft([bowl(small * 0.98, j) for j in range(1, int(m * 0.86) + 1)])
        k.use("Amethyst")
        k.ball((0.4, -0.1, 0.5), 1.35, 20)
        k.use("AmethystPale")
        k.ball((0.6, -1.1, 0.7), 0.55, 12)
        k.use("PaintOrange")
        for i, (x, z, a) in enumerate(((-1.8, 1.2, 30), (1.9, -1.1, -40), (-1.2, -1.9, 10), (2.1, 1.4, 70), (0.4, 2.3, -15), (0.4, -2.2, 60))):
            with k.at((x, -0.4, z), (0, a, 0)):
                k.ball((0, 0, 0), (0.68, 0.36, 0.34), 12)
        k.use("PaintTeal")
        for j in range(4):
            k.torus((-1.2, -0.35 - 0.02 * j, -0.5), 0.55 + 0.24 * j, 0.1, (0, 1, 0), 24, 6, 130, 130)
        k.use("PaintYellow")
        for i in range(16):
            a = i * 2.4
            k.ball((2.5 * math.cos(a) * (0.5 + (i % 4) * 0.15), -0.35, 2.5 * math.sin(a) * (0.5 + (i % 5) * 0.12)), 0.13, 6)
    with k.part("Microscope", facing=30), k.at((9.8, -9.2, 1.0), (0, 0, 30)):   # a microscope as tall as a visitor
        k.use("PaintBlack")
        k.box((3.0, 3.6, 0.6), (0, 0.2, 0.3), 0.2)
        k.tube([(0, 1.5, 0.6), (0, 1.9, 2.4), (0, 1.7, 4.4), (0, 0.8, 5.6)], [0.5, 0.46, 0.46, 0.42], 12, curve=4)
        k.box((2.2, 2.0, 0.24), (0, -0.2, 2.5), 0.08)
        k.use("Brass")
        k.tube([(0, -0.35, 3.4), (0, 0.1, 5.4), (0, 0.5, 7.2)], [0.42, 0.5, 0.5], 18)
        k.tube([(0, 0.5, 7.2), (0, 0.62, 7.7)], [0.38, 0.5], 18)
        k.tube([(0, -0.5, 2.8), (0, -0.35, 3.4)], [0.18, 0.36], 14)
        for s in (-1, 1):
            k.tube([(s * 0.5, 1.7, 3.6), (s * 0.95, 1.7, 3.6)], 0.5, 18)
        k.torus((0, 0.05, 5.2), 0.56, 0.07, (0, 0.2, 1), 20, 6)
        k.use("GlassBlue")
        k.ball((0, -0.3, 1.5), (0.6, 0.6, 0.14), 14, rot=(25, 0, 0))
    with k.part("Molecule", facing=-18), k.at((-6.0, -12.4, 1.0), (0, 0, -18)):   # ball-and-stick sugar
        k.use("Steel")
        k.lathe([(1.3, 0), (1.2, 0.25), (0.3, 0.45), (0.2, 0.6), (0.2, 2.4)], n=24)
        ring = [Vector((1.5 * math.cos(TAU * i / 6), 0.35 * (-1) ** i, 3.9 + 1.5 * math.sin(TAU * i / 6))) for i in range(6)]
        for i, p in enumerate(ring):
            out = (p - Vector((0, 0, 3.9))).normalized() * 1.25
            k.use("Steel")
            k.rod(p, ring[(i + 1) % 6], 0.14, 7)
            k.rod(p, p + out, 0.14, 7)
            k.use("PaintBlack" if i else "PaintRed")
            k.ball(p, 0.56, 14)
            k.use("PaintRed" if i % 2 else "PaintWhite")
            k.ball(p + out, 0.46 if i % 2 else 0.36, 12)
    k.use("PaintWhite")                                  # jars of specimens on a curved rack behind
    k.sweep_arc([(12.2, 1.0), (14.4, 1.0), (14.4, 2.2), (12.2, 2.2)], 30, 150, 28)
    k.sweep_arc([(13.6, 2.2), (14.4, 2.2), (14.4, 4.4), (13.6, 4.4)], 30, 150, 28)
    liquids = ("GlassAmber", "GlassBlue", "GlassAmber", "GlassRed", "GlassBlue")
    for i in range(13):
        a = 36 + 9 * i
        for r, z in ((12.9, 2.2), (14.0, 4.4)):
            p = polar(r, a + (3 if z > 3 else 0), z)
            h = 1.5 + 0.5 * ((i * 7) % 3)
            k.use(liquids[(i + int(z)) % 5])
            k.lathe([(0.42, 0.02), (0.44, 0.1), (0.44, h * 0.84), (0.3, h)], p, 12)
            k.use("Steel")
            k.lathe([(0.34, h), (0.34, h + 0.2), (0.1, h + 0.3)], p, 10)
            k.use(("SquidPale", "LeafLight", "Bone")[i % 3])
            k.rock(p + Vector((0, 0, h * 0.42)), (0.2, 0.2, h * 0.26), i, 1, 0.5)
    with k.part("Skull", facing=52), k.at((13.2, -3.4, 1.0), (0, 0, 52)):   # our family: a skull on a pillar
        k.use("PaintWhite")
        k.lathe([(1.2, 0), (1.2, 0.2), (1.0, 0.3), (1.0, 3.1), (1.2, 3.2), (1.2, 3.4)], n=28)
        k.use("Bone")
        k.ball((0, 0.2, 4.9), (0.95, 1.15, 0.95), 18)
        k.box((1.0, 0.8, 1.0), (0, -0.6, 4.2), 0.22, taper=1.3)
        k.box((0.8, 0.8, 0.3), (0, -0.55, 3.58), 0.1)
        k.use("Black")
        for s in (-1, 1):
            k.ball((s * 0.36, -0.95, 4.62), (0.24, 0.16, 0.22), 10)
        k.ball((0, -1.02, 4.22), (0.12, 0.1, 0.18), 8)
    return k


# ---------------------------------------------------------------- 15. The restless Earth

def volcano():
    k = Kit("RestlessEarth")
    k.use("PaintBlack")
    k.lathe([(17.2, 0), (17.2, 0.9), (16.9, 1.1), (0.01, 1.1)], n=72)
    n, floor = 72, 1.1
    peak, mouth = 17.6, 2.1
    def profile(t):
        """Radius of the mountain at height share t."""
        return mouth + (14.8 - mouth) * (1 - t) ** 1.75
    a0, a1 = 222, 318                                    # the slice removed, facing the visitors
    def surface(a, t, inset=0.0):
        r = profile(t)
        v = polar(1, a)
        ridge = noise.noise(Vector((v.x * 2.6, v.y * 2.6, t * 2.2))) * 1.5 + noise.noise(Vector((v.x * 7, v.y * 7, t * 5))) * 0.55
        r += ridge * (1 - t) ** 0.5 * min(1, r / 5)
        return polar(max(0.5, r - inset), a, floor + (peak - floor) * t + 0.35 * noise.noise(Vector((v.x * 4, v.y * 4, 9))) * (t > 0.95))
    levels = [0, 0.05, 0.11, 0.18, 0.26, 0.35, 0.44, 0.54, 0.64, 0.74, 0.84, 0.92, 1.0]
    span = [a1 + (a0 + 360 - a1) * i / n for i in range(n + 1)]
    def skin(t0, t1, material):
        k.use(material)
        rows = [t for t in levels if t0 <= t <= t1]
        out = [[surface(a, t) for a in span] for t in rows]
        verts = [p for row in out for p in row]
        w = n + 1
        k.add(verts, [(j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i) for j in range(len(rows) - 1) for i in range(n)])
    skin(0, 0.18, "Moss")
    skin(0.18, 0.44, "Rock")
    skin(0.44, 1.0, "RockDark")
    k.use("RockDark")                                    # crater wall
    inner = [[polar(profile(1) * q, a, peak - d) for a in span] for q, d in ((1.0, 0.0), (0.72, 0.9), (0.55, 2.4))]
    verts = [surface(a, 1.0) for a in span] + [p for row in inner[1:] for p in row]
    w = n + 1
    k.add(verts, [(j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i) for j in range(2) for i in range(n)])
    # the two cut faces: bands of rock
    strata = [(0, 0.11, "EarthDark"), (0.11, 0.18, "Terracotta"), (0.18, 0.26, "SandstoneDark"), (0.26, 0.35, "Rock"), (0.35, 0.44, "Terracotta"), (0.44, 0.54, "Slate"),
              (0.54, 0.64, "SandstoneDark"), (0.64, 0.74, "Rock"), (0.74, 0.84, "Terracotta"), (0.84, 1.0, "Slate")]
    conduit = lambda t: 1.15 - 0.25 * t
    for side, a in ((1, a1), (-1, a0)):
        for t0, t1, material in strata:
            k.use(material)
            rows = [t for t in levels if t0 <= t <= t1]
            quads = []
            steps = 12
            for t in rows:
                edge = surface(a if side > 0 else a + 360, t)
                r1, r0 = math.hypot(edge.x, edge.y), conduit(t)
                z = floor + (peak - floor) * t
                quads.append([polar(r0 + (r1 - r0) * i / steps, a, z + (0.5 * math.sin(i / steps * math.pi) + 0.25 * math.sin(i * 0.9)) * (0 < t < 1)) for i in range(steps + 1)])
                quads[-1][-1] = edge
            verts = [p for row in quads for p in row]
            w = steps + 1
            k.add(verts, [((j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i) if side < 0 else (j * w + i + 1, j * w + i, (j + 1) * w + i, (j + 1) * w + i + 1)) for j in range(len(rows) - 1) for i in range(steps)])
    # the plumbing: chamber, conduit, dykes
    k.use("Lava")
    k.lathe([(0.2, floor - 0.2), (4.2, floor + 0.2), (4.9, floor + 1.5), (4.0, floor + 2.9), (2.0, floor + 3.8), (1.3, floor + 5), (1.1, 11), (1.0, peak - 1.2), (1.25, peak - 0.8), (0.01, peak - 0.7)], n=32)
    for a, pts in ((a1, [(1.0, 6.5), (3.0, 8.0), (4.8, 8.6)]), (a0, [(1.0, 8.6), (2.8, 10.2), (3.9, 11.0)]), (a0, [(1.5, 4.8), (5.0, 5.0), (8.4, 4.4)])):
        k.tube([polar(r, a, z) for r, z in pts], [0.42, 0.34, 0.1], 8, curve=4)
    k.use("LavaGlow")
    k.lathe([(1.5, peak - 1.15), (1.5, peak - 1.0), (0.01, peak - 0.95)], n=24)
    k.use("Lava")                                        # flows down the outside
    for a, t1 in ((195, 0.12), (345, 0.1), (60, 0.2), (130, 0.3)):
        path = []
        for j in range(16):
            t = 1.0 - (1.0 - t1) * j / 15
            path.append(surface(a + 7 * math.sin(j * 0.7), t) + Vector((0, 0, 0.12)))
        k.tube(path, [0.55, 0.42, 0.5, 0.62, 0.7, 0.45], 8, flat=0.45, up=(0, 0, 1))
    k.use("TerracottaGrey")                              # ash cloud, hung above the crater
    rng = random.Random(15)
    for i in range(22):
        t = i / 21
        k.rock(polar((0.3 + 2.6 * t) * rng.random() ** 0.5, 137.5 * i, peak + 0.1 + 2.3 * t), 0.8 + 0.5 * t, i, 2, 0.2)
    k.use("LeafDark")                                    # trees on the lower slopes
    for i in range(46):
        a = a1 + 8 + (a0 + 344 - a1) * rng.random()
        p = surface(a, rng.uniform(0.01, 0.13))
        h = rng.uniform(0.7, 1.4)
        k.lathe([(0.4 * h, 0.1), (0.02, h * 1.5)], p, 6)
    k.use("RockDark")                                    # basalt columns at the foot of the cut
    for x0, y0, s in ((-5.4, -8.6, 1), (6.0, -8.4, 2)):
        for i in range(9):
            p = polar(0.8 * math.sqrt(i) * 0.95, 137.5 * i)
            h = 2.8 * math.exp(-i * 0.16) + 0.4 + 0.5 * ((i * s) % 3)
            k.lathe([(0.48, 0), (0.48, h - 0.06), (0.42, h), (0.01, h)], (x0 + p.x, y0 + p.y, floor), 6, start=i * 9)
    def scientist(at, turn, name):
        with k.part(name, facing=turn), k.at(at, (0, 0, turn)):
            k.use("PaintBlack")
            k.lathe([(1.4, 0), (1.4, 0.25), (0.01, 0.25)], n=20)
            k.use("Foil" if name.endswith("1") else "Steel")
            for s in (-1, 1):
                k.tube([(s * 0.48, 0, 2.7), (s * 0.52, -0.06, 1.5), (s * 0.54, 0, 0.4)], [0.52, 0.46, 0.46], 12, curve=3)
                k.ball((s * 0.54, -0.2, 0.42), (0.38, 0.62, 0.28), 10)
                k.tube([(s * 0.95, 0, 4.4), (s * 1.35, 0, 3.5), (s * 1.1, -0.8, 3.0)], [0.44, 0.4, 0.34], 12, curve=3)
                k.ball((s * 1.05, -0.95, 2.95), 0.32, 10)
            k.lathe([(1.0, 2.1), (0.95, 3.0), (0.9, 3.8), (1.0, 4.4), (0.75, 4.8)], n=20)
            k.lathe([(1.0, 4.5), (0.86, 4.8), (0.78, 5.2), (0.76, 6.0), (0.5, 6.35), (0.02, 6.4)], n=24)
            k.use("GlassAmber")
            k.box((1.0, 0.16, 0.62), (0, -0.74, 5.55), 0.1)
            k.use("Iron")
            k.rod((1.05, -1.0, 0.25), (1.05, -1.0, 5.4), 0.07, 6)
            k.box((0.8, 0.14, 0.2), (1.05, -1.0, 5.4), 0.04)
    scientist((-9.4, -11.6, floor), -24, "Volcanologist1")
    scientist((9.8, -11.4, floor), 26, "Volcanologist2")
    with k.part("Samples", facing=0), k.at((0.4, -14.2, floor)):
        k.use("WoodOak")
        k.box((4.0, 1.9, 1.4), (0, 0, 0.75), 0.05)
        k.use("WoodPale")
        for s in (-1, 1):
            k.box((0.3, 2.05, 1.5), (s * 1.5, 0, 0.76), 0.03)
        k.use("RockDark")
        k.rock((-1.0, 0, 1.9), (0.8, 0.6, 0.6), 1, 2)
        k.use("Terracotta")
        k.rock((0.3, 0.1, 1.8), (0.6, 0.55, 0.5), 2, 2)
        k.use("GlassAmber")
        k.crystal((1.2, 0, 1.4), (1.3, 0, 2.7), 0.35)
    return k


FILES = {"SeaWolves": [longship], "JaguarTemple": [temple], "InventorsDream": [inventor], "CodeOfLife": [code_of_life], "RestlessEarth": [volcano]}
