"""Marble figures. Each is built from overlapping solids and melted into one skin. Drawn 1.8 units tall, then scaled."""
import math

from mathutils import Vector

from kit import TAU, Kit

SCALE = 3.5              # a 1.8-unit person becomes 6.3 studs, a little larger than a player

STAND = {
    "hip": (0, 0, 0.98), "waist": (0, 0.0, 1.12), "chest": (0, -0.01, 1.34), "neck": (0, 0.0, 1.49), "head": (0, -0.02, 1.645),
    "shoulderL": (0.175, 0.005, 1.405), "elbowL": (0.24, 0.03, 1.14), "handL": (0.25, -0.06, 0.9),
    "shoulderR": (-0.175, 0.005, 1.405), "elbowR": (-0.24, 0.03, 1.14), "handR": (-0.25, -0.06, 0.9),
    "thighL": (0.095, 0, 0.95), "kneeL": (0.11, -0.02, 0.52), "footL": (0.12, 0.03, 0.07),
    "thighR": (-0.095, 0, 0.95), "kneeR": (-0.11, -0.02, 0.52), "footR": (-0.12, 0.03, 0.07),
}


def limb(k, points, radii):
    k.tube(points, radii, 10, curve=4)


def body(k, pose, skip=(), hair="curls", look=0.0, female=False):
    """A person in the pose's joints, facing -Y."""
    p = {name: Vector(v) for name, v in {**STAND, **pose}.items()}
    chest, waist, hip, neck = p["chest"], p["waist"], p["hip"], p["neck"]
    w = 0.9 if female else 1.0
    rings = []
    for at, rx, ry in ((hip - Vector((0, 0, 0.09)), 0.12, 0.1), (hip, 0.168 if female else 0.155, 0.115),
                       (waist, 0.118 * w, 0.09), (chest - Vector((0, 0, 0.06)), 0.155 * w, 0.112),
                       (chest + Vector((0, 0, 0.04)), 0.172 * w, 0.112), (neck - Vector((0, 0, 0.04)), 0.12 * w, 0.08), (neck, 0.055, 0.055)):
        rings.append([at + Vector((rx * math.cos(a), ry * math.sin(a), 0)) for a in (TAU * i / 20 for i in range(20))])
    k.loft(rings)
    for s in (-1, 1) if "torso" not in skip else ():     # chest and seat
        if female:
            k.ball(chest + Vector((s * 0.06, -0.07, 0.0)), (0.06, 0.045, 0.055), 12)
        else:
            k.ball(chest + Vector((s * 0.072, -0.065, 0.03)), (0.08, 0.05, 0.058), 12)
        k.ball(hip + Vector((s * 0.065, 0.06, -0.06)), (0.085, 0.08, 0.09), 12)
    if not female and "torso" not in skip:
        for z in (-0.1, -0.16, -0.22):
            for s in (-1, 1):
                k.ball(chest + Vector((s * 0.032, -0.085, z)), (0.034, 0.025, 0.032), 8)
    for side, s in (("L", 1), ("R", -1)):
        if f"arm{side}" not in skip:
            a, b, c = p[f"shoulder{side}"], p[f"elbow{side}"], p[f"hand{side}"]
            m = 0.85 if female else 1.0
            k.ball(a + Vector((0, 0, 0.004)), (0.066 * m, 0.07 * m, 0.072 * m), 12)
            k.tube([neck + Vector((s * 0.02, 0.015, 0.02)), neck.lerp(a, 0.55) + Vector((0, 0.01, 0.005)), a], [0.048 * m, 0.052 * m, 0.05 * m], 10, curve=3)
            mid, fore = a.lerp(b, 0.45), b.lerp(c, 0.3)
            limb(k, [a, mid, b], [0.062 * m, 0.064 * m, 0.043 * m])
            limb(k, [b, fore, c], [0.045 * m, 0.051 * m, 0.028])
            way = (c - b).normalized()
            k.ball(c + way * 0.045, (0.034, 0.026, 0.045), 8)
            for f in range(4):
                base = c + way * 0.07 + Vector((s * (f - 1.5) * 0.014, 0, 0))
                k.tube([base, base + way * 0.05 + Vector((0, -0.012, 0))], [0.0105, 0.008], 6)
            k.tube([c + way * 0.03, c + way * 0.06 + Vector((-s * 0.035, -0.02, 0))], [0.012, 0.009], 6)
        if f"leg{side}" not in skip:
            a, b, c = p[f"thigh{side}"], p[f"knee{side}"], p[f"foot{side}"]
            limb(k, [a, a.lerp(b, 0.35), b], [0.098, 0.092, 0.056])
            limb(k, [b, b.lerp(c, 0.3) + Vector((0, 0.018, 0)), c], [0.054, 0.06, 0.034])
            k.ball(b + Vector((0, -0.03, 0)), 0.043, 8)
            k.ball(c + Vector((s * 0.01, -0.06, -0.035)), (0.042, 0.115, 0.036), 10)
    head = p["head"]
    k.tube([neck - Vector((0, 0, 0.06)), head - Vector((0, -0.015, 0.06))], [0.062 * w, 0.054 * w], 12)
    with k.at(head, (0, 0, look)):
        k.ball((0, 0.005, 0.025), (0.079, 0.098, 0.1), 16)
        k.ball((0, -0.025, -0.05), (0.058, 0.07, 0.07), 12)          # jaw
        k.box((0.1, 0.03, 0.018), (0, -0.086, 0.034), 0.006)          # brow
        k.tube([(0, -0.09, 0.03), (0, -0.118, -0.014), (0, -0.094, -0.022)], [0.009, 0.014, 0.012], 6)
        k.box((0.042, 0.02, 0.011), (0, -0.091, -0.048), 0.004)
        k.ball((0, -0.083, -0.088), (0.022, 0.018, 0.018), 8)
        for s in (-1, 1):
            k.ball((s * 0.03, -0.078, 0.014), (0.015, 0.012, 0.009), 8)
            k.ball((s * 0.08, 0.005, -0.005), (0.012, 0.022, 0.03), 8)
        if hair == "curls":
            for i in range(34):
                a, b = i * 2.399, math.acos(1 - 1.02 * (i + 0.5) / 34)
                v = Vector((math.sin(b) * math.cos(a) * 0.083, math.sin(b) * math.sin(a) * 0.1 + 0.018, math.cos(b) * 0.1 + 0.035))
                if v.y > -0.062 or v.z > 0.1:
                    k.ball(v, 0.024, 6)
        elif hair == "bun":
            k.ball((0, 0.02, 0.045), (0.088, 0.1, 0.095), 14)
            k.ball((0, 0.12, 0.05), (0.052, 0.05, 0.05), 10)
            for s in (-1, 1):
                k.tube([(0, -0.07, 0.11), (s * 0.07, -0.04, 0.06), (s * 0.085, 0.02, 0.0), (s * 0.05, 0.1, 0.02)], [0.02, 0.026, 0.026, 0.02], 6, curve=3)
        elif hair == "beard":
            k.ball((0, 0.02, 0.05), (0.086, 0.098, 0.088), 12)
            for i in range(9):
                a = -0.9 + 1.8 * i / 8
                k.tube([(0.07 * math.sin(a), -0.06 * math.cos(a) - 0.015, -0.06), (0.05 * math.sin(a), -0.075 * math.cos(a) - 0.02, -0.15)], [0.02, 0.008], 6)


