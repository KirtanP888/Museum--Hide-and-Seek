"""Shared dimensions, materials and mesh helpers for the museum kit.

Units are metres, Z up. A cell is 10 x 10 m with its origin at the bottom-centre.
"""
import math
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

TEXTURES = Path(__file__).parent / "textures"

HALF = 5.0          # half a cell
HEIGHT = 8.0        # full cell height
FLOOR = 0.2         # floor slab thickness; the walking surface is at this height
HALL_HALF = 2.5     # half the corridor width, and the vault radius
SPRING = FLOOR + 4  # height where the vault starts

# Flat colours for low-poly props, packed in one 4x4 swatch texture.
SWATCHES = {
    "fur": (0.36, 0.22, 0.13), "fur_dark": (0.22, 0.13, 0.08), "ivory": (0.86, 0.80, 0.66),
    "skin": (0.66, 0.45, 0.33), "hair": (0.09, 0.06, 0.05), "dirt": (0.34, 0.28, 0.21),
    "rock": (0.42, 0.41, 0.39), "iron": (0.13, 0.14, 0.16), "cloth": (0.83, 0.77, 0.63),
    "red": (0.50, 0.10, 0.09), "navy": (0.10, 0.14, 0.26), "gold": (0.78, 0.58, 0.22),
    "sea": (0.07, 0.25, 0.33), "foam": (0.72, 0.84, 0.86), "pine": (0.11, 0.25, 0.15),
    "moon": (0.42, 0.58, 0.80),
}
SWATCH_NAMES = list(SWATCHES)

# Texture tile size in metres. 10 m is a whole number of tiles, so grids line up across cells.
TILE = {"Marble": 10 / 5, "Plaster": 10 / 5, "DarkWood": 10 / 5, "Mirror": 1.0}


# ---------------------------------------------------------------- materials

def _save_image(name, rgb):
    """Write an (h, w, 3) array, top row first, as textures/<name>.png."""
    h, w, _ = rgb.shape
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = np.clip(rgb[::-1], 0, 1)
    image = bpy.data.images.new(name, w, h)
    image.pixels.foreach_set(rgba.ravel())
    image.filepath_raw = str(TEXTURES / f"{name}.png")
    image.file_format = "PNG"
    image.save()
    bpy.data.images.remove(image)


def _read_image(filename):
    image = bpy.data.images.load(str(TEXTURES / filename))
    w, h = image.size
    pixels = np.empty(w * h * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    bpy.data.images.remove(image)
    return pixels.reshape(h, w, 4)[::-1, :, :3]


def _op_art(size=1024):
    """2x2 atlas: nested squares, sunburst, waves, warped checker."""
    n = size // 2
    y, x = np.mgrid[0:n, 0:n] / n * 2 - 1
    r, angle = np.hypot(x, y), np.arctan2(y, x)
    squares = np.sin(np.maximum(abs(x), abs(y)) * 34 + 0.8 * np.sin(x * 3))
    burst = np.sin(angle * 18 + r * 1.5)
    waves = np.sin((x + 0.16 * np.sin(y * 7)) * 38)
    bulge = 1 + 1.3 * np.exp(-3 * r * r)
    checker = np.sin(x / bulge * 24) * np.sin(y / bulge * 24)
    atlas = np.block([[squares, burst], [waves, checker]])
    grey = np.where(atlas > 0, 0.9, 0.03)
    return np.repeat(grey[..., None], 3, axis=2)


def generate_textures():
    """Grade the Poly Haven base colours to the reference art and make the flat textures."""
    marble = _read_image("marble_01_diff_1k.jpg")
    lum = marble.mean(axis=2, keepdims=True)
    lum = 0.66 + (lum - lum.mean()) * 1.5
    _save_image("marble_cool", lum * np.array([0.93, 0.98, 1.06]))
    _save_image("dark_wood_deep", _read_image("dark_wood_diff_1k.jpg") * np.array([0.62, 0.66, 0.72]))

    palette = np.array([SWATCHES[n] for n in SWATCH_NAMES]).reshape(4, 4, 3)
    _save_image("palette", palette.repeat(32, axis=0).repeat(32, axis=1))
    _save_image("mirror", np.full((32, 32, 3), (0.80, 0.84, 0.92)))
    _save_image("mirror_arm", np.full((32, 32, 3), (1.0, 0.08, 1.0)))
    _save_image("op_art", _op_art())


def _material(name, diffuse, normal=None, arm=None):
    """Principled material; arm packs occlusion, roughness, metalness in R, G, B."""
    old = bpy.data.materials.get(name)
    if old:
        bpy.data.materials.remove(old)
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = 0.85

    def texture(filename, non_color):
        node = nodes.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(str(TEXTURES / filename), check_existing=True)
        if non_color:
            node.image.colorspace_settings.name = "Non-Color"
        else:
            node.image.reload()
        return node.outputs["Color"]

    links.new(texture(diffuse, False), bsdf.inputs["Base Color"])
    if arm:
        split = nodes.new("ShaderNodeSeparateColor")
        links.new(texture(arm, True), split.inputs["Color"])
        links.new(split.outputs["Green"], bsdf.inputs["Roughness"])
        links.new(split.outputs["Blue"], bsdf.inputs["Metallic"])
    if normal:
        bump = nodes.new("ShaderNodeNormalMap")
        links.new(texture(normal, True), bump.inputs["Color"])
        links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])


