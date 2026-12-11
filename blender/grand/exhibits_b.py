"""Exhibits 6 to 10. Each stands on its own stage, at most 17.5 studs in radius and 21 tall, with its front towards -Y."""
import math
import random

from mathutils import Vector

from exhibits_a import stage
from furniture import wheel
from kit import TAU, Kit, polar, smooth_path
from statues import body


def stamp(k, model, places):
    """Put copies of another Kit's meshes at (location, turn, scale)."""
    for (_, material), bm in model.meshes.items():
        bm.verts.index_update()
        verts = [v.co.copy() for v in bm.verts]
        faces = [[v.index for v in f.verts] for f in bm.faces]
        k.use(material)
        for at, turn, size in places:
            with k.at(at, (0, 0, turn), size):
                k.add(verts, faces)


def trunk(k, size=(3.4, 2.2, 2.2), body_="Leather", trim="Brass"):
    """Travelling trunk standing on the ground."""
    x, y, z = size
    k.use(body_)
    k.box((x, y, z * 0.7), (0, 0, z * 0.36), 0.08)
    k.tube([(-x / 2, 0, z * 0.68), (x / 2, 0, z * 0.68)], y / 2, 20)
    k.use("WoodOak")
    for s in (-1, 0, 1):
        k.box((x * 0.07, y * 1.04, z * 0.72), (s * x * 0.42, 0, z * 0.36), 0.02)
        k.torus((s * x * 0.42, 0, z * 0.68), y / 2 + 0.02, 0.07, (1, 0, 0), 20, 5, 180, 0)
    k.use(trim)
    k.box((0.5, 0.12, 0.5), (0, -y / 2 - 0.03, z * 0.68), 0.03)
    for s in (-1, 1):
        k.box((x * 0.1, y * 1.08, z * 0.1), (s * x * 0.46, 0, z * 0.06), 0.02)
        k.torus((s * (x / 2 + 0.04), 0, z * 0.45), 0.25, 0.05, (1, 0, 0), 14, 5)


def barrel(k, r=1.3, h=3.4, wood="WoodOak"):
    k.use(wood)
    k.lathe([(r * 0.78, 0), (r * 0.8, 0.02), (r * 0.94, h * 0.25), (r, h * 0.5), (r * 0.94, h * 0.75), (r * 0.8, h - 0.02), (r * 0.72, h), (r * 0.7, h - 0.12), (0.01, h - 0.12)], n=20)
    k.use("Iron")
    for t, q in ((0.1, 0.87), (0.32, 0.975), (0.68, 0.975), (0.9, 0.87)):
        k.band((0, 0, h * t), r * q - 0.05, r * q + 0.05, 0.1, n=20)


# ---------------------------------------------------------------- 6. Beneath the twilight

def diving_suit(k, at, turn, name):
    with k.part(name, facing=turn), k.at(at, (0, 0, turn)):
        k.use("Iron")
        k.lathe([(1.7, 0), (1.7, 0.3), (1.5, 0.45), (0.01, 0.45)], n=24)
        k.use("Canvas")
        for s in (-1, 1):
            k.tube([(s * 0.5, 0.05, 2.9), (s * 0.6, -0.1, 1.9), (s * 0.62, 0, 0.9)], [0.55, 0.48, 0.42], 12, curve=3)
            k.tube([(s * 0.9, 0, 4.3), (s * 1.4, 0.05, 3.4), (s * 1.3, -0.5, 2.6)], [0.42, 0.38, 0.3], 12, curve=3)
        k.lathe([(0.8, 2.5), (0.95, 3.0), (0.88, 3.7), (1.0, 4.3), (0.7, 4.8)], n=20)
        k.use("Leather")
        for s in (-1, 1):
            k.ball((s * 0.62, -0.2, 0.7), (0.45, 0.78, 0.35), 12)
            k.ball((s * 1.28, -0.6, 2.4), 0.32, 10)
        k.torus((0, 0, 3.05), 0.95, 0.1, n=24, m=6)
        k.use("Copper")
        k.lathe([(1.15, 4.3), (1.05, 4.7), (0.8, 4.95), (0.62, 5.0)], n=24)
        k.ball((0, 0, 5.75), (0.9, 0.95, 0.92), 22)
        k.use("Brass")
        k.torus((0, 0, 5.0), 0.72, 0.12, n=24, m=6)
        for axis in ((0, -1, 0.05), (-1, -0.1, 0), (1, -0.1, 0)):
            v = Vector(axis).normalized()
            k.torus(Vector((0, 0, 5.75)) + v * 0.88, 0.42, 0.09, v, 18, 6)
        for i in range(8):
            k.ball(polar(1.0, 45 * i + 22, 4.62), 0.08, 6)
        k.use("GlassBlue")
        for axis in ((0, -1, 0.05), (-1, -0.1, 0), (1, -0.1, 0)):
            v = Vector(axis).normalized()
            k.ball(Vector((0, 0, 5.75)) + v * 0.7, 0.36, 10)


def coral(k, at, kind, size, seed):
    rng = random.Random(seed)
    with k.at(at, (0, 0, rng.uniform(0, 360)), size):
        if kind == "fan":
            for i in range(9):
                a = math.radians(-64 + 16 * i)
                tip = Vector((math.sin(a) * 2.4, rng.uniform(-0.15, 0.15), math.cos(a) * 3.0))
                k.tube([(0, 0, 0), tip * 0.45 + Vector((0, 0, 0.25)), tip], [0.17, 0.1, 0.05], 6, curve=3)
                for j in (0.5, 0.75):
                    root = tip * j + Vector((0, 0, 0.12))
                    k.rod(root, root + Vector((0.45 * (1 if i % 2 else -1), 0, 0.5)), 0.07, 5, 0.03)
        elif kind == "tubes":
            for i in range(8):
                p = polar(0.25 + 0.13 * i, 137.5 * i)
                h = rng.uniform(1.0, 2.8)
                k.tube([p, p * 1.25 + Vector((0, 0, h * 0.6)), p * 1.45 + Vector((0, 0, h))], [0.17, 0.2, 0.3], 9, curve=2)
        else:
            k.rock((0, 0, 0.6), (1.3, 1.2, 1.0), seed, 3, 0.12)


