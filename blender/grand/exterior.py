"""The museum's outside, for the intro shots: a grand columned portico on the Entrance Hall's front wall, and a lamp post.

Units are studs, Z up, fronts towards -Y. The Portico's back (Y = 0) sits against the wall, its floor is Z = 0, and it
reaches 24 studs out from the wall. Eight columns, six steps, a cornice and a pediment, about 44 studs tall.
"""
import math

from kit import Kit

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


FILES = {"Exterior": [portico, lamppost]}
