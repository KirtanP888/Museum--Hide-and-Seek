"""Build the grand museum's models and export them to GameAssets/Grand.

    blender --background --python blender/grand/build.py -- [--preview DIR] [name ...]

Each name is a file: "Architecture", "Furniture", "Centerpiece" or an exhibit id. With none, everything is built.
Besides the .glb, each file gets a record in studio/museum/manifest/<name>.json: where every object sits (in Roblox axes), and which
ones turn or can be blended in with. --preview renders a picture of each piece instead of trusting the numbers.
"""
import importlib
import json
import logging
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

HERE = Path(__file__).parent
ROOT = HERE.parent.parent
OUTPUT = ROOT / "GameAssets" / "Grand"
MANIFEST = ROOT / "studio" / "museum" / "manifest"
sys.path.insert(0, str(HERE))

import materials  # noqa: E402
from kit import Kit, tri_count  # noqa: E402,F401

SOURCES = ["architecture", "helicopter", "exterior", "city", "course", "furniture", "statues", "centerpiece", "exhibits_a", "exhibits_b", "exhibits_c"]


def catalogue():
    """File name -> list of functions that each fill a Kit named after the piece."""
    files = {}
    for source in SOURCES:
        if (HERE / f"{source}.py").exists():
            files.update(importlib.import_module(source).FILES)
    return files


def clear():
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj)
    bpy.data.orphans_purge(do_recursive=True)


def to_roblox(v):
    return [round(v.x, 4), round(v.z, 4), round(-v.y, 4)]


def record(obj, part, material, properties):
    corners = [v.co for v in obj.data.vertices]
    low = Vector([min(c[i] for c in corners) for i in range(3)])
    high = Vector([max(c[i] for c in corners) for i in range(3)])
    size = high - low
    entry = {"part": part, "material": material, "center": to_roblox((low + high) / 2),
             "size": [round(size.x, 4), round(size.z, 4), round(size.y, 4)],
             "tris": sum(len(p.vertices) - 2 for p in obj.data.polygons)}
    if "facing" in properties:
        # Authored as a turn from -Y, the front. Roblox's LookVector is -Z, which is Blender's +Y, so half a turn more.
        entry["facing"] = (properties["facing"] + 180) % 360
    if "spin" in properties:
        center, axis, speed = properties["spin"]
        entry["spin"] = {"center": to_roblox(Vector(center)), "axis": to_roblox(Vector(axis)), "speed": speed}
        if properties.get("swing"):
            entry["spin"]["swing"] = True
    if "solid" in properties:
        entry["solid"] = properties["solid"]
    return entry


def render(objects, path, angle=(0.8, -1.5, 0.55)):
    scene = bpy.context.scene
    materials.paint(objects)
    for obj in bpy.data.objects:
        obj.hide_render = obj not in objects
    points = [obj.matrix_world @ v.co for obj in objects for v in list(obj.data.vertices)[::7]]
    low = Vector([min(p[i] for p in points) for i in range(3)])
    high = Vector([max(p[i] for p in points) for i in range(3)])
    center, reach = (low + high) / 2, (high - low).length / 2
    camera = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scene.collection.objects.link(camera)
    camera.data.angle = math.radians(38)
    direction = Vector(angle).normalized()
    camera.location = center + direction * reach / math.sin(math.radians(17)) * 0.98
    camera.rotation_euler = (center - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.clip_end = 5000
    scene.camera = camera
    lights = []
    for d, energy, size in (((-0.6, -1, 1.2), 5, 0.3), ((1, -0.3, 0.5), 1.6, 1.0), ((0.2, 1, 0.8), 2.0, 0.6)):
        lamp = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        lamp.data.energy, lamp.data.angle = energy * 0.6, size
        lamp.rotation_euler = (-Vector(d)).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(lamp)
        lights.append(lamp)
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    for obj in (camera, *lights):
        bpy.data.objects.remove(obj)


def setup_render():
    scene = bpy.context.scene
    scene.render.resolution_x, scene.render.resolution_y = 720, 620
    scene.view_settings.view_transform = "Standard"
    scene.world = scene.world or bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    background = next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND")
    background.inputs["Color"].default_value = (0.32, 0.35, 0.42, 1)
    background.inputs["Strength"].default_value = 0.7


def main(arguments):
    logging.disable(logging.WARNING)
    preview = None
    if "--preview" in arguments:
        i = arguments.index("--preview")
        preview = Path(arguments[i + 1])
        preview.mkdir(parents=True, exist_ok=True)
        del arguments[i:i + 2]
    only = {a.split(":")[1] for a in arguments if ":" in a}  # File:Piece renders that piece only
    wanted = {a.split(":")[0] for a in arguments}
    OUTPUT.mkdir(parents=True, exist_ok=True)
    MANIFEST.mkdir(parents=True, exist_ok=True)
    for file, pieces in catalogue().items():
        if wanted and file not in wanted:
            continue
        clear()
        if preview:
            setup_render()
        pieces_made, total = {}, 0
        for build in pieces:
            kit = build()
            made = kit.finish()
            pieces_made[kit.name] = [(obj, record(obj, part, material, kit.parts[part])) for obj, part, material in made]
            tris = sum(entry["tris"] for _, entry in pieces_made[kit.name])
            total += tris
            print(f"  {kit.name}: {len(made)} meshes, {tris} triangles")
            if preview and (not only or kit.name in only):
                render([obj for obj, _ in pieces_made[kit.name]], preview / f"{kit.name}.png")
        manifest = {piece: {obj.name: entry for obj, entry in entries} for piece, entries in pieces_made.items()}
        (MANIFEST / f"{file}.json").write_text(json.dumps(manifest, separators=(",", ":")))
        for obj in bpy.data.objects:
            obj.data.materials.clear()
            obj.select_set(True)
        path = OUTPUT / f"{file}.glb"
        bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_materials="NONE",
                                  export_texcoords=False, use_selection=True)
        print(f"{file}: {total} triangles, {path.stat().st_size / 1e6:.1f} MB")


main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