def robe(k, top, bottom, r_top, r_bottom, folds=13, lean=(0, 0), squash=0.82, twist=1.2):
    """A hanging skirt of cloth with deepening folds."""
    rings = []
    for i in range(15):
        t = i / 14
        r = r_top + (r_bottom - r_top) * t ** 0.75
        depth = 0.16 * min(1, t * 2.2)
        rings.append([(lean[0] * t + r * (1 + depth * (math.sin(folds * a + twist * t) + 0.4 * math.sin(folds * 2.1 * a))) * math.cos(a),
                       lean[1] * t + r * squash * (1 + depth * (math.sin(folds * a + twist * t) + 0.4 * math.sin(folds * 2.1 * a))) * math.sin(a),
                       top + (bottom - top) * t) for a in (TAU * j / 96 for j in range(96))])
    k.loft(rings)


def sash(k, points, r=0.034, strands=3):
    for j in range(strands):
        k.tube([Vector(p) + Vector((0, -0.006 * j, (j - strands / 2) * r * 1.25)) for p in points], r * 0.8, 8, curve=5)


def base(k, r=0.34):
    k.box((r * 2, r * 1.7, 0.09), (0, 0, -0.0), 0.012)


def sculpture(name, fill, scale=SCALE, tris=8500, voxel=0.0095, facing=0):
    def build():
        shape = Kit("shape")
        fill(shape)
        k = Kit(name)
        k.sharp = 75
        k.use("Statue")
        with k.part("Main", facing=facing), k.at((0, 0, 0.045 * scale), scale=scale):
            k.sculpt(shape, voxel, tris, 1)
        return k
    return build