def create_materials():
    generate_textures()
    _material("Marble", "marble_cool.png", "marble_01_nor_gl_1k.jpg", "marble_01_arm_1k.jpg")
    _material("Plaster", "white_stucco_diff_1k.jpg", "white_stucco_nor_gl_1k.jpg", "white_stucco_arm_1k.jpg")
    _material("DarkWood", "dark_wood_deep.png", "dark_wood_nor_gl_1k.jpg", "dark_wood_arm_1k.jpg")
    _material("Mirror", "mirror.png", arm="mirror_arm.png")
    _material("OpArt", "op_art.png")
    _material("Palette", "palette.png")


# ---------------------------------------------------------------- geometry

class Builder:
    """Collects primitives into one mesh. `matrix` is applied to everything added."""

    def __init__(self):
        self.bm = bmesh.new()
        self.swatch = self.bm.faces.layers.int.new("swatch")
        self.matrix = Matrix()

    def _add(self, verts, faces, color=None):
        """color is a swatch name, or a function of the face centre returning one."""
        made = [self.bm.verts.new(self.matrix @ Vector(v)) for v in verts]
        for face in faces:
            f = self.bm.faces.new([made[i] for i in face])
            name = color(f.calc_center_median()) if callable(color) else color
            f[self.swatch] = SWATCH_NAMES.index(name) if name else 0

    def box(self, size, center, color=None, rot=(0, 0, 0), taper=1.0):
        """Box whose top face is scaled by taper."""
        x, y, z = (s / 2 for s in size)
        turn = Euler(rot).to_matrix()
        verts = [turn @ Vector((sx * x * t, sy * y * t, sz)) + Vector(center)
                 for sz, t in ((-z, 1), (z, taper))
                 for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        self._add(verts, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4),
                          (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], color)

    def span(self, a, b, color=None):
        """Axis-aligned box between two opposite corners."""
        a, b = Vector(a), Vector(b)
        self.box([abs(d) for d in b - a], (a + b) / 2, color)

    def loft(self, rings, color=None):
        """Skin equal-length rings of points and cap both ends."""
        n = len(rings[0])
        faces = [(r * n + i, r * n + (i + 1) % n, (r + 1) * n + (i + 1) % n, (r + 1) * n + i)
                 for r in range(len(rings) - 1) for i in range(n)]
        last = (len(rings) - 1) * n
        faces += [tuple(range(n))[::-1], tuple(range(last, last + n))]
        self._add([p for ring in rings for p in ring], faces, color)

    def tube(self, points, radii, color=None, sides=8, flat=1.0):
        """Tapered tube along a polyline; flat squashes the section front to back."""
        pts = [Vector(p) for p in points]
        rings = []
        for i, (p, r) in enumerate(zip(pts, radii)):
            along = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            ref = Vector((1, 0, 0)) if abs(along.x) < 0.9 else Vector((0, 1, 0))
            side = (ref - along * ref.dot(along)).normalized()
            front = along.cross(side) * flat
            rings.append([p + r * (math.cos(t) * side + math.sin(t) * front)
                          for t in (math.tau * k / sides for k in range(sides))])
        self.loft(rings, color)

    def lathe(self, profile, center=(0, 0, 0), color=None, sides=12):
        """Revolve (radius, z) pairs around a vertical axis."""
        c = Vector(center)
        self.loft([[c + Vector((r * math.cos(math.tau * k / sides), r * math.sin(math.tau * k / sides), z))
                    for k in range(sides)] for r, z in profile], color)

    def ball(self, center, radii, color=None, detail=2, rot=(0, 0, 0), jitter=None):
        """Icosphere ellipsoid; jitter is a random.Random that roughens it into a rock."""
        tmp = bmesh.new()
        bmesh.ops.create_icosphere(tmp, subdivisions=detail, radius=1)
        turn = Euler(rot).to_matrix()
        verts = []
        for v in tmp.verts:
            k = jitter.uniform(0.75, 1.1) if jitter else 1
            verts.append(turn @ Vector([c * r * k for c, r in zip(v.co, radii)]) + Vector(center))
        faces = [[v.index for v in f.verts] for f in tmp.faces]
        tmp.free()
        self._add(verts, faces, color)

    def terrain(self, size, cells, z0, height, color):
        """Block with a height-mapped top; height is a function of (x, y)."""
        (sx, sy), (nx, ny) = size, cells
        def at(i, j):
            return -sx / 2 + sx * i / nx, -sy / 2 + sy * j / ny
        verts = [(*at(i, j), height(*at(i, j))) for j in range(ny + 1) for i in range(nx + 1)]
        row = nx + 1
        faces = [(j * row + i, j * row + i + 1, (j + 1) * row + i + 1, (j + 1) * row + i)
                 for j in range(ny) for i in range(nx)]
        rim = ([i for i in range(nx)] + [j * row + nx for j in range(ny)]
               + [ny * row + i for i in range(nx, 0, -1)] + [j * row for j in range(ny, 0, -1)])
        base = len(verts)
        verts += [(verts[i][0], verts[i][1], z0) for i in rim]
        n = len(rim)
        faces += [(rim[(k + 1) % n], rim[k], base + k, base + (k + 1) % n) for k in range(n)]
        faces.append(tuple(base + k for k in range(n))[::-1])
        self._add(verts, faces, color)

    def arch(self, half, spring, band, y0, y1, z0=FLOOR):
        """Arched frame along Y: opening of half-width `half`, frame `band` wide around it."""
        inner, outer = arch_profile(half, spring, z0), arch_profile(half + band, spring, z0)
        self.loft([[(ix, y0, iz), (ox, y0, oz), (ox, y1, oz), (ix, y1, iz)]
                   for (ix, iz), (ox, oz) in zip(inner, outer)])

    def mesh(self, mesh, color=None):
        self._add([v.co for v in mesh.vertices], [tuple(p.vertices) for p in mesh.polygons], color)
        bpy.data.meshes.remove(mesh)

    def to_mesh(self, name):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        mesh = bpy.data.meshes.new(name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        return mesh


def arch_profile(half, spring, z0, steps=20):
    """(x, z) outline of a round-headed opening, left foot to right foot."""
    arc = [(-half * math.cos(math.pi * k / steps), spring + half * math.sin(math.pi * k / steps))
           for k in range(steps + 1)]
    return [(-half, z0), *arc, (half, z0)]


def _evaluated(mesh, modifiers):
    """Apply [(type, {settings})] to mesh and return the result, consuming the input."""
    obj = bpy.data.objects.new("tmp", mesh)
    bpy.context.scene.collection.objects.link(obj)
    for kind, settings in modifiers:
        mod = obj.modifiers.new(kind, kind)
        for key, value in settings.items():
            setattr(mod, key, value)
    graph = bpy.context.evaluated_depsgraph_get()
    result = bpy.data.meshes.new_from_object(obj.evaluated_get(graph))
    bpy.data.objects.remove(obj)
    bpy.data.meshes.remove(mesh)
    return result


def fuse(builder, voxel, tris):
    """Melt overlapping primitives into one sculpted skin of about `tris` triangles."""
    solid = _evaluated(builder.to_mesh("fuse"), [("REMESH", {"mode": "VOXEL", "voxel_size": voxel})])
    ratio = min(1, tris / (2 * len(solid.polygons)))
    return _evaluated(solid, [("DECIMATE", {"ratio": ratio})])


def carve(block, cutters):
    """Subtract each cutter Builder from the block Builder."""
    tools = []
    for cutter in cutters:
        tool = bpy.data.objects.new("cutter", cutter.to_mesh("cutter"))
        bpy.context.scene.collection.objects.link(tool)
        tools.append(tool)
    result = _evaluated(block.to_mesh("block"),
                        [("BOOLEAN", {"operation": "DIFFERENCE", "solver": "EXACT", "object": t}) for t in tools])
    for tool in tools:
        mesh = tool.data
        bpy.data.objects.remove(tool)
        bpy.data.meshes.remove(mesh)
    return result


# ---------------------------------------------------------------- objects

def module_root(name, location):
    """Empty at the cell's bottom-centre that every piece of the module hangs from."""
    root = bpy.data.objects.new(name, None)
    root.location = location
    root.empty_display_size = 0.5
    bpy.context.scene.collection.objects.link(root)
    return root


def finish(root, name, builder, material, location=(0, 0, 0), turn=0.0, smooth=30, uv=None):
    """Turn a Builder into a single-material object under root, UV-mapped for its material.

    Location is the object's own pivot, so props keep a base-centre pivot of their own.
    """
    swatched = material == "Palette"
    mesh = builder.to_mesh(f"{root.name}_{name}")
    mesh.materials.append(bpy.data.materials[material])
    layer = mesh.uv_layers.new(name="UVMap")
    swatch = mesh.attributes["swatch"].data
    for poly in mesh.polygons:
        n = [abs(c) for c in poly.normal]
        axis = n.index(max(n))
        for i in poly.loop_indices:
            co = mesh.vertices[mesh.loops[i].vertex_index].co
            if swatched:
                s = swatch[poly.index].value
                layer.data[i].uv = ((s % 4 + 0.5) / 4, 1 - (s // 4 + 0.5) / 4)
            elif uv:
                layer.data[i].uv = uv(co)
            else:
                u, v = ((co.y, co.z), (co.x, co.z), (co.x, co.y))[axis]
                layer.data[i].uv = (u / TILE[material], v / TILE[material])
    mesh.attributes.remove(mesh.attributes["swatch"])
    mesh.polygons.foreach_set("use_smooth", [smooth > 0] * len(mesh.polygons))
    if smooth:
        mesh.set_sharp_from_angle(angle=math.radians(smooth))

    obj = bpy.data.objects.new(mesh.name, mesh)
    obj.parent = root
    obj.location = location
    obj.rotation_euler.z = turn
    bpy.context.scene.collection.objects.link(obj)
    return obj
