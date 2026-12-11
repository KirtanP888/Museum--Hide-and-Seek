"""Render the scenes behind the museum's paintings. blender/grand/brush.py then turns each one into brushwork.

    blender --background --python blender/grand/paintings.py -- OUT_DIR [name ...]

The pictures are the museum's own: its exhibits out in the world they came from, portraits of their crews, and landscapes.
"""
import importlib
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector, noise

sys.path.insert(0, str(Path(__file__).parent))
import materials  # noqa: E402
from kit import Kit  # noqa: E402


def rgb(color):
    return (*[(c / 255) ** 2.2 for c in color], 1)


def node_of(tree, kind):
    return next(n for n in tree.nodes if n.type == kind)


def fbm(x, y, seed, octaves=5):
    return noise.fractal(Vector((x, y, seed * 7.3)), 1.0, 2.0, octaves)


def ridges(x, y, seed, octaves=6):
    return noise.ridged_multi_fractal(Vector((x, y, seed * 7.3)), 1.0, 2.1, octaves, 1.0, 2.0)


# ---------------------------------------------------------------- scene pieces

def sky(low, high, cloud=None, amount=0.5, seed=0, strength=1.0):
    world = bpy.context.scene.world = bpy.data.worlds.new("sky")
    world.use_nodes = True
    tree = world.node_tree
    link, new = tree.links.new, tree.nodes.new
    back = node_of(tree, "BACKGROUND")
    back.inputs["Strength"].default_value = strength
    coord, split, ramp = new("ShaderNodeTexCoord"), new("ShaderNodeSeparateXYZ"), new("ShaderNodeValToRGB")
    link(coord.outputs["Generated"], split.inputs[0])
    link(split.outputs["Z"], ramp.inputs[0])
    ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[0].position = rgb(low), 0.0
    ramp.color_ramp.elements[1].color, ramp.color_ramp.elements[1].position = rgb(high), 0.42
    color = ramp.outputs[0]
    if cloud:
        squash, cells, mask, mix = new("ShaderNodeMapping"), new("ShaderNodeTexNoise"), new("ShaderNodeValToRGB"), new("ShaderNodeMixRGB")
        squash.inputs["Scale"].default_value = (2.2, 2.2, 7)
        squash.inputs["Location"].default_value = (seed, seed * 2, 0)
        cells.inputs["Detail"].default_value = 7
        link(coord.outputs["Generated"], squash.inputs[0])
        link(squash.outputs[0], cells.inputs["Vector"])
        link(cells.outputs[0], mask.inputs[0])
        mask.color_ramp.elements[0].position, mask.color_ramp.elements[1].position = 0.62 - amount * 0.25, 0.78 - amount * 0.2
        link(mask.outputs[0], mix.inputs[0])
        link(color, mix.inputs[1])
        mix.inputs[2].default_value = rgb(cloud)
        color = mix.outputs[0]
    link(color, back.inputs["Color"])


