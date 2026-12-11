"""Build the two-storey Grand Atrium (2 x 2 cells) and export it to GameAssets/Architecture.

Run inside Blender:  exec(compile(open(path).read(), path, "exec"), {"__file__": path})
or headless:         blender --background --python blender/atrium.py

One hallway opening per side on each storey, all OFFSET to the same hand, so quarter turns look alike.
Pieces named Collider* are simple convex stand-ins for the stairs and railings, to be made invisible.
"""
import logging
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).parent
OUTPUT = HERE.parent / "GameAssets" / "Architecture"
sys.path.insert(0, str(HERE))

import museum_lib
from hallways import RIB, SIDES, arch_cutter, box_cutter, cornice, turned, wainscot
from museum_lib import FLOOR, HALL_HALF, HEIGHT, SPRING, Builder, arch_profile, carve, finish, module_root

HALF = 10.0              # half the atrium
WALL = HALF - 0.4        # inner face of the walls
TOP = 2 * HEIGHT
CEILING = TOP - 0.6
OFFSET = 5.0             # openings sit on cell centres
CASING = 0.25
VOID = 7.0               # half the open well; the balcony fills the rest
UPPER = HEIGHT + FLOOR   # second-floor walking surface
SLAB = 0.5               # balcony thickness
RAIL = 1.0
VAULT_RISE = 4.0

STEPS = 20               # per flight; two flights climb one storey
RISE = HEIGHT / 2 / STEPS
LANDING = FLOOR + HEIGHT / 2
STAIR_HALF = 2.0         # half the main flight's width, and the width of the side flights
MAIN = (0.5, 5.0)        # y range of the main flight
SIDE = (2.0, VOID)       # |x| range of the side flights


def doorway(side, storey):
    """Transform that brings the ground-floor south doorway to another side and storey."""
    return turned(side) @ Matrix.Translation((OFFSET, 0, storey * HEIGHT))


def walls(root):
    plaster, wood = Builder(), Builder()
    block = Builder()
    block.span((-HALF, -HALF, FLOOR), (HALF, HALF, TOP))
    cutters = [box_cutter((-WALL, -WALL, FLOOR - 1), (WALL, WALL, CEILING)),
               box_cutter((-VOID, -VOID, CEILING - 1), (VOID, VOID, TOP + 1))]
    for side in SIDES:
        cutters.append(arch_cutter(HALL_HALF, SPRING, -HALF - 1, -WALL + 1, doorway(side, 0)))
        upper = Builder()                    # stops at the threshold, where arch_cutter would cut below it
        upper.matrix = doorway(side, 1)
        upper.loft([[(x, y, z) for x, z in arch_profile(HALL_HALF, SPRING, FLOOR)] for y in (-HALF - 1, -WALL + 1)])
        cutters.append(upper)
    plaster.mesh(carve(block, cutters))

    door = HALL_HALF + CASING
    for side in SIDES:
        for storey, ceiling in ((0, HEIGHT + FLOOR - SLAB), (1, CEILING - HEIGHT)):
            plaster.matrix = wood.matrix = doorway(side, storey)
            plaster.arch(HALL_HALF - RIB, SPRING, RIB, -HALF, -HALF + 0.3)
            wood.arch(HALL_HALF, SPRING, CASING, -WALL, -WALL + 0.12)
            plaster.matrix = wood.matrix = turned(side) @ Matrix.Translation((0, 0, storey * HEIGHT))
            cornice(plaster, (-WALL, -WALL), (WALL, -WALL), (0, 1), ceiling)
            wainscot(wood, (-WALL, -WALL), (OFFSET - door, -WALL), (0, 1))
            wainscot(wood, (OFFSET + door, -WALL), (WALL, -WALL), (0, 1))
        wood.matrix = turned(side)           # fascia along the balcony edge
        wood.span((-VOID, -VOID, UPPER - SLAB - 0.1), (VOID, -VOID + 0.1, UPPER - 0.02))
    finish(root, "Shell", plaster, "Plaster")
    finish(root, "Trim", wood, "DarkWood")


