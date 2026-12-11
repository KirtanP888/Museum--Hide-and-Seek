"""Sixteen more 10 x 10 m exhibit rooms: one shell, a centrepiece and hideable props in the corners.

Props are authored facing -Y. Their object name ends in the turn (degrees) given to them, because
the Roblox importer bakes rotations away and the blend mechanic needs to know which way a prop faces.
The spot at (4.1, 0) stays clear in every room: the game puts the artifact stand there.
"""
import math
import random

from mathutils import Matrix

from museum_lib import FLOOR, Builder, finish
from props import potted_plant, suit_of_armor
from rooms import athlete, bust, figure, placard, plinth, room, statue

BASE = 0.3                                  # plinth height
SLOTS = [(-3.5, 3.0, 90), (3.5, 3.0, 270), (3.5, -3.0, 270), (-3.5, -3.0, 90), (-3.9, 0, 90)]


def box_legs(b, x, y, height, size, color):
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.box((size, size, height), (sx * x, sy * y, height / 2), color)


def wheel(b, center, radius, width, rim, hub, spokes=8):
    """Wheel whose axle runs along X."""
    x, y, z = center
    ring = [(x, y + radius * math.cos(math.tau * k / 16), z + radius * math.sin(math.tau * k / 16)) for k in range(17)]
    for p, q in zip(ring, ring[1:]):
        b.tube([p, q], [width, width], rim, 6)
    for k in range(spokes):
        a = math.tau * k / spokes
        b.tube([(x, y, z), (x, y + radius * math.cos(a), z + radius * math.sin(a))], [width * 0.4] * 2, hub, 4)
    b.tube([(x - width * 1.4, y, z), (x + width * 1.4, y, z)], [radius * 0.18] * 2, hub, 8)


def gear(b, center, radius, teeth, color, depth=0.16):
    """Gear standing upright, axle along Y."""
    x, y, z = center
    rings = []
    for side in (-depth / 2, depth / 2):
        ring = []
        for k in range(teeth * 4):
            r = radius if k % 4 < 2 else radius * 0.84
            a = math.tau * k / (teeth * 4)
            ring.append((x + r * math.cos(a), y + side, z + r * math.sin(a)))
        rings.append(ring)
    b.loft(rings, color)
    b.tube([(x, y - depth, z), (x, y + depth, z)], [radius * 0.25] * 2, "iron", 10)


# ---------------------------------------------------------------- egypt

def sphinx():
    b = Builder()
    b.box((1.3, 2.8, 0.95), (0, 0.35, 0.48), "cloth", taper=0.85)
    for s in (-1, 1):
        b.box((0.36, 1.4, 0.36), (s * 0.45, -1.55, 0.18), "cloth")
        b.ball((s * 0.5, 1.3, 0.5), (0.35, 0.5, 0.5), "cloth", 1)
    b.box((1.0, 0.8, 1.3), (0, -0.85, 0.9), "cloth", taper=0.8)
    b.box((1.15, 0.6, 1.05), (0, -0.85, 1.85), "navy", taper=0.6)
    b.box((0.6, 0.5, 0.72), (0, -1.1, 1.9), "cloth")
    b.box((0.7, 0.1, 0.1), (0, -1.3, 2.24), "gold")
    b.box((0.12, 0.12, 0.35), (0, -1.36, 1.45), "gold")
    return b


def sarcophagus():
    b = Builder()
    for grow, color, y in ((1.0, "gold", 0.0), (0.82, "navy", -0.16)):
        outline = [(-0.28, 0), (0.28, 0), (0.46, 1.35), (0.3, 1.62), (0.2, 1.95), (-0.2, 1.95), (-0.3, 1.62), (-0.46, 1.35)]
        b.loft([[(x * grow, y + d, 0.1 + z * grow) for x, z in outline] for d in (-0.2, 0.2 * grow)], color)
    b.ball((0, -0.36, 1.6), (0.13, 0.08, 0.17), "gold", 1)
    for s in (-1, 1):
        b.tube([(s * 0.3, -0.37, 1.25), (s * -0.1, -0.4, 1.0)], [0.06, 0.05], "gold", 6)
    b.box((0.8, 0.6, 0.1), (0, 0, 0.05), "rock")
    return b


def anubis():
    b = Builder()
    figure(b, {"handR": (-0.3, -0.35, 1.2)}, "hair", "gold", "hair")
    b.lathe([(0.19, 1.0), (0.26, 0.62)], color="cloth", sides=8)
    b.tube([(0, 0, 1.72), (0, -0.2, 1.69), (0, -0.36, 1.64)], [0.1, 0.07, 0.03], "hair", 6)
    for s in (-1, 1):
        b.tube([(s * 0.06, 0.02, 1.76), (s * 0.09, 0.03, 2.02)], [0.05, 0.005], "hair", 4)
    b.tube([(-0.3, -0.38, 0), (-0.3, -0.38, 2.0)], [0.02, 0.02], "gold", 6)
    return b


def obelisk():
    b = Builder()
    b.box((0.8, 0.8, 0.2), (0, 0, 0.1), "rock")
    b.box((0.55, 0.55, 2.4), (0, 0, 1.4), "cloth", taper=0.65)
    b.box((0.36, 0.36, 0.3), (0, 0, 2.75), "gold", taper=0.02)
    for k in range(4):
        b.box((0.2, 0.05, 0.22), (0, -0.28 + 0.03 * k, 0.6 + 0.45 * k), "navy")
    return b


# ---------------------------------------------------------------- medieval

def throne():
    b = Builder()
    b.box((2.4, 2.2, 0.25), (0, 0, 0.12), "rock")
    b.box((1.8, 1.7, 0.2), (0, 0.15, 0.35), "red")
    b.box((1.1, 0.9, 0.5), (0, 0.3, 0.7), "fur_dark")
    b.box((0.95, 0.8, 0.1), (0, 0.25, 1.0), "red")
    b.box((1.1, 0.16, 2.0), (0, 0.75, 1.5), "fur_dark")
    b.box((0.8, 0.08, 1.2), (0, 0.65, 1.6), "red")
    for s in (-1, 1):
        b.box((0.14, 0.9, 0.12), (s * 0.55, 0.3, 1.3), "gold")
        b.box((0.16, 0.2, 2.3), (s * 0.55, 0.75, 1.6), "gold")
        b.ball((s * 0.55, 0.75, 2.85), (0.13, 0.13, 0.13), "gold", 1)
        b.tube([(s * 1.05, 0.9, 0.2), (s * 1.05, 0.9, 3.4)], [0.04, 0.04], "gold", 6)
        b.box((0.06, 0.75, 1.7), (s * 1.05, 0.5, 2.4), "navy")
    return b


def weapon_rack():
    b = Builder()
    b.box((1.3, 0.5, 0.1), (0, 0, 0.05), "fur_dark")
    b.box((1.3, 0.1, 1.5), (0, 0.15, 0.85), "fur")
    b.loft([[(0.4 * x, y, 1.05 + 0.5 * z) for x, z in ((-1, 0.9), (1, 0.9), (1, 0), (0, -1), (-1, 0))]
            for y in (-0.02, 0.1)], "red")
    b.box((0.12, 0.05, 0.85), (0, -0.04, 1.08), "gold")
    b.box((0.7, 0.05, 0.12), (0, -0.04, 1.2), "gold")
    for s in (-1, 1):
        b.box((0.07, 0.03, 1.3), (s * 0.52, 0.02, 0.95), "ivory", taper=0.4)
        b.box((0.24, 0.06, 0.05), (s * 0.52, 0.02, 0.35), "gold")
    return b


