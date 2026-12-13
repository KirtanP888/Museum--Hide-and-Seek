"""The museum's outside, for the intro shots: a grand columned portico on the Entrance Hall's front wall, and a lamp post.

Units are studs, Z up, fronts towards -Y. The Portico's back (Y = 0) sits against the wall, its floor is Z = 0, and it
reaches 24 studs out from the wall. Eight columns, six steps, a cornice and a pediment, about 44 studs tall.
"""
import math

from kit import Kit, polar

WIDTH = 68.0
DEPTH = 24.0
STEP_RISE = 1.0
STEPS = 6
COLUMN_RADIUS = 2.2
COLUMN_HEIGHT = 24.0
COLUMNS = 8


def portico():
    k = Kit("Portico")
    base = STEP_RISE * STEPS
    # ---- the steps, running the whole width, each one shallower than the last
    k.use("Limestone")
    run = 2.2
    for i in range(STEPS):
        depth = DEPTH - 2.6 - run * (STEPS - 1 - i)
        # step i reaches from the back to `depth` out
        k.box((WIDTH + 2 * (STEPS - 1 - i) * 0.0, depth, STEP_RISE), (0, -depth / 2, STEP_RISE * i + STEP_RISE / 2), 0.08)
    # the platform the columns stand on
    k.box((WIDTH, DEPTH - 2.6 - run * STEPS, 0.001), (0, -1, base), 0.0)
    # ---- columns
    k.use("MarbleWhite")
    spacing = (WIDTH - 2 * (COLUMN_RADIUS + 1.5)) / (COLUMNS - 1)
    front = -(DEPTH - 2.6 - run * (STEPS - 1)) + COLUMN_RADIUS + 1.2
    for i in range(COLUMNS):
        x = -WIDTH / 2 + COLUMN_RADIUS + 1.5 + spacing * i
        c = (x, front)
        k.lathe([(COLUMN_RADIUS * 1.3, 0), (COLUMN_RADIUS * 1.3, 0.7), (COLUMN_RADIUS * 1.1, 1.0), (COLUMN_RADIUS, 1.4),
                 (COLUMN_RADIUS * 0.9, COLUMN_HEIGHT - 1.8), (COLUMN_RADIUS * 1.05, COLUMN_HEIGHT - 1.4),
                 (COLUMN_RADIUS * 1.25, COLUMN_HEIGHT - 1.0), (COLUMN_RADIUS * 1.35, COLUMN_HEIGHT)],
                center=(x, front, base), n=28, flute=(16, 0.16))
        k.box((COLUMN_RADIUS * 3.2, COLUMN_RADIUS * 3.2, 0.8), (x, front, base + COLUMN_HEIGHT + 0.4), 0.1)
    # ---- entablature: architrave, frieze, cornice
    top = base + COLUMN_HEIGHT + 0.8
    depth = -front + COLUMN_RADIUS * 1.6
    k.use("Limestone")
    k.box((WIDTH + 2, depth, 2.2), (0, -depth / 2 + 0.2, top + 1.1), 0.1)
    k.box((WIDTH + 2, depth, 2.8), (0, -depth / 2 + 0.2, top + 3.6), 0.1)
    k.use("Gold")
    k.box((WIDTH * 0.62, 0.5, 1.5), (0, front - COLUMN_RADIUS * 1.6 - 0.1, top + 3.6), 0.06)   # the name plaque
    k.use("MarbleWhite")
    k.box((WIDTH + 5, depth + 3.0, 1.2), (0, -(depth + 1.4) / 2 + 0.2, top + 5.6), 0.1)
    # ---- pediment: a triangle, with a recessed face
    peak = 9.5
    k.use("Limestone")
    k.extrude([(-WIDTH / 2 - 1.5, 0), (WIDTH / 2 + 1.5, 0), (0, peak)], 2.4, "Y", (0, front - COLUMN_RADIUS * 1.5, top + 6.2))
    k.use("MarbleWhite")
    k.extrude([(-WIDTH / 2 + 3, 0.5), (WIDTH / 2 - 3, 0.5), (0, peak - 2.2)], 0.6, "Y", (0, front - COLUMN_RADIUS * 1.5 - 1.5, top + 6.4))
    k.use("Gold")
    k.ball((0, front - COLUMN_RADIUS * 1.5 - 2.0, top + 6.2 + peak / 2 - 0.6), 1.6, n=16)  # a sun in the pediment
    for side in (-1, 1):                                                                    # acroteria on the corners
        k.lathe([(0.1, 0), (1.4, 0.2), (1.0, 1.4), (1.6, 2.6), (0.1, 3.6)],
                center=(side * (WIDTH / 2 + 0.2), front - COLUMN_RADIUS * 1.5, top + 6.2), n=14)
    # ---- the doors in the wall behind the columns, framed in brass
    k.use("Iron")
    k.box((16, 0.6, 18), (0, -0.3, base + 9), 0.1)
    k.use("Brass")
    k.box((17.6, 0.7, 1.2), (0, -0.35, base + 18.4), 0.06)
    for side in (-1, 1):
        k.box((1.0, 0.7, 18), (side * 8.8, -0.35, base + 9), 0.06)
    k.use("GlassAmber")
    k.box((6.0, 0.3, 14), (-3.6, -0.7, base + 9), 0.1)
    k.box((6.0, 0.3, 14), (3.6, -0.7, base + 9), 0.1)
    # ---- braziers burning at the top of the steps
    for side in (-1, 1):
        x = side * (WIDTH / 2 - 2.5)
        k.use("BrassDark")
        k.lathe([(0.9, 0), (0.9, 0.4), (0.5, 0.8), (0.5, 3.4), (1.4, 4.0), (1.7, 4.6), (1.3, 4.7)], center=(x, front + 2.2, base), n=16)
        k.use("GlassAmber")
        k.ball((x, front + 2.2, base + 5.2), (1.0, 1.0, 1.5), n=12)
    return k


