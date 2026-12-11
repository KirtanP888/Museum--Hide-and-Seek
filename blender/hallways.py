"""Modular hallway kit, plus the architectural pieces the exhibit rooms share.

Every open side of a cell has the same arched opening, so any two open sides connect.
"""
import math

from mathutils import Matrix, Vector

from museum_lib import (FLOOR, HALF, HALL_HALF, HEIGHT, SPRING, Builder, arch_profile, carve, finish,
                        module_root)

RIB = 0.2            # how far ribs project into the corridor
SIDES = {"S": 0, "E": math.pi / 2, "N": math.pi, "W": -math.pi / 2}  # turn that brings the south side there

NICHE_HALF = 1.1
NICHE_SPRING = FLOOR + 2.3
NICHE_DEPTH = 1.6
NICHE_Y = 2.2


def turned(side):
    return Matrix.Rotation(SIDES[side], 4, "Z")


def arch_cutter(half, spring, y0, y1, matrix):
    cutter = Builder()
    cutter.matrix = matrix
    profile = arch_profile(half, spring, FLOOR - 1)
    cutter.loft([[(x, y, z) for x, z in profile] for y in (y0, y1)])
    return cutter


def box_cutter(a, b):
    cutter = Builder()
    cutter.span(a, b)
    return cutter


def cell_block():
    block = Builder()
    block.span((-HALF, -HALF, FLOOR), (HALF, HALF, HEIGHT))
    return block


def edge_frames(plaster, sides):
    """Rib flush with each open side, so neighbouring cells meet in one clean arch."""
    for side in sides:
        plaster.matrix = turned(side)
        plaster.arch(HALL_HALF - RIB, SPRING, RIB, -HALF, -HALF + 0.3)
    plaster.matrix = Matrix()


def strip(builder, start, end, normal, depth, z0, z1, wrap=(0, 0)):
    """Moulding along a wall; wrap extends an end to close an outside corner."""
    a, b, n = Vector((*start, z0)), Vector((*end, z0)), Vector((*normal, 0))
    along = (b - a).normalized()
    a -= along * depth * wrap[0]
    b += along * depth * wrap[1]
    far = b + n * depth
    builder.span(a, (far.x, far.y, z1))


def wainscot(wood, start, end, normal, wrap=(0, 0)):
    """Panelled dark wood skirting, about waist high."""
    for depth, z0, z1 in ((0.04, 0, 1.1), (0.09, 0, 0.18), (0.10, 1.1, 1.18)):
        strip(wood, start, end, normal, depth, FLOOR + z0, FLOOR + z1, wrap)
    a, b = Vector(start), Vector(end)
    count = max(1, round((b - a).length / 0.9))
    margin = (b - a).normalized() * 0.09
    for k in range(count):
        p, q = a.lerp(b, k / count) + margin, a.lerp(b, (k + 1) / count) - margin
        strip(wood, p, q, normal, 0.07, FLOOR + 0.3, FLOOR + 0.98)


def cornice(plaster, start, end, normal, top, wrap=(0, 0)):
    strip(plaster, start, end, normal, 0.09, top - 0.28, top - 0.14, wrap)
    strip(plaster, start, end, normal, 0.16, top - 0.14, top, wrap)


def skylight(wood, glass, center, size):
    """Glazing bars and pane near the top of a roof opening."""
    (cx, cy), (sx, sy) = center, size
    glass.box((sx, sy, 0.04), (cx, cy, HEIGHT - 0.15), "moon")
    nx, ny = round(sx / 0.6), round(sy / 0.6)
    for i in range(nx + 1):
        wood.box((0.07, sy, 0.1), (cx + (sx - 0.07) * (i / nx - 0.5), cy, HEIGHT - 0.22))
    for j in range(ny + 1):
        wood.box((sx, 0.07, 0.1), (cx, cy + (sy - 0.07) * (j / ny - 0.5), HEIGHT - 0.22))


def marble_floor(root):
    floor = Builder()
    floor.span((-HALF, -HALF, 0), (HALF, HALF, FLOOR))
    finish(root, "Floor", floor, "Marble")


