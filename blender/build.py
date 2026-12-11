"""Build the museum kit in a fresh "MuseumKit" scene and export each module to GameAssets.

Run inside Blender:  exec(compile(open(path).read(), path, "exec"), {"__file__": path})
or headless:         blender --background --python blender/build.py
"""
import importlib
import logging
import sys
from pathlib import Path

import bpy

HERE = Path(__file__).parent
OUTPUT = HERE.parent / "GameAssets"
sys.path.insert(0, str(HERE))

import museum_lib
import hallways
import rooms

for module in (museum_lib, hallways, rooms):
    importlib.reload(module)  # a live Blender session keeps old versions otherwise

SPACING = 14
MODULES = [hallways.straight, hallways.corner, hallways.t_intersection,
           rooms.paleontology, rooms.maritime, rooms.classical, rooms.surreal]


def fresh_scene():
    scene = bpy.data.scenes.new("MuseumKit")
    for window in bpy.context.window_manager.windows:
        window.scene = scene
    for old in [s for s in bpy.data.scenes if s.name.startswith("MuseumKit") and s != scene]:
        for obj in list(old.objects):
            bpy.data.objects.remove(obj)
        bpy.data.scenes.remove(old)
    scene.name = "MuseumKit"
    bpy.data.orphans_purge(do_recursive=True)


def export(root):
    """Write one module, moved to the origin, as a self-contained GLB."""
    home = root.location.copy()
    root.location = (0, 0, 0)
    bpy.context.view_layer.update()
    for obj in bpy.context.scene.objects:
        obj.select_set(obj == root or obj.parent == root)
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / f"{root.name}.glb"), export_format="GLB",
                              use_selection=True, use_active_scene=True)
    root.location = home


def main():
    logging.disable(logging.WARNING)  # the glTF exporter logs every mesh
    fresh_scene()
    museum_lib.create_materials()
    for i, build in enumerate(MODULES):
        build((i * SPACING, 0, 0))
    OUTPUT.mkdir(exist_ok=True)
    for root in [o for o in bpy.context.scene.objects if o.type == "EMPTY"]:
        export(root)
        tris = sum(len(p.vertices) - 2 for o in root.children for p in o.data.polygons)
        print(f"{root.name}: {len(root.children)} meshes, {tris} triangles")


main()