def lamppost():
    k = Kit("Lamppost")
    k.use("Iron")
    k.lathe([(1.2, 0), (1.2, 0.5), (0.8, 0.9), (0.8, 1.6), (0.45, 2.0), (0.4, 12.6), (0.7, 13.0), (0.55, 13.4)], n=14)
    k.tube([(0, 0, 11.4), (1.6, 0, 12.6), (3.0, 0, 12.4)], [0.2, 0.2, 0.15], 8, curve=3)
    k.use("GlassAmber")
    k.box((1.0, 1.0, 1.7), (3.0, 0, 11.7), 0.1)
    k.use("Iron")
    k.box((1.5, 1.5, 0.3), (3.0, 0, 12.7), 0.06, taper=0.6)
    return k


BAY_WIDTH = 46.0
BAY_HEIGHT = 26.0


def facade():
    """One 46-stud bay of the outer wall, lit like the inspiration photos: pilasters, tall amber windows between them,
    a deep cornice and a plinth. It stands 1.2 studs proud of the wall (Y = 0) so it never shares a plane with it. The
    `Windows` part is the glow: Exterior.luau makes it Neon."""
    k = Kit("Facade")
    w, h = BAY_WIDTH, BAY_HEIGHT
    k.use("Limestone")
    with k.part("Wall"):
        k.box((w, 1.0, h), (0, -0.5 - 0.2, h / 2), 0.0)                       # the panel itself, 1.2 out
        k.box((w + 0.8, 1.9, 2.2), (0, -0.95, 1.1), 0.1)                        # plinth
        k.box((w + 0.8, 2.6, 1.0), (0, -1.3, h - 4.0), 0.1)                     # frieze band
        k.box((w + 1.6, 3.4, 1.4), (0, -1.7, h - 0.7), 0.12)                    # cornice
        k.box((w + 1.2, 1.2, 0.8), (0, -0.6, h + 0.4), 0.1)                     # parapet lip
        for side in (-1, 1):                                                    # pilasters at both edges, shared with the next bay
            x = side * (w / 2 - 1.1)
            k.box((2.2, 1.6, h - 7.0), (x, -1.0, 2.2 + (h - 7.0) / 2), 0.08)
            k.box((2.8, 2.0, 0.8), (x, -1.2, 2.2), 0.08)                        # base
            k.box((2.8, 2.0, 0.9), (x, -1.2, h - 4.6), 0.08)                    # capital
    k.use("PaintBlack")
    with k.part("Reveals"):                                                     # dark frames round each window
        for i in range(3):
            x = (i - 1) * 13.0
            k.box((8.6, 0.5, 15.6), (x, -1.05, 12.3), 0.05)
            k.box((9.8, 0.7, 1.0), (x, -1.15, 20.4), 0.1)                       # lintel
            k.box((9.8, 1.2, 0.8), (x, -1.4, 4.4), 0.1)                         # sill
    k.use("GlassAmber")
    with k.part("Windows"):
        for i in range(3):
            x = (i - 1) * 13.0
            k.box((7.4, 0.3, 14.4), (x, -1.45, 12.3), 0.04)
    return k


