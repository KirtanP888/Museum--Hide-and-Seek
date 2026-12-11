"""Four 10 x 10 m exhibit rooms. Each opens south and north with the hallway arch."""
import math
import random

from mathutils import Matrix, Vector

from hallways import (arch_cutter, box_cutter, cell_block, close, cornice, edge_frames, skylight, turned,
                      wainscot)
from museum_lib import (FLOOR, HALF, HALL_HALF, SPRING, Builder, carve, finish, fuse, module_root)

WALL = HALF - 0.4        # inner face of the room walls
CEILING = 7.4
CASING = 0.25            # wood frame around each doorway


def room(name, location):
    """Empty gallery shell. Returns its root; exhibits are added by the caller."""
    root = module_root(name, location)
    wood, plaster, glass = Builder(), Builder(), Builder()
    light = 3.0
    cutters = [box_cutter((-WALL, -WALL, FLOOR - 1), (WALL, WALL, CEILING)),
               box_cutter((-light / 2, -light / 2, CEILING - 0.5), (light / 2, light / 2, CEILING + 2)),
               arch_cutter(HALL_HALF, SPRING, -HALF - 1, HALF + 1, Matrix())]
    plaster.mesh(carve(cell_block(), cutters))
    edge_frames(plaster, "SN")
    for side in "SN":
        wood.matrix = turned(side)
        wood.arch(HALL_HALF, SPRING, CASING, -WALL, -WALL + 0.12)
    wood.matrix = Matrix()

    door = HALL_HALF + CASING
    for s in (-1, 1):
        cornice(plaster, (s * WALL, -WALL), (s * WALL, WALL), (-s, 0), CEILING)
        cornice(plaster, (-WALL, s * WALL), (WALL, s * WALL), (0, -s), CEILING)
        wainscot(wood, (s * WALL, -WALL), (s * WALL, WALL), (-s, 0))
        for t in (-1, 1):
            wainscot(wood, (t * door, s * WALL), (t * WALL, s * WALL), (0, -s))
    skylight(wood, glass, (0, 0), (light, light))
    close(root, wood, plaster, glass)
    return root


def placard(root, location, turn=0.0):
    sign = Builder()
    sign.box((0.5, 0.3, 0.04), (0, 0, 0))
    sign.box((0.06, 0.06, 0.95), (0, 0, 0.475))
    sign.box((0.6, 0.04, 0.4), (0, -0.04, 1.0), rot=(-0.9, 0, 0))
    finish(root, "Placard", sign, "DarkWood", location, turn)


def plinth(root, size, height):
    """Low eight-sided wooden platform."""
    (x, y), cut = (s / 2 for s in size), 0.7
    outline = [(-x + cut, -y), (x - cut, -y), (x, -y + cut), (x, y - cut),
               (x - cut, y), (-x + cut, y), (-x, y - cut), (-x, -y + cut)]
    base = Builder()
    for grow, z0, z1 in ((1.0, 0, 0.1), (0.97, 0.1, height - 0.08), (1.0, height - 0.08, height)):
        base.loft([[(px * grow, py * grow, z) for px, py in outline] for z in (z0, z1)])
    finish(root, "Plinth", base, "DarkWood", (0, 0, FLOOR))


# ---------------------------------------------------------------- figures

# Joint positions in metres for a 1.8 m figure facing -Y; L is the figure's +X side.
STAND = {
    "hip": (0, 0, 0.95), "chest": (0, 0, 1.33), "neck": (0, 0, 1.5), "head": (0, -0.02, 1.67),
    "shoulderL": (0.2, 0, 1.43), "elbowL": (0.27, 0.02, 1.14), "handL": (0.28, -0.06, 0.86),
    "shoulderR": (-0.2, 0, 1.43), "elbowR": (-0.27, 0.02, 1.14), "handR": (-0.28, -0.06, 0.86),
    "thighL": (0.1, 0, 0.92), "kneeL": (0.11, -0.02, 0.5), "footL": (0.12, 0.02, 0.07),
    "thighR": (-0.1, 0, 0.92), "kneeR": (-0.11, -0.02, 0.5), "footR": (-0.12, 0.02, 0.07),
}