def sun(direction, color, energy, soft=0.05):
    lamp = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    lamp.data.energy, lamp.data.angle, lamp.data.color = energy, soft, rgb(color)[:3]
    lamp.rotation_euler = (-Vector(direction)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(lamp)


def paint(name, color, rough=0.9, glow=0.0, other=None, scale=0.1):
    """A plain material, or two colours broken up by noise."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    tree = mat.node_tree
    bsdf = node_of(tree, "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = rgb(color)
    bsdf.inputs["Roughness"].default_value = rough
    if glow:
        bsdf.inputs["Emission Color"].default_value = rgb(color)
        bsdf.inputs["Emission Strength"].default_value = glow
    if other:
        cells, ramp, place = tree.nodes.new("ShaderNodeTexNoise"), tree.nodes.new("ShaderNodeValToRGB"), tree.nodes.new("ShaderNodeTexCoord")
        cells.inputs["Scale"].default_value, cells.inputs["Detail"].default_value = scale, 5
        ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[0].position = rgb(color), 0.4
        ramp.color_ramp.elements[1].color, ramp.color_ramp.elements[1].position = rgb(other), 0.6
        tree.links.new(place.outputs["Object"], cells.inputs["Vector"])
        tree.links.new(cells.outputs[0], ramp.inputs[0])
        tree.links.new(ramp.outputs[0], bsdf.inputs["Base Color"])
    return mat


def mesh(name, verts, faces, mats, pick=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    for mat in mats:
        data.materials.append(mat)
    data.update()
    for polygon in data.polygons:
        polygon.use_smooth = True
        if pick:
            polygon.material_index = pick(polygon.center, polygon.normal)
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def ground(height, mats, pick=None, x=(-300, 300), y=(-40, 600), cells=230, hole=0.0):
    """Terrain whose cells get finer towards the camera. A hole leaves room for an exhibit's own ground."""
    verts, faces = [], []
    for j in range(cells + 1):
        v = y[0] + (y[1] - y[0]) * (j / cells) ** 2.2
        reach = 0.35 + 0.65 * j / cells
        for i in range(cells + 1):
            u = (x[0] + (x[1] - x[0]) * i / cells) * reach
            verts.append((u, v, height(u, v)))
    for j in range(cells):
        for i in range(cells):
            a = j * (cells + 1) + i
            if math.hypot(*verts[a][:2]) >= hole:
                faces.append((a, a + 1, a + cells + 2, a + cells + 1))
    return mesh("ground", verts, faces, mats, pick)


def water(level, color, rough=0.12, wave=0.3, scale=0.25, size=4000):
    mat = paint("water", color, rough)
    tree = mat.node_tree
    bump, cells, place, squash = (tree.nodes.new(n) for n in ("ShaderNodeBump", "ShaderNodeTexNoise", "ShaderNodeTexCoord", "ShaderNodeMapping"))
    cells.inputs["Scale"].default_value, cells.inputs["Detail"].default_value = scale, 4
    squash.inputs["Scale"].default_value = (0.5, 1.6, 1)
    bump.inputs["Strength"].default_value = wave
    tree.links.new(place.outputs["Object"], squash.inputs[0])
    tree.links.new(squash.outputs[0], cells.inputs["Vector"])
    tree.links.new(cells.outputs[0], bump.inputs["Height"])
    tree.links.new(bump.outputs[0], node_of(tree, "BSDF_PRINCIPLED").inputs["Normal"])
    mesh("water", [(-size, -size, level), (size, -size, level), (size, size, level), (-size, size, level)], [(0, 1, 2, 3)], [mat])


def trees(height, spots, kind, mats, seed=0):
    """Scatter trees. spots: (x, y, size)."""
    rng = random.Random(seed)
    shapes = []
    for v in range(4):
        k = Kit(f"tree{seed}{v}")
        k.use("Bark")
        if kind == "fir":
            k.rod((0, 0, -0.5), (0, 0, 3), 0.35)
            k.use("Leaf")
            for t in range(6):
                k.cyl(3.1 - t * 0.48 + rng.random() * 0.3, 1.6 + t * 1.5, 4.2 + t * 1.5, n=9, r2=0.1, bevel=0)
        elif kind == "bare":
            def branch(a, d, length, r, depth):
                b = a + d * length
                k.rod(a, b, r, 5, r * 0.6)
                if depth:
                    for _ in range(3):
                        branch(b, (d + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.1, 0.6))) * 0.75).normalized(),
                               length * 0.68, r * 0.55, depth - 1)
            branch(Vector((0, 0, -0.5)), Vector((0, 0, 1)), 4.5, 0.45, 4)
        else:
            k.rod((0, 0, -0.5), (0.3, 0, 4), 0.5)
            k.use("Leaf")
            for b in range(7):
                a = rng.random() * math.tau
                k.rock((math.cos(a) * 2, math.sin(a) * 2, 5 + rng.random() * 3.5), 1.9 + rng.random(), seed=b + v * 9, rough=0.5)
        shapes.append(k.finish())
    for x, y, size in spots:
        for obj, _, material in rng.choice(shapes):
            copy = obj.copy()
            copy.data = obj.data
            copy.data.materials.clear()
            copy.data.materials.append(mats[0] if material == "Bark" else mats[1])
            copy.location, copy.scale = (x, y, height(x, y)), [size * rng.uniform(0.85, 1.2)] * 3
            copy.rotation_euler.z = rng.random() * 6
            bpy.context.scene.collection.objects.link(copy)
    for shape in shapes:
        for obj, _, _ in shape:
            bpy.data.objects.remove(obj)


def exhibit(source, function, parts=None, skip=(), turn=0.0):
    """One of the museum's exhibits, or only some of its parts. Returns its objects."""
    made = []
    for obj, part, material in getattr(importlib.import_module(source), function)().finish():
        if (parts and part not in parts) or material in skip:
            bpy.data.objects.remove(obj)
        else:
            made.append(obj)
    materials.paint(made)
    for obj in made:
        obj.rotation_euler.z = math.radians(turn)
    return made


