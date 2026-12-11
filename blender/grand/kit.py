"""Mesh toolkit for the grand museum.

Units are STUDS (not metres), Z up, fronts towards -Y. A Kit collects primitives into one mesh per material and part.
Objects are named  <Piece>-<Part>__<Material>;  studio/museum/Assets.luau turns the material name into a Roblox
material and colour, so nothing here is textured and every copy of a piece shares its meshes.
"""
import math
import random
from contextlib import contextmanager

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

TAU = math.tau
MAX_TRIS = 19000  # Roblox refuses meshes over 20,000 triangles


def polar(r, degrees, z=0.0):
    a = math.radians(degrees)
    return Vector((r * math.cos(a), r * math.sin(a), z))


def smooth_path(points, steps=6):
    """Catmull-Rom curve through the points."""
    p = [Vector(q) for q in points]
    if len(p) < 3:
        return p
    p = [2 * p[0] - p[1], *p, 2 * p[-1] - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        for k in range(steps):
            t = k / steps
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                              + (3 * b - a - 3 * c + d) * t ** 3))
    return [*out, p[-2]]


def lerp_list(values, n):
    """Resample a list of numbers to n entries."""
    if isinstance(values, (int, float)):
        return [values] * n
    out = []
    for i in range(n):
        t = i / max(1, n - 1) * (len(values) - 1)
        k = min(int(t), len(values) - 2) if len(values) > 1 else 0
        out.append(values[k] + (values[min(k + 1, len(values) - 1)] - values[k]) * (t - k))
    return out