def chest():
    b = Builder()
    b.box((1.0, 0.65, 0.5), (0, 0, 0.25), "fur")
    b.tube([(-0.5, 0.02, 0.5), (0.5, 0.02, 0.5)], [0.33, 0.33], "fur", 10)
    for x in (-0.4, 0, 0.4):
        b.box((0.08, 0.69, 0.52), (x, 0, 0.26), "iron")
    b.box((0.16, 0.06, 0.2), (0, -0.35, 0.5), "gold")
    return b


# ---------------------------------------------------------------- space

def rocket():
    b = Builder()
    b.lathe([(0.35, 0.5), (0.62, 1.0), (0.7, 2.0), (0.62, 3.3), (0.35, 4.3), (0.02, 4.9)],
            color=lambda c: "red" if c.z > 3.7 or c.z < 0.8 else "ivory", sides=14)
    b.lathe([(0.42, 0.05), (0.25, 0.5)], color="iron", sides=12)
    for k in range(3):
        b.matrix = Matrix.Rotation(math.tau * k / 3, 4, "Z")
        b.loft([[(0.5, y, 1.5), (1.25, y, 0.6), (1.35, y, 0.0), (0.5, y, 0.7)] for y in (-0.05, 0.05)], "red")
    b.matrix = Matrix()
    b.ball((0, -0.6, 2.6), (0.2, 0.12, 0.2), "sea", 2)
    for a in (0.8, 2.4, 4.0, 5.4):
        b.ball((1.6 * math.cos(a), 1.2 * math.sin(a), 0.05), (0.35, 0.3, 0.2), "rock", 1, jitter=random.Random(int(a * 9)))
    return b


def astronaut():
    b = Builder()
    figure(b, {"elbowR": (-0.4, -0.05, 1.5), "handR": (-0.36, -0.2, 1.75)}, "ivory", "ivory", "ivory")
    b.ball((0, -0.02, 1.69), (0.19, 0.19, 0.2), "ivory", 2)
    b.ball((0, -0.1, 1.69), (0.15, 0.14, 0.13), "gold", 2)
    b.box((0.42, 0.22, 0.6), (0, 0.2, 1.3), "foam")
    b.box((0.24, 0.06, 0.16), (0, -0.14, 1.28), "red")
    for s in (-1, 1):
        b.tube([(s * 0.1, 0, 0.9), (s * 0.115, 0, 0.12)], [0.13, 0.11], "ivory", 8)
    return b


def satellite():
    b = Builder()
    b.tube([(0, 0, 0), (0, 0, 1.0)], [0.2, 0.05], "iron", 8)
    b.box((0.45, 0.45, 0.6), (0, 0, 1.3), "gold")
    for s in (-1, 1):
        b.box((0.65, 0.04, 0.45), (s * 0.6, 0, 1.3), "navy")
    b.loft([[(r * math.cos(math.tau * k / 10), y, 1.3 + r * math.sin(math.tau * k / 10)) for k in range(10)]
            for r, y in ((0.08, -0.22), (0.28, -0.4), (0.26, -0.4), (0.03, -0.27))], "ivory")
    return b


def rover():
    b = Builder()
    b.box((0.8, 1.2, 0.25), (0, 0, 0.5), "ivory")
    b.box((0.7, 0.7, 0.06), (0, 0.2, 0.66), "navy")
    for s in (-1, 1):
        for y in (-0.45, 0, 0.45):
            b.tube([(s * 0.42, y, 0.2), (s * 0.6, y, 0.2)], [0.2, 0.2], "hair", 9)
    b.tube([(0, -0.45, 0.6), (0, -0.45, 1.25)], [0.04, 0.04], "iron", 6)
    b.box((0.35, 0.2, 0.18), (0, -0.48, 1.3), "ivory")
    for s in (-1, 1):
        b.ball((s * 0.09, -0.58, 1.3), (0.05, 0.04, 0.05), "hair", 1)
    return b


# ---------------------------------------------------------------- japan

def torii():
    b = Builder()
    for s in (-1, 1):
        b.tube([(s * 1.35, 0, 0), (s * 1.2, 0, 3.0)], [0.17, 0.14], "red", 10)
        b.lathe([(0.26, 0), (0.22, 0.25)], (s * 1.35, 0, 0), "hair", 10)
    b.box((3.1, 0.2, 0.25), (0, 0, 2.4), "red")
    b.loft([[(x, y, z) for y, z in ((-0.2, h), (0.2, h), (0.24, h + 0.3), (-0.24, h + 0.3))]
            for x, h in ((-2.1, 3.2), (-1.2, 3.0), (1.2, 3.0), (2.1, 3.2))], "hair")
    b.box((0.4, 0.1, 0.42), (0, -0.08, 2.75), "gold")
    return b


def samurai():
    b = Builder()
    figure(b, {"handL": (0.1, -0.22, 1.02), "elbowL": (0.36, -0.06, 1.16), "handR": (-0.02, -0.24, 1.05),
               "elbowR": (-0.36, -0.06, 1.16), "footL": (0.2, 0, 0.07), "footR": (-0.2, 0, 0.07)}, "skin", "red", "hair")
    for s in (-1, 1):
        b.box((0.24, 0.3, 0.3), (s * 0.3, 0, 1.36), "navy", rot=(0, s * 0.35, 0))
        b.tube([(s * 0.05, -0.1, 1.83), (s * 0.16, -0.14, 1.95), (s * 0.18, -0.14, 2.12)], [0.03, 0.025, 0.004], "gold", 5)
    b.lathe([(0.2, 1.02), (0.36, 0.6)], color="navy", sides=6)
    b.lathe([(0.2, 1.64), (0.16, 1.74), (0.1, 1.84), (0.01, 1.88)], (0, 0, 0), "navy", 10)
    b.tube([(0.04, -0.22, 1.12), (0.04, -0.34, 1.5), (0.04, -0.4, 2.0)], [0.025, 0.025, 0.004], "ivory", 4)
    return b


def stone_lantern():
    b = Builder()
    b.lathe([(0.36, 0), (0.3, 0.15), (0.13, 0.2), (0.12, 0.85), (0.32, 0.95), (0.32, 1.05)], color="rock", sides=6)
    b.box((0.4, 0.4, 0.35), (0, 0, 1.22), "rock")
    b.box((0.24, 0.05, 0.22), (0, -0.2, 1.22), "gold")
    b.lathe([(0.52, 1.4), (0.15, 1.65), (0.1, 1.68), (0.12, 1.78), (0.01, 1.9)], color="rock", sides=6)
    return b


def bonsai():
    b = Builder()
    b.box((1.0, 0.5, 0.55), (0, 0, 0.275), "fur_dark")
    b.box((0.75, 0.42, 0.16), (0, 0, 0.63), "navy", taper=1.15)
    b.tube([(0, 0, 0.68), (0.14, 0, 0.9), (-0.06, 0, 1.12), (0.1, -0.05, 1.35)], [0.1, 0.08, 0.06, 0.03], "fur", 6)
    for x, y, z, r in ((0.12, -0.04, 1.42, 0.3), (-0.3, 0, 1.18, 0.24), (0.38, -0.02, 1.06, 0.22)):
        b.ball((x, y, z), (r, r * 0.8, r * 0.45), "pine", 1)
    return b