def floors(root):
    ground, balcony, columns = Builder(), Builder(), Builder()
    ground.span((-HALF, -HALF, 0), (HALF, HALF, FLOOR))
    for s in (-1, 1):
        balcony.span((-WALL, s * VOID, UPPER - SLAB), (WALL, s * WALL, UPPER))
        balcony.span((s * VOID, -VOID, UPPER - SLAB), (s * WALL, VOID, UPPER))
    top, edge = UPPER - SLAB, VOID + 0.45
    for x, y in ((-1, -1), (0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0)):
        columns.lathe([(0.45, FLOOR), (0.45, FLOOR + 0.15), (0.34, FLOOR + 0.3), (0.29, top - 0.4),
                       (0.42, top - 0.15), (0.42, top)], (x * edge, y * edge, 0), sides=16)
    finish(root, "Floor", ground, "Marble")
    finish(root, "Balcony", balcony, "Marble")
    finish(root, "Columns", columns, "Plaster")


def stairs(root):
    """Imperial staircase: one flight up to a landing, then a flight to either side."""
    steps, runner = Builder(), Builder()
    going = (MAIN[1] - MAIN[0]) / STEPS
    for i in range(STEPS):
        y, z = MAIN[0] + i * going, FLOOR + (i + 1) * RISE
        steps.span((-STAIR_HALF, y, FLOOR), (STAIR_HALF, y + going, z))
        runner.span((-1.1, y - 0.02, z - RISE), (1.1, y + going, z + 0.02), "red")
    steps.span((-STAIR_HALF, MAIN[1], FLOOR), (STAIR_HALF, VOID, LANDING))
    runner.span((-STAIR_HALF, 5.45, LANDING), (STAIR_HALF, 6.55, LANDING + 0.02), "red")
    runner.span((-1.1, MAIN[1], LANDING), (1.1, 5.45, LANDING + 0.02), "red")
    going = (SIDE[1] - SIDE[0]) / STEPS
    for s in (-1, 1):
        for i in range(STEPS):
            x, z = SIDE[0] + i * going, LANDING + (i + 1) * RISE
            steps.span((s * x, MAIN[1], z - 0.6), (s * (x + going), VOID, z))
            runner.span((s * (x - 0.02), 5.45, z - RISE), (s * (x + going), 6.55, z + 0.02), "red")
    for r, z, color in ((2.4, 0.010, "gold"), (2.3, 0.014, "navy"), (1.5, 0.018, "gold"), (1.42, 0.022, "red")):
        runner.lathe([(r, FLOOR - 0.05), (r, FLOOR + z)], (0, -3.4, 0), color, 40)   # plaza medallion
    finish(root, "Stairs", steps, "Marble")
    finish(root, "Runner", runner, "Palette")


def railing_runs():
    """(start, end) of each straight railing, at walking height."""
    v, inner, west_east = VOID + 0.1, VOID - 0.1, (-1, 1)
    low = MAIN[1] + 0.1
    runs = [((-v, -v, UPPER), (v, -v, UPPER)), ((-v, v, UPPER), (v, v, UPPER)),
            ((-STAIR_HALF, inner, LANDING), (STAIR_HALF, inner, LANDING))]
    for s in west_east:
        runs += [((s * v, -v, UPPER), (s * v, MAIN[1], UPPER)),
                 ((s * (STAIR_HALF - 0.1), MAIN[0], FLOOR), (s * (STAIR_HALF - 0.1), MAIN[1], LANDING)),
                 ((s * SIDE[0], low, LANDING), (s * SIDE[1], low, UPPER)),
                 ((s * SIDE[0], inner, LANDING), (s * SIDE[1], inner, UPPER))]
    return runs


def railings(root):
    rails = Builder()
    up = Vector((0, 0, 1))
    for start, end in railing_runs():
        a, b = Vector(start), Vector(end)
        lift = up * (RAIL if a.z == b.z else RAIL + RISE)      # clear the step noses
        rails.tube([a + lift, b + lift], [0.06, 0.06], sides=6)
        rails.tube([a + lift * 0.2, b + lift * 0.2], [0.03, 0.03], sides=4)
        count = round((b - a).length / 0.4)
        for k in range(1, count):
            p = a.lerp(b, k / count)
            rails.box((0.045, 0.045, lift.z), p + lift / 2)
        for p in (a, b):
            rails.box((0.16, 0.16, lift.z + 0.12), p + up * (lift.z + 0.12) / 2)
            rails.ball(p + up * (lift.z + 0.2), (0.1, 0.1, 0.1), detail=1)
    finish(root, "Railings", rails, "DarkWood")