def figure(b, pose, skin=None, top=None, legs=None, legs_shown=True, skip=()):
    """Mannequin from a STAND-like pose. skip names limbs to leave out, e.g. "armL"."""
    j = {k: Vector(v) for k, v in {**STAND, **pose}.items()}
    up = (j["neck"] - j["hip"]).normalized()
    b.tube([j["hip"] - up * 0.1, j["hip"], j["hip"].lerp(j["chest"], 0.5), j["chest"],
            j["neck"] - up * 0.06, j["neck"]], [0.13, 0.165, 0.135, 0.18, 0.15, 0.06], top, 10, 0.68)
    b.tube([j["neck"] - up * 0.05, j["head"]], [0.06, 0.055], skin)
    b.ball(j["head"] + up * 0.02, (0.085, 0.105, 0.125), skin)
    for side in "LR":
        if f"arm{side}" not in skip:
            shoulder, elbow, hand = (j[k + side] for k in ("shoulder", "elbow", "hand"))
            b.ball(shoulder, (0.075, 0.075, 0.075), top, 1)
            b.tube([shoulder, elbow], [0.062, 0.048], top)
            b.tube([elbow, hand], [0.048, 0.034], skin)
            b.ball(hand, (0.042, 0.05, 0.055), skin, 1)
        if legs_shown:
            thigh, knee, foot = (j[k + side] for k in ("thigh", "knee", "foot"))
            b.tube([thigh, knee, foot], [0.1, 0.07, 0.045], legs)
            b.box((0.1, 0.25, 0.08), foot + Vector((0, -0.06, -0.03)), legs, taper=0.8)


# ---------------------------------------------------------------- paleontology

def mammoth(root, location):
    rng = random.Random(4)
    body = Builder()
    for center, radii in (((0, 0, 1.95), (1.35, 0.72, 0.82)), ((-0.75, 0, 2.35), (0.8, 0.66, 0.78)),
                          ((0.85, 0, 1.85), (0.75, 0.68, 0.8)), ((-1.7, 0, 2.6), (0.55, 0.48, 0.66)),
                          ((-1.6, 0, 3.12), (0.36, 0.34, 0.34))):
        body.ball(center, radii)
    for x, y, stride in ((-0.85, 0.42, -0.18), (-0.85, -0.42, 0.12), (0.95, 0.4, -0.12), (0.95, -0.4, 0.2)):
        body.tube([(x, y, 1.9), (x + stride * 0.4, y, 0.95), (x + stride, y, 0.3), (x + stride, y, 0.0)],
                  [0.42, 0.31, 0.25, 0.3], sides=10)
    body.tube([(-2.0, 0, 2.6), (-2.35, 0, 2.15), (-2.5, 0, 1.5), (-2.6, 0, 0.95), (-2.85, 0, 0.6),
               (-3.15, 0, 0.62), (-3.25, 0, 0.82)], [0.34, 0.27, 0.2, 0.16, 0.13, 0.11, 0.08])
    body.tube([(1.5, 0, 2.2), (1.72, 0, 1.8), (1.75, 0, 1.3)], [0.1, 0.07, 0.09])
    for s in (-1, 1):
        for k in range(13):  # shaggy skirt along the belly
            x = -1.4 + k * 0.22
            body.tube([(x, s * 0.42, 1.9), (x + 0.02, s * 0.54, 1.45), (x + 0.06, s * 0.5, 1.05 - rng.uniform(0, 0.3))],
                      [0.2, 0.15, 0.02], sides=6)

    beast = Builder()
    beast.mesh(fuse(body, 0.05, 2600),
               lambda c: "fur_dark" if c.z < 1.35 or c.z > 3.0 or (c.x < -2.2 and c.z < 1.5) else "fur")
    for s in (-1, 1):
        beast.tube([(-1.95, s * 0.26, 2.25), (-2.35, s * 0.45, 1.75), (-2.95, s * 0.68, 1.5),
                    (-3.5, s * 0.72, 1.75), (-3.75, s * 0.55, 2.25), (-3.65, s * 0.3, 2.7)],
                   [0.13, 0.13, 0.115, 0.095, 0.065, 0.02], "ivory")
        beast.ball((-1.42, s * 0.66, 2.55), (0.3, 0.07, 0.42), "fur_dark", 1, rot=(s * 0.4, 0, s * -0.5))
        beast.ball((-2.1, s * 0.36, 2.72), (0.06, 0.06, 0.06), "hair", 1)
    finish(root, "Mammoth", beast, "Palette", location, smooth=0)