# ---------------------------------------------------------------- ruins (plaster)

def temple():
    b = Builder()
    heights = (2.8, 2.8, 2.8, 2.8, 1.5, 2.1)
    b.box((3.8, 2.4, 0.2), (0, 0, 0.1))
    for k, h in enumerate(heights):
        x, y = -1.5 + 1.5 * (k % 3), (-0.85, 0.85)[k < 3]
        b.lathe([(0.3, 0.2), (0.24, 0.35), (0.22, h - 0.2), (0.3, h)], (x, y, 0), sides=12)
    b.box((3.7, 0.55, 0.35), (0, 0.85, 2.97))
    b.loft([[(-1.85, y, 3.15), (1.85, y, 3.15), (0.4, y, 3.85), (-0.1, y, 3.8)] for y in (0.6, 1.1)])
    return b


def broken_column():
    b = Builder()
    b.box((0.8, 0.8, 0.2), (0, 0, 0.1))
    b.lathe([(0.34, 0.2), (0.3, 0.3), (0.27, 1.5)], sides=12)
    b.box((0.42, 0.42, 0.35), (0.04, -0.06, 1.55), rot=(0.35, 0.25, 0))
    b.box((0.5, 0.06, 0.3), (0, -0.4, 0.45))
    return b


def amphora():
    b = Builder()
    b.lathe([(0.14, 0), (0.12, 0.08), (0.3, 0.6), (0.36, 0.95), (0.24, 1.25), (0.11, 1.35), (0.11, 1.55), (0.17, 1.62)], sides=14)
    for s in (-1, 1):
        b.tube([(s * 0.1, 0, 1.52), (s * 0.34, 0, 1.45), (s * 0.3, 0, 1.12)], [0.035] * 3, sides=6)
    b.box((0.3, 0.08, 0.2), (0, -0.33, 0.95))
    return b


# ---------------------------------------------------------------- jurassic

def rex():
    b = Builder()
    spine = [(0, 2.1, 1.2), (0, 1.4, 1.5), (0, 0.7, 1.9), (0, 0.1, 2.15), (0, -0.5, 2.5), (0, -0.9, 2.95), (0, -1.15, 3.2)]
    b.tube(spine, [0.02, 0.06, 0.1, 0.13, 0.11, 0.09, 0.08], "ivory", 6)
    for k in range(8):
        y, z, r = 0.6 - k * 0.17, 1.9 + k * 0.085, 0.42 - abs(k - 4) * 0.045
        for s in (-1, 1):
            b.tube([(0, y, z), (s * r, y - 0.05, z - 0.3), (s * r * 0.5, y - 0.16, z - 0.75)], [0.035, 0.03, 0.015], "ivory", 5)
    for s in (-1, 1):
        b.tube([(s * 0.15, 0.5, 1.9), (s * 0.42, 0.05, 1.2), (s * 0.36, 0.5, 0.6), (s * 0.36, 0.2, 0.08)],
               [0.12, 0.1, 0.06, 0.05], "ivory", 7)
        for toe in (-0.15, 0, 0.15):
            b.tube([(s * 0.36, 0.2, 0.08), (s * 0.36 + toe, -0.18, 0.04)], [0.045, 0.01], "ivory", 5)
        b.tube([(s * 0.2, -0.5, 2.2), (s * 0.3, -0.75, 1.95), (s * 0.25, -0.95, 2.05)], [0.04, 0.03, 0.01], "ivory", 5)
        b.ball((s * 0.17, -1.35, 3.38), (0.04, 0.08, 0.07), "hair", 1)
    b.loft([[(-w, y, z0), (w, y, z0), (w * 0.8, y, z1), (-w * 0.8, y, z1)]
            for y, w, z0, z1 in ((-1.0, 0.2, 3.05, 3.5), (-1.5, 0.22, 3.0, 3.5), (-2.1, 0.12, 2.98, 3.25))], "ivory")
    b.loft([[(-w, y, z - 0.07), (w, y, z - 0.07), (w, y, z + 0.05), (-w, y, z + 0.05)]
            for y, w, z in ((-1.05, 0.17, 2.95), (-1.5, 0.17, 2.75), (-2.0, 0.09, 2.6))], "ivory")
    for k in range(7):
        for s in (-1, 1):
            b.tube([(s * 0.14, -1.35 - 0.1 * k, 3.02), (s * 0.14, -1.35 - 0.1 * k, 2.88)], [0.03, 0.003], "foam", 4)
    b.tube([(0, 0.3, 0), (0, 0.3, 2.0)], [0.03, 0.03], "iron", 6)
    return b


def skull_stand():
    b = Builder()
    b.box((0.8, 0.8, 0.9), (0, 0, 0.45), "fur_dark", taper=0.85)
    b.ball((0, 0.1, 1.2), (0.3, 0.35, 0.28), "ivory", 1)
    b.box((0.34, 0.5, 0.26), (0, -0.28, 1.12), "ivory", rot=(0.1, 0, 0))
    for s in (-1, 1):
        b.tube([(s * 0.18, -0.05, 1.38), (s * 0.28, -0.35, 1.65)], [0.07, 0.005], "ivory", 6)
        b.ball((s * 0.2, -0.16, 1.25), (0.06, 0.08, 0.07), "hair", 1)
    b.tube([(0, -0.45, 1.22), (0, -0.55, 1.5)], [0.06, 0.005], "ivory", 6)
    return b


def nest():
    b = Builder()
    for k in range(14):
        a = math.tau * k / 14
        b.tube([(0.5 * math.cos(a), 0.5 * math.sin(a), 0.1), (0.55 * math.cos(a + 0.9), 0.55 * math.sin(a + 0.9), 0.3)],
               [0.08, 0.06], "fur", 5)
    b.lathe([(0.5, 0), (0.5, 0.16)], color="dirt", sides=12)
    for x, y, h in ((-0.18, 0.1, 0.34), (0.2, 0.12, 0.3), (0.0, -0.2, 0.42)):
        b.ball((x, y, 0.2 + h * 0.6), (0.17, 0.17, h * 0.75), "ivory", 1)
    b.box((0.4, 0.05, 0.2), (0, -0.62, 0.15), "gold")
    return b


def ranger():
    b = Builder()
    figure(b, {"elbowR": (-0.36, -0.1, 1.2), "handR": (-0.22, -0.34, 1.28)}, "skin", "cloth", "fur")
    b.lathe([(0.3, 1.74), (0.28, 1.77), (0.13, 1.78), (0.11, 1.9), (0.02, 1.92)], (0, -0.02, 0), "fur", 10)
    b.tube([(-0.22, -0.36, 1.28), (-0.22, -0.5, 1.45)], [0.03, 0.03], "iron", 6)
    b.box((0.3, 0.16, 0.4), (0, 0.18, 1.3), "pine")
    return b


# ---------------------------------------------------------------- aviation