def squid():
    k = Kit("GiantSquid")
    k.use("PaintNavy")
    k.lathe([(17.2, 0), (17.2, 1.0), (16.9, 1.3), (16.2, 1.3), (16.2, 0.4)], n=72)
    floor = lambda x, y: 1.3 + 0.5 * math.sin(x * 0.32 + 1) * math.cos(y * 0.3) + 0.14 * math.sin(x * 1.5 + y * 0.8) + 0.9 * max(0, (x * 0.4 + y - 4) / 12)
    k.use("SeaBed")
    k.disc_terrain(16.3, floor, 0.2, 20, 64)
    k.use("RockDark")
    for i, (x, y, r) in enumerate(((-9, 8, 2.6), (-11.5, 4.5, 1.7), (9.5, 9.5, 2.4), (12.5, -2, 1.6), (-4, 12, 2.0), (3.5, 12.8, 1.5))):
        k.rock((x, y, floor(x, y) + r * 0.25), (r, r * 0.9, r * 1.1), i, 3, 0.34)
    for i, (x, y, h) in enumerate(((10.6, 6.0, 5.2), (12.2, 4.0, 3.6), (8.8, 8.0, 4.0))):   # smoking chimneys
        k.tube([(x, y, 0.8), (x + 0.2, y, h * 0.5), (x - 0.1, y + 0.2, h + 1)], [1.2, 0.8, 0.5], 10, curve=4)
    k.use("Foam")
    for x, y, h in ((10.5, 6.2, 6.2), (12.1, 4.2, 4.6)):
        for j in range(5):
            k.ball((x + 0.35 * math.sin(j * 2), y + 0.3 * math.cos(j * 2.6), h + 0.75 * j), 0.36 + 0.13 * j, 9)
    for i, (x, y, kind, size, material) in enumerate((
            (-12, -5, "fan", 1.1, "PaintOrange"), (-13.2, 0, "tubes", 1.2, "PaintYellow"), (12.8, -6, "fan", 1.2, "SquidPale"), (6.5, 12.5, "fan", 1.2, "PaintRed"), (-7, 11.8, "tubes", 1.3, "PaintOrange"),
            (3, -13.6, "brain", 0.9, "PaintTeal"), (-4.6, -13.4, "tubes", 0.8, "Squid"), (13.8, 1.0, "brain", 1.1, "PaintYellow"))):
        k.use(material)
        coral(k, (x, y, floor(x, y) - 0.2), kind, size, i)

    # the squid: body up and to the right, arms reaching down to the bathysphere at the left
    head = Vector((3.2, 1.5, 11.4))
    tail = Vector((12.0, 5.0, 18.4))
    axis = (tail - head).normalized()
    side = axis.cross(Vector((0, 0, 1))).normalized()
    up = side.cross(axis)
    k.use("Squid")
    along = (tail - head).length
    k.tube([head + axis * along * t for t in (0.0, 0.04, 0.16, 0.36, 0.6, 0.82, 1.0)], [1.7, 2.15, 2.35, 2.3, 1.8, 0.95, 0.06], 24, curve=4)
    for s in (-1, 1):                                    # fins
        root = [head + axis * along * t for t in (0.58, 0.7, 0.84, 1.0)]
        outer = [head + axis * along * t + side * s * w + up * 0.25 for t, w in ((0.6, 1.8), (0.72, 4.2), (0.86, 3.2), (1.0, 0.2))]
        a, b = smooth_path(root, 5), smooth_path(outer, 5)
        k.loft([[p - up * 0.16, p + up * 0.16, q + up * 0.05, q - up * 0.05] for p, q in zip(a, b)])
    k.tube([head + axis * 0.3, head - axis * 1.2, head - axis * 2.6], [1.45, 1.6, 1.25], 20, curve=3)
    k.use("SquidPale")
    k.tube([head + axis * 1.2 - up * 1.75, head - axis * 0.4 - up * 1.85, head - axis * 1.6 - up * 2.0], [0.5, 0.62, 0.5], 12, curve=3)  # siphon
    k.band(head + axis * 0.35, 1.8, 2.06, 0.14, axis, 32)
    mouth = head - axis * 2.6
    sphere = Vector((-6.6, -3.6, 6.4))
    ways = [  # arms: some seize the bathysphere, the rest coil free
        [(-1.6, -0.5, 9.4), (-5.0, 0.6, 10.2), (-8.6, -0.8, 9.4), (-10.2, -3.6, 7.2), (-8.6, -6.6, 5.4), (-5.8, -7.0, 5.2)],
        [(-1.4, -1.6, 8.4), (-3.6, -3.6, 8.8), (-5.4, -6.4, 8.4), (-8.2, -6.8, 7.4), (-10.2, -4.8, 6.0), (-10.0, -2.0, 5.2)],
        [(-0.8, 0.4, 8.0), (-3.0, 0.4, 6.4), (-4.8, 0.1, 4.6), (-7.4, -0.4, 3.8), (-10.0, -1.4, 4.4), (-11.4, -2.8, 6.0)],
        [(0.6, -2.0, 7.6), (0.4, -5.0, 6.0), (2.0, -7.8, 5.6), (4.4, -8.8, 7.0), (4.8, -7.8, 8.8), (3.4, -7.2, 8.8)],
        [(1.6, -1.4, 7.4), (3.8, -3.8, 5.6), (7.0, -5.0, 5.2), (9.0, -4.0, 6.8), (8.4, -2.8, 8.2), (7.2, -3.4, 7.8)],
        [(0.0, 1.6, 8.0), (-1.4, 4.4, 6.2), (-3.8, 6.4, 6.4), (-5.6, 6.8, 8.4), (-4.8, 6.4, 10.0), (-3.6, 6.4, 9.2)],
        [(1.4, 1.8, 7.4), (2.6, 4.6, 5.2), (4.8, 6.2, 3.8), (7.0, 5.4, 3.6), (7.6, 3.6, 4.6), (6.4, 3.0, 5.0)],
        [(0.6, 0.0, 7.0), (1.0, -0.4, 4.4), (0.2, -1.4, 2.6), (-1.6, -2.6, 2.2), (-3.0, -4.0, 2.4), (-2.6, -5.4, 2.9)]]
    for w, way in enumerate(ways):
        pts = [mouth + axis * 0.4, *way]
        k.use("Squid")
        k.tube(pts, [0.78, 0.66, 0.54, 0.42, 0.3, 0.18, 0.05], 10, curve=7)
        k.use("SquidPale")
        path = smooth_path(pts, 7)
        for i in range(5, len(path) - 5, 2):             # suckers
            p, d = path[i], (path[i + 1] - path[i]).normalized()
            low = Vector((0, 0, -1)) - d * (-d.z)
            low = low.normalized() if low.length > 0.2 else d.cross(Vector((1, 0, 0))).normalized()
            r = 0.72 * (1 - i / len(path)) ** 0.85 + 0.05
            for s in (-1, 1):
                k.ball(p + low * r * 0.82 + d.cross(low) * s * r * 0.4, (r * 0.28, r * 0.28, r * 0.24), 6)
    k.use("Squid")
    for way, pad in (([(-2.4, -2.6, 10.6), (-5.6, -6.2, 13.0), (-9.0, -9.0, 12.2), (-11.0, -9.4, 9.2)], (-11.6, -9.0, 7.2)), ([(0.6, -4.6, 10.4), (3.0, -9.6, 11.6), (7.6, -11.6, 9.8), (9.8, -10.4, 6.8)], (10.0, -9.4, 5.0))):
        k.tube([mouth, *way, pad], [0.4, 0.3, 0.26, 0.26, 0.3, 0.34], 9, curve=7)
        k.tube([Vector(way[-1]), Vector(pad), Vector(pad) + (Vector(pad) - Vector(way[-1])) * 0.55], [0.34, 0.72, 0.06], 10, curve=5, flat=0.5)
    for s in (-1, 1):                                    # eyes
        eye = head - axis * 1.1 + side * s * 1.42 + up * 0.1
        k.use("SquidPale")
        k.ball(eye, 0.78, 16)
        k.use("PaintYellow")
        k.ball(eye + side * s * 0.22, 0.66, 14)
        k.use("Black")
        k.ball(eye + side * s * 0.5, (0.42, 0.42, 0.42), 12)
    # bathysphere
    with k.at(sphere):
        k.use("PaintYellow")
        k.ball((0, 0, 0), 2.6, 30)
        k.use("Steel")
        k.band((0, 0, 0), 2.5, 2.8, 0.22, n=48)
        k.lathe([(0.9, 2.3), (0.9, 2.8), (0.5, 3.0), (0.2, 3.1)], n=20)
        k.torus((0, 0, 3.4), 0.4, 0.1, (0, 1, 0), 18, 6)
        for i in range(24):
            k.ball(polar(2.8, 15 * i, 0), 0.1, 6)
        for a in (-112, -68, 180):
            v = polar(1, a, 0.22).normalized()
            k.tube([v * 2.2, v * 2.95], 0.78, 18)
        k.use("GlassAmber")
        for a in (-112, -68, 180):
            v = polar(1, a, 0.22).normalized()
            k.tube([v * 2.8, v * 3.02], 0.56, 16)
        k.use("Iron")
        for s in (-1, 1):
            k.tube([(s * 1.4, -1.9, -2.2), (s * 1.4, 0, -2.5), (s * 1.4, 1.9, -2.2)], 0.2, 8, curve=4)
            k.rod((s * 1.2, 0, -2.0), (s * 1.4, 0, -2.6), 0.18, 7)
    k.use("Iron")
    k.rod(sphere + Vector((0, 0, 3.8)), (sphere.x, sphere.y, 21), 0.1, 6)
    k.rod(head + axis * 3.2 + up * 2.2, (6, 3, 21), 0.05, 5)
    k.rod(head + axis * 8 + up * 1.4, (9.8, 4, 21), 0.05, 5)
    diving_suit(k, (8.4, -12.0, floor(8.4, -12) - 0.1), 22, "Suit1")
    diving_suit(k, (-7.2, -12.6, floor(-7.2, -12.6) - 0.1), -20, "Suit2")
    with k.part("Chest", facing=-60), k.at((-12.4, -8.0, floor(-12.4, -8) - 0.1), (0, 0, -60)):
        trunk(k, (3.4, 2.4, 2.4), "WoodDark", "Gold")
    return k