def camera(at, look, lens=40):
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens, cam.data.clip_end = lens, 9000
    cam.location = at
    cam.rotation_euler = (Vector(look) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(cam)
    bpy.context.scene.camera = cam


def scatter(n, x, y, size, seed, allow=lambda a, b: True):
    rng = random.Random(seed)
    out = []
    while len(out) < n:
        a, b = rng.uniform(*x), rng.uniform(*y)
        if allow(a, b):
            out.append((a, b, rng.uniform(*size)))
    return out


# ---------------------------------------------------------------- masters: the exhibits, where they came from

def voyage():
    heading = math.radians(16)

    def sea(x, y):
        u = x * math.cos(heading) + y * math.sin(heading)
        near = 1.9 + 0.62 * math.sin(u * 0.62 + 0.6) + 0.22 * math.sin(y * 0.7 + u * 0.3)
        far = max(0.0, min(1.0, (math.hypot(x, y) - 14) / 30))
        return near + far * (3.2 * fbm(x * 0.035, y * 0.05, 3) - 0.5)
    sky((214, 186, 140), (62, 78, 96), (44, 50, 62), 0.75, 3)
    sun((-0.8, 0.5, 0.35), (255, 206, 140), 4)
    blue, crest = paint("sea", (24, 58, 70), 0.25, other=(44, 92, 98), scale=0.15), paint("crest", (196, 212, 204))
    ground(sea, [blue, crest], lambda c, n: 1 if n.z < 0.86 and c.z > 2.6 else 0, y=(-60, 500), cells=300, hole=15.5)
    exhibit("exhibits_c", "longship", {"Main"}, turn=-24)
    camera((-20, -44, 8), (2, 0, 9), 34)


def temple():
    sky((250, 196, 120), (92, 120, 150), (236, 150, 110), 0.55, 8)
    sun((-0.75, -0.35, 0.4), (255, 190, 110), 4.5)
    exhibit("exhibits_c", "temple")
    def land(x, y):
        return 1.0 + max(0, math.hypot(x, y) - 20) * 0.03 + 3 * max(0, fbm(x * 0.02, y * 0.02, 5)) + max(0, y - 60) * 0.12
    moss = paint("moss", (58, 76, 36), other=(92, 102, 50), scale=0.3)
    ground(land, [moss], hole=16)
    leaf = [paint("bark", (70, 52, 38)), paint("leaf", (44, 78, 38), other=(96, 116, 50), scale=0.8)]
    trees(land, scatter(170, (-110, 110), (4, 170), (1.6, 3.6), 4, lambda x, y: math.hypot(x, y) > 26 and not (abs(x) < 14 and y < 8)), "broad", leaf)
    camera((-16, -44, 9), (1, 0, 12), 34)


def railway():
    sky((246, 214, 168), (96, 136, 172), (250, 236, 214), 0.6, 12)
    sun((-0.6, -0.7, 0.5), (255, 222, 170), 4)
    exhibit("exhibits_b", "locomotive", parts={"Main"})
    def land(x, y):
        return 0.9 + max(0, abs(y) - 14) * 0.02 + 1.5 * fbm(x * 0.02, y * 0.02, 9) * min(1, max(0, abs(y) - 8) / 30) \
            + max(0, y - 150) * 0.32 * max(0.1, ridges(x * 0.006, y * 0.006, 4) * 0.55)
    grass, rock, snow = paint("grass", (116, 112, 56), other=(150, 132, 72), scale=0.12), paint("rock", (104, 98, 108), other=(130, 120, 118), scale=0.04), paint("snow", (236, 236, 240))
    ground(land, [grass, rock, snow], lambda c, n: 2 if c.z > 62 else 1 if c.z > 14 else 0, hole=16, y=(-60, 600))
    rail, sleeper = paint("rail", (120, 120, 124), 0.3), paint("sleeper", (78, 56, 40))
    k = Kit("track")
    for side in (-2.4, 2.4):
        k.use("Steel")
        k.box((600, 0.3, 0.5), (0, side, 1.9))
    k.use("WoodDark")
    for i in range(-90, 90):
        k.box((1.1, 7, 0.4), (i * 2.4, 0, 1.5))
    for obj, _, material in k.finish():
        obj.data.materials.append(rail if material == "Steel" else sleeper)
    trees(land, scatter(60, (-150, 150), (40, 150), (1.2, 2.4), 2), "fir", [sleeper, paint("fir", (38, 60, 42))])
    camera((-27, -32, 7), (0, 1, 9), 32)


def vanitas():
    import furniture
    k = Kit("still")
    k.use("VelvetGreen")
    k.box((16, 9, 0.6), (0, 0, -0.3), bevel=0.2)
    k.use("WoodDark")
    k.box((15.4, 8.4, 6), (0, 0, -3.6))
    for kind, at, turn in (("Vase", (-2.6, 1.0, 0), 0), ("Skull", (1.9, -1.4, 0), -24), ("Astrolabe", (4.4, 1.2, 0), 12)):
        with k.at(at, (0, 0, turn), 1.5):
            furniture.relic(k, kind, 0)
    rng = random.Random(4)
    for i, (size, color) in enumerate((((3.6, 2.6, 0.6), "Leather"), ((3.2, 2.3, 0.5), "VelvetNavy"), ((2.8, 2.1, 0.45), "VelvetRed"))):
        with k.at((-0.4 + i * 0.1, -1.6, 0.3 + i * 0.56), (0, 0, rng.uniform(-14, 14))):
            k.use(color)
            k.box((size[0], size[1], size[2]))
            k.use("Canvas")
            k.box((size[0] - 0.1, size[1] - 0.16, size[2] * 0.7), (0.12, 0, 0))
    for x, y, color in ((3.9, -2.8, "ClothRed"), (4.8, -2.2, "PaintOrange"), (-4.6, -2.0, "PaintOrange"), (-5.5, -1.2, "ClothRed"), (-4.9, -2.9, "LeafLight")):
        k.use(color)
        k.ball((x, y, 0.55), 0.6, 14)
        k.use("Bark")
        k.rod((x, y, 1.0), (x + 0.1, y, 1.35), 0.05)
    k.use("VelvetRed")
    k.tube([(-8, 3.4, 9), (-6.5, 3.2, 6.5), (-6.6, 3, 3), (-7.2, 2.4, 0.2)], [2.2, 1.4, 1.2, 1.8], 12, curve=4)
    made = [obj for obj, _, _ in k.finish()]
    materials.paint(made)
    studio((44, 32, 26))
    camera((0.6, -19, 4.6), (0, 0, 1.9), 46)


def moss_garden():
    sky((246, 222, 202), (124, 160, 186), (250, 236, 226), 0.5, 21)
    sun((-0.7, -0.6, 0.6), (255, 226, 196), 3.6)
    exhibit("exhibits_b", "garden")
    def land(x, y):
        peak = math.hypot(x + 70, y - 420)
        return 0.9 + max(0, y - 30) * 0.02 + 2 * fbm(x * 0.02, y * 0.02, 6) * min(1, max(0, y - 18) / 40) + 150 * math.exp(-peak / 95) * (1 + 0.1 * fbm(x * 0.03, y * 0.03, 2))
    green, blue, snow = paint("moss", (84, 108, 58), other=(120, 136, 74), scale=0.2), paint("blue", (92, 112, 140)), paint("snow", (240, 240, 244))
    ground(land, [green, blue, snow], lambda c, n: 2 if c.z > 84 + 8 * math.sin(c.x * 0.4) else 1 if c.y > 220 else 0, hole=16.5)
    bark = paint("bark", (80, 60, 48))
    trees(land, scatter(34, (-90, 90), (22, 110), (1.2, 2.2), 5), "broad", [bark, paint("blossom", (236, 176, 192), other=(250, 214, 222), scale=1)], 1)
    trees(land, scatter(60, (-130, 130), (60, 200), (1.6, 2.8), 6), "fir", [bark, paint("fir", (52, 78, 60))], 2)
    camera((7, -40, 9), (-1, 0, 9.5), 32)


def flight():
    sky((150, 184, 206), (48, 96, 156), (226, 214, 200), 0.3, 30)
    sun((-0.6, -0.4, 0.6), (255, 232, 190), 4)
    plane = exhibit("exhibits_b", "biplane", parts={"Main", "Propeller1", "Propeller2"}, skip=("Sand", "Leaf", "LeafLight", "WoodPale", "WoodOak"))
    for obj in plane:
        obj.rotation_euler = (math.radians(8), math.radians(-12), math.radians(28))
        obj.location.z = 38
    def land(x, y):
        return 22 * fbm(x * 0.008, y * 0.008, 14) + (26 if x < -30 + 24 * fbm(y * 0.012, 3, 2) else -20)
    ground(land, [paint("downs", (110, 124, 66), other=(148, 142, 84), scale=0.05), paint("chalk", (226, 218, 200))],
           lambda c, n: 1 if n.z < 0.75 else 0, x=(-700, 700), y=(-60, 1200))
    water(0, (46, 98, 116), 0.2)
    camera((12, -46, 46), (0, 0, 46), 34)


def tranquility():
    sky((6, 7, 12), (2, 2, 5))
    sun((-0.8, -0.5, 0.35), (255, 250, 238), 7, 0.01)
    exhibit("exhibits_a", "lunar", skip=("PaintNavy", "PaintBlack"))
    def land(x, y):
        pit = sum(-3 * math.exp(-((x - a) ** 2 + (y - b) ** 2) / r) for a, b, r in ((40, 30, 90), (-50, 60, 220), (-34, -8, 40), (70, 120, 500)))
        return 1.0 + 0.7 * fbm(x * 0.06, y * 0.06, 3) + pit + max(0, y - 120) * 0.2 * max(0, fbm(x * 0.01, y * 0.01, 7) + 0.4)
    ground(land, [paint("dust", (150, 148, 146), other=(126, 124, 124), scale=0.4)], hole=16.4)
    camera((-19, -38, 8), (1, 0, 9), 32)


# ---------------------------------------------------------------- landscapes

def alpine(snowline=70, lake=(52, 98, 116), low=(250, 220, 180), high=(84, 132, 176), light=(255, 216, 170), seed=2):
    sky(low, high, (252, 240, 226), 0.5, seed)
    sun((-0.8, -0.3, 0.45), light, 4.4)
    def land(x, y):
        shore = abs(x) * 0.16 + max(0, y - 150) * 0.1 - 9
        return shore + max(0, y - 110 + abs(x) * 0.5) * 0.42 * max(0.05, ridges(x * 0.006, y * 0.006, seed) * 0.62) + 2 * fbm(x * 0.04, y * 0.04, 2)
    grass, rock, snow = paint("grass", (88, 104, 52), other=(122, 124, 64), scale=0.12), paint("rock", (96, 92, 104), other=(130, 118, 116), scale=0.05), paint("snow", (238, 240, 246))
    ground(land, [grass, rock, snow], lambda c, n: 2 if c.z > snowline and n.z > 0.45 else 1 if c.z > 26 or n.z < 0.7 else 0)
    water(0, lake, 0.06, 0.08)
    trees(land, scatter(240, (-140, 140), (10, 190), (1.0, 2.2), 3, lambda x, y: 1.2 < land(x, y) < 28), "fir", [paint("bark", (66, 48, 36)), paint("fir", (34, 58, 44), other=(58, 80, 48), scale=1)])
    camera((-14, -30, 8), (6, 120, 22), 32)


def sunset():
    sky((255, 170, 84), (70, 84, 128), (246, 120, 84), 0.7, 41, 1.1)
    sun((0.12, 1, 0.09), (255, 170, 90), 5, 0.03)
    water(0, (30, 44, 62), 0.16, 0.5, 0.12)
    star = paint("sun", (255, 226, 160), glow=6)
    k = Kit("sun")
    k.ball((330, 2600, 210), 62, 24)
    for obj, _, _ in k.finish():
        obj.data.materials.append(star)
    def land(x, y):
        return -16 + 46 * max(0, (abs(x - 10) - 70 - y * 0.12) / 60) ** 0.6 * (1 + 0.6 * ridges(x * 0.02, y * 0.02, 5) * 0.4) if abs(x - 10) > 70 + y * 0.12 else -16
    ground(land, [paint("cliff", (74, 52, 50), other=(104, 70, 58), scale=0.1)], y=(-10, 420))
    for x, y, s, turn in ((-12, 70, 1.0, 20), (34, 150, 1.0, -30)):
        k = Kit(f"boat{x}")
        with k.at((x, y, 0), (0, 4, turn), 2.0 * s):
            k.use("WoodDark")
            k.loft([[(a, b * w, z) for b, z in ((-1, 1.3), (-0.6, 0), (0.6, 0), (1, 1.3))] for a, w in ((-4, 0.5), (-2, 1.1), (1.5, 1.2), (4.6, 0.1))])
            k.rod((0.4, 0, 0.5), (0.4, 0, 10), 0.12)
            k.use("ClothRed")
            k.loft([[(0.2, 0.05, 1.8), (-4.2, 0.6, 2.0), (-3.6, 0.9, 2.2), (0.2, 0.1, 2.0)], [(0.3, 0.05, 9.6), (0.1, 0.2, 9.6), (0.1, 0.3, 9.7), (0.3, 0.1, 9.7)]])
            k.loft([[(0.6, 0.05, 2), (4.4, 0.3, 2), (4.2, 0.6, 2.1), (0.6, 0.1, 2.1)], [(0.5, 0.05, 8.6), (0.7, 0.1, 8.6), (0.7, 0.15, 8.7), (0.5, 0.1, 8.7)]])
        materials.paint([obj for obj, _, _ in k.finish()])
    camera((0, -20, 11), (6, 120, 22), 34)


def harvest():
    sky((248, 228, 186), (110, 156, 190), (255, 248, 234), 0.7, 52)
    sun((-0.7, -0.5, 0.6), (255, 228, 176), 4)
    def land(x, y):
        return 12 * fbm(x * 0.009, y * 0.009, 8) + max(0, y - 160) * 0.07 + 3 * math.sin(x * 0.02 + y * 0.015)
    fields = [paint(f"field{i}", a, other=b, scale=0.15) for i, (a, b) in enumerate((((206, 168, 78), (222, 188, 100)), ((104, 124, 58), (128, 140, 70)),
              ((168, 142, 74), (188, 160, 90)), ((82, 106, 56), (104, 122, 60)), ((146, 96, 64), (166, 116, 80))))]
    def pick(c, n):
        a, b = c.x * 0.9 + c.y * 0.3, c.y * 0.9 - c.x * 0.3
        return hash((int(a // 46), int(b // 38) * 7 + 3)) % 5
    ground(land, fields, pick)
    edge = [(x, y, s) for x, y, s in scatter(900, (-190, 190), (6, 420), (1.0, 1.9), 6)
            if min((x * 0.9 + y * 0.3) % 46, (y * 0.9 - x * 0.3) % 38) < 2.6]
    bark = paint("bark", (74, 56, 42))
    trees(land, edge, "broad", [bark, paint("oak", (62, 84, 40), other=(112, 118, 56), scale=0.8)])
    k = Kit("farm")
    with k.at((22, 88, land(22, 88)), (0, 0, 20), 1.5):
        for x, w, h in ((0, 11, 5), (9, 6, 4)):
            k.use("Plaster")
            k.box((w, 6, h), (x, 0, h / 2))
            k.use("Terracotta")
            k.loft([[(x - w / 2 - 0.5, -3.6, h), (x - w / 2 - 0.5, 3.6, h), (x - w / 2 - 0.5, 0, h + 3.4)], [(x + w / 2 + 0.5, -3.6, h), (x + w / 2 + 0.5, 3.6, h), (x + w / 2 + 0.5, 0, h + 3.4)]])
    materials.paint([obj for obj, _, _ in k.finish()])
    camera((0, -26, 34), (8, 120, 8), 34)


def winter():
    sky((150, 168, 196), (34, 46, 78), (110, 124, 156), 0.5, 61, 0.8)
    sun((0.4, 0.8, 0.35), (190, 210, 255), 2.4)
    def land(x, y):
        return 2.5 * fbm(x * 0.02, y * 0.02, 4) + max(0, abs(x) - 14) * 0.07 + max(0, y - 120) * 0.12 - (2.2 if abs(x - 8 * math.sin(y * 0.03)) < 7 else 0)
    ground(land, [paint("snow", (214, 224, 240), other=(188, 202, 226), scale=0.08)])
    water(-1.1, (60, 84, 112), 0.08, 0.04)
    bark = paint("bark", (46, 40, 44))
    stay = lambda x, y: abs(x - 8 * math.sin(y * 0.03)) > 11  # noqa: E731
    trees(land, scatter(46, (-60, 60), (2, 110), (1.1, 2.4), 7, stay), "bare", [bark, bark], 3)
    trees(land, scatter(130, (-130, 130), (60, 230), (1.4, 2.8), 8, stay), "fir", [bark, paint("fir", (52, 70, 86), other=(190, 204, 226), scale=1.1)], 4)
    k = Kit("moon")
    k.ball((-190, 900, 330), 34, 24)
    for obj, _, _ in k.finish():
        obj.data.materials.append(paint("moon", (255, 250, 228), glow=3))
    camera((4, -22, 8), (-4, 100, 22), 32)


def canyon():
    sky((252, 206, 150), (92, 124, 168), (255, 214, 170), 0.6, 71)
    sun((-0.85, -0.2, 0.4), (255, 192, 124), 5)
    def land(x, y):
        bed = abs(x - 26 * math.sin(y * 0.014)) - 14 - 8 * fbm(y * 0.02, x * 0.004, 4)
        rise = max(0, bed) * 1.1 + 8 * fbm(x * 0.03, y * 0.03, 6)
        step = 15
        return -14 + min(78, (math.floor(rise / step) + min(1, (rise % step) / step * 3.0)) * step) * (1 if bed > 0 else 0) + 2 * fbm(x * 0.06, y * 0.06, 2)
    bands = [paint("red", (168, 84, 52), other=(190, 104, 62), scale=0.12), paint("buff", (214, 152, 96), other=(226, 172, 116), scale=0.1), paint("dust", (148, 108, 70), other=(120, 112, 62), scale=0.2)]
    ground(land, bands, lambda c, n: 2 if n.z > 0.86 else int(c.z // 9) % 2, x=(-240, 240), cells=300)
    water(-13, (62, 112, 108), 0.1, 0.1)
    camera((4, -34, 40), (0, 130, 22), 28)


def eruption():
    sky((112, 52, 46), (14, 16, 32), (54, 36, 44), 0.8, 81, 0.8)
    sun((-0.5, -0.6, 0.6), (130, 150, 210), 1.2)
    def land(x, y):
        d = math.hypot(x - 10, y - 240)
        cone = 150 * math.exp(-d / 78) if d > 12 else 150 * math.exp(-12 / 78) - 10
        return cone - 12 + (3 + cone * 0.06) * fbm(x * 0.03, y * 0.03, 9)
    ash = paint("ash", (48, 42, 48), other=(66, 56, 56), scale=0.08)
    fire = paint("fire", (255, 96, 20), glow=2.2)
    def pick(c, n):
        a = math.atan2(c.x - 10, 240 - c.y)
        d = math.hypot(c.x - 10, c.y - 240)
        return 1 if d < 150 and any(abs(a - b + 0.16 * math.sin(d * 0.07 + b * 9)) < w / (d * 0.5 + 8) for b, w in ((-0.5, 2.2), (0.15, 3.4), (0.8, 2.0))) else 0
    ground(land, [ash, fire], pick, cells=320)
    water(0, (18, 26, 42), 0.1, 0.35, 0.12)
    k = Kit("plume")
    rng = random.Random(3)
    for i in range(46):
        t = i / 46
        k.rock((10 + t * 90 + rng.uniform(-10, 10), 240, 122 + t * 110 + rng.uniform(-8, 8)), 9 + t * 30, seed=i, rough=0.5)
    for obj, _, _ in k.finish():
        obj.data.materials.append(paint("smoke", (62, 46, 50)))
    k = Kit("spray")
    for i in range(70):
        a = rng.uniform(-0.9, 0.9)
        r = rng.random() ** 0.5 * 46
        k.ball((10 + math.sin(a) * r, 232, 122 + math.cos(a) * r), rng.uniform(0.5, 1.5), 6)
    for obj, _, _ in k.finish():
        obj.data.materials.append(fire)
    glow = bpy.data.objects.new("glow", bpy.data.lights.new("glow", "POINT"))
    glow.data.energy, glow.data.color, glow.location = 5e5, (1, 0.35, 0.1), (10, 220, 160)
    bpy.context.scene.collection.objects.link(glow)
    camera((-10, -30, 14), (8, 160, 62), 30)


def lighthouse():
    sky((222, 226, 220), (94, 130, 160), (246, 244, 238), 0.85, 91)
    sun((-0.7, -0.5, 0.55), (255, 236, 204), 4)
    def land(x, y):
        coast = x - 18 - 18 * fbm(y * 0.014, 2, 5) - y * 0.1
        return min(30, coast * 3.4) + 5 * fbm(x * 0.03, y * 0.03, 3) if coast > 0 else max(-14, coast) + 2 * fbm(x * 0.1, y * 0.1, 3)
    grass, rock, foam = paint("grass", (98, 118, 64), other=(134, 142, 80), scale=0.12), paint("rock", (118, 104, 92), other=(154, 136, 116), scale=0.12), paint("foam", (232, 238, 236))
    ground(land, [grass, rock, foam], lambda c, n: 2 if 0 < c.z < 1.2 else 1 if n.z < 0.8 or c.z < 8 else 0, cells=300, y=(-30, 500))
    water(0, (44, 92, 104), 0.2, 0.6, 0.12)
    k = Kit("light")
    x, y = 52, 92
    with k.at((x, y, land(x, y) - 1), (0, 0, 0), 1.5):
        k.use("Plaster")
        k.lathe([(3.4, 0), (2.2, 19), (3.0, 19.4), (3.0, 20), (1.6, 20), (1.6, 23), (0.1, 23)], n=20)
        k.use("ClothRed")
        for z in (4, 10, 16):
            r = 3.46 - z * 0.063
            k.lathe([(r, z), (r - 0.17, z + 2.8), (r - 0.4, z + 2.8), (r - 0.4, z)], n=20)
        k.lathe([(2.0, 23), (0.1, 25.6)], n=20)
        k.use("Plaster")
        k.box((7, 5, 4), (7, 1, 2))
        k.use("Slate")
        k.loft([[(3, -2, 4), (3, 4, 4), (3, 1, 6.4)], [(11, -2, 4), (11, 4, 4), (11, 1, 6.4)]])
    materials.paint([obj for obj, _, _ in k.finish()])
    camera((-12, -46, 20), (26, 100, 34), 32)


# ---------------------------------------------------------------- portraits

def studio(wall):
    """Dark room, one window to the left."""
    sky((52, 46, 44), (30, 27, 27), strength=0.55)
    mesh("backdrop", [(-90, 26, -60), (90, 26, -60), (90, 26, 90), (-90, 26, 90)], [(0, 1, 2, 3)],
         [paint("wall", wall, other=tuple(int(c * 1.45) for c in wall), scale=0.06)])
    key = bpy.data.objects.new("key", bpy.data.lights.new("key", "AREA"))
    key.data.energy, key.data.size, key.data.color = 5200, 7, (1, 0.86, 0.66)
    key.location = (-13, -15, 15)
    key.rotation_euler = (Vector((0, 0, 2)) - key.location).to_track_quat("-Z", "Y").to_euler()
    rim = bpy.data.objects.new("rim", bpy.data.lights.new("rim", "AREA"))
    rim.data.energy, rim.data.size, rim.data.color = 1300, 5, (0.7, 0.8, 1)
    rim.location = (13, 9, 9)
    rim.rotation_euler = (Vector((0, 0, 2)) - rim.location).to_track_quat("-Z", "Y").to_euler()
    for lamp in (key, rim):
        bpy.context.scene.collection.objects.link(lamp)


def sitter(source, function, part, wall, turn=0.0, zoom=1.0, drop=0.0):
    def build():
        made = exhibit(source, function, {part} if part else None)
        points = [v.co for obj in made for v in obj.data.vertices]
        top = max(p.z for p in points)
        foot = min(p.z for p in points)
        head = [p for p in points if p.z > top - 1.6]
        middle = Vector([sum(p[i] for p in head) / len(head) for i in range(3)])
        facing = math.radians(turn)
        for obj in made:
            obj.rotation_euler.z = facing
            obj.location = -(obj.rotation_euler.to_matrix() @ Vector((middle.x, middle.y, 0)))
        studio(wall)
        view = (top - foot) * 0.62 * zoom
        aim = top - view * 0.43 - drop
        camera((0, -view * 3.1, aim + view * 0.1), (0, 0, aim), 85)
        bpy.context.scene.camera.data.sensor_fit = "VERTICAL"
        bpy.context.scene.camera.data.angle_y = 2 * math.atan(0.5 / 3.0)
    return build


WIDE, GRAND, TALL = (1000, 700), (1024, 640), (720, 960)
PICTURES = {
    "Masters1": (voyage, WIDE), "Masters2": (temple, WIDE), "Masters3": (railway, GRAND), "Masters4": (vanitas, WIDE),
    "Masters5": (moss_garden, GRAND), "Masters6": (flight, WIDE), "Masters7": (tranquility, WIDE),
    "Landscapes1": (alpine, WIDE), "Landscapes2": (sunset, GRAND), "Landscapes3": (harvest, WIDE), "Landscapes4": (winter, WIDE),
    "Landscapes5": (canyon, GRAND), "Landscapes6": (eruption, GRAND), "Landscapes7": (lighthouse, GRAND),
    "Portraits1": (sitter("exhibits_b", "garden", "Samurai1", (58, 34, 30)), TALL),
    "Portraits2": (sitter("exhibits_c", "longship", "Viking1", (44, 50, 52), -48), TALL),
    "Portraits3": (sitter("exhibits_b", "biplane", "Aviator1", (72, 62, 44)), TALL),
    "Portraits4": (sitter("exhibits_a", "lunar", "Astronaut1", (34, 38, 54)), TALL),
    "Portraits5": (sitter("exhibits_a", "pharaoh", "Jackal1", (84, 58, 32)), TALL),
    "Portraits6": (sitter("exhibits_b", "squid", "Suit1", (30, 52, 54)), TALL),
    "Portraits7": (sitter("exhibits_a", "clockwork", "Automaton1", (60, 36, 34)), TALL),
    "Portraits8": (sitter("furniture", "armour_sword", None, (44, 40, 36)), TALL),
}


def main(out, *names):
    Path(out).mkdir(parents=True, exist_ok=True)
    for name, (build, size) in PICTURES.items():
        if names and name not in names:
            continue
        for block in (bpy.data.objects, bpy.data.materials, bpy.data.worlds):
            for item in list(block):
                block.remove(item)
        bpy.data.orphans_purge(do_recursive=True)
        scene = bpy.context.scene
        scene.render.resolution_x, scene.render.resolution_y = size
        scene.view_settings.view_transform = "AgX"
        scene.eevee.use_raytracing = True
        build()
        scene.render.filepath = str(Path(out) / f"{name}.png")
        bpy.ops.render.render(write_still=True)
        print("painted", name)


main(*sys.argv[sys.argv.index("--") + 1:])