def biplane():
    b = Builder()
    b.loft([[(0.36 * r * math.cos(math.tau * k / 8), y, 1.35 + 0.4 * r * math.sin(math.tau * k / 8)) for k in range(8)]
            for y, r in ((-1.6, 0.85), (-1.3, 1.0), (0.2, 1.0), (2.0, 0.25))], "red")
    for z, y in ((1.05, -0.75), (2.15, -0.85)):
        b.box((4.6, 0.85, 0.07), (0, y, z), "cloth")
    for s in (-1, 1):
        for x in (0.7, 1.9):
            b.tube([(s * x, -0.8, 1.05), (s * x, -0.85, 2.15)], [0.03, 0.03], "fur", 5)
        b.tube([(s * 0.2, -0.9, 1.0), (s * 0.5, -0.9, 0.35)], [0.035, 0.035], "iron", 5)
        wheel(b, (s * 0.55, -0.9, 0.35), 0.27, 0.07, "hair", "iron", 5)
    b.box((1.5, 0.45, 0.05), (0, 1.8, 1.45), "cloth")
    b.box((0.05, 0.5, 0.6), (0, 1.85, 1.75), "red")
    b.tube([(0, -1.6, 1.35), (0, -1.8, 1.35)], [0.12, 0.06], "iron", 8)
    b.box((0.16, 0.05, 1.7), (0, -1.75, 1.35), "fur", rot=(0, 0.5, 0))
    b.ball((0, 0.1, 1.85), (0.14, 0.15, 0.17), "fur_dark", 1)
    return b


def pilot():
    b = Builder()
    figure(b, {"elbowL": (0.42, 0.04, 1.2), "handL": (0.2, -0.12, 1.0)}, "skin", "fur", "cloth")
    b.ball((0, 0.0, 1.73), (0.115, 0.125, 0.12), "fur_dark", 1)
    for s in (-1, 1):
        b.tube([(s * 0.045, -0.11, 1.75), (s * 0.045, -0.15, 1.75)], [0.045, 0.04], "gold", 7)
    b.tube([(0, 0.0, 1.5), (0.1, 0.16, 1.45), (0.18, 0.32, 1.1)], [0.1, 0.06, 0.05], "ivory", 6)
    return b


def propeller_stand():
    b = Builder()
    b.box((0.7, 0.6, 0.15), (0, 0, 0.075), "fur_dark")
    b.tube([(0, 0.05, 0.1), (0, 0.05, 1.3)], [0.08, 0.06], "iron", 8)
    b.tube([(0, 0.1, 1.3), (0, -0.2, 1.3)], [0.14, 0.06], "gold", 8)
    for s in (-1, 1):
        b.box((0.17, 0.05, 1.0), (0, -0.08, 1.3 + s * 0.52), "fur", rot=(0, 0, s * 0.35), taper=1.25)
    return b


def crate():
    b = Builder()
    b.box((0.9, 0.8, 0.8), (0, 0, 0.4), "fur")
    for z in (0.06, 0.74):
        b.box((0.96, 0.86, 0.1), (0, 0, z), "fur_dark")
    b.box((0.1, 0.06, 0.9), (0, -0.41, 0.4), "fur_dark", rot=(0, 0.8, 0))
    b.box((0.6, 0.5, 0.5), (0.05, 0.05, 1.05), "fur", rot=(0, 0, 0.3))
    return b


# ---------------------------------------------------------------- automobile

def car():
    b = Builder()
    b.box((1.2, 3.4, 0.35), (0, 0, 0.65), "red")
    b.box((0.85, 1.2, 0.4), (0, -1.0, 0.98), "red", taper=0.85)
    b.box((0.7, 0.08, 0.5), (0, -1.65, 0.95), "gold")
    b.box((1.15, 1.2, 0.35), (0, 0.5, 0.98), "red")
    b.box((1.0, 0.45, 0.2), (0, 0.4, 1.15), "fur")
    b.box((1.0, 0.15, 0.5), (0, 0.7, 1.3), "fur")
    b.box((1.25, 1.6, 0.07), (0, 0.45, 2.1), "hair")
    b.box((1.1, 0.04, 0.5), (0, -0.35, 1.45), "moon")
    for s in (-1, 1):
        for y in (-1.15, 1.15):
            wheel(b, (s * 0.72, y, 0.42), 0.36, 0.08, "hair", "ivory", 10)
            b.box((0.28, 0.95, 0.06), (s * 0.72, y, 0.9), "hair")
        b.tube([(s * 0.42, -1.6, 1.0), (s * 0.42, -1.78, 1.0)], [0.08, 0.14], "gold", 8)
        for y in (-0.3, 1.2):
            b.tube([(s * 0.55, y, 1.1), (s * 0.55, y, 2.1)], [0.025, 0.025], "iron", 5)
    return b


def gas_pump():
    b = Builder()
    b.box((0.6, 0.5, 0.15), (0, 0, 0.075), "iron")
    b.box((0.5, 0.4, 1.3), (0, 0, 0.8), "red", taper=0.9)
    b.box((0.34, 0.05, 0.4), (0, -0.19, 1.1), "ivory")
    b.tube([(0, -0.1, 1.72), (0, 0.1, 1.72)], [0.24, 0.24], "ivory", 12)
    b.tube([(0.25, 0, 1.2), (0.42, -0.05, 0.8), (0.36, -0.1, 0.5), (0.27, -0.12, 0.85)], [0.035] * 4, "hair", 6)
    return b


def mechanic():
    b = Builder()
    figure(b, {"elbowR": (-0.38, -0.05, 1.2), "handR": (-0.3, -0.3, 1.3), "elbowL": (0.4, 0.05, 1.2),
               "handL": (0.2, -0.1, 1.0)}, "skin", "navy", "navy")
    b.ball((0, 0.0, 1.76), (0.11, 0.12, 0.08), "red", 1)
    b.box((0.16, 0.14, 0.02), (0, -0.16, 1.75), "red")
    b.box((0.05, 0.05, 0.45), (-0.3, -0.34, 1.45), "rock", rot=(0.4, 0, 0))
    return b


def tyre_stack():
    b = Builder()
    for k in range(4):
        x = 0.04 * (-1) ** k
        b.lathe([(0.3, 0.26 * k), (0.42, 0.26 * k + 0.05), (0.42, 0.26 * k + 0.2), (0.3, 0.26 * k + 0.25)], (x, 0, 0), "hair", 14)
    b.box((0.5, 0.05, 0.24), (0, -0.43, 0.65), "gold")
    return b


# ---------------------------------------------------------------- arctic

def igloo():
    b = Builder()
    b.box((4.0, 3.0, 0.1), (0, 0, 0.05), "foam")
    b.lathe([(1.35 * math.cos(a), 0.1 + 1.7 * math.sin(a)) for a in (math.pi / 2 * k / 7 * 0.98 for k in range(8))],
            (0, 0.3, 0), lambda c: "ivory" if (round(c.x * 3) + round(c.z * 4)) % 2 else "foam", 14)
    b.tube([(0, -0.8, 0.45), (0, -1.45, 0.45)], [0.62, 0.62], "foam", 12)
    b.tube([(0, -1.44, 0.45), (0, -1.48, 0.45)], [0.45, 0.45], "hair", 12)
    rng = random.Random(3)
    for x, y in ((-1.6, -0.9), (1.6, -1.0), (1.7, 0.9), (-1.7, 1.0)):
        b.box((0.4, 0.35, 1.0), (x, y, 0.45), "moon", rot=(rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 0), taper=0.3)
    return b