CROWN_R = 22.0    # the octagon the pylons stand on: the atrium is an octagon too
CROWN_H = 11.0


def crown():
    """The top of the museum, echoing the atrium: a golden octagonal coronet round the dome's lantern. Z = 0 is the glass
    ring's base (the oculus). Eight pylons stand on the corners of the octagon, linked by arches and a glowing ring; the middle is open, so the
    helicopter's ropes and the glass lantern stay clear."""
    k = Kit("Crown")
    k.use("Limestone")
    with k.part("Base"):
        for i in range(8):                                                       # an open octagonal ring, nothing over the middle
            p, q = polar(CROWN_R, 45 * i), polar(CROWN_R, 45 * (i + 1))
            k.tube([(p.x, p.y, 0.8), (q.x, q.y, 0.8)], [1.3, 1.3], 8)
        for i in range(8):
            a = 45 * i
            with k.at(polar(CROWN_R, a), rot=(0, 0, a)):
                k.box((5.0, 5.0, 1.6), (0, 0, 0.8), 0.1)
    k.use("Gold")
    with k.part("Pylons"):
        for i in range(8):
            a = 45 * i
            c = polar(CROWN_R, a)
            k.lathe([(1.2, 1.6), (1.0, 2.2), (0.7, 3.0), (0.6, CROWN_H - 2.6), (0.9, CROWN_H - 2.0), (1.1, CROWN_H - 1.2), (0.3, CROWN_H + 1.6)],
                    center=(c.x, c.y, 0), n=16)
            k.ball((c.x, c.y, CROWN_H + 2.2), 0.8, n=12)
        for i in range(8):                                                       # arches between neighbouring pylons
            p, q = polar(CROWN_R, 45 * i), polar(CROWN_R, 45 * (i + 1))
            mid = (p + q) / 2
            mid.z = CROWN_H + 1.4
            k.tube([(p.x, p.y, CROWN_H - 2.0), (mid.x * 1.0, mid.y * 1.0, mid.z), (q.x, q.y, CROWN_H - 2.0)], [0.5, 0.42, 0.5], 8, curve=5)
    k.use("GlassAmber")
    with k.part("Glow"):
        k.torus((0, 0, 1.0), CROWN_R + 1.6, 0.35, n=64)                         # a ring of light round the base
        for i in range(8):
            c = polar(CROWN_R, 45 * i)
            k.ball((c.x, c.y, CROWN_H + 4.4), 0.9, n=10)                         # a flame on every pylon
    return k


FILES = {"Exterior": [portico, lamppost, facade, crown]}