def hallway(name, location, arms, walls, lights, niches=()):
    """Build a corridor cell.

    arms: open sides. walls: (start, end, inward normal, wrap) of each wall line.
    lights: skylight (centre, size) list. niches: (side, offset) of each alcove.
    """
    root = module_root(name, location)
    wood, plaster, glass = Builder(), Builder(), Builder()

    # Arms overrun the centre by half a corridor, so crossing vaults meet in a groin.
    reach = HALF if set(arms) == {"N", "S"} else HALL_HALF
    cutters = [arch_cutter(HALL_HALF, SPRING, -HALF - 1, reach + (1 if reach == HALF else 0), turned(side))
               for side in (arms[:1] if reach == HALF else arms)]
    cutters += [box_cutter((cx - sx / 2, cy - sy / 2, SPRING + 1.5), (cx + sx / 2, cy + sy / 2, HEIGHT + 1))
                for (cx, cy), (sx, sy) in lights]
    for side, offset in niches:
        frame = turned(side) @ Matrix.Translation((offset, 0, 0))
        cutters.append(arch_cutter(NICHE_HALF, NICHE_SPRING, -HALL_HALF - NICHE_DEPTH, 0, frame))
        wood.matrix = frame
        wood.arch(NICHE_HALF, NICHE_SPRING, 0.14, -HALL_HALF, -HALL_HALF + 0.1)
    wood.matrix = Matrix()

    plaster.mesh(carve(cell_block(), cutters))
    edge_frames(plaster, arms)
    for start, end, normal, wrap in walls:
        cornice(plaster, start, end, normal, SPRING, wrap)
    for center, size in lights:
        skylight(wood, glass, center, size)
    return root, wood, plaster, glass


def close(root, wood, plaster, glass):
    marble_floor(root)
    finish(root, "Shell", plaster, "Plaster")
    finish(root, "Trim", wood, "DarkWood")
    finish(root, "Skylight", glass, "Palette")


def straight(location):
    w = HALL_HALF
    walls = [((s * w, -HALF), (s * w, HALF), (-s, 0), (0, 0)) for s in (-1, 1)]
    root, wood, plaster, glass = hallway(
        "Hall_Straight", location, ["S", "N"], walls,
        lights=[((0, y), (1.8, 2.4)) for y in (-NICHE_Y, NICHE_Y)],
        niches=[(side, y) for side in "EW" for y in (-NICHE_Y, NICHE_Y)])
    plaster.arch(w - RIB, SPRING, RIB, -0.2, 0.2)
    edge = NICHE_Y - NICHE_HALF - 0.14, NICHE_Y + NICHE_HALF + 0.14
    for s in (-1, 1):
        for y0, y1 in ((-HALF, -edge[1]), (-edge[0], edge[0]), (edge[1], HALF)):
            wainscot(wood, (s * w, y0), (s * w, y1), (-s, 0))
    close(root, wood, plaster, glass)


def corner(location):
    w = HALL_HALF
    walls = [((-w, -HALF), (-w, w), (1, 0), (0, 0)), ((-w, w), (HALF, w), (0, -1), (0, 0)),
             ((w, -HALF), (w, -w), (-1, 0), (0, 1)), ((w, -w), (HALF, -w), (0, 1), (1, 0))]
    parts = hallway("Hall_Corner", location, ["S", "E"], walls, lights=[((0, 0), (1.8, 1.8))])
    for wall in walls:
        wainscot(parts[1], *wall)
    close(*parts)


def t_intersection(location):
    w = HALL_HALF
    walls = [((-w, -HALF), (-w, HALF), (1, 0), (0, 0)),
             ((w, -HALF), (w, -w), (-1, 0), (0, 1)), ((w, -w), (HALF, -w), (0, 1), (1, 0)),
             ((w, w), (w, HALF), (-1, 0), (1, 0)), ((w, w), (HALF, w), (0, -1), (1, 0))]
    parts = hallway("Hall_T", location, ["S", "N", "E"], walls, lights=[((0, 0), (1.8, 1.8))])
    for wall in walls:
        wainscot(parts[1], *wall)
    close(*parts)