def venus(k):
    base(k)
    body(k, {"hip": (0.035, 0, 0.98), "chest": (-0.015, 0, 1.34), "head": (-0.03, -0.03, 1.645), "elbowL": (0.31, -0.06, 1.2), "handL": (0.14, -0.17, 1.12),
             "elbowR": (-0.28, 0.02, 1.16), "handR": (-0.1, -0.16, 0.98), "kneeR": (-0.08, -0.08, 0.52)}, hair="bun", look=-18, female=True, skip=("legL", "legR"))
    robe(k, 1.41, 0.95, 0.165, 0.15, 17, squash=0.74)
    robe(k, 1.0, 0.04, 0.16, 0.27)
    for s in (-1, 1):
        k.tube([(s * 0.1, -0.08, 1.38), (s * 0.12, 0, 1.46), (s * 0.1, 0.07, 1.38)], 0.03, 6, curve=3)
    sash(k, [(0.2, 0.02, 1.0), (0.1, -0.13, 0.97), (-0.06, -0.15, 1.0), (-0.18, -0.02, 1.04)])


def athlete(k):
    base(k)
    body(k, {"hip": (0.04, 0, 0.97), "waist": (0.025, 0, 1.11), "elbowL": (0.36, 0.02, 1.22), "handL": (0.38, -0.17, 1.42), "kneeR": (-0.16, -0.1, 0.52),
             "footR": (-0.2, 0.08, 0.08), "elbowR": (-0.27, 0.02, 1.15), "head": (0.01, -0.02, 1.645)}, look=28)
    k.tube([(0.22, 0.16, 0.04), (0.2, 0.13, 0.4), (0.18, 0.1, 0.72)], [0.09, 0.075, 0.06], 8)
    sash(k, [(0.2, 0.06, 1.46), (0.28, -0.04, 1.46), (0.36, 0.0, 1.22), (0.4, 0.05, 1.0)], 0.03)
    robe(k, 0.96, 0.7, 0.14, 0.15, 9)


def orator(k):
    """Arm raised, in a toga."""
    base(k)
    body(k, {"elbowR": (-0.36, -0.12, 1.6), "handR": (-0.32, -0.26, 1.84), "elbowL": (0.27, -0.04, 1.18), "handL": (0.16, -0.2, 1.2), "head": (-0.01, -0.03, 1.645)},
         hair="beard", look=-15, skip=("legL", "legR"))
    robe(k, 1.12, 0.12, 0.14, 0.24, 15)
    for s in (-1, 1):
        k.ball((s * 0.1, -0.13, 0.075), (0.045, 0.12, 0.04), 8)
    sash(k, [(0.19, 0.06, 1.48), (0.1, -0.12, 1.36), (-0.06, -0.15, 1.16), (-0.18, -0.06, 1.02), (-0.1, 0.12, 1.06)], 0.045, 4)
    sash(k, [(0.2, -0.05, 1.44), (0.27, -0.12, 1.1), (0.24, -0.14, 0.7), (0.24, -0.12, 0.35)], 0.045, 3)


