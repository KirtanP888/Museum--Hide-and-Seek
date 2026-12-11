"""The Celestial Engine: the atrium's permanent, turning centrepiece. Stands on the platform; Z = 0 is the platform's top.

Every part with a `spin` turns about the engine's heart on its own axis and at its own speed.
"""
import math

from mathutils import Matrix, Vector

from kit import TAU, Kit, polar

HEART = Vector((0, 0, 21.0))
TILT = 23.5
POLE = Matrix.Rotation(math.radians(TILT), 3, "X") @ Vector((0, 0, 1))


def engine():
    k = Kit("Centerpiece")
    # ------------------------------------------------ the stand
    k.use("MarbleGreen")
    k.lathe([(6.6, 0), (6.6, 0.8), (6.2, 1.1), (5.4, 1.3), (5.2, 1.6), (5.2, 4.0), (5.5, 4.2), (6.0, 4.5), (6.0, 5.0), (5.6, 5.2), (0.1, 5.2)], n=64)
    k.use("Brass")
    k.torus((0, 0, 1.45), 5.35, 0.18, n=64)
    k.torus((0, 0, 4.15), 5.4, 0.16, n=64)
    for i in range(12):                                  # plaques round the drum
        with k.at(rot=(0, 0, 30 * i)):
            k.box((0.12, 1.5, 1.6), (5.24, 0, 2.8), 0.04)
            k.torus((5.34, 0, 2.8), 0.45, 0.07, axis=(1, 0, 0), n=18, m=6)
    k.lathe([(4.2, 5.2), (3.2, 5.7), (1.6, 6.4), (1.1, 7.2), (1.3, 7.6), (0.9, 8.0)], n=40)
    k.use("Bronze")
    for i in range(6):                                   # great scrolls holding the horizon
        a = 60 * i + 30
        k.tube([polar(4.6, a, 5.1), polar(6.8, a, 6.0), polar(8.4, a, 8.6), polar(7.4, a, 11.6), polar(8.2, a, 14.8), polar(11.4, a, 17.4), polar(14.2, a, 19.6)],
               [0.7, 0.95, 0.85, 0.62, 0.6, 0.55, 0.5], 12, curve=6)
        k.tube([polar(4.9, a, 5.3), polar(5.4, a, 7.2), polar(6.9, a, 7.6), polar(7.3, a, 6.5), polar(6.3, a, 6.2)], [0.5, 0.45, 0.38, 0.3, 0.26], 10, curve=4)
        k.tube([polar(8.0, a, 12.4), polar(6.4, a, 14.2), polar(7.2, a, 15.8), polar(8.4, a, 15.0), polar(7.7, a, 14.2)], [0.42, 0.4, 0.32, 0.26, 0.2], 10, curve=4)
        for s in (-1, 1):                                # leaves at the knees
            k.tube([polar(8.3, a, 8.8), polar(9.6, a + s * 6, 10.4), polar(10.2, a + s * 9, 12.2)], [0.5, 0.42, 0.05], 8, curve=4, flat=0.4)
    k.use("Brass")
    for i in range(6):
        a = 60 * i + 30
        k.ball(polar(8.5, a, 8.6), 0.55, 12)
        k.ball(polar(6.75, a, 6.75), 0.5, 12)
        k.ball(polar(14.4, a, 19.9), 0.8, 12)
    k.band(HEART, 14.0, 15.6, 0.35, n=96)                # the horizon: a fixed ring with a scale
    k.torus(HEART + Vector((0, 0, 0.35)), 15.5, 0.16, n=96, m=6)
    k.torus(HEART + Vector((0, 0, 0.35)), 14.1, 0.16, n=96, m=6)
    k.use("PaintNavy")
    k.band(HEART + Vector((0, 0, 0.3)), 14.35, 15.25, 0.12, n=96)
    k.use("Gold")
    for i in range(72):
        with k.at(HEART + Vector((0, 0, 0.45)), (0, 0, 5 * i)):
            k.box((0.8 if i % 6 == 0 else 0.4, 0.1, 0.06), (14.8, 0, 0), 0)

    # ------------------------------------------------ the sphere
    east = Vector((1, 0, 0))
    with k.part("Cage", spin=(HEART, POLE, 7)):
        k.use("Brass")
        for i in range(4):
            a = math.radians(45 * i)
            normal = Matrix.Rotation(a, 3, POLE) @ east
            k.band(HEART, 12.9, 13.6, 0.28, normal, 96)
        k.band(HEART, 12.7, 13.75, 0.6, POLE, 96)
        for s, r in ((1, 5.2), (-1, 5.2), (1, 10.2), (-1, 10.2)):
            h = math.sqrt(13.2 ** 2 - r ** 2)
            k.torus(HEART + POLE * s * h, r, 0.2, POLE, n=72)
        k.use("Gold")
        for s in (-1, 1):
            with k.at(HEART):
                tip = POLE * s
                k.tube([tip * 12.8, tip * 14.0, tip * 14.6, tip * 15.2, tip * 17.4], [0.9, 0.95, 0.4, 0.55, 0.03], 12)
        k.use("PaintNavy")
        k.band(HEART, 12.65, 13.8, 0.36, POLE, 96)
    ecliptic = (Matrix.Rotation(math.radians(-38), 3, "Y") @ POLE).normalized()
    with k.part("Ecliptic", spin=(HEART, ecliptic, -11)):
        k.use("Gold")
        k.band(HEART, 11.2, 11.7, 1.15, ecliptic, 96)
        k.use("PaintNavy")
        k.band(HEART, 11.1, 11.8, 0.85, ecliptic, 96)
        turn = Vector((0, 0, 1)).rotation_difference(ecliptic).to_matrix()
        for i in range(12):                              # twelve medallions for the signs
            out = turn @ polar(1, 30 * i)
            k.use("Gold")
            k.torus(HEART + out * 11.85, 0.62, 0.12, out, n=20, m=6)
            k.ball(HEART + out * 11.85, 0.34, 10)
            k.ball(HEART + (turn @ polar(1, 30 * i + 15)) * 11.8, 0.2, 8)
    inner = (Matrix.Rotation(math.radians(62), 3, "Y") @ Vector((0.2, 0.3, 1))).normalized()
    with k.part("Colure", spin=(HEART, inner, 16)):
        k.use("Brass")
        k.band(HEART, 9.6, 10.2, 0.4, inner, 80)
        side = inner.cross(Vector((0, 0, 1))).normalized()
        k.band(HEART, 9.55, 10.25, 0.25, side, 80)
        k.use("GlassBlue")
        for i in range(8):
            out = Vector((0, 0, 1)).rotation_difference(inner).to_matrix() @ polar(1, 45 * i)
            k.ball(HEART + out * 10.25, 0.4, 10)

    # ------------------------------------------------ sun and planets
    with k.part("Sun", spin=(HEART, POLE, -9)):
        k.use("Glow")
        k.ball(HEART, 2.1, 28)
        k.use("Gold")
        turn = Vector((0, 0, 1)).rotation_difference(POLE).to_matrix()
        for i in range(16):
            out, across = turn @ polar(1, 22.5 * i), turn @ polar(1, 22.5 * i + 90)
            reach = 4.3 if i % 2 == 0 else 3.5
            mid = HEART + out * (reach * 0.7) + (across * (0.35 if i % 2 else 0))
            k.tube([HEART + out * 1.9, mid, HEART + out * reach], [0.45, 0.28, 0.02], 6, curve=3 if i % 2 else 0)
        k.band(HEART, 1.95, 2.35, 0.3, POLE, 48)
    planets = [("Mercury", 5.1, 0.42, "BrassDark", 41, 20), ("Venus", 5.9, 0.62, "MarbleCream", 30, 140), ("Earth", 6.8, 0.7, "PaintTeal", 24, 250),
               ("Mars", 7.6, 0.55, "Terracotta", 18, 60), ("Saturn", 8.6, 0.95, "MarbleAmber", 12, 190)]
    turn = Vector((0, 0, 1)).rotation_difference(POLE).to_matrix()
    for name, r, size, material, speed, start in planets:
        at = HEART + turn @ polar(r, start)
        with k.part(name, spin=(HEART, POLE, speed)):
            k.use("Brass")
            k.torus(HEART, r, 0.06, POLE, n=72, m=5)
            k.use(material)
            k.ball(at, size, 18)
            if name == "Saturn":
                k.use("Gold")
                k.band(at, size * 1.35, size * 1.95, 0.05, turn @ Vector((0.35, 0.1, 1)), 40)
            if name == "Earth":
                k.use("Statue")
                k.ball(at + turn @ Vector((1.1, 0.3, 0.3)), 0.2, 10)
    return k


FILES = {"Centerpiece": [engine]}