# ---------------------------------------------------------------- 7. The shogun's garden

def samurai(k, at, turn, name, color):
    with k.part(name, facing=turn), k.at(at, (0, 0, turn)):
        k.use("WoodDark")
        k.box((2.4, 2.2, 0.5), (0, 0, 0.25), 0.08)
        k.use("Black")
        for s in (-1, 1):
            k.tube([(s * 0.5, 0, 2.6), (s * 0.6, -0.1, 1.5), (s * 0.6, 0, 0.6)], [0.4, 0.3, 0.26], 10, curve=3)
            k.ball((s * 0.6, -0.15, 0.62), (0.28, 0.5, 0.2), 10)
            k.tube([(s * 0.95, 0, 4.4), (s * 1.45, -0.05, 3.5), (s * 1.0, -0.8, 3.0)], [0.3, 0.26, 0.2], 10, curve=3)
        k.ball((0, 0, 5.5), (0.5, 0.52, 0.58), 14)
        k.box((0.72, 0.3, 0.46), (0, -0.42, 5.28), 0.1)
        k.use(color)
        for j in range(6):                               # laced plates
            z = 2.55 + 0.34 * j
            w = 0.98 - 0.03 * j
            k.lathe([(w, z), (w * 0.94, z + 0.3), (w * 0.8, z + 0.32)], n=18)
        for s in (-1, 1):
            for j in range(4):
                with k.at((s * (1.12 + 0.13 * j), 0, 4.55 - 0.4 * j), (0, s * 22, 0)):
                    k.box((0.14, 1.25, 0.36), (0, 0, 0), 0.04)
        for j in range(6):
            with k.at((0, 0, 0), (0, 0, 60 * j)):
                for q in range(3):
                    k.box((0.16, 0.92, 0.34), (0.92 + 0.11 * q, 0, 2.4 - 0.34 * q), 0.04, rot=(0, -16, 0))
        k.use("Gold")
        k.torus((0, 0, 2.58), 1.0, 0.07, n=24, m=5)
        k.torus((0, 0, 4.5), 0.84, 0.07, n=24, m=5)
        for s in (-1, 1):                                # crescent on the helmet
            k.tube([(0, -0.6, 6.05), (s * 0.55, -0.62, 6.3), (s * 0.85, -0.55, 7.2)], [0.14, 0.12, 0.02], 7, curve=4)
            k.ball((s * 0.17, -0.48, 5.6), 0.06, 6)
        k.use("Black")
        k.lathe([(0.98, 5.55), (0.86, 5.75), (0.68, 5.9), (0.62, 6.2), (0.35, 6.5), (0.08, 6.6)], n=20)
        for j in range(3):
            k.torus((0, 0.06, 5.5 - 0.17 * j), 0.82 + 0.1 * j, 0.08, n=20, m=5, arc=250, start=-35)
        k.rod((0.75, -0.95, 3.1), (-1.8, -0.3, 2.1), 0.09, 7)
        k.use(color)
        k.rod((1.15, -1.06, 3.25), (0.7, -0.93, 3.08), 0.12, 7)


def stone_lantern(k):
    k.use("Granite")
    k.lathe([(1.2, 0), (1.2, 0.35), (0.7, 0.6), (0.45, 0.8), (0.42, 2.4), (0.9, 2.8), (1.1, 3.05), (1.1, 3.25), (0.6, 3.25)], n=6)
    for i in range(6):
        k.rod(polar(0.72, 60 * i, 3.2), polar(0.72, 60 * i, 4.2), 0.13, 5)
    k.lathe([(1.5, 4.15), (1.55, 4.35), (0.8, 4.9), (0.3, 5.2), (0.3, 5.4), (0.4, 5.6), (0.05, 6.0)], n=6)
    k.use("GlowSoft")
    k.lathe([(0.5, 3.25), (0.5, 4.15)], n=6)