def thinker(k):
    """Seated, chin on hand."""
    k.rock((0, 0.12, 0.28), (0.3, 0.28, 0.32), 3, 3, 0.2)
    base(k, 0.36)
    body(k, {"hip": (0, 0.08, 0.66), "waist": (0, 0.06, 0.8), "chest": (0, -0.05, 1.0), "neck": (0, -0.12, 1.14), "head": (0.0, -0.21, 1.25),
             "shoulderL": (0.19, -0.08, 1.08), "elbowL": (0.2, -0.36, 0.78), "handL": (0.05, -0.36, 0.7),
             "shoulderR": (-0.19, -0.08, 1.08), "elbowR": (0.02, -0.42, 0.76), "handR": (0.0, -0.32, 1.06),
             "thighL": (0.1, 0.02, 0.64), "kneeL": (0.15, -0.4, 0.62), "footL": (0.16, -0.22, 0.12),
             "thighR": (-0.1, 0.02, 0.64), "kneeR": (-0.14, -0.4, 0.66), "footR": (-0.14, -0.34, 0.12)}, hair="curls")
    sash(k, [(0.2, -0.05, 0.72), (0.12, -0.3, 0.74), (-0.02, -0.16, 0.76), (-0.14, -0.3, 0.76), (-0.2, 0.0, 0.72)], 0.05, 3)
    sash(k, [(0.02, -0.2, 0.74), (0.04, -0.3, 0.5), (0.0, -0.28, 0.3)], 0.06, 2)


def victory(k):
    """Headless winged figure striding into the wind."""
    k.loft([[(x * w, y, z) for x, y in ((-0.26, 0.3), (0.26, 0.3), (0.3, -0.1), (0, -0.46), (-0.3, -0.1))] for z, w in ((-0.05, 0.8), (0.16, 1.0), (0.22, 0.96))])
    lift = Vector((0, 0, 0.18))
    pose = {name: Vector(v) + lift for name, v in STAND.items()}
    pose["chest"] += Vector((0, -0.05, 0))
    body(k, pose, skip=("armL", "armR", "legL", "legR"), female=True, hair=None)
    robe(k, 1.6, 1.12, 0.165, 0.15, 17, squash=0.8)
    robe(k, 1.2, 0.26, 0.15, 0.27, 15, (0, 0.1), 0.95, 2.6)
    for s in (-1, 1):
        k.tube([(s * 0.06, -0.1, 1.0), (s * 0.1, -0.2, 0.6), (s * 0.1, -0.08, 0.28)], [0.09, 0.07, 0.05], 8, curve=4)
        for i in range(11):                              # feathers
            t = i / 10
            root = Vector((s * (0.1 + 0.1 * t), 0.08 + 0.12 * t, 1.5 + 0.12 * math.sin(t * 3)))
            tip = Vector((s * (0.34 + 0.34 * t), 0.36 + 0.62 * t, 1.3 + 0.95 * t - 0.25 * t * t))
            mid = root.lerp(tip, 0.5) + Vector((s * 0.06, 0, 0.1))
            k.tube([root, mid, tip], [0.05, 0.062, 0.014], 8, curve=4, flat=0.42)
        k.tube([(s * 0.1, 0.06, 1.5), (s * 0.24, 0.22, 1.74), (s * 0.46, 0.5, 2.02), (s * 0.66, 0.92, 2.2)], [0.07, 0.075, 0.06, 0.02], 8, curve=4)
    sash(k, [(0.15, -0.1, 1.28), (0.0, -0.14, 1.26), (-0.15, -0.1, 1.3)], 0.025, 2)


