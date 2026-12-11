"""Build the hallway props and the 16 extra exhibits in an "ExhibitKit" scene and export them.

Needs the Museum Kit materials; run build.py first if the file doesn't have them.
Run inside Blender:  exec(compile(open(path).read(), path, "exec"), {"__file__": path, "ONLY": [...]})
ONLY (optional) limits the run to some names and leaves the rest of the scene alone.
"""
import importlib
import logging
import sys
from pathlib import Path

import bpy

HERE = Path(__file__).parent
ASSETS = HERE.parent / "GameAssets"
sys.path.insert(0, str(HERE))

import museum_lib
import hallways
import rooms
import props
import exhibits

for module in (museum_lib, hallways, rooms, props, exhibits):
    importlib.reload(module)

SPACING = 14
JOBS = [(name, props.build, "Props") for name in props.PROPS]
JOBS += [(name, exhibits.build, "Exhibits") for name in exhibits.EXHIBITS]


def clear(root):
    for mesh in [obj.data for obj in root.children]:
        bpy.data.meshes.remove(mesh)  # takes its object along, and frees the name for the rebuild
    bpy.data.objects.remove(root)


def export(root, path):
    home = root.location.copy()
    root.location = (0, 0, 0)
    bpy.context.view_layer.update()
    for obj in bpy.context.scene.objects:
        obj.select_set(obj == root or obj.parent == root)
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=True, use_active_scene=True)
    root.location = home


def main(only):
    logging.disable(logging.WARNING)  # the glTF exporter logs every mesh
    window = bpy.context.window_manager.windows[0]
    previous = window.scene
    scene = bpy.data.scenes.get("ExhibitKit") or bpy.data.scenes.new("ExhibitKit")
    window.scene = scene
    try:
        for i, (name, build, folder) in enumerate(JOBS):
            if only and name not in only:
                continue
            root_name = f"Room_{name}" if folder == "Exhibits" else name
            old = scene.objects.get(root_name)
            if old:
                clear(old)
            root = build(name, ((i % 8) * SPACING, (i // 8) * SPACING, 0))
            (ASSETS / folder).mkdir(parents=True, exist_ok=True)
            export(root, ASSETS / folder / f"{root.name}.glb")
            tris = [sum(len(p.vertices) - 2 for p in o.data.polygons) for o in root.children]
            print(f"{root.name}: {len(tris)} meshes, {sum(tris)} triangles, biggest {max(tris)}")
    finally:
        window.scene = previous  # other people may be working in this Blender


main(globals().get("ONLY"))