def hunter(root, location, turn):
    """Rider whose pivot is the seat, spear raised."""
    b = Builder()
    b.matrix = Matrix.Translation((0, 0, -0.85))
    pose = {"hip": (0, 0, 0.98), "chest": (0, -0.08, 1.36), "neck": (0, -0.1, 1.53), "head": (0, -0.14, 1.7),
            "shoulderL": (0.2, -0.08, 1.46), "elbowL": (0.36, -0.3, 1.28), "handL": (0.2, -0.52, 1.16),
            "shoulderR": (-0.2, -0.08, 1.46), "elbowR": (-0.46, 0.04, 1.6), "handR": (-0.42, 0.0, 1.9),
            "thighL": (0.12, -0.02, 0.95), "kneeL": (0.58, -0.3, 0.78), "footL": (0.72, -0.12, 0.34),
            "thighR": (-0.12, -0.02, 0.95), "kneeR": (-0.58, -0.3, 0.78), "footR": (-0.72, -0.12, 0.34)}
    figure(b, pose, "skin", "skin", "skin")
    b.ball((0, -0.1, 1.76), (0.11, 0.12, 0.11), "hair", 1)
    b.tube([(0, -0.02, 1.72), (0, 0.06, 1.4)], [0.1, 0.06], "hair", 6)
    b.lathe([(0.2, 0.82), (0.2, 1.08)], color="fur", sides=8)
    b.tube([(0, 0.04, 1.5), (0.03, 0.2, 1.15), (0.05, 0.45, 0.85)], [0.24, 0.3, 0.36], "fur_dark", 8, 0.2)
    b.tube([(-0.42, 1.0, 1.78), (-0.42, -1.05, 2.03)], [0.022, 0.022], "fur", 6)
    b.tube([(-0.42, -1.02, 2.026), (-0.42, -1.12, 2.04), (-0.42, -1.36, 2.07)], [0.03, 0.06, 0.004], "rock", 4)
    finish(root, "Hunter", b, "Palette", location, turn, smooth=0)


def pine(root, location, height, seed):
    rng = random.Random(seed)
    b = Builder()
    b.tube([(0, 0, 0), (0, 0, height * 0.8)], [0.11, 0.04], "fur_dark", 6)
    for k in range(5):
        z, r = height * (0.25 + 0.15 * k), 0.75 - 0.13 * k
        b.lathe([(r * rng.uniform(0.9, 1.1), z), (r * 0.12, z + height * 0.22)], color="pine", sides=7)
    b.ball((0, 0, 0), (0.45, 0.4, 0.15), "rock", 1, jitter=rng)
    finish(root, f"Pine{seed}", b, "Palette", location, smooth=0)


def paleontology(location):
    root = room("Room_Paleontology", location)
    plinth(root, (6.4, 3.6), 0.4)
    rng = random.Random(7)
    ground = Builder()
    ground.terrain((5.0, 2.9), (14, 8), 0, lambda x, y: 0.1 + 0.05 * math.sin(x * 2.3) * math.cos(y * 2.9), "dirt")
    for _ in range(16):
        side = rng.choice((-1, 1))
        r = rng.uniform(0.12, 0.3)
        ground.ball((rng.uniform(-2.2, 2.2), side * rng.uniform(1.0, 1.25), 0.1), (r, r * 0.8, r * 0.7),
                    "rock", 1, jitter=rng)
    finish(root, "Ground", ground, "Palette", (0, 0, FLOOR + 0.4), smooth=0)
    top = FLOOR + 0.5
    mammoth(root, (0.85, 0, top))
    hunter(root, (0.75, 0, top + 2.83), -math.pi / 2)
    for k, (x, y) in enumerate(((-3.9, 3.8), (3.9, 3.8), (3.9, -3.8), (-3.9, -3.8))):
        pine(root, (x, y, FLOOR), 3.0 + 0.4 * (k % 3), k)
    placard(root, (0, -2.3, FLOOR))
    return root


# ---------------------------------------------------------------- maritime