def penguin():
    b = Builder()
    b.ball((0, 0, 0.75), (0.34, 0.3, 0.62), "hair", 2)
    b.ball((0, -0.08, 0.7), (0.26, 0.26, 0.5), "ivory", 2)
    b.ball((0, -0.02, 1.4), (0.2, 0.2, 0.2), "hair", 2)
    b.tube([(0, -0.16, 1.4), (0, -0.4, 1.36)], [0.07, 0.01], "gold", 6)
    for s in (-1, 1):
        b.box((0.06, 0.26, 0.75), (s * 0.38, 0, 0.8), "hair", rot=(0, s * -0.2, 0))
        b.box((0.2, 0.36, 0.08), (s * 0.15, -0.12, 0.04), "gold")
        b.ball((s * 0.09, -0.17, 1.46), (0.035, 0.03, 0.035), "ivory", 1)
    return b


def polar_explorer():
    b = Builder()
    figure(b, {"elbowR": (-0.4, -0.06, 1.25), "handR": (-0.36, -0.3, 1.25)}, "skin", "red", "navy")
    b.tube([(0, 0, 0.8), (0, 0, 1.2), (0, 0, 1.5)], [0.27, 0.26, 0.17], "red", 9)
    b.ball((0, 0.03, 1.7), (0.17, 0.15, 0.18), "fur", 1)
    b.ball((0, -0.06, 1.68), (0.09, 0.1, 0.12), "skin", 1)
    b.tube([(-0.36, -0.32, 0), (-0.36, -0.32, 2.2)], [0.025, 0.025], "fur", 5)
    b.box((0.5, 0.03, 0.35), (-0.1, -0.32, 2.0), "gold")
    return b


def snowman():
    b = Builder()
    for z, r in ((0.4, 0.45), (1.0, 0.33), (1.46, 0.23)):
        b.ball((0, 0, z), (r, r, r * 0.92), "ivory", 2)
    b.tube([(0, -0.2, 1.47), (0, -0.48, 1.45)], [0.05, 0.005], "red", 6)
    b.lathe([(0.3, 1.62), (0.3, 1.66), (0.18, 1.66), (0.18, 1.95)], color="hair", sides=10)
    for s in (-1, 1):
        b.ball((s * 0.08, -0.2, 1.54), (0.03, 0.03, 0.03), "hair", 1)
        b.tube([(s * 0.28, 0, 1.1), (s * 0.7, -0.1, 1.35)], [0.03, 0.015], "fur", 5)
    for z in (0.85, 1.0, 1.15):
        b.ball((0, -0.32, z), (0.035, 0.035, 0.035), "hair", 1)
    return b


# ---------------------------------------------------------------- maya

def step_pyramid():
    b = Builder()
    for k in range(5):
        s = 3.2 - 0.52 * k
        b.box((s, s * 0.9, 0.46), (0, 0, 0.23 + 0.46 * k), "rock" if k % 2 else "dirt")
    b.box((0.8, 0.7, 0.75), (0, 0, 2.65), "cloth")
    b.box((0.35, 0.1, 0.5), (0, -0.34, 2.52), "hair")
    b.box((1.0, 0.9, 0.15), (0, 0, 3.1), "red")
    for k in range(10):
        b.box((0.7, 0.14, 0.23 * (k + 1)), (0, -1.72 + 0.13 * k, 0.115 * (k + 1)), "cloth")
    return b


def totem():
    b = Builder()
    for k, color in enumerate(("red", "pine", "navy", "gold")):
        z = 0.3 + 0.55 * k
        b.box((0.55, 0.5, 0.55), (0, 0, z), color, taper=0.92)
        b.box((0.3, 0.06, 0.1), (0, -0.27, z - 0.12), "hair")
        b.tube([(0, -0.22, z + 0.06), (0, -0.4, z - 0.02)], [0.07, 0.03], "ivory", 5)
        for s in (-1, 1):
            b.ball((s * 0.14, -0.25, z + 0.12), (0.07, 0.04, 0.07), "ivory", 1)
    for s in (-1, 1):
        b.box((0.7, 0.08, 0.3), (s * 0.55, 0.05, 1.95), "red", rot=(0, s * -0.3, 0))
    return b


def stone_head():
    b = Builder()
    b.box((0.9, 0.8, 0.2), (0, 0, 0.1), "dirt")
    b.box((0.75, 0.65, 1.3), (0, 0, 0.85), "rock", taper=0.85)
    b.box((0.7, 0.2, 0.16), (0, -0.28, 1.22), "rock")
    b.box((0.18, 0.28, 0.45), (0, -0.36, 0.98), "rock", taper=0.7)
    b.box((0.4, 0.12, 0.1), (0, -0.33, 0.62), "dirt")
    for s in (-1, 1):
        b.box((0.16, 0.06, 0.1), (s * 0.2, -0.31, 1.08), "hair")
        b.box((0.1, 0.25, 0.5), (s * 0.4, 0, 0.95), "rock")
    return b


def jaguar_warrior():
    b = Builder()
    figure(b, {"elbowL": (0.36, -0.1, 1.25), "handL": (0.28, -0.35, 1.2)}, "skin", "gold", "skin")
    b.lathe([(0.19, 1.0), (0.24, 0.7)], color="red", sides=8)
    b.ball((0, 0.02, 1.76), (0.15, 0.17, 0.14), "gold", 1)
    for k in range(7):
        a = math.pi * (k + 0.5) / 7
        b.tube([(0.1 * math.cos(a), 0.08, 1.8), (0.42 * math.cos(a), 0.14, 1.85 + 0.4 * math.sin(a))], [0.04, 0.05], "pine", 4, 0.4)
    b.loft([[(0.28 + 0.3 * math.cos(math.tau * k / 10), y, 1.2 + 0.3 * math.sin(math.tau * k / 10)) for k in range(10)]
            for y in (-0.42, -0.37)], "sea")
    return b


# ---------------------------------------------------------------- music

def piano():
    b = Builder()
    outline = [(-0.95, -0.9), (0.95, -0.9), (0.95, 0.3), (0.6, 0.8), (0.1, 1.2), (-0.4, 1.6), (-0.95, 1.6)]
    b.loft([[(x, y, z) for x, y in outline] for z in (0.85, 1.2)], "hair")
    b.loft([[(-0.95, y, 1.2 + (0.95 + x) * 0.75), (-0.95, y, 1.25 + (0.95 + x) * 0.75),
             (x, y, 1.25 + (0.95 + x) * 0.75), (x, y, 1.2 + (0.95 + x) * 0.75)]
            for x, y in ((0.95, -0.5), (0.95, 0.3), (0.1, 1.2), (-0.4, 1.6))], "hair")
    b.box((1.8, 0.3, 0.14), (0, -1.05, 0.92), "hair")
    b.box((1.6, 0.22, 0.04), (0, -1.06, 1.01), "ivory")
    for k in range(14):
        if k % 7 not in (2, 6):
            b.box((0.05, 0.13, 0.04), (-0.7 + k * 0.11, -1.0, 1.04), "hair")
    for x, y in ((-0.8, -0.7), (0.8, -0.7), (-0.5, 1.3)):
        b.tube([(x, y, 0), (x, y, 0.86)], [0.05, 0.09], "hair", 8)
    b.box((0.9, 0.4, 0.1), (0, -1.75, 0.52), "red")
    for s in (-1, 1):
        b.box((0.07, 0.35, 0.48), (s * 0.38, -1.75, 0.24), "hair")
    return b