def garden():
    k = Kit("ShogunGarden")
    k.use("WoodDark")
    k.lathe([(17.2, 0), (17.2, 1.2), (16.8, 1.35), (16.3, 1.35), (16.3, 0.4)], n=72)
    pond = lambda x, y: ((x + 3.0) / 8.2) ** 2 + ((y + 5.6) / 4.4) ** 2 + 0.16 * math.sin(math.atan2(y + 5.6, x + 3) * 3)
    def land(x, y):
        q = pond(x, y)
        h = 1.5 + 1.9 * math.exp(-(((x - 8) / 5) ** 2 + ((y - 8) / 5) ** 2)) + 1.0 * math.exp(-(((x + 10) / 4) ** 2 + ((y - 7) / 5) ** 2))
        return h if q > 1.25 else (0.45 if q < 0.85 else 0.45 + (h - 0.45) * (q - 0.85) / 0.4)
    k.use("Moss")
    k.disc_terrain(16.4, land, 0.2, 30, 80)
    k.use("Water")
    k.loft([[(-3 + 8.6 * math.cos(a), -5.6 + 4.7 * math.sin(a), z) for a in (TAU * i / 40 for i in range(40))] for z in (1.0, 1.12)])
    rng = random.Random(4)
    k.use("Granite")
    for i in range(30):                                  # stones round the pond
        a = TAU * i / 30
        x, y = -3 + 8.5 * math.cos(a), -5.6 + 4.6 * math.sin(a)
        if abs(x + 3) < 2.4:
            continue
        r = rng.uniform(0.45, 0.95)
        k.rock((x, y, 1.35), (r, r * 0.8, r * 0.6), i, 2)
    k.use("MarbleWhite")                                 # raked gravel
    with k.at((8.6, -3.4, 1.52)):
        k.loft([[(4.6 * math.cos(a), 5.4 * math.sin(a), z) for a in (TAU * i / 40 for i in range(40))] for z in (0, 0.14)])
        for j in range(5):
            r = 1.1 + 0.72 * j
            k.loft([[((r + d) * math.cos(a) * 1.0, (r + d) * 1.16 * math.sin(a), z) for d, z in ((-0.14, 0.13), (0, 0.25), (0.14, 0.13))] for a in (TAU * i / 40 for i in range(40))], loop=True)
        k.use("Rock")
        k.rock((0.1, 0.2, 0.6), (0.9, 0.7, 1.4), 3, 3)
        k.rock((-0.8, -0.3, 0.3), (0.5, 0.5, 0.6), 5, 2)
    # arched bridge over the pond, front to back
    k.use("PaintRed")
    arc = [(-3, -5.6 + 6.4 * t, 1.3 + 2.3 * (1 - t * t)) for t in (j / 12 - 1 for j in range(25))]
    for s in (-1, 1):
        rail = [(x + s * 1.9, y, z + 1.7) for x, y, z in arc]
        k.tube(rail, 0.17, 8)
        k.tube([(x + s * 1.9, y, z + 0.9) for x, y, z in arc], 0.1, 6)
        k.loft([[(x + s * 1.9 + d, y, z + h) for d, h in ((-0.16, -0.35), (0.16, -0.35), (0.16, 0.25), (-0.16, 0.25))] for x, y, z in arc])
        for j in range(0, 25, 4):
            x, y, z = arc[j]
            k.box((0.36, 0.36, 2.2), (x + s * 1.9, y, z + 0.95), 0.05)
            k.use("Gold")
            k.ball((x + s * 1.9, y, z + 2.25), 0.22, 8)
            k.use("PaintRed")
    k.use("WoodOak")
    for j in range(24):
        (x, y0, z0), (_, y1, z1) = arc[j], arc[j + 1]
        tilt = math.degrees(math.atan2(z1 - z0, y1 - y0))
        k.box((3.7, 0.5, 0.2), (x, (y0 + y1) / 2, (z0 + z1) / 2 + 0.1), 0.04, rot=(tilt, 0, 0))
    # torii behind it
    k.use("PaintRed")
    with k.at((-3, 6.2, 1.4)):
        for s in (-1, 1):
            k.tube([(s * 4.3, 0, 0), (s * 3.9, 0, 11.4)], [0.62, 0.5], 16)
        k.box((9.6, 0.6, 0.9), (0, 0, 8.9), 0.06)
        k.box((0.7, 0.5, 1.8), (0, 0, 10.2), 0.05)
        beam = lambda x, h, w: [(x, -w, h + 0.016 * x * x), (x, w, h + 0.016 * x * x), (x, w * 1.15, h + 0.8 + 0.018 * x * x), (x, -w * 1.15, h + 0.8 + 0.018 * x * x)]
        k.loft([beam(-6.6 + 1.1 * i, 11.2, 0.5) for i in range(13)])
        k.use("Black")
        k.loft([beam(-7.2 + 1.2 * i, 12.0, 0.72) for i in range(13)])
        for s in (-1, 1):
            k.cyl(0.78, 0, 1.2, (s * 4.3, 0), 18)
        k.use("Gold")
        k.box((1.3, 0.16, 1.7), (0, -0.42, 10.2), 0.05)
        k.use("Rope")
        k.tube([(-4.0, -0.5, 8.0), (-2, -0.6, 7.0), (0, -0.6, 6.7), (2, -0.6, 7.0), (4.0, -0.5, 8.0)], [0.16, 0.3, 0.36, 0.3, 0.16], 10, curve=5)
        k.use("Canvas")
        for x in (-2, 0, 2):
            for j in range(3):
                k.box((0.5, 0.04, 0.5), (x + 0.18 * (j % 2), -0.62, 6.2 - 0.42 * j - (0.3 if x == 0 else 0)), 0, rot=(0, 12 if j % 2 else -12, 0))
    # cherry tree
    k.use("Bark")
    root = Vector((8.6, 7.6, 3.0))
    trunk_ = [root + Vector(v) for v in ((0, 0, -0.5), (-0.5, -0.2, 2.2), (0.5, 0.0, 4.4), (0.0, -0.6, 6.6))]
    k.tube(trunk_, [1.15, 0.8, 0.66, 0.5], 12, curve=5)
    for i in range(6):
        a = 60 * i
        k.tube([root + Vector((0, 0, 0.2)), root + polar(1.2, a, -0.1), root + polar(2.3, a + 15, -0.9)], [0.55, 0.36, 0.12], 7, curve=3)
    tips = []
    for i, (a, r, z) in enumerate(((10, 5.0, 7.4), (75, 4.6, 8.6), (140, 5.2, 7.6), (200, 6.4, 6.8), (255, 5.6, 7.6), (310, 5.4, 6.4), (0, 1.6, 10.4))):
        start = trunk_[2 if i % 2 else 3]
        end = root + polar(r, a, z)
        mid = start.lerp(end, 0.5) + Vector((0, 0, 0.9))
        k.tube([start, mid, end], [0.42, 0.28, 0.1], 8, curve=4)
        tips += [end, mid + Vector((0, 0, 0.5))]
    k.use("Blossom")
    for i, t in enumerate(tips):
        for j in range(3):
            r = rng.uniform(1.1, 1.8)
            k.rock(t + Vector((rng.uniform(-1.3, 1.3), rng.uniform(-1.3, 1.3), rng.uniform(-0.2, 0.9))), (r, r, r * 0.68), i * 3 + j, 2, 0.42)
    for i in range(34):                                  # fallen petals
        p = Vector((8, 5, 0)) + polar(rng.uniform(1, 8.5), rng.uniform(0, 360))
        if p.length < 15.5:
            k.box((0.26, 0.2, 0.05), (p.x, p.y, land(p.x, p.y) + (0.18 if pond(p.x, p.y) > 1.1 else 0.7)), 0, rot=(0, 0, i * 40))
    for x, y, turn, color in ((-7.2, -6.6, 20, "PaintOrange"), (-6.0, -4.2, 160, "Foam"), (0.6, -6.4, 220, "PaintOrange"), (1.6, -4.4, -30, "PaintRed")):   # koi
        k.use(color)
        with k.at((x, y, 1.12), (0, 0, turn)):
            k.tube([(-0.9, 0, 0), (-0.2, 0.1, 0.03), (0.6, -0.1, 0), (1.3, 0.2, 0)], [0.2, 0.3, 0.16, 0.02], 8, curve=3)
            k.extrude([(1.0, 0), (1.7, 0.45), (1.5, 0.05), (1.7, -0.35)], 0.06, "Z")
    k.use("LeafDark")
    for x, y in ((-9.4, -7.4), (-8.2, -8.6), (2.6, -8.2)):
        k.lathe([(0.75, 1.12), (0.8, 1.2), (0.01, 1.2)], (x, y, 0), 14)
    for x, y, r in ((-12.4, 5.5, 1.6), (-10.8, 8.6, 2.0), (12.8, 3.6, 1.3), (-7.8, 11.8, 1.5)):   # clipped shrubs
        k.use("Leaf" if x > -12 else "LeafDark")
        k.rock((x, y, land(x, y) + r * 0.4), (r, r, r * 0.8), int(x), 3, 0.12)
    samurai(k, (5.2, -12.6, 1.4), 14, "Samurai1", "PaintRed")
    samurai(k, (-12.6, -9.0, 1.4), -46, "Samurai2", "PaintNavy")
    with k.part("Lantern1", facing=40), k.at((13.2, -7.2, 1.4), (0, 0, 40)):
        stone_lantern(k)
    with k.at((-12.8, -1.4, 1.4)):
        stone_lantern(k)
    return k


# ---------------------------------------------------------------- 8. First flight

def airfoil(k, x0, x1, y, z, chord, steps=14, curl=0.0):
    """Wing spanning X: cloth skin with a rounded front edge. curl droops the tips."""
    section = [(0.0, 0.0), (0.06, 0.1), (0.3, 0.2), (0.6, 0.15), (1.0, 0.0), (0.6, 0.08), (0.3, 0.1), (0.08, -0.02)]
    rings = []
    for i in range(steps + 1):
        t = i / steps
        x = x0 + (x1 - x0) * t
        e = abs(2 * t - 1)
        c = chord * (1 - 0.18 * max(0, (e - 0.85) / 0.15) ** 2)
        drop = -curl * e ** 2
        rings.append([(x, y + (v - 0.5) * c, z + h * 1.1 + drop) for v, h in section])
    k.loft(rings)