HULL = [(-2.75, 0.06, 1.75, 0.9), (-2.3, 0.5, 1.55, 0.5), (-1.5, 0.92, 1.4, 0.2), (-0.3, 1.1, 1.3, 0.1),
        (0.9, 1.08, 1.32, 0.1), (1.9, 0.95, 1.4, 0.2), (2.5, 0.8, 1.5, 0.4)]  # x, half beam, deck z, keel z


def ship(root, base):
    """Bow towards -X. Wood, cloth and fittings are separate single-material meshes."""
    wood, cloth, iron = Builder(), Builder(), Builder()
    wood.loft([[(x, -w, d), (x, -w * 1.08, d - 0.35), (x, -w * 0.7, (d + k) / 2 - 0.2), (x, 0, k),
                (x, w * 0.7, (d + k) / 2 - 0.2), (x, w * 1.08, d - 0.35), (x, w, d)] for x, w, d, k in HULL])
    wood.box((1.1, 1.75, 0.45), (1.98, 0, 1.62))                       # quarterdeck
    for s in (-1, 1):
        rail = [(x, s * w * 0.97, d + 0.42) for x, w, d, _ in HULL]
        wood.tube(rail, [0.045] * len(rail), sides=6)
        for (x0, y0, z0), (x1, y1, z1) in zip(rail, rail[1:]):
            for t in (0.0, 0.33, 0.66):
                z = z0 + (z1 - z0) * t
                wood.box((0.05, 0.05, 0.44), (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, z - 0.21))
        wood.box((0.32, 0.26, 0.16), (-1.25, s * 0.55, 1.46))          # gun carriage
        iron.tube([(-1.25, s * 0.35, 1.6), (-1.25, s * 0.8, 1.62), (-1.25, s * 1.15, 1.64)], [0.1, 0.085, 0.07], "iron")
        iron.tube([(0.1, s * 1.05, 1.5), (0.1, s * 0.1, 4.9)], [0.012, 0.012], "fur", 4)
        iron.tube([(0.6, s * 1.05, 1.5), (0.15, s * 0.1, 4.9)], [0.012, 0.012], "fur", 4)
    wood.tube([(-2.5, 0, 1.75), (-3.2, 0, 2.15)], [0.08, 0.04])        # bowsprit
    for x, top in ((0.1, 6.0), (-1.75, 4.9)):
        wood.tube([(x, 0, 1.2), (x, 0, top)], [0.1, 0.05])
        sail_top = top - 0.55
        for z, half in ((sail_top, 0.95), (sail_top - 1.9, 1.2)):
            wood.tube([(x - 0.08, -half, z), (x - 0.08, half, z)], [0.04, 0.04], sides=6)
        rings = []
        for k in range(7):                                             # sail, bellied forward
            t = k / 6
            z, half = sail_top - 1.9 * t, 0.9 + 0.25 * t
            front = [(x - 0.12 - 0.4 * math.sin(math.pi * (0.1 + 0.8 * t)) * (1 - (2 * u - 1) ** 2),
                      half * (2 * u - 1), z) for u in (i / 8 for i in range(9))]
            rings.append(front + [(px + 0.02, py, pz) for px, py, pz in reversed(front)])
        cloth.loft(rings, "cloth")
    wood.lathe([(0.1, 5.35), (0.3, 5.42), (0.34, 5.68), (0.3, 5.68), (0.26, 5.46)], (0.1, 0, 0))  # crow's nest
    barrel = [(0.13, 0), (0.18, 0.12), (0.19, 0.22), (0.18, 0.32), (0.13, 0.44)]
    for x, y in ((0.95, 0.75), (0.6, 0.85), (-0.5, -0.8)):
        wood.lathe(barrel, (x, y, 1.3), sides=10)
    wood.tube([(1.75, 0, 1.85), (1.75, 0, 2.35)], [0.06, 0.05])        # helm
    for k in range(8):
        a, c = math.tau * k / 8, math.tau * (k + 1) / 8
        rim = [(1.68, 0.24 * math.cos(t), 2.35 + 0.24 * math.sin(t)) for t in (a, c)]
        wood.tube(rim, [0.025, 0.025], sides=5)
        wood.tube([(1.68, 0, 2.35), (1.68, 0.32 * math.cos(a), 2.35 + 0.32 * math.sin(a))], [0.015, 0.015], sides=4)
    finish(root, "Ship", wood, "DarkWood", (0, 0, base))
    finish(root, "ShipSails", cloth, "Palette", (0, 0, base), smooth=40)
    finish(root, "ShipFittings", iron, "Palette", (0, 0, base))