class Kit:
    def __init__(self, name):
        self.name = name
        self.meshes = {}             # (part, material) -> bmesh
        self.parts = {}              # part -> properties for the manifest
        self.part_name = "Main"
        self.material = "Limestone"
        self.matrix = Matrix()
        self.rng = random.Random(name)
        self.sharp = 38              # degrees between faces that show as an edge

    # ------------------------------------------------------------ state

    def use(self, material):
        self.material = material
        return self

    @contextmanager
    def part(self, name, **properties):
        """Group what follows into its own objects. Properties: facing (degrees) or spin=(centre, axis, degrees/s, or degrees each way if it swings)."""
        before = self.part_name
        self.part_name = name
        self.parts.setdefault(name, {}).update(properties)
        yield self
        self.part_name = before

    @contextmanager
    def at(self, location=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
        before = self.matrix
        turn = Matrix.Identity(4)
        for axis, degrees in zip("XYZ", rot):
            turn = Matrix.Rotation(math.radians(degrees), 4, axis) @ turn
        size = Matrix.Diagonal((*((scale,) * 3 if isinstance(scale, (int, float)) else scale), 1))
        self.matrix = before @ Matrix.Translation(location) @ turn @ size
        yield self
        self.matrix = before

    def radial(self, count, start=0.0):
        """Yield with the frame turned to each of `count` even steps around Z."""
        for k in range(count):
            with self.at(rot=(0, 0, start + 360 * k / count)):
                yield k

    def add(self, verts, faces):
        key = (self.part_name, self.material)
        bm = self.meshes.get(key)
        if bm is None:
            bm = self.meshes[key] = bmesh.new()
            self.parts.setdefault(self.part_name, {})
        made = [bm.verts.new(self.matrix @ Vector(v)) for v in verts]
        new = []
        for face in faces:
            corners = [made[i] for i in face]
            if len(set(corners)) >= 3 and not bm.faces.get(corners):
                new.append(bm.faces.new(corners))
        return new

    def closed(self, verts, faces):
        """Add a closed solid, with its normals made to point out."""
        new = self.add(verts, faces)
        bm = self.meshes[(self.part_name, self.material)]
        bmesh.ops.recalc_face_normals(bm, faces=new)

    # ------------------------------------------------------------ solids

    def box(self, size, center=(0, 0, 0), bevel=0.06, rot=(0, 0, 0), taper=1.0):
        """Chamfered box; taper scales the top."""
        x, y, z = (s / 2 for s in size)
        b = min(bevel, x * 0.45, y * 0.45, z * 0.45)
        with self.at(center, rot):
            rings = []
            for h, inset in ((-z, b), (-z + b, 0), (z - b, 0), (z, b)) if b > 0 else ((-z, 0), (z, 0)):
                t = 1 + (taper - 1) * (h + z) / (2 * z)
                px, py = x * t - inset, y * t - inset
                if b > 0:
                    c = b if inset == 0 else 0.0
                    ring = [(-px + c, -py, h), (px - c, -py, h), (px, -py + c, h), (px, py - c, h),
                            (px - c, py, h), (-px + c, py, h), (-px, py - c, h), (-px, -py + c, h)]
                else:
                    ring = [(-px, -py, h), (px, -py, h), (px, py, h), (-px, py, h)]
                rings.append(ring)
            self.loft(rings)

    def span(self, a, b, bevel=0.06):
        self.box([abs(q - p) for p, q in zip(a, b)], [(p + q) / 2 for p, q in zip(a, b)], bevel)

    def loft(self, rings, caps=True, closed=True, loop=False):
        """Skin equal-length rings. closed joins each ring's ends; loop joins the last ring to the first."""
        n, m = len(rings[0]), len(rings)
        faces = []
        for r in range(m if loop else m - 1):
            s = (r + 1) % m
            for i in range(n if closed else n - 1):
                j = (i + 1) % n
                faces.append((r * n + i, r * n + j, s * n + j, s * n + i))
        if caps and closed and not loop:
            faces += [tuple(range(n))[::-1], tuple(range((m - 1) * n, m * n))]
        verts = [p for ring in rings for p in ring]
        if closed and (caps or loop):
            self.closed(verts, faces)
        else:
            self.add(verts, faces)

    def lathe(self, profile, center=(0, 0, 0), n=24, arc=360.0, start=0.0, flute=None):
        """Revolve (radius, z) pairs. flute=(count, depth) cuts scallops into the radius."""
        c = Vector(center)
        full = arc >= 359.99
        rings = []
        for r, z in profile:
            ring = []
            for k in range(n if full else n + 1):
                a = start + arc * k / n
                q = r
                if flute:
                    q -= flute[1] * abs(math.sin(math.radians(a) * flute[0] / 2)) ** 0.6 if r > flute[1] * 2 else 0
                ring.append(c + polar(max(q, 0.0005), a, z))
            rings.append(ring)
        if full:
            self.loft(rings)
        else:                                  # a solid wedge: close through the axis side
            self.loft(rings, caps=False, closed=False)

    def cyl(self, r, z0, z1, center=(0, 0), n=24, r2=None, bevel=0.05):
        r2 = r if r2 is None else r2
        b = min(bevel, (z1 - z0) * 0.3, r * 0.3)
        profile = [(r - b, z0), (r, z0 + b), (r2, z1 - b), (max(r2 - b, 0.001), z1)] if b > 0 else [(r, z0), (r2, z1)]
        self.lathe(profile, (*center, 0), n)

    def rod(self, p, q, r, n=8, r2=None):
        self.tube([p, q], [r, r if r2 is None else r2], n)

    def tube(self, points, radii, n=8, curve=0, flat=1.0, loop=False, up=None):
        """Round bar along a path. curve subdivides it smoothly; flat squashes one axis of the section."""
        pts = smooth_path(points, curve) if curve else [Vector(p) for p in points]
        radii = lerp_list(radii, len(pts))
        rings, side = [], None
        count = len(pts)
        twist = 0.0
        if loop and up is None:              # how far the section has turned after one lap, to be spread along it
            first = last = None
            for i in range(count + 1):
                along = (pts[(i + 1) % count] - pts[(i - 1) % count]).normalized()
                if last is None:
                    ref = Vector((0, 0, 1)) if abs(along.z) < 0.9 else Vector((1, 0, 0))
                    first = last = ref.cross(along).normalized()
                else:
                    last = (last - along * last.dot(along)).normalized()
            twist = math.atan2(along.dot(last.cross(first)), last.dot(first))
        for i, p in enumerate(pts):
            ahead = pts[(i + 1) % count] if loop else pts[min(i + 1, count - 1)]
            behind = pts[i - 1] if loop or i else pts[0]
            along = (ahead - behind).normalized()
            if up is not None:
                side = Vector(up).cross(along).normalized()
            elif side is None:
                ref = Vector((0, 0, 1)) if abs(along.z) < 0.9 else Vector((1, 0, 0))
                side = ref.cross(along).normalized()
            else:
                side = (side - along * side.dot(along)).normalized()
            front = along.cross(side) * flat
            rings.append([p + radii[i] * (math.cos(t) * side + math.sin(t) * front)
                          for t in (TAU * k / n + twist * i / count for k in range(n))])
        self.loft(rings, loop=loop)

    def torus(self, center, big, small, axis=(0, 0, 1), n=48, m=8, arc=360.0, start=0.0, flat=1.0):
        with self.at(center):
            turn = Vector((0, 0, 1)).rotation_difference(Vector(axis)).to_matrix().to_4x4()
            before, self.matrix = self.matrix, self.matrix @ turn
            full = arc >= 359.99
            rings = []
            for k in range(n if full else n + 1):
                a = start + arc * k / n
                rings.append([polar(big + small * math.cos(t), a, small * flat * math.sin(t))
                              for t in (TAU * j / m for j in range(m))])
            self.loft(rings, caps=not full, loop=full)
            self.matrix = before

    def band(self, center, r0, r1, half, axis=(0, 0, 1), n=64):
        """Flat ring with a rectangular section: radii r0..r1, thickness 2 * half along the axis."""
        with self.at(center):
            turn = Vector((0, 0, 1)).rotation_difference(Vector(axis)).to_matrix().to_4x4()
            before, self.matrix = self.matrix, self.matrix @ turn
            b = min(0.06, half * 0.4, (r1 - r0) * 0.3)
            section = [(r0 + b, -half), (r1 - b, -half), (r1, -half + b), (r1, half - b),
                       (r1 - b, half), (r0 + b, half), (r0, half - b), (r0, -half + b)]
            self.loft([[polar(r, 360 * k / n, z) for r, z in section] for k in range(n)], loop=True)
            self.matrix = before

    def sweep_arc(self, section, a0, a1, n=24, full=False):
        """Sweep a closed (radius, z) section about Z between two angles (degrees)."""
        count = n if full else n + 1
        self.loft([[polar(r, a0 + (a1 - a0) * k / n, z) for r, z in section] for k in range(count)],
                  caps=not full, loop=full)

    def extrude(self, outline, depth, axis="Y", center=(0, 0, 0)):
        """Extrude a 2D outline. Y: outline is (x, z); X: (y, z); Z: (x, y). Centred on the axis."""
        place = {"Y": lambda p, d: (p[0], d, p[1]), "X": lambda p, d: (d, p[0], p[1]),
                 "Z": lambda p, d: (p[0], p[1], d)}[axis]
        with self.at(center):
            self.loft([[place(p, d) for p in outline] for d in (-depth / 2, depth / 2)])

    def ball(self, center, r, n=16, rot=(0, 0, 0)):
        rx, ry, rz = (r, r, r) if isinstance(r, (int, float)) else r
        m = max(6, n // 2)
        with self.at(center, rot):
            rings = [[(rx * math.sin(math.pi * j / m) * math.cos(TAU * k / n),
                       ry * math.sin(math.pi * j / m) * math.sin(TAU * k / n),
                       -rz * math.cos(math.pi * j / m)) for k in range(n)] for j in range(1, m)]
            verts = [p for ring in rings for p in ring] + [(0, 0, -rz), (0, 0, rz)]
            last = (m - 2) * n
            faces = [(r_ * n + i, r_ * n + (i + 1) % n, (r_ + 1) * n + (i + 1) % n, (r_ + 1) * n + i)
                     for r_ in range(m - 2) for i in range(n)]
            faces += [(len(verts) - 2, (i + 1) % n, i) for i in range(n)]
            faces += [(len(verts) - 1, last + i, last + (i + 1) % n) for i in range(n)]
            self.closed(verts, faces)

    def rock(self, center, r, seed=0, detail=2, rough=0.28, rot=(0, 0, 0)):
        """Ico ball pushed about by noise."""
        tmp = bmesh.new()
        bmesh.ops.create_icosphere(tmp, subdivisions=detail, radius=1)
        rx, ry, rz = (r, r, r) if isinstance(r, (int, float)) else r
        offset = Vector((seed * 7.13, seed * 3.7, seed * 1.9))
        verts = []
        for v in tmp.verts:
            k = 1 + rough * (noise.noise(v.co * 1.3 + offset) * 1.4 + noise.noise(v.co * 3.1 + offset) * 0.6)
            verts.append((v.co.x * rx * k, v.co.y * ry * k, v.co.z * rz * k))
        faces = [[v.index for v in f.verts] for f in tmp.faces]
        tmp.free()
        with self.at(center, rot):
            self.closed(verts, faces)

    def crystal(self, base, tip, r, sides=6, seed=0):
        """Faceted prism with a pointed end, from base towards tip."""
        base, tip = Vector(base), Vector(tip)
        axis = tip - base
        length = axis.length
        before = self.matrix
        self.matrix = before @ Matrix.Translation(base) @ Vector((0, 0, 1)).rotation_difference(axis).to_matrix().to_4x4()
        rnd = random.Random(seed)
        shape = [(rnd.uniform(0.85, 1.1), 360 * k / sides + rnd.uniform(-6, 6)) for k in range(sides)]
        rings = [[polar(r * s * k, a, z * length) for s, a in shape] for k, z in ((0.8, 0), (1, 0.25), (0.92, 0.78))]
        n = sides
        verts = [p for ring in rings for p in ring] + [(r * rnd.uniform(-0.3, 0.3), r * rnd.uniform(-0.3, 0.3), length)]
        faces = [(q * n + i, q * n + (i + 1) % n, (q + 1) * n + (i + 1) % n, (q + 1) * n + i) for q in range(2) for i in range(n)]
        faces += [(2 * n + i, 2 * n + (i + 1) % n, 3 * n) for i in range(n)] + [tuple(range(n))[::-1]]
        self.closed(verts, faces)
        self.matrix = before

    def disc_terrain(self, radius, height, z0=0.0, rings=14, n=48, squash=1.0):
        """Round block whose top is height(x, y)."""
        verts = [(0, 0, height(0, 0))]
        for j in range(1, rings + 1):
            for k in range(n):
                p = polar(radius * j / rings, 360 * k / n)
                verts.append((p.x, p.y * squash, height(p.x, p.y * squash)))
        outer = 1 + (rings - 1) * n
        base = len(verts)
        verts += [(verts[outer + k][0], verts[outer + k][1], z0) for k in range(n)]
        faces = [(0, 1 + k, 1 + (k + 1) % n) for k in range(n)]
        for j in range(rings - 1):
            a, b = 1 + j * n, 1 + (j + 1) * n
            faces += [(a + k, b + k, b + (k + 1) % n, a + (k + 1) % n) for k in range(n)]
        faces += [(outer + k, base + k, base + (k + 1) % n, outer + (k + 1) % n) for k in range(n)]
        faces.append(tuple(base + k for k in range(n))[::-1])
        self.closed(verts, faces)

    def grid_terrain(self, size, cells, height, z0=0.0, center=(0, 0, 0)):
        """Rectangular block whose top is height(x, y)."""
        (sx, sy), (nx, ny) = size, cells
        def at(i, j):
            return -sx / 2 + sx * i / nx, -sy / 2 + sy * j / ny
        verts = [(*at(i, j), height(*at(i, j))) for j in range(ny + 1) for i in range(nx + 1)]
        row = nx + 1
        faces = [(j * row + i, j * row + i + 1, (j + 1) * row + i + 1, (j + 1) * row + i) for j in range(ny) for i in range(nx)]
        rim = ([i for i in range(nx)] + [j * row + nx for j in range(ny)]
               + [ny * row + i for i in range(nx, 0, -1)] + [j * row for j in range(ny, 0, -1)])
        base, n = len(verts), len(rim)
        verts += [(verts[i][0], verts[i][1], z0) for i in rim]
        faces += [(rim[(k + 1) % n], rim[k], base + k, base + (k + 1) % n) for k in range(n)]
        faces.append(tuple(base + k for k in range(n))[::-1])
        with self.at(center):
            self.closed(verts, faces)

    # ------------------------------------------------------------ sculpture

    def sculpt(self, shape, voxel=0.12, tris=5000, smooth=4):
        """Melt a Kit's overlapping solids into one skin and add it in the current material."""
        merged = bmesh.new()
        for bm in shape.meshes.values():
            mesh = bpy.data.meshes.new("tmp")
            bm.to_mesh(mesh)
            merged.from_mesh(mesh)
            bpy.data.meshes.remove(mesh)
        mesh = bpy.data.meshes.new("sculpt")
        merged.to_mesh(mesh)
        merged.free()
        obj = bpy.data.objects.new("sculpt", mesh)
        bpy.context.scene.collection.objects.link(obj)
        remesh = obj.modifiers.new("r", "REMESH")
        remesh.mode, remesh.voxel_size = "VOXEL", voxel
        if smooth:
            soften = obj.modifiers.new("s", "SMOOTH")
            soften.factor, soften.iterations = 0.5, smooth
        result = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        count = sum(len(p.vertices) - 2 for p in result.polygons)
        if count > tris:
            thin = bpy.data.objects.new("thin", result)
            bpy.context.scene.collection.objects.link(thin)
            thin.modifiers.new("d", "DECIMATE").ratio = tris / count
            reduced = bpy.data.meshes.new_from_object(thin.evaluated_get(bpy.context.evaluated_depsgraph_get()))
            bpy.data.objects.remove(thin)
            bpy.data.meshes.remove(result)
            result = reduced
        self.add([v.co.copy() for v in result.vertices], [tuple(p.vertices) for p in result.polygons])
        bpy.data.objects.remove(obj)
        bpy.data.meshes.remove(mesh)
        bpy.data.meshes.remove(result)

    # ------------------------------------------------------------ output

    def finish(self):
        """Make the objects. Returns [(object, part, material)]."""
        made = []
        for (part, material), bm in self.meshes.items():
            bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
            chunks = [bm]
            while any(tri_count(c) > MAX_TRIS for c in chunks):
                chunks = [half for c in chunks for half in (split(c) if tri_count(c) > MAX_TRIS else [c])]
            for i, chunk in enumerate(chunks):
                name = f"{self.name}-{part}{f'.{i}' if len(chunks) > 1 else ''}__{material}"
                mesh = bpy.data.meshes.new(name)
                chunk.to_mesh(mesh)
                chunk.free()
                mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
                mesh.set_sharp_from_angle(angle=math.radians(self.sharp))
                obj = bpy.data.objects.new(name, mesh)
                bpy.context.scene.collection.objects.link(obj)
                made.append((obj, part, material))
        return made


def tri_count(bm):
    return sum(len(f.verts) - 2 for f in bm.faces)


def split(bm):
    """Two halves of a bmesh, cut between faces across its longest side."""
    centers = {f.index: f.calc_center_median() for f in bm.faces}
    bm.faces.index_update()
    centers = [f.calc_center_median() for f in bm.faces]
    spread = [max(c[i] for c in centers) - min(c[i] for c in centers) for i in range(3)]
    axis = spread.index(max(spread))
    middle = sorted(c[axis] for c in centers)[len(centers) // 2]
    halves = []
    for side in (True, False):
        half = bm.copy()
        bmesh.ops.delete(half, geom=[f for f in half.faces if (f.calc_center_median()[axis] < middle) != side],
                         context="FACES")
        halves.append(half)
    bm.free()
    return halves