def biplane():
    k = Kit("FirstFlight")
    k.use("WoodPale")
    k.lathe([(17.2, 0), (17.2, 0.9), (16.9, 1.1), (16.3, 1.1), (16.3, 0.4)], n=72)
    dune = lambda x, y: 1.2 + 0.6 * math.sin(x * 0.28 + 0.6) * math.cos(y * 0.26) + 1.4 * math.exp(-(((x + 9) / 5) ** 2 + ((y - 9) / 4) ** 2)) + 0.1 * math.sin(x * 1.2 + y * 2)
    k.use("Sand")
    k.disc_terrain(16.4, dune, 0.2, 22, 64)
    rng = random.Random(8)
    for i in range(16):                                  # marram grass
        a, r = rng.uniform(20, 170), rng.uniform(9, 15.2)
        p = polar(r, a)
        k.use("LeafLight" if i % 2 else "Leaf")
        for j in range(9):
            b = rng.uniform(0, 360)
            base = Vector((p.x, p.y, dune(p.x, p.y) - 0.1)) + polar(0.25, b)
            k.tube([base, base + polar(0.3, b, 1.1), base + polar(1.0, b, rng.uniform(1.3, 2.2))], [0.07, 0.05, 0.01], 4, curve=2)
    k.use("WoodOak")                                     # launching rail
    with k.at((2.6, -5.0, 1.35), (0, 0, -24)):
        k.box((0.5, 17, 0.35), (0, 0, 0.5), 0.04)
        for j in range(7):
            k.box((2.2, 0.4, 0.4), (0, -7.6 + 2.5 * j, 0.15), 0.04)
    k.use("Steel")
    k.rod((2.2, 0.6, 1), (0.8, 1.4, 8.4), 0.16, 8)
    k.rod((-2.4, 3.2, 1), (-0.4, 1.8, 8.4), 0.16, 8)
    with k.at((0.4, 0.6, 9.4), (9, -7, -24)):            # the aeroplane, nose towards -Y, banking
        k.use("Canvas")
        for z, curl in ((0, 0.35), (5.4, 0.35)):
            airfoil(k, -15, 15, 0, z, 4.6, 18, curl)
        k.use("WoodPale")
        for z in (0.1, 5.5):
            for y in (-2.2, 1.2):
                k.tube([(-14.6, y, z - 0.35), (-7.5, y, z - 0.02), (0, y, z + 0.05), (7.5, y, z - 0.02), (14.6, y, z - 0.35)], 0.12, 6, curve=3)
            for i in range(23):
                x = -14.3 + 1.3 * i
                k.box((0.08, 4.5, 0.1), (x, 0, z - 0.35 * (x / 15) ** 2 + 0.25), 0)
        posts = (-13.4, -9.2, -5.2, -1.7, 1.7, 5.2, 9.2, 13.4)
        for x in posts:
            for y in (-2.1, 1.1):
                d = -0.35 * (x / 15) ** 2
                k.rod((x, y, 0.05 + d), (x, y, 5.5 + d), 0.11, 6)
        k.use("Steel")                                   # bracing wires
        for a, b in zip(posts, posts[1:]):
            for y in (-2.1, 1.1):
                k.rod((a, y, 0.1), (b, y, 5.4), 0.025, 4)
                k.rod((b, y, 0.1), (a, y, 5.4), 0.025, 4)
        k.use("WoodPale")                                # front elevator and rear rudder on booms
        for s in (-1, 1):
            for z0, z1 in ((0.0, 1.4), (5.4, 2.8)):
                k.rod((s * 1.7, -2.2, z0), (s * 1.3, -8.6, z1), 0.1, 6)
                k.rod((s * 1.0, 1.2, z0 + (0.3 if z0 == 0 else 0)), (s * 0.6, 8.6, 1.7 if z0 == 0 else 3.7), 0.1, 6)
            k.tube([(s * 1.2, 4.0, -1.8), (s * 1.2, -2.0, -2.1), (s * 1.2, -7.0, -1.6), (s * 1.3, -8.8, 1.2)], 0.15, 7, curve=5)
            for y in (-2.0, 1.2):
                k.rod((s * 1.2, y, -2.0), (s * 1.7, y, 0.1), 0.1, 6)
        k.use("Canvas")
        airfoil(k, -4.4, 4.4, -8.8, 1.2, 2.0, 8)
        airfoil(k, -4.4, 4.4, -8.8, 3.0, 2.0, 8)
        for s in (-0.6, 0.6):
            k.box((0.1, 1.7, 5.4), (s, 9.0, 2.7), 0.04)
        k.use("Iron")                                    # engine, radiator, chains
        k.box((1.4, 2.4, 1.3), (1.4, -0.4, 1.0), 0.1)
        for j in range(4):
            k.cyl(0.26, 1.6, 2.1, (1.4, -1.2 + 0.6 * j), 10)
        k.use("Copper")
        k.tube([(0.6, -0.4, 2.2), (0.6, -0.4, 4.6)], 0.3, 10)
        k.use("Brass")
        k.torus((2.35, 0.2, 1.0), 0.75, 0.1, (1, 0, 0), 24, 6)
        k.use("WoodOak")
        for s in (-1, 1):
            k.rod((s * 5.2, 1.2, 2.8), (s * 5.2, 2.6, 2.8), 0.16, 8)
        # pilot lying on the lower wing
        k.use("PaintBlack")
        k.tube([(-1.2, 1.9, 0.95), (-1.2, 0.2, 1.1), (-1.2, -1.2, 1.2)], [0.35, 0.5, 0.52], 10, curve=3)
        for s in (-1, 1):
            k.tube([(-1.2 + s * 0.3, 1.7, 0.9), (-1.2 + s * 0.35, 3.0, 0.8), (-1.2 + s * 0.35, 4.2, 0.9)], [0.28, 0.22, 0.16], 8)
            k.tube([(-1.2 + s * 0.5, -1.1, 1.2), (-1.2 + s * 0.75, -1.8, 0.8), (-1.2 + s * 0.4, -2.5, 0.9)], [0.22, 0.18, 0.14], 8)
        k.use("Skin")
        k.ball((-1.2, -2.0, 1.6), (0.38, 0.45, 0.42), 12)
        k.use("WoodOak")
        k.ball((-1.2, -1.95, 1.78), (0.5, 0.52, 0.24), 12)
        k.box((0.7, 0.5, 0.08), (-1.2, -2.4, 1.72), 0.03)
        matrix = k.matrix.copy()
    turn = matrix.to_3x3()
    for i, s in enumerate((-1, 1)):
        hub = matrix @ Vector((s * 5.2, 2.7, 2.8))
        axis = turn @ Vector((0, 1, 0))
        with k.part(f"Propeller{i + 1}", spin=(hub, axis, 200 * s)):
            before, k.matrix = k.matrix, matrix
            k.use("WoodRed")
            for d in (-1, 1):
                k.loft([[(s * 5.2 + w * 0.5 * math.cos(p) * q, 2.7 + w * 0.5 * math.sin(p) * q + e * 0.07, 2.8 + d * r) for q, e in ((-1, 0), (0, 1), (1, 0), (0, -1))]
                        for r, w, p in ((0.0, 0.5, 0.8), (0.6, 0.45, 0.8), (1.6, 0.75, 0.55), (2.6, 0.8, 0.4), (3.0, 0.35, 0.35))])
            k.use("Brass")
            k.ball((s * 5.2, 2.75, 2.8), 0.28, 10)
            k.matrix = before
    # ground crew
    def aviator(at, turn_, name, coat):
        with k.part(name, facing=turn_), k.at(at, (0, 0, turn_)):
            k.use("WoodOak")
            k.lathe([(1.4, 0), (1.4, 0.3), (0.01, 0.3)], n=20)
            k.use("Leather")
            for s in (-1, 1):
                k.tube([(s * 0.4, 0, 2.6), (s * 0.46, -0.05, 1.5), (s * 0.48, 0, 0.5)], [0.4, 0.3, 0.28], 10, curve=3)
                k.ball((s * 0.48, -0.2, 0.45), (0.28, 0.55, 0.24), 10)
            k.use(coat)
            k.lathe([(1.1, 1.8), (0.85, 2.7), (0.78, 3.4), (0.95, 4.2), (0.6, 4.8), (0.35, 4.95)], n=20)
            for s in (-1, 1):
                k.tube([(s * 0.85, 0, 4.4), (s * 1.2, 0.1, 3.5), (s * 0.75, -0.75, 3.2)], [0.34, 0.3, 0.24], 10, curve=3)
            k.use("Skin")
            k.ball((0, -0.03, 5.45), (0.42, 0.46, 0.52), 14)
            for s in (-1, 1):
                k.ball((s * 0.65, -0.88, 3.18), 0.2, 8)
            k.use("Leather")
            k.ball((0, 0.06, 5.6), (0.5, 0.52, 0.46), 14)
            k.use("Canvas")
            k.torus((0, 0, 4.95), 0.42, 0.16, n=20, m=7)
            k.tube([(0.25, 0.3, 4.9), (0.5, 0.8, 4.4), (0.6, 0.9, 3.6)], [0.15, 0.18, 0.1], 8, curve=3, flat=0.5)
            k.use("Brass")
            for s in (-1, 1):
                k.torus((s * 0.19, -0.42, 5.6), 0.16, 0.05, (0, 1, 0), 14, 5)
            k.box((1.3, 0.08, 0.22), (0, -0.84, 2.75), 0.02)
    aviator((8.6, -11.4, dune(8.6, -11.4) - 0.05), 25, "Aviator1", "Leather")
    aviator((-9.2, -11.0, dune(-9.2, -11.0) - 0.05), -25, "Aviator2", "WoodDark")
    with k.part("Barrel1", facing=0), k.at((12.6, -6.4, dune(12.6, -6.4) - 0.1)):
        barrel(k)
    with k.part("Trunk1", facing=-70), k.at((-13.0, -4.6, dune(-13, -4.6) - 0.1), (0, 0, -70)):
        trunk(k)
    return k