def muse(k):
    """Standing with a lyre."""
    base(k)
    body(k, {"elbowL": (0.3, -0.05, 1.2), "handL": (0.22, -0.24, 1.3), "elbowR": (-0.28, -0.06, 1.18), "handR": (-0.02, -0.24, 1.18)}, hair="bun", look=14, female=True,
         skip=("legL", "legR"))
    robe(k, 1.3, 0.04, 0.125, 0.27, 17)
    k.ball((0.14, -0.27, 1.1), (0.1, 0.04, 0.08), 10)
    for s in (-1, 1):
        k.tube([(0.14 + s * 0.08, -0.27, 1.12), (0.14 + s * 0.15, -0.28, 1.28), (0.14 + s * 0.09, -0.29, 1.44), (0.14 + s * 0.14, -0.29, 1.54)], [0.022, 0.018, 0.016, 0.022], 6, curve=4)
    k.tube([(0.0, -0.29, 1.46), (0.28, -0.29, 1.46)], [0.015, 0.015], 6)
    for i in range(4):
        k.tube([(0.1 + i * 0.027, -0.28, 1.12), (0.1 + i * 0.027, -0.29, 1.46)], [0.007, 0.007], 4)


def warrior(k):
    """Helmet, spear and round shield."""
    base(k)
    body(k, {"elbowR": (-0.34, 0.02, 1.22), "handR": (-0.34, -0.16, 1.4), "elbowL": (0.3, -0.02, 1.18), "handL": (0.24, -0.2, 1.06), "kneeL": (0.14, -0.08, 0.52),
             "footL": (0.15, -0.08, 0.07)}, hair=None)
    k.tube([(-0.35, -0.2, 0.04), (-0.35, -0.19, 2.1)], [0.017, 0.017], 8)
    k.tube([(-0.35, -0.19, 2.08), (-0.35, -0.19, 2.16), (-0.35, -0.19, 2.32)], [0.016, 0.04, 0.004], 6)
    k.lathe([(0.102, 1.6), (0.108, 1.68), (0.1, 1.75), (0.05, 1.8), (0.005, 1.81)], (0, 0, 0), 16)
    for i in range(12):
        a = math.pi * (0.12 + 0.8 * i / 11)
        k.ball((0, -0.02 - 0.15 * math.cos(a), 1.69 + 0.16 * math.sin(a)), (0.02, 0.035, 0.05), 6)
    with k.at((0.28, -0.27, 0.98), (80, 0, 14)):
        k.lathe([(0.3, 0), (0.31, 0.02), (0.22, 0.07), (0.06, 0.1), (0.005, 0.11)], n=28)
    robe(k, 1.02, 0.6, 0.165, 0.21, 12)
    k.lathe([(0.165, 1.0), (0.172, 1.06)], n=18)


def bust_clean():
    """Head and shoulders on a turned socle."""
    shape = Kit("shape")
    pose = {name: Vector(v) - Vector((0, 0, 1.22)) for name, v in STAND.items()}
    rings = []
    for z, rx, ry in ((0.0, 0.05, 0.05), (0.04, 0.12, 0.085), (0.12, 0.185, 0.11), (0.2, 0.19, 0.1), (0.25, 0.12, 0.075), (0.3, 0.06, 0.056)):
        rings.append([(rx * math.cos(a), ry * math.sin(a), z) for a in (TAU * i / 24 for i in range(24))])
    shape.loft(rings)
    body(shape, {**pose, "hip": (0, 0, 0.2), "waist": (0, 0, 0.21), "chest": (0, 0, 0.2)}, skip=("armL", "armR", "legL", "legR", "torso"), hair="beard", look=12)
    sash(shape, [(0.17, -0.02, 0.2), (0.05, -0.11, 0.13), (-0.1, -0.1, 0.1), (-0.18, 0.0, 0.16)], 0.026, 3)
    shape.lathe([(0.09, -0.16), (0.1, -0.13), (0.05, -0.09), (0.045, -0.03), (0.07, 0.03)], n=20)
    k = Kit("Statue_Bust")
    k.sharp = 75
    k.use("Statue")
    with k.part("Main", facing=0), k.at((0, 0, 0.16 * 4.4), scale=4.4):
        k.sculpt(shape, 0.0095, 7000, 1)
    return k


FILES = {"Statues": [sculpture("Statue_Venus", venus), sculpture("Statue_Athlete", athlete), sculpture("Statue_Orator", orator),
                     sculpture("Statue_Thinker", thinker, 4.2), sculpture("Statue_Victory", victory, 4.4, 9500), sculpture("Statue_Muse", muse),
                     sculpture("Statue_Warrior", warrior, tris=9500), bust_clean]}
