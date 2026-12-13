"""The thieves' helicopter for the intro cutscene. Units are studs, Z up, the nose looks towards -Y (like every piece).

About 40 studs long. Three parts: Body, MainRotor (spins about the mast) and TailRotor (spins about its hub), so the
cutscene can turn the two rotors.
"""
import math

from mathutils import Vector

from kit import Kit

MAST = Vector((0, -1.0, 8.6))      # the top of the main rotor's mast
TAIL_HUB = Vector((1.7, 26.0, 5.6))


def ring(y, rx, rz, cz, n=20, squarish=0.0):
    """One cross-section of the fuselage: an ellipse about (0, y, cz); squarish pushes it towards a rounded box."""
    pts = []
    for k in range(n):
        a = math.tau * k / n
        c, s = math.cos(a), math.sin(a)
        e = 1 - squarish * 0.5
        pts.append((rx * math.copysign(abs(c) ** e, c), y, cz + rz * math.copysign(abs(s) ** e, s)))
    return pts


def helicopter():
    k = Kit("Helicopter")
    with k.part("Body"):
        # ---- cabin: nose to the engine deck, in rings from front to back
        k.use("PaintBlack")
        sections = [
            (-14.0, 0.35, 0.35, 3.6), (-12.8, 1.9, 1.8, 3.7), (-10.5, 3.0, 2.9, 4.0), (-7.0, 3.6, 3.7, 4.3),
            (-2.0, 3.8, 4.0, 4.6), (3.0, 3.6, 3.9, 4.6), (7.5, 2.9, 3.2, 4.6), (11.5, 1.9, 2.1, 4.7),
            (15.0, 1.25, 1.35, 4.8),
        ]
        k.loft([ring(y, rx, rz, cz, 20, 0.35) for y, rx, rz, cz in sections])
        # tail boom, tapering
        k.tube([(0, 14.5, 4.9), (0, 20, 5.1), (0, 26.0, 5.6)], [1.25, 0.8, 0.45], 12, curve=4)
        # ---- livery: a red band round the cabin and a white stripe
        k.use("PaintRed")
        k.loft([ring(y, rx + 0.06, rz + 0.06, cz, 20, 0.35) for y, rx, rz, cz in sections[3:5]])
        k.box((0.14, 12, 0.5), (3.9, 2.0, 3.3), 0.03)
        k.box((0.14, 12, 0.5), (-3.9, 2.0, 3.3), 0.03)
        # ---- cockpit glass: a big curved canopy
        k.use("GlassBlue")
        with k.at((0, -9.4, 5.6)):
            k.ball((0, 0, 0), (2.7, 4.2, 2.1), n=20)
        k.use("GlassAmber")                         # the lit cabin windows, so it stands out against the night
        for side in (-1, 1):
            k.box((0.2, 6.0, 2.0), (side * 3.62, 1.5, 5.3), 0.1)
            k.box((0.2, 2.6, 1.6), (side * 3.0, 9.0, 5.2), 0.08)
        # open sliding door: a dark opening on the right, where the thieves sit
        k.use("Iron")
        k.box((0.3, 5.2, 3.0), (3.7, 1.5, 3.6), 0.05)
        # ---- engine deck and exhausts
        k.use("PaintNavy")
        k.box((3.6, 8.0, 1.8), (0, 3.0, 8.0), 0.8, taper=0.7)
        k.use("Steel")
        for side in (-1, 1):
            k.cyl(0.55, 0, 3.0, center=(side * 1.2, 8.0), n=14)
        with k.at((0, 8.2, 8.8), rot=(90, 0, 0)):
            for side in (-1, 1):
                k.cyl(0.6, 0, 2.0, center=(side * 1.0, 0), n=14)
        # mast
        k.cyl(0.65, 8.7, 9.6, center=(MAST.x, MAST.y), n=16)
        # ---- tail fin and stabiliser
        k.use("PaintNavy")
        k.box((0.45, 4.6, 6.0), (0, 25.0, 8.2), 0.12, rot=(0, 0, 0), taper=0.55)
        k.box((7.0, 2.2, 0.35), (0, 23.0, 5.4), 0.1, taper=0.8)
        k.use("PaintRed")
        k.box((0.5, 2.0, 1.8), (0, 25.3, 10.3), 0.1)
        # ---- skids
        k.use("Iron")
        for side in (-1, 1):
            x = side * 3.2
            k.tube([(x, -9.5, -0.4), (x, -10.8, 0.1), (x, -9.0, 0.5)], [0.3, 0.3, 0.3], 8, curve=3)
            k.rod((x, -9.5, 0.0), (x, 8.5, 0.0), 0.32, n=10)
            k.tube([(x, 8.5, 0.0), (x, 9.8, 0.4), (x, 9.0, 0.9)], [0.3, 0.3, 0.3], 8, curve=3)
            for y in (-5.0, 3.5):                   # struts up to the cabin
                k.rod((x, y, 0.0), (side * 3.0, y, 2.4), 0.24, n=8)
        # ---- lights and a searchlight lens under the nose
        k.use("GlassRed")
        k.ball((-1.1, 26.4, 11.2), 0.35, n=10)
        k.use("GlassBlue")
        k.ball((0, 26.0, 2.8), 0.3, n=10)
        k.use("Foil")
        k.cyl(0.7, 0, 0.7, center=(0, -9.5), n=16)
    with k.part("MainRotor", spin=((MAST.x, MAST.y, MAST.z), (0, 0, 1), 900)):
        k.use("Iron")
        k.cyl(0.9, MAST.z, MAST.z + 0.7, center=(MAST.x, MAST.y), n=16)
        for blade in range(4):
            with k.at((MAST.x, MAST.y, MAST.z + 0.35), rot=(0, 0, 90 * blade)):
                k.box((17.0, 0.9, 0.18), (9.5, 0, 0), 0.04, taper=0.9)
        k.use("PaintRed")
        for blade in range(4):                      # a tip of colour on each blade
            with k.at((MAST.x, MAST.y, MAST.z + 0.35), rot=(0, 0, 90 * blade)):
                k.box((2.0, 0.92, 0.2), (17.6, 0, 0), 0.03)
    with k.part("TailRotor", spin=((TAIL_HUB.x, TAIL_HUB.y, TAIL_HUB.z), (1, 0, 0), 1400)):
        k.use("Iron")
        with k.at(TAIL_HUB):
            k.cyl(0.45, -0.1, 0.5, center=(0, 0), n=10)
        for blade in range(2):
            with k.at(TAIL_HUB + Vector((0.35, 0, 0)), rot=(180 * blade, 0, 0)):
                k.box((0.12, 0.55, 3.6), (0, 0, 1.9), 0.02, taper=0.7)
    return k


FILES = {"Helicopter": [helicopter]}