# ---------------------------------------------------------------- 9. The age of steam

def locomotive():
    k = Kit("AgeOfSteam")
    k.use("Granite")
    k.lathe([(17.3, 0), (17.3, 0.8), (17.0, 1.0), (0.01, 1.0)], n=72)
    rng = random.Random(5)
    with k.at((0, 1.6, 0), (0, 0, -14)):
        k.use("Rock")                                    # ballast bed
        k.box((31, 8.6, 0.9), (0, 0, 1.1), 0.35, taper=0.93)
        for i in range(60):
            k.rock((rng.uniform(-15, 15), rng.choice((-1, 1)) * rng.uniform(3.7, 4.5), rng.uniform(1.0, 1.4)), rng.uniform(0.2, 0.42), i, 1)
        k.use("WoodDark")
        for i in range(16):
            k.box((1.0, 7.6, 0.4), (-14.6 + 1.95 * i, 0, 1.65), 0.05)
        k.use("Steel")
        for s in (-1, 1):
            k.box((31, 0.28, 0.5), (0, s * 2.3, 2.1), 0.04)
            k.box((31, 0.46, 0.14), (0, s * 2.3, 2.35), 0.03)
        # engine: front is -X. Rail top is z 2.42
        with k.at((0.6, 0, 2.42)):
            k.use("PaintGreen")
            k.tube([(-9.6, 0, 5.4), (3.4, 0, 5.4)], 2.05, 32)
            k.box((4.4, 4.0, 3.4), (4.6, 0, 4.9), 0.2)
            k.use("Brass")
            for x in (-7.2, -4.0, -0.8, 2.4):
                k.band((x, 0, 5.4), 2.0, 2.14, 0.14, (1, 0, 0), 32)
            k.use("PaintBlack")
            k.tube([(-12.2, 0, 5.4), (-9.6, 0, 5.4)], 2.18, 32)
            k.ball((-12.2, 0, 5.4), (0.4, 1.95, 1.95), 24)
            k.lathe([(0.95, 7.3), (0.8, 7.7), (0.75, 9.6), (1.5, 11.3), (1.65, 11.9), (1.4, 12.2), (1.1, 12.2), (1.0, 11.6)], (-10.8, 0, 0), 24)
            k.use("Brass")
            k.torus((-12.45, 0, 5.4), 1.5, 0.1, (1, 0, 0), 32, 6)
            k.torus((-10.8, 0, 11.95), 1.62, 0.12, n=28, m=6)
            k.lathe([(1.0, 7.2), (0.95, 7.6), (0.95, 8.8), (0.7, 9.5), (0.15, 9.9)], (-3.0, 0, 0), 24)
            k.lathe([(0.75, 7.2), (0.5, 7.5), (0.5, 8.0), (0.7, 8.1), (0.62, 9.0), (0.2, 9.3)], (0.6, 0, 0), 20)
            k.tube([(0.6, -0.5, 8.6), (0.6, -1.1, 8.6)], 0.12, 6)
            k.lathe([(0.3, 7.3), (0.16, 7.6), (0.16, 8.5), (0.34, 8.6), (0.3, 9.0), (0.05, 9.1)], (2.6, 0, 0), 14)   # whistle
            for s in (-1, 1):
                k.tube([(-11.6, s * 2.5, 5.9), (2.0, s * 2.45, 5.9)], 0.09, 6)
            k.use("PaintRed")                            # running board, buffer beam, cowcatcher
            k.box((15.2, 6.6, 0.35), (-4.8, 0, 3.25), 0.06)
            k.box((0.6, 6.8, 1.0), (-12.6, 0, 2.7), 0.06)
            for i in range(9):
                y = -2.9 + 0.725 * i
                k.rod((-12.8, y, 2.5), (-15.4 + abs(y) * 0.62, y * 0.72, 0.35), 0.16, 6)
            k.rod((-15.4, 0, 0.35), (-13.6, 2.1, 0.35), 0.16, 6)
            k.rod((-15.4, 0, 0.35), (-13.6, -2.1, 0.35), 0.16, 6)
            k.use("Iron")
            k.box((19, 2.6, 0.9), (-3.2, 0, 2.5), 0.08)
            for s in (-1, 1):                            # cylinders and motion
                k.tube([(-11.2, s * 2.9, 2.5), (-8.0, s * 2.9, 2.5)], 0.95, 20)
            k.use("Brass")
            for s in (-1, 1):
                k.band((-11.2, s * 2.9, 2.5), 0.5, 1.02, 0.12, (1, 0, 0), 20)
                k.band((-8.0, s * 2.9, 2.5), 0.5, 1.02, 0.12, (1, 0, 0), 20)
            k.use("Steel")
            for s in (-1, 1):
                k.rod((-8.0, s * 2.9, 2.5), (-5.2, s * 2.9, 2.5), 0.14, 8)
                k.rod((-5.4, s * 3.05, 2.5), (-1.6, s * 3.05, 1.7), 0.2, 8)
                k.box((5.8, 0.18, 0.36), (1.1, s * 3.25, 1.7), 0.05)
            def rail_wheel(x, r, spokes):
                for s in (-1, 1):
                    c = (x, s * 2.4, r)
                    k.use("Steel")
                    k.band(c, r * 0.93, r, 0.24, (0, 1, 0), 36)
                    k.band((x, s * 2.15, r), r * 0.93, r + 0.14, 0.06, (0, 1, 0), 36)
                    k.use("PaintRed")
                    k.band(c, r * 0.8, r * 0.93, 0.2, (0, 1, 0), 36)
                    k.band(c, 0.05, r * 0.24, 0.32, (0, 1, 0), 18)
                    for i in range(spokes):
                        a = TAU * i / spokes
                        v = Vector((math.cos(a), 0, math.sin(a)))
                        k.rod(Vector(c) + v * r * 0.2, Vector(c) + v * r * 0.84, 0.1, 6)
                k.use("Iron")
                k.rod((x, -2.6, r), (x, 2.6, r), 0.2, 10)
            rail_wheel(-1.6, 2.35, 14)
            rail_wheel(3.9, 2.35, 14)
            rail_wheel(-10.6, 1.15, 10)
            rail_wheel(-7.6, 1.15, 10)
            # cab
            k.use("WoodRed")
            for s in (-1, 1):
                k.box((5.2, 0.28, 3.0), (6.6, s * 3.1, 4.9), 0.05)
                for x in (4.2, 6.6, 9.0):
                    k.box((0.4, 0.28, 3.0), (x, s * 3.1, 7.8), 0.04)
                k.box((5.2, 0.28, 0.5), (6.6, s * 3.1, 9.4), 0.04)
            k.box((0.28, 6.2, 2.0), (4.1, 0, 8.6), 0.04)
            k.box((6.4, 6.4, 0.3), (6.8, 0, 3.4), 0.04)
            k.use("PaintBlack")
            k.loft([[(x, 3.9 * math.cos(a), 9.5 + 1.3 * math.sin(a)) for a in (math.pi * i / 12 for i in range(13))] + [(x, 3.6 * math.cos(a), 9.4 + 1.1 * math.sin(a)) for a in (math.pi * i / 12 for i in range(12, -1, -1))] for x in (3.3, 10.4)])
            k.use("Brass")
            k.torus((3.95, -1.2, 6.8), 0.4, 0.07, (1, 0, 0), 18, 6)
            k.torus((3.95, 1.2, 6.8), 0.4, 0.07, (1, 0, 0), 18, 6)
            for s in (-1, 1):
                k.box((2.6, 0.08, 1.0), (6.6, s * 3.27, 5.0), 0.03)
            # head lamp
            k.use("PaintBlack")
            k.box((1.3, 1.5, 1.6), (-12.2, 0, 8.5), 0.1)
            k.box((0.9, 1.0, 0.8), (-12.0, 0, 7.4), 0.05)
            k.use("Brass")
            k.torus((-12.9, 0, 8.5), 0.6, 0.12, (1, 0, 0), 20, 6)
            k.use("Glow")
            k.ball((-12.85, 0, 8.5), (0.2, 0.52, 0.52), 14)
    # platform furniture
    k.use("Iron")
    with k.at((10.4, -9.6, 1.0)):                        # lamp post with clock
        k.lathe([(0.9, 0), (0.9, 0.4), (0.4, 0.9), (0.28, 1.4), (0.22, 9.0), (0.4, 9.2), (0.4, 9.5)], n=14)
        k.torus((0, 0, 10.8), 1.35, 0.2, (0, 1, 0), 32, 8)
        k.use("PaintWhite")
        k.tube([(0, -0.16, 10.8), (0, 0.16, 10.8)], 1.3, 32)
        k.use("Black")
        for i in range(12):
            a = TAU * i / 12
            k.box((0.1, 0.05, 0.28), (1.05 * math.sin(a), -0.19, 10.8 + 1.05 * math.cos(a)), 0, rot=(0, 30 * i, 0))
        k.rod((0, -0.2, 10.8), (0.45, -0.2, 11.3), 0.05, 5)
        k.rod((0, -0.2, 10.8), (-0.2, -0.2, 11.75), 0.035, 5)
    with k.part("Luggage", facing=-12), k.at((-3.4, -12.6, 1.0), (0, 0, -12)):
        trunk(k, (4.2, 2.4, 2.4))
        with k.at((-0.3, 0.1, 2.5), (0, 0, 8)):
            k.use("ClothRed")
            k.box((2.6, 1.4, 1.2), (0, 0, 0.62), 0.2)
            k.use("Brass")
            k.torus((0, 0, 1.3), 0.4, 0.07, (0, 1, 0), 16, 5, 180, 0)
        with k.at((0.8, 0.2, 3.7)):
            k.use("PaintBlack")
            k.lathe([(0.8, 0.02), (0.82, 0.1), (0.5, 0.14), (0.52, 1.0), (0.45, 1.06)], n=20)
    with k.part("Churns", facing=10), k.at((4.6, -12.4, 1.0), (0, 0, 10)):
        for x, y in ((-1.0, 0.1), (0.9, 0.2), (0, -0.9)):
            k.use("Steel")
            k.lathe([(0.8, 0), (0.85, 0.1), (0.8, 2.1), (0.5, 2.9), (0.5, 3.3), (0.62, 3.4), (0.6, 3.6), (0.2, 3.8)], (x, y, 0), 18)
            for s in (-1, 1):
                k.torus((x + s * 0.75, y, 2.5), 0.22, 0.05, (0, 1, 0), 12, 5)
    with k.part("Porter", facing=-35), k.at((-9.8, -10.4, 1.0), (0, 0, -35)):
        k.use("PaintNavy")
        for s in (-1, 1):
            k.tube([(s * 0.38, 0, 2.7), (s * 0.42, -0.04, 1.5), (s * 0.42, 0, 0.35)], [0.38, 0.3, 0.28], 10, curve=3)
            k.tube([(s * 0.82, 0, 4.5), (s * 1.15, 0.05, 3.5), (s * 1.1, -0.2, 2.6)], [0.32, 0.26, 0.2], 10, curve=3)
        k.lathe([(0.88, 2.2), (0.8, 2.9), (0.76, 3.5), (0.9, 4.3), (0.5, 4.9)], n=20)
        k.lathe([(0.5, 5.75), (0.56, 5.9), (0.56, 6.2), (0.01, 6.25)], n=18)
        k.use("Skin")
        k.ball((0, -0.03, 5.45), (0.42, 0.46, 0.54), 14)
        k.use("Black")
        for s in (-1, 1):
            k.ball((s * 0.42, -0.2, 0.2), (0.26, 0.52, 0.2), 10)
        k.box((0.8, 0.4, 0.08), (0, -0.6, 5.82), 0.03)
        k.use("Brass")
        for j in range(4):
            k.ball((0.2, -0.78, 3.0 + 0.4 * j), 0.07, 6)
        k.torus((0, 0, 5.9), 0.57, 0.04, n=20, m=5)
    return k