def harp():
    b = Builder()
    b.box((0.45, 0.8, 0.15), (0, 0, 0.075), "gold")
    b.tube([(0, -0.35, 0.1), (0, -0.35, 1.85)], [0.07, 0.05], "gold", 8)
    b.tube([(0, 0.3, 0.12), (0, 0.5, 1.45)], [0.15, 0.06], "fur", 8)
    b.tube([(0, -0.35, 1.85), (0, -0.1, 1.95), (0, 0.15, 1.65), (0, 0.5, 1.45)], [0.07, 0.07, 0.06, 0.06], "gold", 8)
    for k in range(7):
        y = -0.25 + 0.1 * k
        b.tube([(0, y, 1.85 - 0.05 * k), (0, 0.32 + 0.02 * k, 0.25 + 0.17 * k)], [0.008, 0.008], "ivory", 3)
    return b


def double_bass():
    b = Builder()
    def body(grow, y0, y1, color):
        outline = [(0.2, 0.2), (0.4, 0.35), (0.38, 0.62), (0.24, 0.8), (0.32, 1.05), (0.2, 1.25), (0.06, 1.3)]
        ring = [(x * grow, z) for x, z in outline] + [(-x * grow, z) for x, z in reversed(outline)]
        b.loft([[(x, y, z) for x, z in ring] for y in (y0, y1)], color)
    body(1.0, -0.14, 0.14, "fur")
    b.box((0.09, 0.07, 1.1), (0, -0.18, 1.45), "hair")
    b.box((0.12, 0.12, 0.2), (0, -0.16, 2.05), "fur_dark")
    b.box((0.22, 0.06, 0.1), (0, -0.18, 0.6), "ivory")
    for s in (-1, 1):
        b.box((0.03, 0.02, 0.25), (s * 0.16, -0.15, 0.7), "hair")
    b.tube([(0, 0, 0), (0, 0, 0.25)], [0.02, 0.03], "iron", 5)
    b.box((0.5, 0.4, 0.05), (0, 0, 0.025), "hair")
    return b


def conductor():
    b = Builder()
    figure(b, {"elbowR": (-0.46, -0.08, 1.42), "handR": (-0.44, -0.3, 1.68), "elbowL": (0.46, -0.08, 1.36),
               "handL": (0.46, -0.34, 1.45)}, "skin", "hair", "hair")
    b.box((0.14, 0.03, 0.3), (0, -0.135, 1.34), "ivory")
    b.ball((0, 0.02, 1.76), (0.12, 0.13, 0.1), "rock", 1)
    b.tube([(-0.44, -0.32, 1.7), (-0.3, -0.6, 1.95)], [0.012, 0.006], "ivory", 4)
    for s in (-1, 1):
        b.box((0.13, 0.04, 0.5), (s * 0.1, 0.12, 0.8), "hair", taper=1.3)
    return b


# ---------------------------------------------------------------- clockwork

def great_clock():
    b = Builder()
    box_legs(b, 1.2, 0.35, 1.2, 0.14, "fur_dark")
    b.box((2.7, 0.9, 0.12), (0, 0, 1.2), "fur_dark")
    for center, radius, teeth, color in (((0, 0, 2.4), 1.05, 18, "gold"), ((-1.25, 0.2, 1.95), 0.5, 10, "iron"),
                                         ((1.2, 0.2, 3.0), 0.55, 11, "red"), ((1.15, -0.2, 1.8), 0.4, 8, "gold")):
        gear(b, center, radius, teeth, color)
    b.loft([[(0.72 * math.cos(math.tau * k / 20), y, 2.4 + 0.72 * math.sin(math.tau * k / 20)) for k in range(20)]
            for y in (-0.2, -0.12)], "ivory")
    for angle, length in ((0.5, 0.6), (-1.1, 0.42)):
        b.box((0.06, 0.03, length), (math.sin(angle) * length / 2, -0.23, 2.4 + math.cos(angle) * length / 2), "hair", rot=(0, angle, 0))
    b.tube([(0, 0, 1.3), (0, 0, 0.45)], [0.025, 0.025], "gold", 5)
    b.ball((0, 0, 0.4), (0.22, 0.08, 0.22), "gold", 2)
    return b


def grandfather_clock():
    b = Builder()
    b.box((0.66, 0.46, 0.35), (0, 0, 0.175), "fur_dark")
    b.box((0.46, 0.36, 1.1), (0, 0, 0.9), "fur_dark")
    b.box((0.3, 0.04, 0.8), (0, -0.18, 0.92), "moon")
    b.ball((0, -0.2, 0.75), (0.09, 0.03, 0.09), "gold", 1)
    b.box((0.62, 0.44, 0.6), (0, 0, 1.72), "fur_dark")
    b.tube([(0, -0.2, 1.72), (0, -0.25, 1.72)], [0.23, 0.23], "ivory", 14)
    b.box((0.03, 0.03, 0.19), (0, -0.26, 1.8), "hair")
    b.box((0.14, 0.03, 0.03), (0.06, -0.26, 1.72), "hair")
    b.box((0.66, 0.46, 0.2), (0, 0, 2.1), "fur_dark", taper=0.4)
    return b


def automaton():
    b = Builder()
    figure(b, {"elbowR": (-0.42, 0, 1.4), "handR": (-0.42, -0.26, 1.42)}, "gold", "iron", "gold")
    b.box((0.4, 0.28, 0.42), (0, 0, 1.26), "gold", taper=1.15)
    gear(b, (0, -0.17, 1.27), 0.13, 8, "red", 0.05)
    b.lathe([(0.1, 1.54), (0.14, 1.62), (0.14, 1.8), (0.02, 1.88)], (0, -0.02, 0), "gold", 8)
    for s in (-1, 1):
        b.tube([(s * 0.055, -0.13, 1.71), (s * 0.055, -0.17, 1.71)], [0.035, 0.035], "sea", 7)
    b.tube([(0, 0.15, 1.3), (0, 0.34, 1.3)], [0.03, 0.03], "iron", 5)
    b.box((0.3, 0.04, 0.12), (0, 0.36, 1.3), "iron")
    return b


def gear_pile():
    b = Builder()
    b.box((1.0, 0.6, 0.12), (0, 0, 0.06), "fur_dark")
    gear(b, (-0.12, 0.05, 0.75), 0.62, 12, "gold")
    gear(b, (0.4, -0.14, 0.48), 0.36, 9, "iron")
    gear(b, (0.18, 0.2, 1.35), 0.3, 8, "red")
    return b


# ---------------------------------------------------------------- botanical

def fountain():
    b = Builder()
    b.lathe([(1.5, 0), (1.5, 0.5), (1.35, 0.5), (1.3, 0.35)], color="ivory", sides=16)
    b.lathe([(1.32, 0.36), (1.32, 0.42)], color="sea", sides=16)
    b.lathe([(0.25, 0.3), (0.16, 0.6), (0.16, 1.2), (0.7, 1.45), (0.72, 1.52)], color="ivory", sides=14)
    b.lathe([(0.64, 1.5), (0.64, 1.55)], color="sea", sides=14)
    b.lathe([(0.1, 1.5), (0.08, 1.95), (0.34, 2.1), (0.35, 2.16)], color="ivory", sides=12)
    for k in range(8):
        a = math.tau * k / 8
        c, s = math.cos(a), math.sin(a)
        b.tube([(0, 0, 2.15), (0.25 * c, 0.25 * s, 2.5), (0.55 * c, 0.55 * s, 1.55)], [0.05, 0.035, 0.02], "foam", 4)
        b.tube([(0.66 * c, 0.66 * s, 1.5), (0.95 * c, 0.95 * s, 1.2), (1.05 * c, 1.05 * s, 0.4)], [0.04, 0.035, 0.02], "foam", 4)
    return b