def roof(root):
    """Barrel-vaulted skylight over the open well."""
    frame, glass = Builder(), Builder()

    def arc(grow, steps=24):
        return [(-(VOID + grow) * math.cos(math.pi * k / steps), TOP + (VAULT_RISE + grow) * math.sin(math.pi * k / steps))
                for k in range(steps + 1)]
    pane = arc(0) + arc(-0.05)[::-1]
    glass.loft([[(x, y, z) for x, z in pane] for y in (-VOID, VOID)], "moon")
    for s in (-1, 1):
        glass.loft([[(x, s * VOID + d, z) for x, z in arc(-0.05)] for d in (-0.02, 0.02)], "moon")
        for x in (-VOID / 2, 0, VOID / 2):
            frame.box((0.1, 0.1, VAULT_RISE * math.sqrt(1 - (x / VOID) ** 2)),
                      (x, s * VOID, TOP + VAULT_RISE * math.sqrt(1 - (x / VOID) ** 2) / 2), "iron")
        frame.span((-VOID - 0.15, s * VOID, TOP - 0.1), (VOID + 0.15, s * (VOID + 0.15), TOP + 0.15), "iron")
        frame.span((s * VOID, -VOID, TOP - 0.1), (s * (VOID + 0.15), VOID, TOP + 0.15), "iron")
    for k in range(8):
        y = -VOID + 2 * VOID * k / 7
        frame.tube([(x, y, z) for x, z in arc(0)], [0.1] * 25, "iron", 6)
    for x, z in arc(0)[3:-1:3]:
        frame.tube([(x, -VOID, z), (x, VOID, z)], [0.05, 0.05], "iron", 6)
    finish(root, "SkylightFrame", frame, "Palette")
    finish(root, "SkylightGlass", glass, "Palette")


def colliders(root):
    def add(name, loft):
        shape = Builder()
        shape.loft(loft, "red")
        finish(root, f"Collider{name}", shape, "Palette")

    # Ramps run through the middle of the treads rather than their inner corners.
    half = (MAIN[1] - MAIN[0]) / STEPS / 2
    y0, y1 = MAIN[0] - half, MAIN[1] - half
    add("RampMain", [[(x, y0, FLOOR), (x, MAIN[1], FLOOR), (x, MAIN[1], LANDING), (x, y1, LANDING)]
                     for x in (-STAIR_HALF, STAIR_HALF)])
    add("Landing", [[(x, MAIN[1], FLOOR), (x, VOID, FLOOR), (x, VOID, LANDING), (x, MAIN[1], LANDING)]
                    for x in (-STAIR_HALF, STAIR_HALF)])
    half = (SIDE[1] - SIDE[0]) / STEPS / 2
    for s, name in ((-1, "RampWest"), (1, "RampEast")):
        add(name, [[(s * (SIDE[0] - half), y, LANDING), (s * (SIDE[1] - half), y, UPPER), (s * SIDE[1], y, UPPER),
                    (s * SIDE[1], y, UPPER - 0.6), (s * SIDE[0], y, LANDING - 0.6), (s * (SIDE[0] - half), y, LANDING - 0.6)]
                   for y in (MAIN[1], VOID)])
    for k, (start, end) in enumerate(railing_runs()):
        a, b = Vector(start), Vector(end)
        side = (b - a).cross(Vector((0, 0, 1))).normalized() * 0.06
        up = Vector((0, 0, RAIL))
        add(f"Rail{k}", [[p - side, p + side, p + side + up, p - side + up] for p in (a, b)])


def build():
    root = module_root("Grand_Atrium", (0, 0, 0))
    floors(root)
    walls(root)
    stairs(root)
    railings(root)
    roof(root)
    colliders(root)
    return root


def main():
    """Build in a scene of its own, so an open MuseumKit scene is left alone."""
    logging.disable(logging.WARNING)
    window = bpy.context.window_manager.windows[0]
    home = window.scene
    old = bpy.data.scenes.get("AtriumKit")
    if old:
        for obj in list(old.objects):
            bpy.data.objects.remove(obj)
        if home == old:
            home = None
    window.scene = old or bpy.data.scenes.new("AtriumKit")
    if "Marble" not in bpy.data.materials:
        museum_lib.create_materials()
    root = build()
    OUTPUT.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / f"{root.name}.glb"), export_format="GLB",
                              use_active_scene=True)
    for obj in root.children:
        print(obj.name, sum(len(p.vertices) - 2 for p in obj.data.polygons), "triangles",
              tuple(round(d, 2) for d in obj.dimensions))
    if home:
        window.scene = home


main()