# ---------------------------------------------------------------- 10. The buried army

def warrior_shape(kneel=False):
    """Clay soldier in scale armour; 1.8 units tall like the marbles."""
    pose = {"elbowL": (0.25, 0.02, 1.16), "handL": (0.2, -0.17, 1.04), "elbowR": (-0.25, 0.03, 1.15), "handR": (-0.21, -0.14, 1.0), "head": (0, -0.02, 1.64)}
    if kneel:
        down = 0.44
        pose = {n: (x, y, z - down) for n, (x, y, z) in {**{"hip": (0, 0, 0.98), "waist": (0, 0, 1.12), "chest": (0, -0.01, 1.34), "neck": (0, 0, 1.49), "shoulderL": (0.175, 0.005, 1.405), "shoulderR": (-0.175, 0.005, 1.405),
                                                            "thighL": (0.095, 0, 0.95), "thighR": (-0.095, 0, 0.95)}, **pose}.items()}
        pose.update(kneeL=(0.14, -0.36, 0.5), footL=(0.14, -0.34, 0.07), kneeR=(-0.13, -0.12, 0.1), footR=(-0.13, 0.28, 0.1))
    s = Kit("shape")
    s.use("TerracottaGrey")
    body(s, pose, hair="none")
    z = pose.get("waist", (0, 0, 1.12))[2]
    s.lathe([(0.235, z - 0.3), (0.2, z), (0.205, z + 0.2), (0.17, z + 0.32), (0.06, z + 0.36)], n=24)   # cuirass and skirt
    if not kneel:
        s.lathe([(0.29, 0.6), (0.25, 0.8), (0.21, 1.0)], n=24)
    for i in range(14):                                  # scales
        for j in range(5):
            a = 360 * (i + 0.5 * (j % 2)) / 14
            with s.at((0, 0, z - 0.22 + 0.11 * j), (0, 0, a)):
                s.box((0.022, 0.072, 0.095), (0.232 - 0.006 * j, 0, 0), 0.006)
    for q in (-1, 1):
        s.ball((q * 0.2, 0, z + 0.27), (0.08, 0.085, 0.1), 10)
        s.box((0.1, 0.24, 0.07), (q * 0.12, -0.04, 0.035), 0.01)
    h = pose["head"]
    s.ball((h[0], h[1] + 0.02, h[2] + 0.06), (0.09, 0.1, 0.08), 12)
    s.ball((h[0] - 0.045, h[1] + 0.03, h[2] + 0.16), 0.05, 8)
    s.tube([(h[0], h[1] - 0.08, h[2] - 0.03), (h[0] + 0.045, h[1] - 0.085, h[2] - 0.045)], [0.014, 0.004], 5)
    s.tube([(h[0], h[1] - 0.08, h[2] - 0.03), (h[0] - 0.045, h[1] - 0.085, h[2] - 0.045)], [0.014, 0.004], 5)
    s.box((0.5, 0.42, 0.05), (0, 0, 0.02), 0.01)
    k = Kit("w")
    k.use("TerracottaGrey")
    k.sculpt(s, 0.0125, 2600, 1)
    return k