def topiary():
    """Clipped hedge in the shape of a sitting rabbit."""
    b = Builder()
    b.box((0.8, 0.8, 0.45), (0, 0, 0.225), "ivory", taper=1.08)
    b.ball((0, 0.06, 0.85), (0.36, 0.38, 0.46), "pine", 2)
    b.ball((0, -0.12, 1.42), (0.24, 0.26, 0.24), "pine", 2)
    for s in (-1, 1):
        b.tube([(s * 0.09, -0.06, 1.55), (s * 0.14, 0.0, 2.05)], [0.07, 0.05], "pine", 6)
        b.ball((s * 0.18, -0.32, 0.58), (0.1, 0.18, 0.12), "pine", 1)
    b.ball((0, -0.37, 1.42), (0.05, 0.04, 0.04), "red", 1)
    return b


def gardener():
    b = Builder()
    figure(b, {"elbowR": (-0.36, -0.1, 1.2), "handR": (-0.32, -0.36, 1.1)}, "skin", "sea", "fur")
    b.lathe([(0.34, 1.73), (0.32, 1.76), (0.14, 1.78), (0.1, 1.9)], (0, -0.02, 0), "cloth", 12)
    b.box((0.34, 0.03, 0.55), (0, -0.16, 1.0), "pine")
    b.lathe([(0.13, 0.75), (0.14, 1.0)], (-0.32, -0.4, 0), "rock", 9)
    b.tube([(-0.32, -0.5, 0.8), (-0.32, -0.78, 1.02)], [0.035, 0.05], "rock", 6)
    return b


# ---------------------------------------------------------------- chess

def chess_piece(color, profile, head):
    b = Builder()
    b.lathe([(0.42, 0), (0.42, 0.12), (0.34, 0.2), (0.22, 0.35)] + profile, color=color, sides=12)
    head(b, color)
    b.box((0.3, 0.05, 0.12), (0, -0.4, 0.1), "gold")        # nameplate marks the front
    return b


def chess_king():
    b = Builder()
    for i in range(8):
        for j in range(6):
            b.box((0.46, 0.46, 0.1), (-1.61 + 0.46 * i, -1.15 + 0.46 * j, 0.05), "ivory" if (i + j) % 2 else "hair")
    for x, color in ((-0.8, "ivory"), (0.8, "hair")):
        b.lathe([(0.55, 0.1), (0.55, 0.3), (0.4, 0.45), (0.24, 0.8), (0.2, 1.7), (0.4, 1.8), (0.24, 1.95), (0.36, 2.5), (0.1, 2.65)],
                (x, 0, 0), color, 14)
        b.box((0.1, 0.1, 0.45), (x, 0, 2.85), "gold")
        b.box((0.32, 0.1, 0.1), (x, 0, 2.9), "gold")
    return b


def rook():
    def head(b, color):
        for k in range(6):
            a = math.tau * k / 6
            b.box((0.16, 0.16, 0.18), (0.24 * math.cos(a), 0.24 * math.sin(a), 1.55), color, rot=(0, 0, a))
    return chess_piece("ivory", [(0.2, 1.1), (0.34, 1.25), (0.34, 1.48)], head)


def bishop():
    def head(b, color):
        b.ball((0, 0, 1.5), (0.2, 0.2, 0.28), color, 2)
        b.ball((0, 0, 1.82), (0.06, 0.06, 0.06), color, 1)
        b.box((0.05, 0.2, 0.2), (0.06, -0.14, 1.6), "gold", rot=(0, 0.5, 0))
    return chess_piece("hair", [(0.14, 1.1), (0.27, 1.18), (0.14, 1.26)], head)


def knight_piece():
    def head(b, color):
        b.loft([[(-w, y, z0), (w, y, z0), (w, y1, z1), (-w, y1, z1)]
                for w, y, z0, y1, z1 in ((0.16, -0.18, 0.75, 0.24, 0.7), (0.17, -0.1, 1.15, 0.28, 1.2), (0.14, -0.24, 1.35, 0.14, 1.62))], color)
        b.box((0.24, 0.5, 0.26), (0, -0.28, 1.42), color, rot=(0.45, 0, 0), taper=0.8)
        for s in (-1, 1):
            b.box((0.07, 0.07, 0.2), (s * 0.08, 0.06, 1.7), color, taper=0.2)
    return chess_piece("ivory", [(0.22, 0.75)], head)


def pawn():
    return chess_piece("hair", [(0.13, 0.95), (0.25, 1.0), (0.12, 1.08)],
                       lambda b, color: b.ball((0, 0, 1.28), (0.24, 0.24, 0.24), color, 2))


# ---------------------------------------------------------------- western

def wagon():
    b = Builder()
    b.box((1.3, 2.7, 0.5), (0, 0, 0.95), "fur")
    rings = []
    for y, lift in ((-1.5, 0.12), (-0.7, 0), (0.0, 0.05), (0.7, 0), (1.5, 0.12)):
        arc = [(0.75 * math.cos(math.pi * k / 10), y, 1.25 + (1.15 + lift) * math.sin(math.pi * k / 10)) for k in range(11)]
        rings.append(arc + [(x * 0.94, y, 1.25 + (z - 1.25) * 0.94) for x, y, z in reversed(arc)])
    b.loft(rings, "cloth")
    for s in (-1, 1):
        wheel(b, (s * 0.8, -0.95, 0.48), 0.44, 0.05, "fur_dark", "fur_dark", 10)
        wheel(b, (s * 0.8, 0.95, 0.58), 0.54, 0.05, "fur_dark", "fur_dark", 10)
    b.tube([(0, -1.3, 0.7), (0, -2.2, 0.45)], [0.05, 0.04], "fur_dark", 6)
    b.box((1.1, 0.35, 0.08), (0, -1.45, 1.3), "fur_dark")
    return b


def cowboy():
    b = Builder()
    figure(b, {"elbowR": (-0.4, 0.06, 1.18), "handR": (-0.24, -0.1, 0.98), "elbowL": (0.4, 0.06, 1.18),
               "handL": (0.24, -0.1, 0.98), "footL": (0.2, 0, 0.07), "footR": (-0.2, 0, 0.07)}, "skin", "red", "navy")
    b.lathe([(0.32, 1.78), (0.3, 1.75), (0.14, 1.77), (0.13, 1.92), (0.05, 1.95)], (0, -0.02, 0), "fur", 12)
    b.lathe([(0.19, 0.94), (0.19, 1.02)], color="fur_dark", sides=9)
    b.box((0.09, 0.04, 0.08), (0, -0.14, 0.98), "gold")
    b.box((0.36, 0.06, 0.45), (0, -0.1, 1.26), "fur_dark", taper=0.9)
    return b