def pirate(root, location, turn):
    b = Builder()
    pose = {"elbowR": (-0.42, -0.1, 1.62), "handR": (-0.4, -0.28, 1.88),
            "elbowL": (0.4, 0.06, 1.2), "handL": (0.2, -0.12, 1.0), "kneeL": (0.16, -0.06, 0.5),
            "footL": (0.2, -0.06, 0.07), "footR": (-0.16, 0.04, 0.5)}
    figure(b, {**pose, "kneeR": (-0.14, 0.0, 0.6)}, "skin", "navy", "hair")
    b.tube([(-0.16, 0.03, 0.5), (-0.17, 0.04, 0)], [0.05, 0.03], "fur", 6)              # peg leg
    b.lathe([(0.2, 1.0), (0.29, 0.62)], color="navy", sides=9)                          # coat skirt
    b.lathe([(0.19, 0.98), (0.19, 1.07)], color="red", sides=9)                         # sash
    b.ball((0, -0.09, 1.59), (0.07, 0.06, 0.09), "hair", 1)                             # beard
    b.loft([[(0.24 * math.sin(math.tau * k / 3) * g, -0.02 - 0.24 * math.cos(math.tau * k / 3) * g, z)
             for k in range(3)] for g, z in ((0.7, 1.74), (1.15, 1.83), (0.5, 1.85))], "hair")  # tricorne
    b.lathe([(0.1, 1.78), (0.075, 1.91)], (0, -0.02, 0), "hair", 8)
    b.tube([(-0.4, -0.22, 1.9), (-0.4, -0.36, 1.88)], [0.05, 0.05], "gold", 6)          # cutlass
    b.tube([(-0.4, -0.3, 1.9), (-0.4, -0.42, 2.2), (-0.38, -0.36, 2.55)], [0.035, 0.045, 0.005], "rock", 4, 0.3)
    finish(root, "Pirate", b, "Palette", location, turn, smooth=0)


def maritime(location):
    root = room("Room_Maritime", location)
    plinth(root, (6.6, 3.6), 0.4)
    sea = Builder()
    def swell(x, y):
        return 0.28 + 0.09 * math.sin(x * 3.1 + y) + 0.07 * math.cos(y * 4.3 - x * 1.4)
    sea.terrain((5.2, 2.9), (26, 14), 0, swell, lambda c: "foam" if c.z > 0.36 else "sea")
    finish(root, "Sea", sea, "Palette", (0, 0, FLOOR + 0.4), smooth=0)
    base = FLOOR + 0.1  # hull sits down in the water
    ship(root, base)
    pirate(root, (-0.95, 0, base + 1.33), 0.35)
    placard(root, (0, -2.3, FLOOR))
    return root


# ---------------------------------------------------------------- classical

def pedestal(root, name, location, width=0.9, height=1.0):
    b = Builder()
    w = width
    for size, z0, z1 in ((w, 0, 0.12), (w * 0.94, 0.12, 0.17), (w * 0.82, 0.17, height - 0.14),
                         (w * 0.9, height - 0.14, height - 0.08), (w, height - 0.08, height)):
        b.box((size, size, z1 - z0), (0, 0, (z0 + z1) / 2))
    mid, tall = (0.17 + height - 0.14) / 2, height - 0.31
    for k in range(4):                                                  # raised frame on each face
        b.matrix = Matrix.Rotation(k * math.pi / 2, 4, "Z")
        y = -w * 0.41
        for x in (-1, 1):
            b.box((0.07, 0.05, tall - 0.06), (x * w * 0.34, y, mid))
        for z in (-1, 1):
            b.box((w * 0.68, 0.045, 0.07), (0, y, mid + z * (tall / 2 - 0.065)))
    finish(root, name, b, "DarkWood", location)


def statue(root, name, shape, location, turn, scale=1.0, tris=3200):
    """Fuse a Builder of overlapping primitives into a plaster sculpture."""
    skin = fuse(shape, 0.016, tris)
    skin.transform(Matrix.Scale(scale, 4))
    b = Builder()
    b.mesh(skin)
    finish(root, name, b, "Plaster", location, turn, smooth=50)