def horse_shape():
    s = Kit("shape")
    s.use("TerracottaGrey")
    s.tube([(0, 0.95, 1.36), (0, 0.5, 1.4), (0, -0.1, 1.34), (0, -0.55, 1.4)], [0.2, 0.31, 0.29, 0.25], 16, curve=3)
    s.tube([(0, -0.5, 1.45), (0, -0.78, 1.85), (0, -0.95, 2.2)], [0.24, 0.18, 0.13], 14, curve=3)
    s.tube([(0, -0.9, 2.26), (0, -1.15, 2.16), (0, -1.42, 1.96)], [0.14, 0.12, 0.085], 12, curve=2)
    for i in range(9):
        t = i / 8
        s.box((0.05, 0.16, 0.18), (0, -0.42 - 0.42 * t, 1.72 + 0.66 * t), 0.02, rot=(-35, 0, 0))
    for q in (-1, 1):
        s.tube([(q * 0.06, -0.9, 2.36), (q * 0.07, -0.92, 2.52)], [0.04, 0.008], 6)
        s.tube([(q * 0.15, -0.5, 1.3), (q * 0.15, -0.54, 0.72), (q * 0.15, -0.5, 0.1)], [0.14, 0.085, 0.07], 10, curve=3)
        s.tube([(q * 0.16, 0.8, 1.3), (q * 0.17, 0.72, 0.85), (q * 0.17, 0.95, 0.55), (q * 0.17, 0.88, 0.1)], [0.2, 0.12, 0.075, 0.07], 10, curve=3)
        for y in (-0.5, 0.88):
            s.cyl(0.09, 0.0, 0.14, (q * (0.15 if y < 0 else 0.17), y), 12)
    s.tube([(0, 1.12, 1.5), (0, 1.35, 1.35), (0, 1.34, 0.85)], [0.07, 0.08, 0.04], 8, curve=3)
    k = Kit("h")
    k.use("TerracottaGrey")
    k.sculpt(s, 0.022, 3600, 2)
    return k


def army():
    k = Kit("TerracottaArmy")
    k.sharp = 60
    k.use("Earth")
    k.lathe([(17.2, 0), (17.2, 1.2), (16.9, 1.5), (0.01, 1.5)], n=10, start=18)
    k.use("EarthDark")
    rng = random.Random(2)
    k.grid_terrain((24, 23), (24, 23), lambda x, y: 1.62 + 0.08 * math.sin(x * 2) * math.cos(y * 2.3), 1.4, (0, 0.4, 0))
    k.use("Earth")                                       # earth walls between the corridors, highest at the back
    for x in (-12.2, -4.2, 4.2, 12.2):
        outer = abs(x) > 10
        k.loft([[(x - w, y, 1.4), (x + w, y, 1.4), (x + w * 0.8, y, h), (x - w * 0.8, y, h)]
                for y, w, h in ((-8.5 if outer else -9.5, 0.85, 1.9), (-6.0, 0.95, 3.2 + rng.random() * 0.5), (-2.0, 1.0, 4.2 + rng.random() * 0.4), (3.0, 1.0, 5.0), (8.0 if outer else 11.5, 1.0, 5.6))])
    k.loft([[(x, 11.0, 1.4), (x, 13.6, 1.4), (x, 13.2, h), (x, 11.4, h)] for x, h in ((-9, 6.4), (-4, 7.4), (1, 6.9), (5, 7.6), (9, 6.2))])
    k.use("WoodDark")                                    # burnt roof beams
    for i, (x, y, r, h) in enumerate(((-8.2, 8.4, 8, 6.3), (8.2, 6.8, -6, 6.1), (0, 9.4, 4, 6.4))):
        for j in range(3):
            k.tube([(x - 4.6, y - 1.1 * j, h - 0.25 * j), (x + 4.6, y - 1.1 * j + r * 0.06, h - 0.5 * j + 0.2)], [0.42, 0.36], 8)
    k.use("SandstoneDark")
    for i in range(22):
        k.rock((rng.uniform(-10, 10), rng.uniform(-10.5, 10), 1.65), rng.uniform(0.2, 0.55), i, 1)
    soldier, kneeler, horse = warrior_shape(), warrior_shape(True), horse_shape()
    size = 3.4
    ranks = [((x + d, y, 1.65), rng.uniform(-5, 5), size * rng.uniform(0.97, 1.04)) for x in (-8.2, 8.2) for y in (-2.2, 2.2, 6.4) for d in (-1.7, 1.7)]
    stamp(k, soldier, ranks)
    stamp(k, horse, [((-1.9, -1.2, 1.65), 0, 3.1), ((1.9, -1.2, 1.65), 0, 3.1)])
    k.use("Bronze")                                      # the chariot
    with k.at((0, 5.6, 1.65)):
        k.box((4.4, 3.4, 0.3), (0, 0, 2.2), 0.05)
        for s in (-1, 1):
            k.box((0.16, 3.4, 1.5), (s * 2.1, 0, 3.0), 0.04)
            wheel(k, (s * 2.7, 0.3, 1.9), 1.9, 0.14, "Bronze", "Bronze", 18)
            k.use("Bronze")
        k.box((4.4, 0.16, 1.9), (0, -1.65, 3.2), 0.04)
        k.rod((-2.9, 0.3, 1.9), (2.9, 0.3, 1.9), 0.18, 8)
        k.tube([(0, -1, 2.1), (0, -5, 2.5), (0, -8.4, 4.8)], 0.16, 8, curve=4)
        k.rod((-3.0, -8.2, 5.0), (3.0, -8.2, 5.0), 0.14, 8)
        k.rod((0, 0.6, 2.2), (0, 0.6, 8.6), 0.14, 8)
        k.lathe([(3.1, 8.0), (3.15, 8.1), (1.6, 8.7), (0.2, 9.1)], (0, 0.6, 0), 28)
    stamp(k, soldier, [((0, 5.4, 4.0), 0, size * 0.92)])
    for i, (x, y, turn, shape, name) in enumerate(((-8.2, -7.0, 0, kneeler, "Archer1"), (8.2, -7.0, 0, kneeler, "Archer2"), (-3.2, -11.6, -12, soldier, "Warrior1"), (3.6, -11.8, 14, soldier, "Warrior2"))):
        with k.part(name, facing=turn):
            stamp(k, shape, [((x, y, 1.6), turn, size * 1.04)])
    k.use("WoodPale")                                    # the dig: ladder, string grid, tools
    with k.at((14.0, -3.0, 1.5), (0, -14, 0)):
        for s in (-1, 1):
            k.rod((0, s * 0.8, 0), (0, s * 0.8, 8.0), 0.13, 6)
        for j in range(8):
            k.rod((0, -0.8, 0.7 + 0.95 * j), (0, 0.8, 0.7 + 0.95 * j), 0.09, 6)
    for x in (-13.6, -13.2):
        k.rod((x, -7.6 + (x + 13.6) * 4, 1.4), (x, -7.6 + (x + 13.6) * 4, 3.2), 0.08, 5)
    k.use("Steel")
    with k.at((-12.0, -8.6, 1.5), (0, 0, 35)):
        k.lathe([(0.55, 0), (0.75, 1.2), (0.7, 1.2), (0.5, 0.08)], n=16)
    return k


FILES = {"GiantSquid": [squid], "ShogunGarden": [garden], "FirstFlight": [biplane], "AgeOfSteam": [locomotive], "TerracottaArmy": [army]}