def cactus():
    b = Builder()
    b.box((0.8, 0.6, 0.3), (0, 0, 0.15), "dirt")
    b.box((0.34, 0.04, 0.14), (0, -0.31, 0.17), "gold")
    b.tube([(0, 0, 0.2), (0, 0, 1.0), (0, 0, 1.85), (0, 0, 2.0)], [0.17, 0.2, 0.17, 0.05], "pine", 8)
    for s, z in ((-1, 0.9), (1, 1.15)):
        b.tube([(0, 0, z), (s * 0.42, 0, z), (s * 0.48, 0, z + 0.15), (s * 0.48, 0, z + 0.6)], [0.1, 0.11, 0.11, 0.07], "pine", 7)
    b.ball((0, 0, 2.02), (0.08, 0.08, 0.06), "red", 1)
    return b


def barrels():
    b = Builder()
    profile = [(0.25, 0), (0.33, 0.25), (0.34, 0.45), (0.33, 0.62), (0.25, 0.88)]
    for x, y, z in ((-0.33, 0.05, 0), (0.35, 0.05, 0), (0, 0.05, 0.88)):
        b.lathe([(r, z + h) for r, h in profile], (x, y, 0), "fur", 12)
        for h in (0.2, 0.68):
            b.lathe([(0.345, z + h), (0.345, z + h + 0.06)], (x, y, 0), "iron", 12)
    b.box((0.5, 0.05, 0.3), (0, -0.32, 1.32), "red")
    return b


# ---------------------------------------------------------------- crystals

def cluster(b, seed, count, spread, height, colors, z=0.0):
    rng = random.Random(seed)
    for k in range(count):
        a, r = rng.uniform(0, math.tau), spread * math.sqrt(k / count)
        h, w = height * rng.uniform(0.6, 1.1) * (1 - 0.5 * r / max(spread, 0.01)), rng.uniform(0.1, 0.22) * height / 2
        x, y = r * math.cos(a), r * math.sin(a)
        lean = 0.35 * h
        dx, dy = lean * math.cos(a) * r / spread, lean * math.sin(a) * r / spread
        b.tube([(x, y, z), (x + dx * 0.8, y + dy * 0.8, z + h * 0.8), (x + dx, y + dy, z + h)], [w, w, 0.01], colors[k % len(colors)], 6)


def geode():
    b = Builder()
    b.ball((0, 0, 0.2), (1.5, 1.1, 0.45), "rock", 2, jitter=random.Random(5))
    cluster(b, 8, 18, 1.0, 3.0, ("moon", "sea", "foam"), 0.2)
    return b


def crystal_spire():
    b = Builder()
    b.box((0.9, 0.8, 0.25), (0, 0, 0.125), "fur_dark")
    b.box((0.4, 0.04, 0.14), (0, -0.41, 0.13), "gold")
    cluster(b, 21, 7, 0.25, 1.7, ("red", "moon"), 0.2)
    return b


def globe():
    b = Builder()
    b.lathe([(0.36, 0), (0.3, 0.1), (0.07, 0.18), (0.07, 0.7)], color="fur_dark", sides=10)
    b.ball((0, 0, 1.2), (0.45, 0.45, 0.45), lambda c: "pine" if math.sin(c.x * 9 + c.z * 5) + math.cos(c.y * 8) > 0.5 else "sea", 3)
    b.tube([(0, 0.0, 0.68), (0.52, 0, 1.0), (0.48, 0, 1.45), (0, 0, 1.74)], [0.03] * 4, "gold", 6)
    b.box((0.3, 0.05, 0.12), (0, -0.32, 0.12), "gold")
    return b


def miner():
    b = Builder()
    figure(b, {"elbowR": (-0.4, -0.02, 1.3), "handR": (-0.26, -0.26, 1.4), "elbowL": (0.36, -0.06, 1.1),
               "handL": (0.1, -0.28, 1.02)}, "skin", "cloth", "navy")
    b.lathe([(0.17, 1.74), (0.14, 1.78), (0.11, 1.88), (0.02, 1.92)], (0, -0.02, 0), "gold", 10)
    b.tube([(0, -0.14, 1.82), (0, -0.2, 1.82)], [0.045, 0.05], "foam", 7)
    b.tube([(0.2, -0.28, 0.9), (-0.42, -0.28, 1.65)], [0.025, 0.025], "fur", 5)
    b.tube([(-0.7, -0.28, 1.45), (-0.42, -0.28, 1.66), (-0.12, -0.28, 1.9)], [0.01, 0.05, 0.01], "iron", 5)
    return b


# ---------------------------------------------------------------- rooms

# name: (centrepiece, plinth size, corner and west-wall props, material)
EXHIBITS = {
    "Egypt": (sphinx, (3.2, 4.8), [sarcophagus, anubis, obelisk, sarcophagus], "Palette"),
    "Medieval": (throne, (3.4, 3.0), [suit_of_armor, weapon_rack, suit_of_armor, chest], "Palette"),
    "Space": (rocket, (4.4, 3.6), [astronaut, satellite, rover, astronaut], "Palette"),
    "Japan": (torii, (4.8, 2.0), [samurai, stone_lantern, samurai, bonsai], "Palette"),
    "Ruins": (temple, (4.6, 3.2), [athlete, broken_column, bust, amphora, broken_column], "Plaster"),
    "Jurassic": (rex, (3.0, 5.0), [skull_stand, nest, ranger, skull_stand], "Palette"),
    "Aviation": (biplane, (5.2, 4.6), [pilot, propeller_stand, crate, pilot], "Palette"),
    "Automobile": (car, (3.2, 4.6), [gas_pump, mechanic, tyre_stack, gas_pump], "Palette"),
    "Arctic": (igloo, (4.8, 3.8), [penguin, polar_explorer, penguin, snowman, penguin], "Palette"),
    "Maya": (step_pyramid, (4.2, 4.2), [totem, jaguar_warrior, stone_head, totem], "Palette"),
    "Music": (piano, (3.4, 4.6), [harp, conductor, double_bass, harp], "Palette"),
    "Clockwork": (great_clock, (4.4, 2.6), [grandfather_clock, automaton, gear_pile, grandfather_clock, automaton], "Palette"),
    "Botanical": (fountain, (3.8, 3.8), [topiary, gardener, potted_plant, topiary, potted_plant], "Palette"),
    "Chess": (chess_king, (4.4, 3.4), [rook, bishop, knight_piece, pawn, knight_piece], "Palette"),
    "Western": (wagon, (3.2, 5.0), [cowboy, cactus, barrels, cowboy], "Palette"),
    "Crystals": (geode, (4.2, 3.4), [crystal_spire, miner, globe, crystal_spire], "Palette"),
}


def build(name, location):
    centre, size, props, material = EXHIBITS[name]
    root = room(f"Room_{name}", location)
    plinth(root, size, BASE)
    finish(root, "Centrepiece", centre(), material, (0, 0, FLOOR + BASE), smooth=30 if material == "Plaster" else 0)
    for k, (make, (x, y, turn)) in enumerate(zip(props, SLOTS)):
        label = "".join(word.title() for word in make.__name__.split("_"))
        name, spot, angle = f"Prop{label}{k}_{turn}", (x, y, FLOOR), math.radians(turn)
        if make in (athlete, bust):
            statue(root, name, make(), spot, angle, 1.6 if make is bust else 1.1)
        else:
            finish(root, name, make(), material, spot, angle, smooth=30 if material == "Plaster" else 0)
    placard(root, (min(size[0] / 2 + 0.35, 2.3), -size[1] / 2 - 0.3, FLOOR))
    return root