def drape(b, z_top, z_bottom, r_top, r_bottom, folds=11):
    rings = []
    for k in range(9):
        t = k / 8
        r, z = r_top + (r_bottom - r_top) * t ** 0.8, z_top + (z_bottom - z_top) * t
        rings.append([(r * (1 + 0.11 * t * math.sin(folds * a + 1.5 * t)) * math.cos(a) + 0.03 * math.sin(t * 3),
                       r * 0.8 * (1 + 0.11 * t * math.sin(folds * a + 1.5 * t)) * math.sin(a), z)
                      for a in (math.tau * i / 66 for i in range(66))])
    b.loft(rings)


def base_slab(b, x=0.6, y=0.5):
    b.box((x, y, 0.1), (0, 0, 0.05))


def venus():
    b = Builder()
    base_slab(b)
    figure(b, {"hip": (0.04, 0, 1.0), "chest": (-0.02, 0, 1.36), "neck": (-0.02, 0.0, 1.53),
               "head": (-0.04, -0.03, 1.7), "shoulderL": (0.16, 0, 1.43), "elbowL": (0.33, -0.12, 1.28),
               "handL": (0.2, -0.16, 1.52), "shoulderR": (-0.2, 0, 1.45)}, legs_shown=False, skip=("armR",))
    b.tube([(-0.2, 0, 1.45), (-0.27, 0.01, 1.28)], [0.065, 0.055])
    b.ball((-0.04, 0.08, 1.74), (0.07, 0.07, 0.065), detail=1)
    for s in (-1, 1):
        b.ball((-0.02 + s * 0.07, -0.1, 1.36), (0.06, 0.055, 0.06), detail=2)
    drape(b, 1.04, 0.08, 0.17, 0.27)
    b.tube([(0.17, 0.0, 1.0), (0.1, -0.1, 0.97), (-0.06, -0.12, 1.0), (-0.14, -0.03, 1.05)], [0.045] * 4)  # sash
    b.tube([(-0.04, -0.11, 1.75), (-0.045, -0.145, 1.69)], [0.012, 0.022], sides=6)  # nose
    return b


def athlete():
    b = Builder()
    base_slab(b)
    figure(b, {"hip": (0.04, 0, 1.0), "elbowL": (0.42, -0.02, 1.22), "handL": (0.48, -0.2, 1.46),
               "kneeL": (0.12, 0, 0.55), "footL": (0.12, 0.04, 0.14), "kneeR": (-0.15, -0.12, 0.55),
               "footR": (-0.18, 0.02, 0.14), "head": (0.03, -0.03, 1.67)})
    b.tube([(0.24, 0.12, 0.08), (0.2, 0.08, 0.75)], [0.09, 0.06])       # stump support
    return b


def thinker():
    b = Builder()
    base_slab(b, 0.7, 0.8)
    b.ball((0, 0.18, 0.3), (0.3, 0.26, 0.28), detail=1)
    figure(b, {"hip": (0, 0.14, 0.66), "chest": (0, -0.02, 0.99), "neck": (0, -0.12, 1.12),
               "head": (0, -0.22, 1.24), "shoulderL": (0.2, -0.06, 1.06), "elbowL": (0.2, -0.32, 0.78),
               "handL": (0.0, -0.4, 0.72), "shoulderR": (-0.2, -0.06, 1.06), "elbowR": (-0.14, -0.38, 0.78),
               "handR": (-0.03, -0.31, 1.1), "thighL": (0.11, 0.1, 0.62), "kneeL": (0.16, -0.34, 0.64),
               "footL": (0.15, -0.22, 0.14), "thighR": (-0.11, 0.1, 0.62), "kneeR": (-0.16, -0.36, 0.64),
               "footR": (-0.16, -0.12, 0.14)})
    return b


def bust():
    b = Builder()
    b.lathe([(0.17, 0), (0.17, 0.05), (0.09, 0.1), (0.08, 0.2), (0.13, 0.25)], sides=20)
    b.tube([(0, 0, 0.22), (0, 0, 0.36), (0, 0, 0.52), (0, 0, 0.58)], [0.12, 0.23, 0.24, 0.08], sides=14, flat=0.6)
    b.tube([(0, 0, 0.52), (0, -0.02, 0.75)], [0.085, 0.08], sides=10)
    b.ball((0, -0.02, 0.85), (0.115, 0.14, 0.165))
    b.tube([(0, -0.14, 0.9), (0, -0.18, 0.83)], [0.015, 0.03], sides=6)  # nose
    b.ball((0, 0.02, 0.92), (0.13, 0.145, 0.12), detail=1)
    b.ball((0, -0.1, 0.74), (0.07, 0.07, 0.08), detail=1)
    return b


def classical(location):
    root = room("Room_Classical", location)
    pedestal(root, "PedestalCenter", (0, 0, FLOOR), 1.2, 1.1)
    statue(root, "Venus", venus(), (0, 0, FLOOR + 1.1), 0, 1.4, 5000)
    for shape, scale, x, y in ((athlete, 1.0, -3.3, 2.6), (thinker, 1.15, 3.3, 2.6), (bust, 1.3, -3.3, -2.6)):
        name = shape.__name__.title()
        pedestal(root, f"Pedestal{name}", (x, y, FLOOR))
        statue(root, name, shape(), (x, y, FLOOR + 1.0), math.copysign(math.pi / 2, -x), scale)
    pedestal(root, "PedestalEmpty", (3.3, -2.6, FLOOR))
    return root


# ---------------------------------------------------------------- surreal

def shard(b, rng, center, length, width):
    """Tapered slab at a random angle."""
    b.box((width, width * rng.uniform(0.25, 0.6), length), center, taper=rng.uniform(0.35, 1.3),
          rot=[rng.uniform(-0.9, 0.9) for _ in range(3)])


def surreal(location):
    root = room("Room_Surreal", location)
    rng = random.Random(11)

    tower = Builder()
    for k in range(20):
        z = 0.5 + k * 0.17
        spread = 0.85 * (1 - k / 24)
        shard(tower, rng, (rng.uniform(-spread, spread), rng.uniform(-spread, spread), z),
              rng.uniform(0.9, 1.5), rng.uniform(0.4, 0.75))
    plinth(root, (3.4, 3.4), 0.3)
    finish(root, "MirrorTower", tower, "Mirror", (0, 0, FLOOR + 0.3), smooth=0)

    cross = Builder()
    for s in (-1, 1):
        cross.box((0.45, 0.4, 2.6), (0, s * 0.12, 1.12), rot=(0, s * 0.6, s * 0.2), taper=0.6)
    finish(root, "MirrorCross", cross, "Mirror", (-3.2, -2.6, FLOOR), 0.5, smooth=0)

    gem = Builder()
    gem.ball((0, 0, 1.65), (0.55, 0.55, 0.65), detail=1, jitter=rng)
    gem.tube([(0, 0, 0), (0, 0, 0.12), (0, 0, 0.2), (0, 0, 1.2)], [0.4, 0.35, 0.07, 0.05], sides=6)
    finish(root, "MirrorGem", gem, "Mirror", (3.2, 2.6, FLOOR), smooth=0)

    for k, (x, y) in enumerate(((-3.2, 2.6), (3.2, -2.6))):
        pillar = Builder()
        rings = []
        for i in range(6):
            turn, half = i * 0.35 * (1 - 2 * k), 0.42 - 0.12 * (i % 2)
            rings.append([(half * math.cos(turn + a), half * math.sin(turn + a), i * 0.95)
                          for a in (math.tau * n / 4 for n in range(4))])
        pillar.loft(rings)
        finish(root, f"MirrorPillar{k}", pillar, "Mirror", (x, y, FLOOR), smooth=0)

    for k in range(6):
        s, size = (-1, 1)[k % 2], 2.3
        panel = Builder()
        panel.box((0.08, size, size), (0, 0, size / 2))
        u0, v0 = (k % 2) / 2, (k // 2 % 2) / 2
        finish(root, f"OpArt{k}", panel, "OpArt", (s * (WALL - 0.04), (k // 2 - 1) * 2.9, FLOOR + 2.0), smooth=0,
               uv=lambda co: (u0 + (co.y / size + 0.5) / 2, v0 + co.z / size / 2))
    return root
